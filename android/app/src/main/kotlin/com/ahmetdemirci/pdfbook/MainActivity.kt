package com.ahmetdemirci.pdfbook

import android.content.Intent
import android.media.AudioAttributes
import android.media.SoundPool
import android.net.Uri
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private val openPdfChannelName = "com.ahmetdemirci.pdfbook/open_pdf"
    private val pageSoundChannelName = "com.ahmetdemirci.pdfbook/page_sound"
    private var methodChannel: MethodChannel? = null
    private var pendingPdf: Map<String, String>? = null

    private var soundPool: SoundPool? = null
    private val soundIds = mutableMapOf<String, Int>()
    private val loadedSoundIds = mutableSetOf<Int>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pendingPdf = extractPdfFromIntent(intent)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, openPdfChannelName)
        methodChannel = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialPdf" -> {
                    result.success(pendingPdf)
                    pendingPdf = null
                }
                else -> result.notImplemented()
            }
        }

        initPageSoundPool()
        val soundChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            pageSoundChannelName
        )
        soundChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "play" -> {
                    val kind = call.argument<String>("kind") ?: "forward"
                    val volume = (call.argument<Double>("volume") ?: 0.85)
                        .toFloat()
                        .coerceIn(0.0f, 1.0f)
                    val rate = (call.argument<Double>("rate") ?: 1.0)
                        .toFloat()
                        .coerceIn(0.85f, 1.20f)
                    playPageSound(kind, volume, rate)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun initPageSoundPool() {
        if (soundPool != null) return
        try {
            val attrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            val pool = SoundPool.Builder()
                .setMaxStreams(3)
                .setAudioAttributes(attrs)
                .build()
            pool.setOnLoadCompleteListener { _, sampleId, status ->
                if (status == 0) {
                    loadedSoundIds.add(sampleId)
                }
            }
            soundIds["forward"] = pool.load(this, R.raw.page_flip_forward, 1)
            soundIds["back"] = pool.load(this, R.raw.page_flip_back, 1)
            soundIds["cancel"] = pool.load(this, R.raw.page_flip_cancel, 1)
            soundPool = pool
        } catch (_: Exception) {
            soundPool = null
        }
    }

    private fun playPageSound(kind: String, volume: Float, rate: Float) {
        val pool = soundPool ?: return
        val id = soundIds[kind] ?: soundIds["forward"] ?: return
        if (!loadedSoundIds.contains(id)) return
        try {
            pool.play(id, volume, volume, 1, 0, rate)
        } catch (_: Exception) {
            // Ses oynatma hatalarını sessizce yoksay.
        }
    }

    override fun onDestroy() {
        soundPool?.release()
        soundPool = null
        soundIds.clear()
        loadedSoundIds.clear()
        super.onDestroy()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val incoming = extractPdfFromIntent(intent) ?: return
        val channel = methodChannel
        if (channel != null) {
            channel.invokeMethod("onNewPdf", incoming)
        } else {
            pendingPdf = incoming
        }
    }

    private fun extractPdfFromIntent(intent: Intent?): Map<String, String>? {
        if (intent == null || intent.action != Intent.ACTION_VIEW) return null
        val uri: Uri = intent.data ?: return null
        return try {
            val displayName = resolveDisplayName(uri) ?: "kitap.pdf"
            val safeName = displayName
                .replace(Regex("[^a-zA-Z0-9._\\-ğüşıöçĞÜŞİÖÇ ]"), "_")
                .trim()
                .ifEmpty { "kitap.pdf" }
            val fileName = if (safeName.lowercase().endsWith(".pdf")) safeName else "$safeName.pdf"
            val targetFile = File(cacheDir, "incoming_${System.currentTimeMillis()}_$fileName")

            contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(targetFile).use { output ->
                    input.copyTo(output)
                }
            } ?: return null

            if (targetFile.length() == 0L) {
                targetFile.delete()
                return null
            }

            mapOf(
                "path" to targetFile.absolutePath,
                "name" to displayName
            )
        } catch (_: Exception) {
            null
        }
    }

    private fun resolveDisplayName(uri: Uri): String? {
        if (uri.scheme == "content") {
            try {
                contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                    ?.use { cursor ->
                        if (cursor.moveToFirst()) {
                            val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                            if (idx >= 0) {
                                val name = cursor.getString(idx)
                                if (!name.isNullOrBlank()) return name
                            }
                        }
                    }
            } catch (_: Exception) {
                // Fall back to URI path segment below.
            }
        }
        return uri.lastPathSegment?.substringAfterLast('/')
    }
}
