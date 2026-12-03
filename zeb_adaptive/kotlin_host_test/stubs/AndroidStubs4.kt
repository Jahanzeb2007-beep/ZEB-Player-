@file:Suppress("unused", "UNUSED_PARAMETER")
package android.app
import android.os.Bundle
abstract class Activity
abstract class Application : android.content.Context() {
    interface ActivityLifecycleCallbacks {
        fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?)
        fun onActivityStarted(activity: Activity)
        fun onActivityResumed(activity: Activity)
        fun onActivityPaused(activity: Activity)
        fun onActivityStopped(activity: Activity)
        fun onActivitySaveInstanceState(activity: Activity, outState: Bundle)
        fun onActivityDestroyed(activity: Activity)
    }
    fun registerActivityLifecycleCallbacks(c: ActivityLifecycleCallbacks) {}
    fun onTrimMemory(level: Int) {}
}
class ActivityManager {
    class MemoryInfo { @JvmField var totalMem: Long = 0; @JvmField var availMem: Long = 0 }
    fun getMemoryInfo(mi: MemoryInfo) {}
    val isLowRamDevice: Boolean get() = false
}
