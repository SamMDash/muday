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