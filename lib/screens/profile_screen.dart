import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:ui';
import '../providers/user_provider.dart';
import '../providers/theme_provider.dart';
import '../providers/premium_provider.dart';
import '../services/notification_service.dart';
import '../services/ad_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import 'package:iconsax/iconsax.dart';

/// ProfileScreen displays and manages user profile information and app settings.
///
/// This screen allows users to:
/// - Toggle app appearance settings
/// - Manage notification preferences
/// - View app information
/// - Clear user data
/// - Get temporary premium via ads
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Constants
  static const String _appVersion = '1.0.0';
  static const String _supportEmail = 'me@abidiahmed.com';

  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  // Services
  final NotificationService _notificationService = NotificationService();
  final AdService _adService = AdService();

  @override
  void initState() {
    super.initState();
    _initializeUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  /// Initialize text controllers with current user data
  void _initializeUserData() {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    _nameController.text = userProvider.userName;
    _emailController.text = userProvider.userEmail;
  }

  /// Save profile information to the UserProvider
  Future<void> _saveProfile() async {
    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      await userProvider.updateProfile(
        name: _nameController.text,
        email: _emailController.text,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update profile: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  /// Toggle notification settings and request permissions if needed
  Future<void> _toggleNotifications() async {
    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);

      if (!userProvider.notificationsEnabled) {
        // Request notification permissions when enabling
        final granted = await _notificationService.requestPermissions();
        if (!granted && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Notification permissions denied'),
              backgroundColor: AppTheme.warningColor,
            ),
          );
          return;
        }
      }

      await userProvider.toggleNotifications();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to toggle notifications: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  /// Get temporary premium via ads
  Future<void> _getTempPremium() async {
    try {
      final premiumProvider = Provider.of<PremiumProvider>(
        context,
        listen: false,
      );

      // Show temporary premium option dialog
      await _showTempPremiumOptionsDialog();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to process temporary premium: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  /// Show dialog with temporary premium options
  Future<void> _showTempPremiumOptionsDialog() async {
    final premiumProvider = Provider.of<PremiumProvider>(
      context,
      listen: false,
    );
    final isPremium = premiumProvider.isPremium;
    final isPermanentPremium = premiumProvider.isPermanentPremium;
    final tempPremiumUntil = premiumProvider.tempPremiumUntil;

    return showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Temporary Premium Options'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Iconsax.star,
                  size: 64,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Get temporary ad-free experience by watching an ad:',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                // Option: Watch ad for short temporary premium (5 minutes)
                ListTile(
                  leading: const Icon(Iconsax.video_play),
                  title: const Text('Short Preview'),
                  subtitle: Text(
                    isPremium && !isPermanentPremium && tempPremiumUntil != null
                        ? 'Extend premium time by 5 minutes'
                        : 'Get 5 minutes of premium access',
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    await _getTempPremiumViaAd();
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
    );
  }

  /// Get temporary premium via rewarded ad
  Future<void> _getTempPremiumViaAd() async {
    try {
      final premiumProvider = Provider.of<PremiumProvider>(
        context,
        listen: false,
      );
      final wasAlreadyPremium =
          premiumProvider.isPremium && !premiumProvider.isPermanentPremium;
      final success = await premiumProvider.getTempPremiumViaAd();

      if (mounted) {
        if (success) {
          // Show congratulations dialog instead of just a snackbar
          _showCongratulationsDialog(premiumProvider, wasAlreadyPremium);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to show ad. Try again later.'),
              backgroundColor: AppTheme.warningColor,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  /// Show congratulations dialog after successful ad watch
  Future<void> _showCongratulationsDialog(
    PremiumProvider premiumProvider,
    bool wasExtended,
  ) async {
    final expiry = premiumProvider.tempPremiumUntil;
    final timeRemaining =
        expiry != null ? expiry.difference(DateTime.now()).inMinutes : 5;

    return showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.7),
      barrierDismissible: true,
      builder:
          (context) => Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  width: 320,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withOpacity(0.9),
                        Colors.white.withOpacity(0.7),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.2),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Colors.green, Color(0xFF4CAF50)],
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Icon(
                                Iconsax.crown5,
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Congratulations!',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              wasExtended
                                  ? 'Your premium time has been extended by 5 minutes!'
                                  : 'You have been granted a 5-minute ad-free experience!',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.black87,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: SizedBox(
                          width: double.infinity,
                          child: TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: TextButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: const Text(
                              'Awesome!',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
    );
  }

  /// Show the upgrade to premium dialog
  Future<void> _showUpgradeDialog({bool hasDiscount = false}) async {
    final price = hasDiscount ? '\$1.49' : '\$1.99';

    return showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Upgrade to Premium'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Iconsax.star1,
                  size: 64,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Enjoy an ad-free experience and support the development of CTF Events!',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                if (hasDiscount)
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      children: [
                        const TextSpan(text: 'Special offer: '),
                        TextSpan(
                          text: '\$1.99',
                          style: const TextStyle(
                            decoration: TextDecoration.lineThrough,
                            color: Colors.grey,
                          ),
                        ),
                        TextSpan(
                          text: ' $price',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Text(
                    'Price: $price',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.primary,
                ),
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }

  /// Restore premium purchase
  Future<void> _restorePurchase() async {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Premium purchase feature is not available'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
    }
  }

  /// Open email client to send a report
  Future<void> _sendReport() async {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: _supportEmail,
      queryParameters: {
        'subject': 'CTF Events Report',
        'body': 'Hello,\n\nI would like to report the following issue:\n\n',
      },
    );

    try {
      if (await canLaunchUrl(emailLaunchUri)) {
        await launchUrl(emailLaunchUri);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not open email client'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error launching email: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  /// Handle lifetime premium purchase
  Future<void> _handleLifetimePurchase() async {
    final premiumProvider = Provider.of<PremiumProvider>(
      context,
      listen: false,
    );

    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      // Check if IAP is available
      if (!premiumProvider.isAvailable) {
        if (context.mounted) {
          Navigator.of(context).pop(); // Close loading indicator
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'In-app purchases are not available on this device',
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      await premiumProvider.purchaseLifetimePremium();

      // Close loading indicator
      if (context.mounted) {
        Navigator.of(context).pop();

        // Check if purchase was successful
        if (premiumProvider.isPermanentPremium) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Premium activated successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      // Close loading indicator
      if (context.mounted) {
        Navigator.of(context).pop();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  /// Handle restore purchases
  Future<void> _handleRestorePurchases() async {
    final premiumProvider = Provider.of<PremiumProvider>(
      context,
      listen: false,
    );

    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      await premiumProvider.restorePurchases();

      // Close loading indicator
      if (context.mounted) {
        Navigator.of(context).pop();

        // Check if restoration was successful
        if (premiumProvider.isPermanentPremium) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Premium status restored successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No previous purchases found'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      // Close loading indicator
      if (context.mounted) {
        Navigator.of(context).pop();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  /// Build a premium feature item with icon and text
  Widget _buildPremiumFeatureItem({
    required IconData icon,
    required String text,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.green),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final premiumProvider = Provider.of<PremiumProvider>(context);
    final isPremium = premiumProvider.isPremium;
    final isPermanentPremium = premiumProvider.isPermanentPremium;
    final tempPremiumUntil = premiumProvider.tempPremiumUntil;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Premium status section
            _buildSection(
              icon: Iconsax.crown5,
              title: 'Premium',
              children: [
                Container(
                  padding: const EdgeInsets.all(0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        spreadRadius: 0,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Premium status card
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color:
                              isPermanentPremium
                                  ? Colors.purple.shade800
                                  : theme.colorScheme.primary,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(16),
                            topRight: Radius.circular(16),
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors:
                                isPermanentPremium
                                    ? [
                                      Colors.purple.shade800,
                                      Colors.deepPurple.shade900,
                                    ]
                                    : [
                                      theme.colorScheme.primary,
                                      theme.colorScheme.primary.withBlue(
                                        theme.colorScheme.primary.blue - 40,
                                      ),
                                    ],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  isPermanentPremium
                                      ? Iconsax.crown1
                                      : isPremium
                                      ? Iconsax.star5
                                      : Iconsax.star5,
                                  color: Colors.white,
                                  size: 30,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  isPermanentPremium
                                      ? 'Lifetime Premium'
                                      : isPremium
                                      ? 'Temporary Premium'
                                      : 'Free User',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              isPermanentPremium
                                  ? 'You have lifetime premium access. Enjoy all premium features forever!'
                                  : isPremium && tempPremiumUntil != null
                                  ? 'Temporary premium until ${DateTimeUtils.formatTime(tempPremiumUntil)}'
                                  : 'Upgrade to premium for an ad-free experience and more!',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Premium options
                      if (!isPermanentPremium)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(16),
                              bottomRight: Radius.circular(16),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Lifetime premium option
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.green,
                                    width: 2,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: const BoxDecoration(
                                            color: Colors.green,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Iconsax.crown1,
                                            color: Colors.white,
                                            size: 24,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        const Text(
                                          'Lifetime Premium',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const Spacer(),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.green.shade100,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: const Text(
                                            '\$0.99',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.green,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    _buildPremiumFeatureItem(
                                      icon: Iconsax.shield_cross,
                                      text: 'Remove all ads forever',
                                    ),
                                    const SizedBox(height: 8),
                                    _buildPremiumFeatureItem(
                                      icon: Iconsax.speedometer,
                                      text: 'Faster app performance',
                                    ),
                                    const SizedBox(height: 8),
                                    _buildPremiumFeatureItem(
                                      icon: Iconsax.refresh,
                                      text: 'Priority updates and features',
                                    ),
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton(
                                        onPressed:
                                            () => _handleLifetimePurchase(),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.green,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.all(12),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        child: const Text(
                                          'Buy Lifetime Premium',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 12),

                              // Temporary premium option
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: theme.colorScheme.primary
                                        .withOpacity(0.5),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: theme.colorScheme.primary
                                                .withOpacity(0.2),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            Iconsax.star5,
                                            color: theme.colorScheme.primary,
                                            size: 24,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        const Text(
                                          'Temporary Premium',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const Spacer(),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: theme.colorScheme.primary
                                                .withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: const Text(
                                            'Free',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Watch an ad to get 5 minutes of premium access',
                                      style: TextStyle(
                                        color: theme.colorScheme.onSurface
                                            .withOpacity(0.7),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton(
                                        onPressed: _getTempPremium,
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.all(12),
                                          side: BorderSide(
                                            color: theme.colorScheme.primary,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          isPremium && !isPermanentPremium
                                              ? 'Extend Premium Time'
                                              : 'Watch Ad',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: theme.colorScheme.primary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 12),

                              // Restore purchases
                              SizedBox(
                                width: double.infinity,
                                child: TextButton(
                                  onPressed: () => _handleRestorePurchases(),
                                  child: const Text('Restore Purchases'),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),

            // Appearance section
            _buildSection(
              icon: Iconsax.colorfilter,
              title: 'Appearance',
              children: [
                Consumer<ThemeProvider>(
                  builder: (context, themeProvider, child) {
                    return _buildSettingItem(
                      icon: Iconsax.moon,
                      title: 'Dark Mode',
                      subtitle: 'Switch between light and dark theme',
                      trailing: Switch(
                        value: themeProvider.isDarkMode,
                        onChanged: (value) {
                          themeProvider.setThemeMode(
                            value ? ThemeMode.dark : ThemeMode.light,
                          );
                        },
                        activeThumbColor: theme.colorScheme.primary,
                      ),
                    );
                  },
                ),
              ],
            ),

            // Notifications section
            _buildSection(
              icon: Iconsax.notification,
              title: 'Notifications',
              children: [
                Consumer<UserProvider>(
                  builder: (context, userProvider, child) {
                    return _buildSettingItem(
                      icon: Iconsax.notification_bing,
                      title: 'Event Reminders',
                      subtitle: 'Receive notifications for upcoming events',
                      trailing: Switch(
                        value: userProvider.notificationsEnabled,
                        onChanged: (value) {
                          _toggleNotifications();
                        },
                        activeThumbColor: theme.colorScheme.primary,
                      ),
                    );
                  },
                ),
              ],
            ),

            // About section
            _buildSection(
              icon: Iconsax.info_circle,
              title: 'About',
              children: [
                _buildSettingItem(
                  icon: Iconsax.info_circle,
                  title: 'About CTF Events',
                  subtitle: 'Version $_appVersion',
                  onTap: () {
                    _showAboutDialog();
                  },
                ),
                _buildSettingItem(
                  icon: Iconsax.shield_tick,
                  title: 'Privacy Policy',
                  subtitle: 'View our privacy policy',
                  onTap: () {
                    _showUrlConfirmationDialog(
                      'Privacy Policy',
                      'Do you want to open the privacy policy page?',
                      'http://ctf-compass.abidiahmed.com/privacy.html',
                    );
                  },
                ),
                _buildSettingItem(
                  icon: Iconsax.document_text,
                  title: 'Terms of Service',
                  subtitle: 'View our terms of service',
                  onTap: () {
                    _showUrlConfirmationDialog(
                      'Terms of Service',
                      'Do you want to open the terms of service page?',
                      'http://ctf-compass.abidiahmed.com/terms.html',
                    );
                  },
                ),
                _buildSettingItem(
                  icon: Iconsax.message_question,
                  title: 'Report an Issue',
                  subtitle: 'Send us feedback or report problems',
                  onTap: _sendReport,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Build a section with a header and children
  Widget _buildSection({
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(icon: icon, title: title),
        const SizedBox(height: 16),
        ...children,
        const SizedBox(height: 32),
      ],
    );
  }

  /// Build a section header with an icon and title
  Widget _buildSectionHeader({required IconData icon, required String title}) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: theme.colorScheme.primary),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: AppTheme.titleMedium.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  /// Build a text field with a label, hint, and icon
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      keyboardType: keyboardType,
    );
  }

  /// Build a setting item with an icon, title, subtitle, and optional trailing widget
  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    bool isDestructive = false,
  }) {
    final theme = Theme.of(context);
    final Color iconColor =
        isDestructive ? AppTheme.errorColor : theme.colorScheme.primary;
    final Color textColor =
        isDestructive ? AppTheme.errorColor : theme.colorScheme.onSurface;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: iconColor),
      ),
      title: Text(title, style: AppTheme.bodyLarge.copyWith(color: textColor)),
      subtitle: Text(
        subtitle,
        style: AppTheme.bodySmall.copyWith(
          color: theme.colorScheme.onSurface.withOpacity(0.7),
        ),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }

  /// Show the about dialog with app information
  void _showAboutDialog() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('About CTF Events'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Iconsax.flag5,
                  size: 64,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 16),
                const Text(
                  'CTF Events is a mobile app that aggregates and displays upcoming Capture The Flag (CTF) events.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  'Version $_appVersion',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }

  /// Show a confirmation dialog before clearing user data
  void _showClearDataDialog() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Clear User Data'),
            content: const Text(
              'Are you sure you want to clear all your personal data? This action cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _clearUserData();
                },
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.errorColor,
                ),
                child: const Text('Clear Data'),
              ),
            ],
          ),
    );
  }

  /// Clear all user data and reset the UI
  Future<void> _clearUserData() async {
    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      await userProvider.clearUserData();

      // Reset text controllers
      _nameController.text = '';
      _emailController.text = '';

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User data cleared successfully'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to clear user data: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  /// Show a confirmation dialog before opening a URL
  void _showUrlConfirmationDialog(String title, String message, String url) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _launchUrl(url);
                },
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.primary,
                ),
                child: const Text('Open'),
              ),
            ],
          ),
    );
  }

  /// Launch a URL
  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not open the link'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error opening link: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
}
