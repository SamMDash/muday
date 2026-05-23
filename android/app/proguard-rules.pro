# Essential Flutter rules to prevent crashes
-keep class io.flutter.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.**

# Google services core rules (still needed for Google Sign-In)
-keep class com.google.android.gms.** { *; }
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

# Supabase and Networking
-keep class io.github.jan.supabase.** { *; }
-keep class com.supabase.** { *; }
-keep class okhttp3.** { *; }
-keep class retrofit2.** { *; }
-dontwarn io.github.jan.supabase.**
-dontwarn com.supabase.**

# Cloudinary
-keep class com.cloudinary.** { *; }
-dontwarn com.cloudinary.**

# Environment Variables
-keep class com.flutter_dotenv.** { *; }

# Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Keep Riverpod and Provider classes
-keep class ** extends com.riverpod.** { *; }
-keep class com.riverpod.** { *; }
-keep class com.google.firebase.** { *; }

# Prevent shrinking of important data models
-keep class com.hibir.zemen.features.**.data.models.** { *; }
-keep class com.hibir.zemen.shared.models.** { *; }