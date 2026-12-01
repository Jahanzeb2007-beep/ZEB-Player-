package com.zeb.player

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.net.Inet4Address

/**
 * Native help for Chromecast (channel "zeb/cast"). The Cast protocol itself is pure Dart.
 *  - multicastOn / multicastOff : Wi-Fi multicast lock, so Android delivers the TVs' mDNS answers
 *    (many phones drop multicast packets to save battery otherwise).
 *  - permission : asks Android's own dialog for "Nearby devices" (Android 13+) and, where the phone
 *    has it, the "local network" permission (newer Android). Returns true when TVs may be searched.
 *    Nothing is asked until the owner opens the Cast sheet.
 */
class CastNative(private val act: Activity, engine: FlutterEngine) {
    companion object {
        const val REQ = 21
        private const val LOCAL_NET = "android.permission.ACCESS_LOCAL_NETWORK"
    }

    private var lock: WifiManager.MulticastLock? = null
    private var pending: MethodChannel.Result? = null

    init {
        MethodChannel(engine.dartExecutor.binaryMessenger, "zeb/cast").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "multicastOn" -> {
                        if (lock == null) {
                            val wm = act.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
                            lock = wm?.createMulticastLock("zeb-cast")?.apply { setReferenceCounted(false) }
                        }
                        if (lock?.isHeld == false) lock?.acquire()
                        result.success(true)
                    }
                    "multicastOff" -> { release(); result.success(true) }
                    "permission" -> askPermission(result)
                    "nsdScan" -> nsdScan(call.argument<Number>("ms")?.toLong() ?: 6000L, call.argument<String>("type") ?: "_googlecast._tcp", result)
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("cast_native", e.message, null)
            }
        }
    }

    /**
     * Finds Chromecast / Android TV devices with Android's own network-service discovery
     * (NsdManager), the way the real Cast apps do. It works on routers where a plain mDNS
     * question gets no answer. Returns a list of maps: id, name, host, port, model, ca.
     * Everything runs on the main thread; Android 13 and older resolve one service at a time.
     */
    private fun nsdScan(ms: Long, serviceType: String, result: MethodChannel.Result) {
        val main = Handler(Looper.getMainLooper())
        val nsd = act.applicationContext.getSystemService(Context.NSD_SERVICE) as? NsdManager
        if (nsd == null) { result.success(ArrayList<Map<String, Any?>>()); return }
        val found = ArrayList<Map<String, Any?>>()
        val queue = ArrayList<NsdServiceInfo>()
        val seen = HashSet<String>()
        var resolving = false
        var finished = false
        var listener: NsdManager.DiscoveryListener? = null

        fun finish() {
            if (finished) return
            finished = true
            try { listener?.let { nsd.stopServiceDiscovery(it) } } catch (_: Throwable) {}
            result.success(found)
        }

        fun text(m: Map<String, ByteArray>?, key: String): String =
            try { String(m?.get(key) ?: ByteArray(0), Charsets.UTF_8) } catch (_: Throwable) { "" }

        fun pump() {
            if (finished || resolving || queue.isEmpty()) return
            val next = queue.removeAt(0)
            resolving = true
            try {
                nsd.resolveService(next, object : NsdManager.ResolveListener {
                    override fun onResolveFailed(info: NsdServiceInfo, code: Int) {
                        main.post { resolving = false; pump() }
                    }
                    override fun onServiceResolved(info: NsdServiceInfo) {
                        main.post {
                            resolving = false
                            try {
                                val addr = info.host
                                if (addr is Inet4Address) {
                                    val attrs = info.attributes
                                    val fn = text(attrs, "fn")
                                    found.add(mapOf(
                                        "id" to text(attrs, "id").ifEmpty { info.serviceName },
                                        "name" to fn.ifEmpty { info.serviceName },
                                        "host" to (addr.hostAddress ?: ""),
                                        "port" to info.port,
                                        "model" to text(attrs, "md"),
                                        "ca" to text(attrs, "ca")
                                    ))
                                }
                            } catch (_: Throwable) {}
                            pump()
                        }
                    }
                })
            } catch (_: Throwable) {
                resolving = false
                main.post { pump() }
            }
        }

        val l = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(type: String) {}
            override fun onDiscoveryStopped(type: String) {}
            override fun onStartDiscoveryFailed(type: String, code: Int) { main.post { finish() } }
            override fun onStopDiscoveryFailed(type: String, code: Int) {}
            override fun onServiceLost(info: NsdServiceInfo) {}
            override fun onServiceFound(info: NsdServiceInfo) {
                main.post {
                    if (!finished && seen.add(info.serviceName)) { queue.add(info); pump() }
                }
            }
        }
        listener = l
        try {
            nsd.discoverServices(serviceType, NsdManager.PROTOCOL_DNS_SD, l)
        } catch (_: Throwable) {
            finish()
            return
        }
        main.postDelayed({ finish() }, ms)
    }

    private fun askPermission(result: MethodChannel.Result) {
        val need = ArrayList<String>()
        if (Build.VERSION.SDK_INT >= 33 && !granted(Manifest.permission.NEARBY_WIFI_DEVICES)) need.add(Manifest.permission.NEARBY_WIFI_DEVICES)
        if (Build.VERSION.SDK_INT >= 36 && !granted(LOCAL_NET)) need.add(LOCAL_NET)
        if (need.isEmpty()) { result.success(true); return }
        if (pending != null) { result.success(false); return }
        pending = result
        act.requestPermissions(need.toTypedArray(), REQ)
    }

    private fun granted(p: String) = act.checkSelfPermission(p) == PackageManager.PERMISSION_GRANTED

    /** Called from MainActivity.onRequestPermissionsResult for request code [REQ]. */
    fun onPermission(perms: Array<out String>, grants: IntArray) {
        // Only "Nearby devices" decides the answer. The local-network permission may not exist
        // on this phone; then it is simply reported as denied and searching still works.
        var ok = true
        for (i in perms.indices) {
            if (perms[i] == Manifest.permission.NEARBY_WIFI_DEVICES && grants.getOrNull(i) != PackageManager.PERMISSION_GRANTED) ok = false
        }
        pending?.success(ok)
        pending = null
    }

    fun release() {
        try { if (lock?.isHeld == true) lock?.release() } catch (_: Exception) {}
    }
}
