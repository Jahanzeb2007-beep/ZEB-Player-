@file:Suppress("unused", "UNUSED_PARAMETER")
package android.view
class Display { val refreshRate: Float get() = 60f }
class WindowManager { val defaultDisplay: Display get() = Display() }
