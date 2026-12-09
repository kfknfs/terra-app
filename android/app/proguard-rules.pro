-keepattributes *Annotation*
-keepclassmembers class * {
    @androidx.annotation.Keep *;
}

# Keep TERRA native classes, services, broadcast receivers, and MethodChannel handlers
-keep class com.aphelion.terra.** { *; }

# Keep flutter_local_notifications scheduled/boot receivers and GSON/type models
-keep class com.dexterous.flutterlocalnotifications.** { *; }

# Keep Flutter engine embeddings & plugins
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }

# Keep Firebase Auth, RTDB models, and Google Play Services classes
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.errorprone.annotations.**
-dontwarn javax.annotation.**
-dontwarn org.codehaus.mojo.animal_sniffer.**
-dontwarn sun.misc.Unsafe
