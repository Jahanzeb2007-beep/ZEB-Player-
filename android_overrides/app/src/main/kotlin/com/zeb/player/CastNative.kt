package com.zeb.player

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.net.wifi.WifiManager
import android.os.Build
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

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
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("cast_native", e.message, null)
            }
        }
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
