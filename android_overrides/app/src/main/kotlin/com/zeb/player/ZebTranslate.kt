package com.zeb.player

import com.google.mlkit.common.model.DownloadConditions
import com.google.mlkit.nl.translate.TranslateLanguage
import com.google.mlkit.nl.translate.Translation
import com.google.mlkit.nl.translate.Translator
import com.google.mlkit.nl.translate.TranslatorOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** On-device translation (ML Kit). Text stays on the phone; only language packs are downloaded. */
class ZebTranslate(messenger: BinaryMessenger) {
    private val translators = HashMap<String, Translator>()

    init {
        MethodChannel(messenger, "zeb/translate").setMethodCallHandler { call, result ->
            val source = TranslateLanguage.fromLanguageTag(call.argument<String>("source") ?: "")
            val target = TranslateLanguage.fromLanguageTag(call.argument<String>("target") ?: "")
            if (source == null || target == null) {
                result.error("unsupported", "Language not supported for translation", null)
                return@setMethodCallHandler
            }
            val translator = translators.getOrPut("$source>$target") {
                Translation.getClient(
                    TranslatorOptions.Builder()
                        .setSourceLanguage(source)
                        .setTargetLanguage(target)
                        .build()
                )
            }
            when (call.method) {
                "prepare" -> translator.downloadModelIfNeeded(DownloadConditions.Builder().build())
                    .addOnSuccessListener { result.success(true) }
                    .addOnFailureListener { result.error("download", it.message, null) }
                "translate" -> translator.translate(call.argument<String>("text") ?: "")
                    .addOnSuccessListener { result.success(it) }
                    .addOnFailureListener { result.error("translate", it.message, null) }
                else -> result.notImplemented()
            }
        }
    }
}
