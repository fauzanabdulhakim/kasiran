# ProGuard / R8 rules for Flutter app
# Keep Flutter embedding and plugin registrant classes
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep generated plugin registrant (safety)
-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }

# Do not warn on Flutter/AndroidX common packages
-dontwarn io.flutter.**
-dontwarn androidx.**

# Optimize is handled by default rules; keep minimal explicit rules here.
