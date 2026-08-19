package com.example.locyab

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        SmsPlugin.registerWith(this)
    }

    override fun onDestroy() {
        super.onDestroy()
        SmsPlugin.unregister()
    }
}