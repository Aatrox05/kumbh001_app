# Flutter Wrapper rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep native methods and reflection entries
-keepclasseswithmembers class * {
    native <methods>;
}

-keepclassmembers class * {
    @androidx.annotation.Keep *;
}

-keep @androidx.annotation.Keep class * { *; }

-dontwarn io.flutter.embedding.**

# Sqflite rules
-keep class com.tekartik.sqflite.** { *; }
-dontwarn com.tekartik.sqflite.**

# Geolocator rules
-keep class com.baseflow.geolocator.** { *; }
-dontwarn com.baseflow.geolocator.**

# Speech to text rules
-keep class com.csdcorp.speech_to_text.** { *; }
-dontwarn com.csdcorp.speech_to_text.**

# Image picker rules
-keep class io.flutter.plugins.imagepicker.** { *; }
-dontwarn io.flutter.plugins.imagepicker.**

# Connectivity plus
-keep class dev.fluttercommunity.plus.connectivity.** { *; }
-dontwarn dev.fluttercommunity.plus.connectivity.**

# Path provider & URL launcher
-keep class io.flutter.plugins.pathprovider.** { *; }
-keep class io.flutter.plugins.urllauncher.** { *; }
-keep class io.flutter.plugins.sharedpreferences.** { *; }

# Kotlin Coroutines & Reflection
-keepattributes *Annotation*,InnerClasses,EnclosingMethod,Signature,Exceptions
-dontwarn kotlin.**
-keepclassmembers class kotlin.Metadata {
    public <methods>;
}

