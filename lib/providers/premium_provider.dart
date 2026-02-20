import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/ad_service.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// Provider to manage premium status across the app.
///
/// This provider handles premium status changes and provides
/// methods to get temporary premium via ads.
class PremiumProvider with ChangeNotifier {
  final AdService _adService = AdService();
  final InAppPurchase _inAppPurchase = InAppPurchase.instance;

  // Keys for SharedPreferences
  static const String _tempPremiumKey = 'temp_premium_until';
  static const String _permanentPremiumKey = 'has_permanent_premium';

  // Product IDs
  static const String _lifetimePremiumId = 'com.abidiahmed.lifetime';

  DateTime? _tempPremiumUntil;
  bool _isLoading = false;
  bool _hasPermanentPremium = false;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  List<ProductDetails>? _products;
  bool _isAvailable = false;

  /// Check if user has premium status (either temporary or permanent).
  bool get isPremium {
    // Check permanent premium first
    if (_hasPermanentPremium) {
      return true;
    }

    // Check temporary premium
    if (_tempPremiumUntil != null &&
        _tempPremiumUntil!.isAfter(DateTime.now())) {
      return true;
    }

    // No need to check _adService.isPremium as fallback anymore
    return false;
  }

  /// Check if user has permanent premium status.
  bool get isPermanentPremium => _hasPermanentPremium;

  /// Get the expiration time of temporary premium.
  DateTime? get tempPremiumUntil => _tempPremiumUntil;

  /// Check if provider is loading.
  bool get isLoading => _isLoading;

  /// Get the list of available products.
  List<ProductDetails>? get products => _products;

  /// Check if in-app purchases are available.
  bool get isAvailable => _isAvailable;

  /// Initialize the provider.
  Future<void> initialize() async {
    // Load premium status
    await _loadPremiumStatus();

    // Initialize in-app purchase
    _initInAppPurchase();

    // Check status
    if (_hasPermanentPremium) {
      _adService.setPremiumStatus(true);
    }
  }

  /// Load premium status from SharedPreferences.
  Future<void> _loadPremiumStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load permanent premium status
      _hasPermanentPremium = prefs.getBool(_permanentPremiumKey) ?? false;

      // Load temporary premium status
      final tempPremiumMillis = prefs.getInt(_tempPremiumKey);

