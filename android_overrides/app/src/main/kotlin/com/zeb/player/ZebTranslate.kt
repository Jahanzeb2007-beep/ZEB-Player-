package com.zeb.player

import android.os.Build
import com.google.mlkit.common.MlKitException
import com.google.mlkit.common.model.DownloadConditions
import com.google.mlkit.common.model.RemoteModelManager
import com.google.mlkit.nl.translate.TranslateLanguage
import com.google.mlkit.nl.translate.TranslateRemoteModel
import com.google.mlkit.nl.translate.Translation
import com.google.mlkit.nl.translate.Translator
import com.google.mlkit.nl.translate.TranslatorOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * On-device translation (ML Kit). Text stays on the phone; only language packs are downloaded.
 *
 * Safety rules (this class must NEVER take the app down):
 *  - every call is wrapped in try/catch(Throwable) and answers exactly once;
 *  - old Android versions get a clean "unsupported" answer instead of a crash;
 *  - real error reasons are passed to Dart so the user sees WHY a pack did not download.
 *
 * Methods: status (is the pack already on the phone?), prepare (download), translate, release.
 */
class ZebTranslate(messenger: BinaryMessenger) {
    private val translators = HashMap<String, Translator>()

    /** Replies at most once, even if a listener fires twice or an exception follows a reply. */
    private class Once(private val r: MethodChannel.Result) {
        private var done = false
        fun ok(v: Any?) { if (!done) { done = true; try { r.success(v) } catch (_: Throwable) {} } }
        fun err(code: String, msg: String?) {
            if (!done) { done = true; try { r.error(code, msg ?: "Unknown error", null) } catch (_: Throwable) {} }
        }
    }

    init {
        MethodChannel(messenger, "zeb/translate").setMethodCallHandler { call, result ->
            val reply = Once(result)
            try {
                handle(call, reply)
            } catch (t: Throwable) {
                reply.err("native_error", describe(t))
            }
        }
    }

    private fun describe(t: Throwable): String {
        val code = (t as? MlKitException)?.errorCode
        val base = t.message?.takeIf { it.isNotBlank() } ?: t.javaClass.simpleName
        return if (code != null) "$base (ML Kit code $code)" else base
    }

    private fun handle(call: MethodCall, reply: Once) {
        if (call.method == "release") {
            releaseAll()
            reply.ok(true)
            return
        }
        // ML Kit Translate needs Android 6+. Older phones get a clean answer, not a crash.
        if (Build.VERSION.SDK_INT < 23) {
            reply.err("unsupported_android", "Translation needs Android 6 or newer.")
            return
        }
        val source = TranslateLanguage.fromLanguageTag(call.argument<String>("source") ?: "")
        val target = TranslateLanguage.fromLanguageTag(call.argument<String>("target") ?: "")
        if (source == null || target == null) {
            reply.err("unsupported", "Language not supported for translation")
            return
        }
        when (call.method) {
            "status" -> {
                // Both packs are needed; a non-English pair goes through English.
                val needed = linkedSetOf(source, target)
                val manager = RemoteModelManager.getInstance()
                manager.getDownloadedModels(TranslateRemoteModel::class.java)
                    .addOnSuccessListener { models ->
                        val have = models.map { it.language }.toSet()
                        val missing = needed.filter { it != TranslateLanguage.ENGLISH && it !in have }
                        reply.ok(missing.isEmpty())
                    }
                    .addOnFailureListener { reply.err("status", describe(it)) }
            }
            "prepare" -> {
                // Mobile data is allowed on purpose: the user already tapped Allow.
                translator(source, target)
                    .downloadModelIfNeeded(DownloadConditions.Builder().build())
                    .addOnSuccessListener { reply.ok(true) }
                    .addOnFailureListener { reply.err("download", describe(it)) }
            }
            "translate" -> {
                val text = call.argument<String>("text") ?: ""
                if (text.isBlank()) { reply.ok(text); return }
                translator(source, target).translate(text)
                    .addOnSuccessListener { reply.ok(it) }
                    .addOnFailureListener { reply.err("translate", describe(it)) }
            }
            else -> reply.err("not_implemented", call.method)
        }
    }

    private fun translator(source: String, target: String): Translator =
        synchronized(translators) {
            translators.getOrPut("$source>$target") {
                Translation.getClient(
                    TranslatorOptions.Builder()
                        .setSourceLanguage(source)
                        .setTargetLanguage(target)
                        .build()
                )
            }
        }

    private fun releaseAll() {
        synchronized(translators) {
            for (t in translators.values) { try { t.close() } catch (_: Throwable) {} }
            translators.clear()
        }
    }
}
