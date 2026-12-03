@file:Suppress("unused")
package androidx.test.platform.app
class Instr { val targetContext: android.content.Context get() = throw NotImplementedError() }
object InstrumentationRegistry { fun getInstrumentation(): Instr = Instr() }
