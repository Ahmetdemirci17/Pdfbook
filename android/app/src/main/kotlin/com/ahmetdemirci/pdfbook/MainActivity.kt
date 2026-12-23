package com.ahmetdemirci.pdfbook

import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private val channelName = "com.ahmetdemirci.pdfbook/open_pdf"
    private var methodChannel: MethodChannel? = null
    private var pendingPdf: Map<String, String>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pendingPdf = extractPdfFromIntent(intent)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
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
