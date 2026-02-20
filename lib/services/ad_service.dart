import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

/// Service to manage AdMob advertisements in the app.
///
/// This service handles initialization, loading, and displaying of different
/// ad formats (banner, interstitial, rewarded) in a user-friendly way.
class AdService {
  static final AdService _instance = AdService._internal();
  factory AdService() => _instance;
  AdService._internal();

  // Ad state
  bool _initialized = false;
  bool _isPremium = false;
  bool _hasTemporaryPremium = false; // New field to track temporary premium
  DateTime? _lastInterstitialShown;
  int _interstitialCounter = 0;

  // Ad preferences
  bool _areBannerAdsEnabled = true;
  bool _areInterstitialAdsEnabled = true;
  bool _areRewardedAdsEnabled = true;

  // Ad units
  BannerAd? _bannerAd;
  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  NativeAd? _nativeAd;

  // Ad loading retry counters
  int _interstitialRetryAttempt = 0;
  int _rewardedRetryAttempt = 0;
  final int _nativeRetryAttempt = 0;
  static const int maxFailedLoadAttempts = 3;

  // Constants
  static const String _premiumStatusKey = 'premium_status';
  static const String _bannerAdsEnabledKey = 'banner_ads_enabled';
  static const String _interstitialAdsEnabledKey = 'interstitial_ads_enabled';
  static const String _rewardedAdsEnabledKey = 'rewarded_ads_enabled';
  static const int _minInterstitialInterval = 120; // seconds
  static const int _interstitialFrequency = 5; // Show after every 5 actions

  // Flag to use test ads in production for testing (IMPORTANT: SET TO FALSE BEFORE FINAL RELEASE!)
  static const bool useTestAdsInProduction = false;

  // Getters for ad preferences
  bool get areBannerAdsEnabled => _areBannerAdsEnabled;
  bool get areInterstitialAdsEnabled => _areInterstitialAdsEnabled;
  bool get areRewardedAdsEnabled => _areRewardedAdsEnabled;

  // Add new getter to check if interstitial ad is ready
  bool get isInterstitialAdReady => _interstitialAd != null;

