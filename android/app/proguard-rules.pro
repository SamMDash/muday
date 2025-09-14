# Essential Flutter and Firebase rules to prevent crashes
-keep class io.flutter.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.**

# Firebase core rules
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# Keep Stripe-related classes
-keep class com.stripe.android.** { *; }
-keep class com.stripe.android.pushProvisioning.** { *; }
-dontwarn com.stripe.android.pushProvisioning.**

# Keep rules for flutter_stripe
-keepattributes *Annotation*
-keepattributes Signature
-dontwarn org.codehaus.mojo.animal_sniffer.*

# For Google Pay and Android Pay
-keep class com.google.android.gms.wallet.** { *; }

# Kotlin extensions
-keep class kotlin.** { *; }
-keep class kotlin.Metadata { *; }

# Retrofit
-keepattributes RuntimeVisibleAnnotations
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}

# Prevent crashes from reflection
-keepattributes InnerClasses
-keepattributes EnclosingMethod
-keepattributes *Annotation*

# Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Keep Riverpod and Provider classes
-keep class ** extends com.riverpod.** { *; }
-keep class com.riverpod.** { *; }