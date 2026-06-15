package com.example.flutter_app

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val channelName = "app.contact_launcher"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "launchPhone" -> {
                    val phone = call.argument<String>("phone")
                    if (phone.isNullOrBlank()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    val intent = Intent(Intent.ACTION_DIAL).apply {
                        data = Uri.parse("tel:$phone")
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    // ACTION_DIAL is always available on Android — no app needed
                    runCatching {
                        startActivity(intent)
                        result.success(true)
                    }.getOrElse {
                        result.success(false)
                    }
                }
                "launchWhatsApp" -> {
                    val phone = call.argument<String>("phone")
                    val message = call.argument<String>("message") ?: ""
                    if (phone.isNullOrBlank()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    val url = "https://wa.me/$phone?text=${Uri.encode(message)}"
                    // Try WhatsApp app first, fall back to browser
                    val waIntent = Intent(Intent.ACTION_VIEW).apply {
                        data = Uri.parse(url)
                        setPackage("com.whatsapp")
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    val launched = runCatching { startActivity(waIntent); true }.getOrElse { false }
                    if (!launched) {
                        val browserIntent = Intent(Intent.ACTION_VIEW).apply {
                            data = Uri.parse(url)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        runCatching { startActivity(browserIntent) }
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
