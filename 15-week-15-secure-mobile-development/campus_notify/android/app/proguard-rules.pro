# Flutter Engine & Plugin Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep all FlutterPlugin implementations (from Flutter default rules)
-if class * implements io.flutter.embedding.engine.plugins.FlutterPlugin
-keep,allowshrinking,allowobfuscation class <1>

# Optional Play Core deferred components referenced by Flutter engine (not bundled)
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**

# Android OS & plugin embedding warnings
-dontwarn io.flutter.plugin.**
-dontwarn android.**

# Keep stack trace line numbers and source file names for Crashlytics symbolication
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception

# Suppress harmless warnings from annotation dependencies
-dontwarn com.google.errorprone.annotations.**
-dontwarn javax.annotation.**
