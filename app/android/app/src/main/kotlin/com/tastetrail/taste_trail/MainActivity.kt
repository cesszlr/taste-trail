package com.tastetrail.taste_trail

import com.tastetrail.taste_trail.amap.AmapMapViewFactory
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.platformViewsController.registry.registerViewFactory(
            "com.tastetrail.app/amap_map",
            AmapMapViewFactory(
                messenger = flutterEngine.dartExecutor.binaryMessenger,
                activityProvider = { this },
            ),
        )
    }
}
