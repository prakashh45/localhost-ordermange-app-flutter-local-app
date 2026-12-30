package com.example.gavthan_bar_restro

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.Intent
import android.net.Uri
import android.content.ActivityNotFoundException

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tap_tally/support")
            .setMethodCallHandler { call, result ->
                if (call.method == "openSupportDialer") {
                    try {
                        startActivity(Intent(Intent.ACTION_DIAL, Uri.parse("tel:+918850535237")))
                        result.success(null)
                    } catch (_: ActivityNotFoundException) {
                        result.error("NO_DIALER", "No phone dialer is available", null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
