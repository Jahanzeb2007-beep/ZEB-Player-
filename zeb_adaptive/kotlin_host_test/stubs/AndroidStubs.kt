// Minimal stand-ins for the Android / Flutter classes the adaptive code touches. They only exist so the
// real Kotlin sources can be type-checked on a normal PC in CI. They are never packaged into the app.
@file:Suppress("unused", "UNUSED_PARAMETER")
package android.os
class Handler(looper: Looper) { fun post(r: Runnable): Boolean = true }
class Looper { companion object { fun getMainLooper(): Looper = Looper() } }
class Bundle
class PowerManager {
    val isPowerSaveMode: Boolean get() = false
    val currentThermalStatus: Int get() = 0
    fun addThermalStatusListener(e: java.util.concurrent.Executor, l: OnThermalStatusChangedListener) {}
    fun interface OnThermalStatusChangedListener { fun onThermalStatusChanged(status: Int) }
    companion object { const val ACTION_POWER_SAVE_MODE_CHANGED = "x" }
}
object SystemClock { fun elapsedRealtime(): Long = 0L }
object Process { const val THREAD_PRIORITY_BACKGROUND = 10; fun setThreadPriority(p: Int) {} }
class BatteryManager { companion object { const val EXTRA_LEVEL = "level"; const val EXTRA_SCALE = "scale"; const val EXTRA_STATUS = "status"; const val EXTRA_TEMPERATURE = "temperature"; const val BATTERY_STATUS_CHARGING = 2; const val BATTERY_STATUS_FULL = 5 } }
object Build {
    val FINGERPRINT = ""; val HARDWARE = ""; val BOARD = ""; val MODEL = ""; val MANUFACTURER = ""; val BRAND = ""
    val SUPPORTED_ABIS: Array<String> = arrayOf()
    val SOC_MODEL = ""; val SOC_MANUFACTURER = ""
    object VERSION { val SDK_INT = 30; val INCREMENTAL = "" }
}
