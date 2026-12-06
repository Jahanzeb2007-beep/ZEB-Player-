package com.zeb.player

import android.Manifest
import android.app.Activity
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.net.Uri
import android.net.wifi.WifiManager
import android.net.wifi.WpsInfo
import android.net.wifi.p2p.WifiP2pConfig
import android.net.wifi.p2p.WifiP2pDevice
import android.net.wifi.p2p.WifiP2pInfo
import android.net.wifi.p2p.WifiP2pManager
import android.os.Build
import android.os.Environment
import android.os.IBinder
import android.os.ParcelFileDescriptor
import android.os.PowerManager
import android.os.StatFs
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.system.Os
import android.system.OsConstants
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap

/**
 * ZEB Share - Android side. Channel "zeb/share".
 *
 * Dart does all the networking (plain TCP sockets). This class only does what Dart cannot:
 *  - hands out readable file paths for content:// videos (/proc/self/fd/N, no copy, no extra space)
 *  - creates the destination file in MediaStore (Android 10+) or the public folder (Android 5-9)
 *    and gives Dart a writable path, so received files land in the gallery without a second copy
 *  - Wi-Fi Direct (WifiP2pManager): the fast, router-free link between two phones
 *  - Wi-Fi / multicast / CPU locks and a foreground service so long transfers are not killed
 */
class ShareNative(private val activity: Activity, messenger: BinaryMessenger) {
    companion object {
        const val REQ = 7733
        const val CHANNEL_ID = "zeb_share"
        const val NOTIF_ID = 7734
        private const val FOLDER = "ZEB Share"
    }

    private val channel = MethodChannel(messenger, "zeb/share")
    private val resolver get() = activity.contentResolver

    private class Sink(val name: String, val uri: Uri?, val file: File?, val pfd: ParcelFileDescriptor?, val mime: String)

    private val reads = ConcurrentHashMap<String, ParcelFileDescriptor>()
    private val sinks = ConcurrentHashMap<String, Sink>()
    private var wifiLock: WifiManager.WifiLock? = null
    private var multicastLock: WifiManager.MulticastLock? = null
    private var wakeLock: PowerManager.WakeLock? = null

    // Wi-Fi Direct
    private var p2p: WifiP2pManager? = null
    private var p2pChannel: WifiP2pManager.Channel? = null
    private var p2pReceiver: BroadcastReceiver? = null
    private var pendingPermission: MethodChannel.Result? = null
    private var pendingAfterPermission: (() -> Unit)? = null

    init {
        channel.setMethodCallHandler { call, result ->
            try {
                handle(call, result)
            } catch (e: Throwable) {
                result.error("share", e.message ?: e.javaClass.simpleName, null)
            }
        }
    }

