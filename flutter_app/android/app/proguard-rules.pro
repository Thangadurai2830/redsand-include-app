## Flutter
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

## Google Maps
-keep class com.google.android.gms.maps.** { *; }
-keep class com.google.maps.** { *; }

## Dio / OkHttp
-dontwarn okhttp3.**
-dontwarn okio.**

## Prisma / Kotlin
-keep class kotlin.** { *; }
-keepattributes *Annotation*
