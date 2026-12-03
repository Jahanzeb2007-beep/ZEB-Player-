@file:Suppress("unused", "UNUSED_PARAMETER")
package android.content
import android.os.Bundle
class Intent(val action: String? = null) {
    fun getIntExtra(n: String, d: Int): Int = d
    companion object { const val ACTION_BATTERY_CHANGED = "a"; const val ACTION_BATTERY_LOW = "b"; const val ACTION_BATTERY_OKAY = "c"; const val ACTION_POWER_CONNECTED = "d"; const val ACTION_POWER_DISCONNECTED = "e" }
}
class IntentFilter(a: String? = null) { constructor() : this(null); fun addAction(a: String) {} }
abstract class BroadcastReceiver { abstract fun onReceive(c: Context?, i: Intent?) }
interface SharedPreferences {
    fun getString(k: String, d: String?): String?
    fun getInt(k: String, d: Int): Int
    fun edit(): Editor
    interface Editor { fun putString(k: String, v: String?): Editor; fun putInt(k: String, v: Int): Editor; fun remove(k: String): Editor; fun apply() }
}
interface ComponentCallbacks2 {
    fun onTrimMemory(level: Int)
    fun onConfigurationChanged(newConfig: android.content.res.Configuration)
    fun onLowMemory()
    companion object { const val TRIM_MEMORY_RUNNING_MODERATE = 5; const val TRIM_MEMORY_RUNNING_CRITICAL = 15; const val TRIM_MEMORY_UI_HIDDEN = 20; const val TRIM_MEMORY_BACKGROUND = 40 }
}
abstract class Context {
    abstract val applicationContext: Context
    abstract fun getSystemService(name: String): Any?
    abstract fun getSharedPreferences(n: String, mode: Int): SharedPreferences
    abstract fun registerReceiver(r: BroadcastReceiver?, f: IntentFilter): Intent?
    abstract fun registerReceiver(r: BroadcastReceiver?, f: IntentFilter, flags: Int): Intent?
    abstract fun registerComponentCallbacks(c: ComponentCallbacks2)
    companion object { const val MODE_PRIVATE = 0; const val ACTIVITY_SERVICE = "activity"; const val POWER_SERVICE = "power"; const val WINDOW_SERVICE = "window"; const val RECEIVER_NOT_EXPORTED = 4 }
}