    private fun bg(result: MethodChannel.Result, work: () -> Any?) {
        Thread {
            try {
                val v = work()
                activity.runOnUiThread { result.success(v) }
            } catch (e: Throwable) {
                activity.runOnUiThread { result.error("share", e.message ?: e.javaClass.simpleName, null) }
            }
        }.start()
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "deviceName" -> result.success(deviceName())
            "openRead" -> {
                val uri = call.argument<String>("uri") ?: return result.error("argument", "uri", null)
                bg(result) { openRead(uri) }
            }
            "releaseReads" -> { releaseReads(); result.success(null) }
            "openSink" -> {
                val name = call.argument<String>("name") ?: "file"
                val mime = call.argument<String>("mime") ?: "application/octet-stream"
                bg(result) { openSink(name, mime) }
            }
            "finishSink" -> {
                val token = call.argument<String>("token") ?: ""
                val mtime = (call.argument<Number>("mtime") ?: 0L).toLong()
                bg(result) { finishSink(token, mtime) }
            }
            "abortSink" -> {
                val token = call.argument<String>("token") ?: ""
                bg(result) { abortSink(token); null }
            }
            "freeSpace" -> result.success(freeSpace())
            "locks" -> { setLocks(call.argument<Boolean>("on") ?: false); result.success(null) }
            "service" -> {
                service(call)
                result.success(null)
            }
            "p2pStart" -> withP2pPermission(result) {
                p2pStart(call.argument<Boolean>("receiver") ?: false)
                result.success(true)
            }
            "p2pDiscover" -> withP2pPermission(result) { p2pDiscover(); result.success(true) }
            "p2pConnect" -> withP2pPermission(result) {
                p2pConnect(call.argument<String>("address") ?: "", result)
            }
            "p2pStop" -> { p2pStop(); result.success(null) }
            else -> result.notImplemented()
        }
    }

    fun onPermission(perms: Array<out String>, grants: IntArray) {
        val ok = grants.isNotEmpty() && grants.all { it == PackageManager.PERMISSION_GRANTED }
        val r = pendingPermission
        val next = pendingAfterPermission
        pendingPermission = null
        pendingAfterPermission = null
        if (ok && next != null) next() else r?.error("permission", "Nearby devices permission denied", null)
    }

    fun dispose() {
        p2pStop()
        setLocks(false)
        releaseReads()
    }

    // ------------------------------------------------------------------ names, space

    private fun deviceName(): String {
        val n = try { android.provider.Settings.Global.getString(resolver, "device_name") } catch (_: Throwable) { null }
        return (n?.takeIf { it.isNotBlank() } ?: "${Build.MANUFACTURER} ${Build.MODEL}").trim()
    }

    private fun freeSpace(): Long = try {
        val dir = Environment.getExternalStorageDirectory()
        StatFs(dir.path).availableBytes
    } catch (_: Throwable) { -1L }

    // ------------------------------------------------------------------ reading (sender)

    private fun queryLong(uri: Uri, col: String): Long {
        return try {
            resolver.query(uri, arrayOf(col), null, null, null)?.use { c ->
                if (c.moveToFirst() && !c.isNull(0)) c.getLong(0) else 0L
            } ?: 0L
        } catch (_: Throwable) { 0L }
    }

    private fun queryName(uri: Uri): String? = try {
        resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
            if (c.moveToFirst() && !c.isNull(0)) c.getString(0) else null
        }
    } catch (_: Throwable) { null }

    private fun openRead(raw: String): Map<String, Any?> {
        val uri = Uri.parse(raw)
        if (uri.scheme == "file" || uri.scheme == null) {
            val f = File(uri.path ?: raw)
            return mapOf("path" to f.absolutePath, "size" to f.length(), "name" to f.name,
                "mime" to "application/octet-stream", "mtime" to f.lastModified())
        }
        val pfd = resolver.openFileDescriptor(uri, "r") ?: throw IllegalStateException("cannot open file")
        val name = queryName(uri) ?: "file_${System.currentTimeMillis()}"
        val mime = resolver.getType(uri) ?: "application/octet-stream"
        var size = pfd.statSize
        if (size < 0) size = queryLong(uri, OpenableColumns.SIZE)
        val mtime = queryLong(uri, MediaStore.MediaColumns.DATE_MODIFIED) * 1000L
        val regular = try { (Os.fstat(pfd.fileDescriptor).st_mode and OsConstants.S_IFMT) == OsConstants.S_IFREG } catch (_: Throwable) { false }
        if (regular) {
            val token = UUID.randomUUID().toString()
            reads[token] = pfd
            return mapOf("path" to "/proc/self/fd/${pfd.fd}", "size" to size, "name" to name,
                "mime" to mime, "mtime" to mtime, "token" to token)
        }
        // Not a plain file (cloud / virtual provider): copy it once into the cache so it can be read at random.
        val dir = File(activity.cacheDir, "share_out").apply { mkdirs() }
        val out = File(dir, "${System.nanoTime()}_$name")
        ParcelFileDescriptor.AutoCloseInputStream(pfd).use { input -> out.outputStream().use { input.copyTo(it, 1 shl 20) } }
        return mapOf("path" to out.absolutePath, "size" to out.length(), "name" to name,
            "mime" to mime, "mtime" to mtime, "token" to "")
    }

    private fun releaseReads() {
        for (p in reads.values) try { p.close() } catch (_: Throwable) {}
        reads.clear()
        try { File(activity.cacheDir, "share_out").deleteRecursively() } catch (_: Throwable) {}
    }

    // ------------------------------------------------------------------ writing (receiver)

    private fun publicDir(mime: String): Pair<String, File> = when {
        mime.startsWith("video/") -> Environment.DIRECTORY_MOVIES to Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MOVIES)
        mime.startsWith("audio/") -> Environment.DIRECTORY_MUSIC to Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MUSIC)
        mime.startsWith("image/") -> Environment.DIRECTORY_PICTURES to Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES)
        else -> Environment.DIRECTORY_DOWNLOADS to Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
    }

    private fun openSink(name: String, mime: String): Map<String, Any?> {
        val token = UUID.randomUUID().toString()
        val (rel, dir) = publicDir(mime)
        if (Build.VERSION.SDK_INT >= 29) {
            val collection = when {
                mime.startsWith("video/") -> MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
                mime.startsWith("audio/") -> MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
                mime.startsWith("image/") -> MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
                else -> MediaStore.Downloads.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
            }
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, name)
                put(MediaStore.MediaColumns.MIME_TYPE, mime)
                put(MediaStore.MediaColumns.RELATIVE_PATH, "$rel/$FOLDER")
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
            val uri = resolver.insert(collection, values) ?: throw IllegalStateException("cannot create file")
            val pfd = resolver.openFileDescriptor(uri, "rw") ?: throw IllegalStateException("cannot open file")
            val finalName = queryName(uri) ?: name
            sinks[token] = Sink(finalName, uri, null, pfd, mime)
            return mapOf("token" to token, "path" to "/proc/self/fd/${pfd.fd}", "name" to finalName)
        }
        val folder = File(dir, FOLDER).apply { mkdirs() }
        var target = File(folder, name)
        var n = 0
        while (target.exists()) {
            n++
            val dot = name.lastIndexOf('.')
            target = File(folder, if (dot > 0) "${name.substring(0, dot)} ($n)${name.substring(dot)}" else "$name ($n)")
        }
        target.createNewFile()
        sinks[token] = Sink(target.name, null, target, null, mime)
        return mapOf("token" to token, "path" to target.absolutePath, "name" to target.name)
    }

    private fun finishSink(token: String, mtime: Long): String {
        val s = sinks.remove(token) ?: return ""
        try { s.pfd?.close() } catch (_: Throwable) {}
        if (s.uri != null) {
            val v = ContentValues().apply {
                put(MediaStore.MediaColumns.IS_PENDING, 0)
                if (mtime > 0) put(MediaStore.MediaColumns.DATE_MODIFIED, mtime / 1000L)
            }
            try { resolver.update(s.uri, v, null, null) } catch (_: Throwable) {}
            return s.uri.toString()
        }
        val f = s.file ?: return ""
        if (mtime > 0) try { f.setLastModified(mtime) } catch (_: Throwable) {}
        try { MediaScannerConnection.scanFile(activity, arrayOf(f.absolutePath), arrayOf(s.mime), null) } catch (_: Throwable) {}
        return f.absolutePath
    }

    private fun abortSink(token: String) {
        val s = sinks.remove(token) ?: return
        try { s.pfd?.close() } catch (_: Throwable) {}
        try { if (s.uri != null) resolver.delete(s.uri, null, null) } catch (_: Throwable) {}
        try { s.file?.delete() } catch (_: Throwable) {}
    }

    // ------------------------------------------------------------------ locks and service

    @Suppress("DEPRECATION")
    private fun setLocks(on: Boolean) {
        try {
            if (on) {
                val wm = activity.applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
                if (wifiLock == null) {
                    val mode = if (Build.VERSION.SDK_INT >= 29) WifiManager.WIFI_MODE_FULL_LOW_LATENCY else WifiManager.WIFI_MODE_FULL_HIGH_PERF
                    wifiLock = wm.createWifiLock(mode, "zeb:share").apply { setReferenceCounted(false) }
                }
                if (multicastLock == null) multicastLock = wm.createMulticastLock("zeb:share").apply { setReferenceCounted(false) }
                if (wakeLock == null) {
                    val pm = activity.getSystemService(Context.POWER_SERVICE) as PowerManager
                    wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "zeb:share").apply { setReferenceCounted(false) }
                }
                wifiLock?.acquire()
                multicastLock?.acquire()
                wakeLock?.acquire(4 * 60 * 60 * 1000L)
            } else {
                if (wifiLock?.isHeld == true) wifiLock?.release()
                if (multicastLock?.isHeld == true) multicastLock?.release()
                if (wakeLock?.isHeld == true) wakeLock?.release()
            }
        } catch (_: Throwable) {}
    }

    private fun service(call: MethodCall) {
        val action = call.argument<String>("action") ?: "stop"
        val i = Intent(activity, ShareService::class.java)
            .putExtra("action", action)
            .putExtra("title", call.argument<String>("title") ?: "ZEB Share")
            .putExtra("text", call.argument<String>("text") ?: "")
            .putExtra("progress", (call.argument<Number>("progress") ?: 0).toInt())
            .putExtra("max", (call.argument<Number>("max") ?: 0).toInt())
        try {
            if (action == "stop") activity.stopService(Intent(activity, ShareService::class.java))
            else if (Build.VERSION.SDK_INT >= 26) activity.startForegroundService(i) else activity.startService(i)
        } catch (_: Throwable) {}
    }

    // ------------------------------------------------------------------ Wi-Fi Direct

    private fun needsPermission(): Array<String> {
        val list = ArrayList<String>()
        if (Build.VERSION.SDK_INT >= 33) {
            if (activity.checkSelfPermission(Manifest.permission.NEARBY_WIFI_DEVICES) != PackageManager.PERMISSION_GRANTED) list.add(Manifest.permission.NEARBY_WIFI_DEVICES)
        } else if (Build.VERSION.SDK_INT >= 23) {
            if (activity.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED) list.add(Manifest.permission.ACCESS_FINE_LOCATION)
        }
        return list.toTypedArray()
    }

    private fun withP2pPermission(result: MethodChannel.Result, run: () -> Unit) {
        val need = needsPermission()
        if (need.isEmpty()) { run(); return }
        if (pendingPermission != null) return result.error("busy", "Permission request already open", null)
        pendingPermission = result
        pendingAfterPermission = run
        activity.requestPermissions(need, REQ)
    }

    private fun ensureP2p(): Boolean {
        if (p2p != null && p2pChannel != null) return true
        val m = activity.applicationContext.getSystemService(Context.WIFI_P2P_SERVICE) as? WifiP2pManager ?: return false
        p2p = m
        p2pChannel = m.initialize(activity, activity.mainLooper, null)
        val filter = IntentFilter().apply {
            addAction(WifiP2pManager.WIFI_P2P_STATE_CHANGED_ACTION)
            addAction(WifiP2pManager.WIFI_P2P_PEERS_CHANGED_ACTION)
            addAction(WifiP2pManager.WIFI_P2P_CONNECTION_CHANGED_ACTION)
        }
        p2pReceiver = object : BroadcastReceiver() {
            @Suppress("MissingPermission")
            override fun onReceive(c: Context, i: Intent) {
                val mgr = p2p ?: return
                val ch = p2pChannel ?: return
                when (i.action) {
                    WifiP2pManager.WIFI_P2P_PEERS_CHANGED_ACTION -> try {
                        mgr.requestPeers(ch) { list ->
                            val peers = list.deviceList.map { d: WifiP2pDevice ->
                                mapOf("name" to (d.deviceName ?: ""), "address" to d.deviceAddress, "status" to d.status)
                            }
                            channel.invokeMethod("p2pPeers", peers)
                        }
                    } catch (_: Throwable) {}
                    WifiP2pManager.WIFI_P2P_CONNECTION_CHANGED_ACTION -> try {
                        mgr.requestConnectionInfo(ch) { info: WifiP2pInfo? ->
                            val formed = info?.groupFormed == true
                            channel.invokeMethod("p2pState", mapOf(
                                "connected" to formed,
                                "isOwner" to (info?.isGroupOwner == true),
                                "ownerAddress" to (info?.groupOwnerAddress?.hostAddress ?: "")))
                        }
                    } catch (_: Throwable) {}
                }
            }
        }
        if (Build.VERSION.SDK_INT >= 33) activity.registerReceiver(p2pReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        else activity.registerReceiver(p2pReceiver, filter)
        return true
    }

    @Suppress("MissingPermission")
    private fun p2pStart(receiver: Boolean) {
        if (!ensureP2p()) return
        val m = p2p ?: return
        val ch = p2pChannel ?: return
        val noop = object : WifiP2pManager.ActionListener {
            override fun onSuccess() {}
            override fun onFailure(reason: Int) {}
        }
        if (receiver) {
            // The receiver owns the group (it becomes 192.168.49.1) and stays visible to senders.
            try { m.removeGroup(ch, noop) } catch (_: Throwable) {}
            Thread {
                try { Thread.sleep(400) } catch (_: Throwable) {}
                activity.runOnUiThread {
                    try { m.createGroup(ch, noop) } catch (_: Throwable) {}
                    try { m.discoverPeers(ch, noop) } catch (_: Throwable) {}
                }
            }.start()
        } else {
            try { m.discoverPeers(ch, noop) } catch (_: Throwable) {}
        }
    }

    @Suppress("MissingPermission")
    private fun p2pDiscover() {
        val m = p2p ?: return
        val ch = p2pChannel ?: return
        try { m.discoverPeers(ch, object : WifiP2pManager.ActionListener {
            override fun onSuccess() {}
            override fun onFailure(reason: Int) {}
        }) } catch (_: Throwable) {}
    }

    @Suppress("MissingPermission")
    private fun p2pConnect(address: String, result: MethodChannel.Result) {
        val m = p2p ?: return result.error("p2p", "Wi-Fi Direct not started", null)
        val ch = p2pChannel ?: return result.error("p2p", "Wi-Fi Direct not started", null)
        val cfg = WifiP2pConfig().apply {
            deviceAddress = address
            wps.setup = WpsInfo.PBC
            groupOwnerIntent = 0 // the sender prefers to be the client; the receiver owns the group
        }
        try {
            m.connect(ch, cfg, object : WifiP2pManager.ActionListener {
                override fun onSuccess() { result.success(true) }
                override fun onFailure(reason: Int) { result.error("p2p", "connect failed ($reason)", reason) }
            })
        } catch (e: Throwable) { result.error("p2p", e.message, null) }
    }

    @Suppress("MissingPermission")
    private fun p2pStop() {
        val m = p2p
        val ch = p2pChannel
        val noop = object : WifiP2pManager.ActionListener {
            override fun onSuccess() {}
            override fun onFailure(reason: Int) {}
        }
        if (m != null && ch != null) {
            try { m.cancelConnect(ch, noop) } catch (_: Throwable) {}
            try { m.stopPeerDiscovery(ch, noop) } catch (_: Throwable) {}
            try { m.removeGroup(ch, noop) } catch (_: Throwable) {}
        }
        try { p2pReceiver?.let { activity.unregisterReceiver(it) } } catch (_: Throwable) {}
        p2pReceiver = null
        p2pChannel = null
        p2p = null
    }
}

