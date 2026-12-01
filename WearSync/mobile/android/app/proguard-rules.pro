# Flutter Wrapper & Engine
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep Android Health Connect SDK & Jetpack classes
-keep class androidx.health.connect.client.** { *; }
-dontwarn androidx.health.connect.client.**

# Keep Flutter Secure Storage / Tink crypto primitives
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.errorprone.annotations.**

# Keep Flutter Local Notifications scheduled alarm receivers & Gson models
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keepattributes *Annotation*
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# Keep Flutter Blue Plus BLE GATT callbacks
-keep class com.lib.flutter_blue_plus.** { *; }

# Keep Kotlin Coroutines & Play Services compatibility
-dontwarn kotlinx.coroutines.**
-dontwarn javax.annotation.**
