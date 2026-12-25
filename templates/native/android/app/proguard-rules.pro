# Application-specific R8/ProGuard rules.
# Keep diagnostics usable when retracing a release mapping.
-keepattributes SourceFile,LineNumberTable

# Add narrow keep rules only for actual reflected/JNI/serialized classes when
# required by library documentation or release regression evidence.
# Android Gradle Plugin consumes library consumer rules automatically.
# No blanket keep of Flutter/Firebase, no blanket -dontwarn, no disabled
# optimization, and no speculative third-party class rules.
