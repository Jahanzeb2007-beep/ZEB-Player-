@file:Suppress("unused", "UNUSED_PARAMETER")
package io.flutter.plugin.common
interface BinaryMessenger
class MethodCall(val method: String) { fun <T> argument(key: String): T? = null }
interface MethodResultStub
class MethodChannel(m: BinaryMessenger, name: String) {
    interface Result { fun success(r: Any?); fun error(code: String, msg: String?, details: Any?); fun notImplemented() }
    fun interface MethodCallHandler { fun onMethodCall(call: MethodCall, result: Result) }
    fun setMethodCallHandler(h: MethodCallHandler?) {}
    fun invokeMethod(method: String, args: Any?) {}
}
