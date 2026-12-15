# Flutter wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep native JNI entry points used by sqlite3 / drift_flutter and plugins
-keepclasseswithmembernames class * {
    native <methods>;
}

# Suppress harmless warnings from optional dependencies in Play Core / AndroidX
-dontwarn com.google.android.play.core.**
-dontwarn io.flutter.embedding.engine.deferredcomponents.**
