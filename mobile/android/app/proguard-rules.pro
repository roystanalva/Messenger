# ProGuard rules for SecureChat
-keepattributes Signature
-keepattributes *Annotation*

# Keep data classes
-keep class com.securechat.android.data.model.** { *; }
-keep class com.securechat.android.crypto.** { *; }

# Keep WebSocket
-keep class org.java_websocket.** { *; }

# Keep Gson
-keep class com.google.gson.** { *; }
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# Keep coroutines
-keepnames class kotlinx.coroutines.internal.MainDispatcherFactory {}
-keepnames class kotlinx.coroutines.CoroutineExceptionHandler {}
