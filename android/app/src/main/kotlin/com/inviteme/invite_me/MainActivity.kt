package com.inviteme.invite_me

import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.codescanner.GmsBarcodeScannerOptions
import com.google.mlkit.vision.codescanner.GmsBarcodeScanning
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val QR_CHANNEL = "com.inviteme.app/qr_scanner"
    }

    private var pendingQrResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, QR_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isSupported" -> result.success(true)
                    "scanQr" -> startNativeQrScan(result)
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
