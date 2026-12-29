# Keep Flutter & InviteMe native MethodChannel bridge
-keep class com.inviteme.invite_me.MainActivity { *; }

# Keep Google Play Services Code Scanner & ML Kit Barcode common models
-keep class com.google.mlkit.vision.codescanner.** { *; }
-keep class com.google.mlkit.vision.barcode.** { *; }
-dontwarn com.google.mlkit.vision.**

# Keep Google Sign-In & Play Services Auth classes
-keep class com.google.android.gms.auth.** { *; }
-keep class com.google.android.gms.common.** { *; }
-dontwarn com.google.android.gms.**