  // Ad units
  static String get _bannerAdUnitId {
    if (kDebugMode || useTestAdsInProduction) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/6300978111' // Test Ad ID for Android
          : 'ca-app-pub-3940256099942544/2934735716'; // Test Ad ID for iOS
    }
    return Platform.isAndroid
        ? 'use your keys'
        : 'use your keys';
  }

  static String get _interstitialAdUnitId {
    if (kDebugMode || useTestAdsInProduction) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/1033173712' // Test Ad ID for Android
          : 'ca-app-pub-3940256099942544/4411468910'; // Test Ad ID for iOS
    }
    return Platform.isAndroid
        ? 'use your keys'
        : 'use your keys';
  }

  static String get _rewardedAdUnitId {
    if (kDebugMode || useTestAdsInProduction) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/5224354917' // Test Ad ID for Android
          : 'ca-app-pub-3940256099942544/1712485313'; // Test Ad ID for iOS
    }
    return Platform.isAndroid
        ? 'use your keys'
        : 'use your keys';
  }

  // Add native ad unit ID
  static String get _nativeAdUnitId {
    if (kDebugMode || useTestAdsInProduction) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/2247696110' // Test Ad ID for Android
          : 'ca-app-pub-3940256099942544/3986624511'; // Test Ad ID for iOS
    }
    return Platform.isAndroid
        ? 'use your keys'
        : 'use your keys';
  }

  /// Initialize the ad service.
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      // Initialize AdMob SDK
      debugPrint('Initializing AdMob SDK...');

      // Set up request configuration
      final RequestConfiguration requestConfiguration = RequestConfiguration(
        tagForChildDirectedTreatment: TagForChildDirectedTreatment.unspecified,
        testDeviceIds: [], // Add test device IDs if needed
      );

      await MobileAds.instance.updateRequestConfiguration(requestConfiguration);
      final initStatus = await MobileAds.instance.initialize();

      // Log initialization status per ad adapter
      initStatus.adapterStatuses.forEach((key, status) {
        debugPrint(
          'AdMob adapter status for $key: ${status.state}, ${status.description}',
        );
      });

      _initialized = true;
      debugPrint('AdMob SDK initialized successfully');

      await _loadPreferences();

      // Only preload interstitial and rewarded ads
      if (!_isPremium) {
        if (_areInterstitialAdsEnabled) {
          // Ensure we preload the interstitial ad immediately and wait for it
          _loadInterstitialAd();
          // Try to wait for the ad to load for better user experience
          for (int i = 0; i < 10; i++) {
            await Future.delayed(const Duration(milliseconds: 300));
            if (_interstitialAd != null) break;
          }
        }
        if (_areRewardedAdsEnabled) _loadRewardedAd();
      }
    } catch (e) {
      debugPrint('Error initializing AdMob SDK: $e');
    }
  }

  /// Load preferences from SharedPreferences.
  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isPremium = prefs.getBool(_premiumStatusKey) ?? false;
      _areBannerAdsEnabled = prefs.getBool(_bannerAdsEnabledKey) ?? true;
      _areInterstitialAdsEnabled =
          prefs.getBool(_interstitialAdsEnabledKey) ?? true;
      _areRewardedAdsEnabled = prefs.getBool(_rewardedAdsEnabledKey) ?? true;
    } catch (e) {
      _isPremium = false;
      _areBannerAdsEnabled = true;
      _areInterstitialAdsEnabled = true;
      _areRewardedAdsEnabled = true;
    }
  }

  /// Save preferences to SharedPreferences.
  Future<void> _savePreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_premiumStatusKey, _isPremium);
      await prefs.setBool(_bannerAdsEnabledKey, _areBannerAdsEnabled);
      await prefs.setBool(
        _interstitialAdsEnabledKey,
        _areInterstitialAdsEnabled,
      );
      await prefs.setBool(_rewardedAdsEnabledKey, _areRewardedAdsEnabled);
    } catch (e) {
      // Silent error handling
    }
  }

  /// Set premium status (ad-free experience).
  Future<void> setPremiumStatus(
    bool isPremium, {
    bool isTemporary = false,
  }) async {
    if (isTemporary) {
      // For temporary premium, don't persist to SharedPreferences
      _hasTemporaryPremium = isPremium;
      _isPremium = isPremium;
    } else {
      // For permanent premium, persist to SharedPreferences
      _isPremium = isPremium;
      try {
        await _savePreferences();
      } catch (e) {
        // Silent error handling
      }
    }

    try {
      if (isPremium) {
        _disposeBannerAd();
        _disposeInterstitialAd();
        _disposeRewardedAd();
      } else {
        if (_areInterstitialAdsEnabled) _loadInterstitialAd();
        if (_areRewardedAdsEnabled) _loadRewardedAd();
      }
    } catch (e) {
      // Silent error handling
    }
  }

  /// Reset temporary premium status (called when temporary premium expires)
  void resetTemporaryPremium() {
    if (_hasTemporaryPremium) {
      _hasTemporaryPremium = false;
      // Only reset _isPremium if we don't have permanent premium stored
      _loadPreferences().then((_) {
        final prefs = SharedPreferences.getInstance();
        prefs.then((p) {
          final permanentPremium = p.getBool(_premiumStatusKey) ?? false;
          if (!permanentPremium) {
            _isPremium = false;
            // Reload ads since we're no longer premium
            if (_areInterstitialAdsEnabled) _loadInterstitialAd();
            if (_areRewardedAdsEnabled) _loadRewardedAd();
          }
        });
      });
    }
  }

  /// Set banner ads enabled
  Future<void> setBannerAdsEnabled(bool enabled) async {
    _areBannerAdsEnabled = enabled;
    await _savePreferences();

    if (!_isPremium && !enabled) {
      _disposeBannerAd();
    }
  }

  /// Set interstitial ads enabled
  Future<void> setInterstitialAdsEnabled(bool enabled) async {
    _areInterstitialAdsEnabled = enabled;
    await _savePreferences();

    if (!_isPremium) {
      if (enabled) {
        _loadInterstitialAd();
      } else {
        _disposeInterstitialAd();
      }
    }
  }

  /// Set rewarded ads enabled
  Future<void> setRewardedAdsEnabled(bool enabled) async {
    _areRewardedAdsEnabled = enabled;
    await _savePreferences();

    if (!_isPremium) {
      if (enabled) {
        _loadRewardedAd();
      } else {
        _disposeRewardedAd();
      }
    }
  }

  /// Check if user has premium status.
  bool get isPremium => _isPremium;

  // The _loadBannerAd method is no longer used since we create banner ads on demand
  // in the getBannerAdWidget method

  /// Get a banner ad widget for display.
  /// Returns null if premium user or ads disabled.
  Widget? getBannerAdWidget() {
    if (_isPremium || !_areBannerAdsEnabled) {
      return null;
    }

    // Create a new banner ad each time this method is called
    final BannerAd bannerAd = BannerAd(
      adUnitId: _bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          // Ad loaded successfully
          debugPrint('Banner ad loaded successfully');
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint(
            'Banner ad failed to load: ${error.code} - ${error.message} - ${error.domain}',
          );
          ad.dispose();

          // If this is a No Fill error (code 3), we can try again after a delay
          if (error.code == 3) {
            // This is handled automatically as a new ad will be created
            // next time getBannerAdWidget is called
          }
        },
        onAdOpened: (ad) {
          debugPrint('Banner ad opened');
        },
        onAdClosed: (ad) {
          debugPrint('Banner ad closed');
        },
        onAdImpression: (ad) {
          debugPrint('Banner ad impression recorded');
        },
      ),
    );

    // Load the ad
    bannerAd.load();

    return Container(
      alignment: Alignment.center,
      width: bannerAd.size.width.toDouble(),
      height: bannerAd.size.height.toDouble(),
      child: AdWidget(ad: bannerAd),
    );
  }

  /// Dispose banner ad
  void _disposeBannerAd() {
    _bannerAd?.dispose();
    _bannerAd = null;
  }

  /// Load an interstitial ad.
  void _loadInterstitialAd() {
    if (_isPremium || !_areInterstitialAdsEnabled) return;

    debugPrint('Loading interstitial ad with ID: $_interstitialAdUnitId');

    InterstitialAd.load(
      adUnitId: _interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          debugPrint('Interstitial ad loaded successfully');
          _interstitialAd = ad;
          _interstitialRetryAttempt = 0;

          // Set callback for ad closing
          _interstitialAd
              ?.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              debugPrint('Interstitial ad dismissed');
              ad.dispose();
              _interstitialAd = null;
              _loadInterstitialAd(); // Load the next interstitial
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint(
                'Interstitial ad failed to show: ${error.code} - ${error.message}',
              );
              ad.dispose();
              _interstitialAd = null;
              _loadInterstitialAd(); // Try loading again
            },
            onAdShowedFullScreenContent: (ad) {
              debugPrint('Interstitial ad showed successfully');
            },
            onAdImpression: (ad) {
              debugPrint('Interstitial ad impression recorded');
            },
          );
        },
        onAdFailedToLoad: (LoadAdError error) {
          _interstitialAd = null;
          _interstitialRetryAttempt += 1;

          debugPrint(
            'Interstitial ad failed to load: ${error.code} - ${error.message} - ${error.domain}',
          );
          debugPrint(
            'Retry attempt: $_interstitialRetryAttempt of $maxFailedLoadAttempts',
          );

          // Implement exponential backoff based on error code and retry attempts
          if (_interstitialRetryAttempt < maxFailedLoadAttempts) {
            Duration retryDelay;

            // Error code 3 is NO_FILL - handle it with shorter retries
            if (error.code == 3) {
              // Short exponential backoff for No Fill (10-30 seconds)
              final baseDelay =
                  10 * (1 << _interstitialRetryAttempt); // 10, 20, 40...
              retryDelay = Duration(seconds: baseDelay.clamp(10, 30));
            } else {
              // Longer exponential backoff for other errors (30-120 seconds)
              final baseDelay =
                  30 * (1 << _interstitialRetryAttempt); // 30, 60, 120...
              retryDelay = Duration(seconds: baseDelay.clamp(30, 120));
            }

            debugPrint(
              'Will retry interstitial ad load in ${retryDelay.inSeconds} seconds',
            );
            Future.delayed(retryDelay, _loadInterstitialAd);
          } else {
            // Reset retry count and try again after a longer delay
            _interstitialRetryAttempt = 0;
            debugPrint(
              'Maximum retry attempts reached. Will try again in 5 minutes.',
            );
            Future.delayed(const Duration(minutes: 5), _loadInterstitialAd);
          }
        },
      ),
    );
  }

  /// Show an interstitial ad at natural breakpoints.
  ///
  /// Returns true if the ad was shown, false otherwise.
  Future<bool> showInterstitialAd({bool forceShow = false}) async {
    if (_isPremium || !_areInterstitialAdsEnabled) return false;

    // Increment counter for frequency control
    _interstitialCounter++;

    debugPrint(
      'Interstitial counter: $_interstitialCounter, frequency: $_interstitialFrequency',
    );

    // Check if we should show an ad based on frequency and timing (or bypass if forceShow is true)
    final now = DateTime.now();
    final canShowBasedOnTime =
        forceShow ||
        _lastInterstitialShown == null ||
        now.difference(_lastInterstitialShown!).inSeconds >=
            _minInterstitialInterval;
    final canShowBasedOnFrequency =
        forceShow || _interstitialCounter >= _interstitialFrequency;

    debugPrint(
      'Can show based on time: $canShowBasedOnTime, based on frequency: $canShowBasedOnFrequency',
    );
    debugPrint('Interstitial ad ready: ${_interstitialAd != null}');

    // If no interstitial is loaded, try to load one
    if (_interstitialAd == null) {
      debugPrint('No interstitial ad available. Loading one now...');
      _loadInterstitialAd();

      // Wait only briefly to avoid blocking user experience
      for (int i = 0; i < 5; i++) {
        await Future.delayed(const Duration(milliseconds: 100));
        if (_interstitialAd != null) {
          debugPrint('Interstitial ad loaded successfully after waiting');
          break;
        }
      }
    }

    // Check again if we have an ad to show
    if ((canShowBasedOnTime && canShowBasedOnFrequency || forceShow) &&
        _interstitialAd != null) {
      try {
        debugPrint('Showing interstitial ad...');
        await _interstitialAd?.show();
        _lastInterstitialShown = now;
        _interstitialCounter = 0;

        // Preload next ad for better experience
        Future.delayed(const Duration(milliseconds: 500), _loadInterstitialAd);

        return true;
      } catch (e) {
        debugPrint('Error showing interstitial ad: $e');
        _loadInterstitialAd(); // Try to reload on error
        return false;
      }
    }

    // If we couldn't show an ad, try to load a new one for next time
    if (_interstitialAd == null) {
      _loadInterstitialAd();
    }

    return false;
  }

  /// Dispose interstitial ad
  void _disposeInterstitialAd() {
    _interstitialAd?.dispose();
    _interstitialAd = null;
  }

  /// Load a rewarded ad.
  void _loadRewardedAd() {
    if (_isPremium || !_areRewardedAdsEnabled) return;

    debugPrint('Loading rewarded ad with ID: $_rewardedAdUnitId');

    RewardedAd.load(
      adUnitId: _rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          debugPrint('Rewarded ad loaded successfully');
          _rewardedAd = ad;
          _rewardedRetryAttempt = 0;

          // Set callback for ad closing
          _rewardedAd?.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              debugPrint('Rewarded ad dismissed');
              ad.dispose();
              _rewardedAd = null;
              _loadRewardedAd(); // Load the next rewarded ad
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint(
                'Rewarded ad failed to show: ${error.code} - ${error.message}',
              );
              ad.dispose();
              _rewardedAd = null;
              _loadRewardedAd(); // Try loading again
            },
            onAdShowedFullScreenContent: (ad) {
              debugPrint('Rewarded ad showed successfully');
            },
            onAdImpression: (ad) {
              debugPrint('Rewarded ad impression recorded');
            },
          );
        },
        onAdFailedToLoad: (LoadAdError error) {
          _rewardedAd = null;
          _rewardedRetryAttempt += 1;

          debugPrint(
            'Rewarded ad failed to load: ${error.code} - ${error.message} - ${error.domain}',
          );
          debugPrint(
            'Retry attempt: $_rewardedRetryAttempt of $maxFailedLoadAttempts',
          );

          // Implement exponential backoff based on error code and retry attempts
          if (_rewardedRetryAttempt < maxFailedLoadAttempts) {
            Duration retryDelay;

            // Error code 3 is NO_FILL - handle it with shorter retries
            if (error.code == 3) {
              // Short exponential backoff for No Fill (10-30 seconds)
              final baseDelay =
                  10 * (1 << _rewardedRetryAttempt); // 10, 20, 40...
              retryDelay = Duration(seconds: baseDelay.clamp(10, 30));
            } else {
              // Longer exponential backoff for other errors (30-120 seconds)
              final baseDelay =
                  30 * (1 << _rewardedRetryAttempt); // 30, 60, 120...
              retryDelay = Duration(seconds: baseDelay.clamp(30, 120));
            }

            debugPrint(
              'Will retry rewarded ad load in ${retryDelay.inSeconds} seconds',
            );
            Future.delayed(retryDelay, _loadRewardedAd);
          } else {
            // Reset retry count and try again after a longer delay
            _rewardedRetryAttempt = 0;
            debugPrint(
              'Maximum retry attempts reached. Will try again in 5 minutes.',
            );
            Future.delayed(const Duration(minutes: 5), _loadRewardedAd);
          }
        },
      ),
    );
  }

  /// Show a rewarded ad.
  ///
  /// Returns true if the ad was shown and the reward was granted, false otherwise.
  Future<bool> showRewardedAd({
    Function? onRewarded,
    Function? onAdFailedToLoad,
  }) async {
    // Don't show ads to premium users
    if (_isPremium) {
      if (onRewarded != null) onRewarded();
      return true;
    }

    // Don't show ads if disabled
    if (!_areRewardedAdsEnabled) {
      if (onAdFailedToLoad != null) onAdFailedToLoad();
      return false;
    }

    // If no rewarded ad is loaded, try to load one first
    if (_rewardedAd == null) {
      _loadRewardedAd();

      // Wait a bit to see if the ad loads
      for (int i = 0; i < 5; i++) {
        await Future.delayed(const Duration(milliseconds: 200));
        if (_rewardedAd != null) break;
      }

      // Still no ad loaded
      if (_rewardedAd == null) {
        debugPrint('No rewarded ad available to show');
        if (onAdFailedToLoad != null) onAdFailedToLoad();
        return false;
      }
    }

    // Create a completer to handle the async result
    final Completer<bool> resultCompleter = Completer<bool>();
    bool rewardEarned = false;
    bool adDismissed = false;

    // Helper function to complete the result once
    void completeResult() {
      if (!resultCompleter.isCompleted) {
        resultCompleter.complete(rewardEarned);
      }
    }

    // Show the ad
    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('Rewarded ad dismissed');
        ad.dispose();
        _rewardedAd = null;
        _loadRewardedAd(); // Preload the next ad

        adDismissed = true;
        completeResult();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Rewarded ad failed to show: ${error.message}');
        ad.dispose();
        _rewardedAd = null;
        _loadRewardedAd(); // Try to load another ad

        if (onAdFailedToLoad != null) onAdFailedToLoad();
        completeResult();
      },
      onAdShowedFullScreenContent: (ad) {
        debugPrint('Rewarded ad showed fullscreen content');
      },
      onAdImpression: (ad) {
        debugPrint('Rewarded ad impression recorded');
      },
    );

    try {
      await _rewardedAd!.show(
        onUserEarnedReward: (ad, reward) {
          debugPrint('User earned reward: ${reward.amount} ${reward.type}');
          rewardEarned = true;
          if (onRewarded != null) onRewarded();

          // If ad is already dismissed, complete immediately
          if (adDismissed) {
            completeResult();
          }
        },
      );

      // Wait for the result with a timeout to prevent infinite loading
      return await resultCompleter.future.timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          debugPrint('Rewarded ad timed out');
          if (onAdFailedToLoad != null) onAdFailedToLoad();
          return false;
        },
      );
    } catch (e) {
      debugPrint('Error showing rewarded ad: $e');
      if (onAdFailedToLoad != null) onAdFailedToLoad();
      return false;
    }
  }

  /// Dispose rewarded ad
  void _disposeRewardedAd() {
    _rewardedAd?.dispose();
    _rewardedAd = null;
  }

  /// Get a native ad widget for display.
  /// Returns null if premium user, ads disabled, or ad fails to load.
  Widget? getNativeAdWidget() {
    if (_isPremium) {
      return null;
    }

    // Instead of NativeAd, use a simple banner ad which doesn't require custom factories
    return getBannerAdWidget();
  }

  /// Load a native ad
  void _loadNativeAd() {
    // This function is no longer used, since we're using banner ads instead
    // Kept as a placeholder for future implementation
  }

  /// Dispose all ads
  void dispose() {
    _disposeBannerAd();
    _disposeInterstitialAd();
    _disposeRewardedAd();
    // Native ads are no longer used
  }
}
