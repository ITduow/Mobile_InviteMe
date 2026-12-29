package com.inviteme.invite_me

import android.content.ContentValues
import android.media.AudioManager
import android.media.MediaScannerConnection
import android.media.ToneGenerator
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.codescanner.GmsBarcodeScannerOptions
import com.google.mlkit.vision.codescanner.GmsBarcodeScanning
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    companion object {
        private const val QR_CHANNEL = "com.inviteme.app/qr_scanner"
        private const val MEDIA_SAVER_CHANNEL = "com.inviteme.app/media_saver"
    }

    private var pendingQrResult: MethodChannel.Result? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, QR_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isSupported" -> result.success(true)
                    "scanQr" -> startNativeQrScan(result)
                    "playFeedback" -> {
                        val tone = call.argument<String>("tone") ?: "success"
                        playFeedbackTone(tone)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MEDIA_SAVER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "savePngToGallery" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val fileName = call.argument<String>("fileName") ?: "InviteMe_VeQR.png"
                        if (bytes == null || bytes.isEmpty()) {
                            result.error("EMPTY_BYTES", "Không có dữ liệu ảnh QR để lưu.", null)
                        } else {
                            savePngToGallery(bytes, fileName, result)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun startNativeQrScan(result: MethodChannel.Result) {
        if (pendingQrResult != null) {
            result.error("SCAN_IN_PROGRESS", "Camera quét QR đang mở.", null)
            return
        }
        pendingQrResult = result

        try {
            val options = GmsBarcodeScannerOptions.Builder()
                .setBarcodeFormats(Barcode.FORMAT_QR_CODE)
                .enableAutoZoom()
                .build()

            val scanner = GmsBarcodeScanning.getClient(this, options)
            scanner.startScan()
                .addOnSuccessListener { barcode ->
                    val raw = barcode.rawValue?.trim()
                    val display = barcode.displayValue?.trim()
                    val value = if (!raw.isNullOrEmpty()) raw else display
                    finishQrSuccess(value)
                }
                .addOnCanceledListener {
                    finishQrSuccess(null)
                }
                .addOnFailureListener { error ->
                    val message = error.localizedMessage ?: "Không thể khởi chạy camera quét QR."
                    finishQrError(error.javaClass.simpleName, message)
                }
        } catch (error: Exception) {
            val message = error.localizedMessage ?: "Không thể khởi chạy camera quét QR."
            finishQrError(error.javaClass.simpleName, message)
        }
    }

    private fun playFeedbackTone(tone: String) {
        try {
            val (toneType, durationMs) = when (tone) {
                "warning" -> ToneGenerator.TONE_PROP_NACK to 220
                "error" -> ToneGenerator.TONE_SUP_ERROR to 280
                else -> ToneGenerator.TONE_PROP_ACK to 150
            }
            val generator = ToneGenerator(AudioManager.STREAM_NOTIFICATION, 85)
            generator.startTone(toneType, durationMs)
            mainHandler.postDelayed({
                try {
                    generator.release()
                } catch (_: Exception) {
                    // Ignore release error.
                }
            }, (durationMs + 120).toLong())
        } catch (_: Exception) {
            // Audio device may be muted or restricted; never fail check-in.
        }
    }

    private fun savePngToGallery(
        bytes: ByteArray,
        rawFileName: String,
        result: MethodChannel.Result,
    ) {
        val safeName = rawFileName.replace(Regex("[^A-Za-z0-9._-]"), "_")
            .let { if (it.endsWith(".png", ignoreCase = true)) it else "$it.png" }

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Images.Media.DISPLAY_NAME, safeName)
                    put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                    put(
                        MediaStore.Images.Media.RELATIVE_PATH,
                        "${Environment.DIRECTORY_PICTURES}/InviteMe",
                    )
                    put(MediaStore.Images.Media.IS_PENDING, 1)
                }
                val resolver = contentResolver
                val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                    ?: throw IllegalStateException("Không thể tạo mục lưu ảnh trên thiết bị.")

                resolver.openOutputStream(uri)?.use { stream ->
                    stream.write(bytes)
                    stream.flush()
                } ?: throw IllegalStateException("Không thể ghi dữ liệu ảnh.")

                values.clear()
                values.put(MediaStore.Images.Media.IS_PENDING, 0)
                resolver.update(uri, values, null, null)

                result.success("Pictures/InviteMe/$safeName")
            } else {
                @Suppress("DEPRECATION")
                val dir = File(
                    Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES),
                    "InviteMe",
                )
                if (!dir.exists()) {
                    dir.mkdirs()
                }
                val outFile = File(dir, safeName)
                FileOutputStream(outFile).use { stream ->
                    stream.write(bytes)
                    stream.flush()
                }
                MediaScannerConnection.scanFile(
                    this,
                    arrayOf(outFile.absolutePath),
                    arrayOf("image/png"),
                    null,
                )
                result.success(outFile.absolutePath)
            }
        } catch (error: Exception) {
            result.error(
                "SAVE_FAILED",
                error.localizedMessage ?: "Không thể lưu ảnh Vé QR vào thư viện.",
                null,
            )
        }
    }

    private fun finishQrSuccess(value: String?) {
        val callback = pendingQrResult ?: return
        pendingQrResult = null
        callback.success(value)
    }

    private fun finishQrError(code: String, message: String) {
        val callback = pendingQrResult ?: return
        pendingQrResult = null
        callback.error(code, message, null)
    }

    override fun onDestroy() {
        pendingQrResult = null
        super.onDestroy()
    }
}
