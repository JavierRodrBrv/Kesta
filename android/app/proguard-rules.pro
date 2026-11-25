# Keep Google ML Kit Document Scanner and internal components in release (R8) builds
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_** { *; }
-keep class com.google.android.gms.mlkit.** { *; }
-keep class com.google.firebase.components.** { *; }
-keep class com.google_mlkit_document_scanner.** { *; }

-dontwarn com.google.mlkit.**
-dontwarn com.google.android.gms.**
