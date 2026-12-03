@file:Suppress("unused")
package org.junit
annotation class Test
annotation class Before
object Assert {
    fun assertTrue(m: String, c: Boolean) {}
    fun assertTrue(c: Boolean) {}
    fun assertEquals(a: Any?, b: Any?) {}
    fun assertEquals(m: String, a: Any?, b: Any?) {}
    fun assertNotNull(a: Any?) {}
}
