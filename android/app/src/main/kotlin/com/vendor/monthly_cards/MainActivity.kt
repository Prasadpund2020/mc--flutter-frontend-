package com.vendor.monthly_cards

import io.flutter.embedding.android.FlutterActivity

import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "monthly_cards/timezone")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "current" -> result.success(TimeZone.getDefault().id)
                    "zones" -> result.success(TimeZone.getAvailableIDs().toList())
                    else -> result.notImplemented()
                }
            }
    }
}
