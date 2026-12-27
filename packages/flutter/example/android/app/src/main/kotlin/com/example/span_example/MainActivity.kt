package com.example.span_example

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Capture-only launch channel. The existing production gallery entry
        // point remains unchanged and never calls this channel.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "span.capture.launch")
            .setMethodCallHandler { call, result ->
                if (call.method == "launch") {
                    result.success(mapOf(
                        "component" to intent.getStringExtra("span_capture_component"),
                        "theme" to intent.getStringExtra("span_capture_theme")
                    ))
                } else result.notImplemented()
            }
    }
}