/** Keeps a transfer alive while the screen is off or the app is in the background. */
class ShareService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val title = intent?.getStringExtra("title") ?: "ZEB Share"
        val text = intent?.getStringExtra("text") ?: ""
        val progress = intent?.getIntExtra("progress", 0) ?: 0
        val max = intent?.getIntExtra("max", 0) ?: 0
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            nm.createNotificationChannel(NotificationChannel(ShareNative.CHANNEL_ID, "ZEB Share", NotificationManager.IMPORTANCE_LOW))
        }
        val open = packageManager.getLaunchIntentForPackage(packageName)
        val pi = if (open != null) PendingIntent.getActivity(this, 0, open,
            PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 23) PendingIntent.FLAG_IMMUTABLE else 0)) else null
        @Suppress("DEPRECATION")
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, ShareNative.CHANNEL_ID) else Notification.Builder(this)
        b.setContentTitle(title).setContentText(text).setSmallIcon(android.R.drawable.stat_sys_upload).setOngoing(true)
        if (max > 0) b.setProgress(max, progress.coerceIn(0, max), false)
        if (pi != null) b.setContentIntent(pi)
        val n = b.build()
        try {
            if (Build.VERSION.SDK_INT >= 29) startForeground(ShareNative.NOTIF_ID, n, android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
            else startForeground(ShareNative.NOTIF_ID, n)
        } catch (_: Throwable) {
            stopSelf()
        }
        return START_NOT_STICKY
    }
}
