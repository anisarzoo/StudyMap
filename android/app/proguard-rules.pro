# Keep flutter_local_notifications & Gson/scheduled alarm classes under R8
-keep class com.dexterous.** { *; }
-keep class com.google.gson.** { *; }
-keepattributes Signature
-keepattributes *Annotation*

# Keep SQLite / Drift native library classes
-keep class org.sqlite.** { *; }

# Keep Firebase Crashlytics classes
-keep class com.google.firebase.** { *; }

