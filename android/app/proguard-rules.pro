# Flutter & JNI / SQLite3MC
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.sun.jna.** { *; }
-keep class * implements com.sun.jna.** { *; }
-keep class org.sqlite.** { *; }
-keepclasseswithmembernames class * {
    native <methods>;
}

# Google Sign-In, Credential Manager & Google Drive API
-keep class com.google.android.gms.** { *; }
-keep class androidx.credentials.** { *; }
-keep class com.google.api.** { *; }
-dontwarn com.google.errorprone.annotations.**
-dontwarn javax.annotation.**

# Flutter Local Notifications
-keep class com.dexterous.** { *; }
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# Biometric / Local Auth
-keep class androidx.biometric.** { *; }
-keep class androidx.fragment.app.** { *; }

# Flutter Secure Storage & Google Tink
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.crypto.tink.**
# Flutter optional Play Core deferred components
-dontwarn com.google.android.play.core.**
