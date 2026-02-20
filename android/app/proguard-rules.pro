# Flutter Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# AdMob
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.android.gms.common.** { *; }
-keep public class com.google.android.gms.ads.MobileAds {
    public protected *;
}
-keep public class com.google.android.gms.ads.AdRequest {
    public protected *;
}
-keep public class com.google.android.gms.ads.AdView {
    public protected *;
}
-keep public class com.google.android.gms.ads.AdActivity {
    public protected *;
}
-keep public class com.google.android.gms.ads.AdSize {
    public protected *;
}
-keep public class com.google.android.gms.ads.AdListener {
    public protected *;
}
-keep public class com.google.android.gms.ads.InterstitialAd {
    public protected *;
}
-keep public class com.google.android.gms.ads.RewardedAd {
    public protected *;
}
-keep public class com.google.android.gms.ads.rewarded.** { *; }
-keep public class com.google.android.gms.ads.interstitial.** { *; }
-keep public class com.google.android.gms.ads.nativead.** { *; }
-keep public class com.google.android.gms.ads.admanager.** { *; }

# Don't warn about lack of VersionPlugin
-dontwarn io.flutter.plugin.platform.PlatformPlugin

# FullScreenContentCallback requires special handling for R8 full mode
-keepclassmembers class com.google.android.gms.ads.** {
   public *;
}

# In-App Purchase
-keep class com.android.vending.billing.** { *; }
-keep class com.android.billingclient.** { *; }

# Play Libraries
-keep class com.google.android.play.core.** { *; }
-keep class com.google.android.play.** { *; }

# Specifically keep the classes mentioned in missing_rules.txt
-keep class com.google.android.play.core.splitcompat.SplitCompatApplication { *; }
-keep class com.google.android.play.core.splitinstall.** { *; }
-keep class com.google.android.play.core.tasks.** { *; }

# Suppress warnings about missing Play Core classes
-dontwarn com.google.android.play.core.splitcompat.SplitCompatApplication
-dontwarn com.google.android.play.core.splitinstall.SplitInstallException
-dontwarn com.google.android.play.core.splitinstall.SplitInstallManager
-dontwarn com.google.android.play.core.splitinstall.SplitInstallManagerFactory
-dontwarn com.google.android.play.core.splitinstall.SplitInstallRequest$Builder
-dontwarn com.google.android.play.core.splitinstall.SplitInstallRequest
-dontwarn com.google.android.play.core.splitinstall.SplitInstallSessionState
-dontwarn com.google.android.play.core.splitinstall.SplitInstallStateUpdatedListener
-dontwarn com.google.android.play.core.tasks.OnFailureListener
-dontwarn com.google.android.play.core.tasks.OnSuccessListener
-dontwarn com.google.android.play.core.tasks.Task 