      if (tempPremiumMillis != null) {
        _tempPremiumUntil = DateTime.fromMillisecondsSinceEpoch(
          tempPremiumMillis,
        );

        // If expired, clear it
        if (_tempPremiumUntil!.isBefore(DateTime.now())) {
          _tempPremiumUntil = null;
          await prefs.remove(_tempPremiumKey);
        }
      }
    } catch (e) {
      _tempPremiumUntil = null;
      _hasPermanentPremium = false;
    }

    notifyListeners();
  }

  /// Save temporary premium status to SharedPreferences.
  Future<void> _saveTempPremiumStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      if (_tempPremiumUntil != null) {
        await prefs.setInt(
          _tempPremiumKey,
          _tempPremiumUntil!.millisecondsSinceEpoch,
        );
      } else {
        await prefs.remove(_tempPremiumKey);
      }
    } catch (e) {
      // Silent error handling
    }
  }

  /// Save permanent premium status to SharedPreferences.
  Future<void> _savePermanentPremiumStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_permanentPremiumKey, _hasPermanentPremium);
    } catch (e) {
      // Silent error handling
    }
  }

  /// Get temporary premium via rewarded ad.
  ///
  /// Shows a rewarded ad and grants temporary premium status for 5 minutes.
  /// If already having temporary premium, extends the time by 5 minutes.
  /// Returns true if the ad was shown and premium was granted, false otherwise.
  Future<bool> getTempPremiumViaAd() async {
    // Don't show ads if user already has permanent premium
    if (_hasPermanentPremium) return true;

    _isLoading = true;
    notifyListeners();

    bool adShown = false;
    bool rewardGranted = false;

    try {
      // Try to show a rewarded ad with proper async handling
      adShown = await _adService.showRewardedAd(
        onRewarded: () {
          debugPrint('Reward granted - processing premium...');
          rewardGranted = true;

          // If already has temporary premium, extend it by 5 minutes
          if (_tempPremiumUntil != null &&
              _tempPremiumUntil!.isAfter(DateTime.now())) {
            _tempPremiumUntil = _tempPremiumUntil!.add(
              const Duration(minutes: 5),
            );
          } else {
            // Otherwise, grant temporary premium for 5 minutes from now
            _tempPremiumUntil = DateTime.now().add(const Duration(minutes: 5));
          }

          _saveTempPremiumStatus();

          // Update ad service to respect temporary premium
          _adService.setPremiumStatus(true, isTemporary: true);

          // Schedule removal of premium status after it expires
          _schedulePremiumExpiration();

          // Notify listeners immediately to update UI
          notifyListeners();
        },
        onAdFailedToLoad: () {
          debugPrint('Failed to load rewarded ad');
          rewardGranted = false;

          // If this is a debug build, grant premium anyway for testing
          if (const bool.fromEnvironment('dart.vm.product') == false) {
            debugPrint('Debug mode: Granting temporary premium anyway');
            _tempPremiumUntil = DateTime.now().add(const Duration(minutes: 5));
            _saveTempPremiumStatus();
            rewardGranted = true;

            // Update ad service to respect temporary premium
            _adService.setPremiumStatus(true, isTemporary: true);

            // Schedule removal of premium status after it expires
            _schedulePremiumExpiration();

            // Notify listeners immediately to update UI
            notifyListeners();
          }
        },
      );

      // Ensure reward was actually granted
      if (adShown && rewardGranted) {
        debugPrint('Premium successfully granted via reward ad');
      } else {
        debugPrint(
          'Premium not granted - ad shown: $adShown, reward granted: $rewardGranted',
        );
      }
    } catch (e) {
      debugPrint('Error showing rewarded ad: $e');
      adShown = false;
      rewardGranted = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    return adShown && rewardGranted;
  }

  /// Enable temporary premium for a specific number of minutes.
  /// This is used after a user watches a rewarded video ad.
  ///
  /// Returns true if premium was granted successfully.
  Future<bool> enableTemporaryPremium(int minutes) async {
    // Don't need to do anything if user already has permanent premium
    if (_hasPermanentPremium) return true;

    try {
      // If already has temporary premium, extend it
      if (_tempPremiumUntil != null &&
          _tempPremiumUntil!.isAfter(DateTime.now())) {
        _tempPremiumUntil = _tempPremiumUntil!.add(Duration(minutes: minutes));
      } else {
        // Otherwise, grant temporary premium for specified minutes from now
        _tempPremiumUntil = DateTime.now().add(Duration(minutes: minutes));
      }

      await _saveTempPremiumStatus();

      // Update ad service to respect temporary premium
      _adService.setPremiumStatus(true, isTemporary: true);

      // Schedule removal of premium status after it expires
      _schedulePremiumExpiration();

      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error enabling temporary premium: $e');
      return false;
    }
  }

  /// Initialize in-app purchase
  void _initInAppPurchase() {
    try {
      // Set up the connection with proper error handling
      final Stream<List<PurchaseDetails>> purchaseUpdated =
          _inAppPurchase.purchaseStream;
      _subscription = purchaseUpdated.listen(
        _onPurchaseUpdate,
        onDone: () => _updateStreamSubscription(),
        onError: _handleStreamError,
      );

      _isLoading = true;
      notifyListeners();

      // Check availability and initialize with error handling
      _inAppPurchase
          .isAvailable()
          .then((available) {
            _isAvailable = available;
            if (available) {
              _fetchProducts();
            } else {
              debugPrint('In-app purchases are not available on this device');
            }
            _isLoading = false;
            notifyListeners();
          })
          .catchError((e) {
            debugPrint('Error checking IAP availability: $e');
            _isAvailable = false;
            _isLoading = false;
            notifyListeners();
          });
    } catch (e) {
      debugPrint('Error initializing in-app purchase: $e');
      _isAvailable = false;
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Fetch available products
  Future<void> _fetchProducts() async {
    try {
      final Set<String> ids = {_lifetimePremiumId};
      final ProductDetailsResponse response = await _inAppPurchase
          .queryProductDetails(ids);

      if (response.notFoundIDs.isNotEmpty) {
        debugPrint('Products not found: ${response.notFoundIDs}');
      }

      _products = response.productDetails;
      notifyListeners();
    } catch (e) {
      debugPrint('Error fetching products: $e');
      _products = [];
      notifyListeners();
    }
  }

  /// Process purchase updates
  void _onPurchaseUpdate(List<PurchaseDetails> purchaseDetailsList) {
    for (final PurchaseDetails purchaseDetails in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        _isLoading = true;
        notifyListeners();
      } else {
        _isLoading = false;
        if (purchaseDetails.status == PurchaseStatus.error) {
          _handlePurchaseError(purchaseDetails.error!);
        } else if (purchaseDetails.status == PurchaseStatus.purchased ||
            purchaseDetails.status == PurchaseStatus.restored) {
          _handleSuccessfulPurchase(purchaseDetails);
        }

        if (purchaseDetails.pendingCompletePurchase) {
          _inAppPurchase.completePurchase(purchaseDetails);
        }

        notifyListeners();
      }
    }
  }

  /// Handle purchase errors
  void _handlePurchaseError(IAPError error) {
    debugPrint('Purchase error: ${error.message}');
    // Could show an error dialog or message here
  }

  /// Handle successful purchase
  void _handleSuccessfulPurchase(PurchaseDetails purchase) {
    if (purchase.productID == _lifetimePremiumId) {
      _hasPermanentPremium = true;
      _savePermanentPremiumStatus();
      _adService.setPremiumStatus(true);
    }
  }

  /// Handle stream errors
  void _handleStreamError(Object error, StackTrace? stackTrace) {
    debugPrint('In-app purchase stream error: $error');
    if (stackTrace != null) {
      debugPrint('Stack trace: $stackTrace');
    }
    _updateStreamSubscription();
  }

  /// Update stream subscription
  void _updateStreamSubscription() {
    _subscription?.cancel();
  }

  /// Purchase lifetime premium
  Future<void> purchaseLifetimePremium() async {
    if (_isLoading || _hasPermanentPremium) return;

    if (_products != null && _products!.isNotEmpty) {
      final ProductDetails product = _products!.firstWhere(
        (product) => product.id == _lifetimePremiumId,
        orElse: () => throw Exception('Product not found'),
      );

      final PurchaseParam purchaseParam = PurchaseParam(
        productDetails: product,
      );

      _isLoading = true;
      notifyListeners();

      try {
        await _inAppPurchase.buyNonConsumable(purchaseParam: purchaseParam);
      } catch (e) {
        debugPrint('Error purchasing product: $e');
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Restore purchases
  Future<void> restorePurchases() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _inAppPurchase.restorePurchases();
    } catch (e) {
      debugPrint('Error restoring purchases: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Schedule premium expiration check.
  void _schedulePremiumExpiration() {
    // Don't schedule if user has permanent premium
    if (_hasPermanentPremium) return;

    if (_tempPremiumUntil == null) return;

    final now = DateTime.now();
    if (_tempPremiumUntil!.isAfter(now)) {
      final timeUntilExpiration = _tempPremiumUntil!.difference(now);
      Timer(timeUntilExpiration, () {
        // Reset premium status when temporary premium expires if user doesn't have permanent premium
        if (!_hasPermanentPremium) {
          _adService.resetTemporaryPremium();
          notifyListeners();
        }
      });
    }
  }

  /// Force notify all listeners to refresh UI when premium status changes
  void notifyAllListeners() {
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
