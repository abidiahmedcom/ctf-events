import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../providers/theme_provider.dart';
import '../providers/user_provider.dart';
import '../providers/premium_provider.dart';
import '../services/notification_service.dart';
import '../services/ad_service.dart';

/// A professional and clean splash screen that handles all app initialization.
///
/// Features professional 2025 design:
/// - Clean, minimal design with subtle animations
/// - Real initialization progress tracking
/// - Professional typography and spacing
/// - Smooth, non-flashy animations
/// - Elegant loading experience
class SplashScreen extends StatefulWidget {
  final Widget nextScreen;
  final Duration minimumDuration;

  const SplashScreen({
    super.key,
    required this.nextScreen,
    this.minimumDuration = const Duration(seconds: 4),
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _progressController;
  late AnimationController _fadeController;

  late Animation<double> _progressAnimation;
  late Animation<double> _fadeAnimation;

  double _currentProgress = 0.0;
  String _loadingText = 'Initializing app...';
  bool _isTransitioning = false;
  int _completedSteps = 0;

  // Real initialization steps
  final List<InitializationStep> _initializationSteps = [
    InitializationStep('Initializing app...', 'Setting up core systems'),
    InitializationStep(
      'Configuring AdMob...',
      'Preparing advertisement services',
    ),
    InitializationStep(
      'Setting up notifications...',
      'Enabling push notifications',
    ),
    InitializationStep(
      'Initializing ad services...',
      'Loading advertisement framework',
    ),
    InitializationStep(
      'Loading user preferences...',
      'Restoring your settings',
    ),
    InitializationStep(
      'Initializing premium features...',
      'Setting up premium services',
    ),
    InitializationStep('Finalizing setup...', 'Almost ready to go'),
  ];

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startRealInitialization();
  }

  void _initializeAnimations() {
    // Progress animation (smooth control)
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _progressAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _progressController, curve: Curves.easeInOut),
    );

    // Fade animation for logo
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    // Start subtle fade animation
    _fadeController.repeat(reverse: true);
  }

  /// Start the real initialization process
  Future<void> _startRealInitialization() async {
    try {
      // Step 1: Core setup and system UI configuration
      await _updateProgress(0, 'Initializing app...');

      // Configure system UI overlay style
      await _configureSystemUI();

      await Future.delayed(const Duration(milliseconds: 400));

      // Step 2: Configure AdMob debug mode
      await _updateProgress(1, 'Configuring AdMob...');
      if (kDebugMode) {
        MobileAds.instance.updateRequestConfiguration(
          RequestConfiguration(testDeviceIds: ['ABCDEF123456']),
        );
      }
      await Future.delayed(const Duration(milliseconds: 500));

      // Step 3: Initialize notification service
      await _updateProgress(2, 'Setting up notifications...');
      final notificationService = NotificationService();
      await notificationService.initialize();
      await Future.delayed(const Duration(milliseconds: 400));

      // Step 4: Initialize AdMob service
      await _updateProgress(3, 'Initializing ad services...');
      final adService = AdService();
      try {
        debugPrint('Initializing AdMob SDK...');
        await adService.initialize();
        debugPrint('AdMob SDK initialized successfully');
      } catch (e) {
        debugPrint('Error initializing AdMob SDK: $e');
      }
      await Future.delayed(const Duration(milliseconds: 600));

      // Step 5: Initialize user preferences
      await _updateProgress(4, 'Loading user preferences...');
      if (mounted) {
        await Provider.of<UserProvider>(context, listen: false).initialize();
      }
      await Future.delayed(const Duration(milliseconds: 400));

      // Step 6: Initialize premium features
      await _updateProgress(5, 'Initializing premium features...');
      if (mounted) {
        await Provider.of<PremiumProvider>(context, listen: false).initialize();
      }
      await Future.delayed(const Duration(milliseconds: 500));

      // Step 7: Finalize
      await _updateProgress(6, 'Finalizing setup...');
      await Future.delayed(const Duration(milliseconds: 600));

      // Ensure minimum duration
      final elapsedTime = DateTime.now().millisecondsSinceEpoch;
      final remainingTime =
          widget.minimumDuration.inMilliseconds - (elapsedTime - _startTime);

      if (remainingTime > 0) {
        await Future.delayed(Duration(milliseconds: remainingTime));
      }

      // Navigate to main screen
      if (mounted && !_isTransitioning) {
        await _navigateToNextScreen();
      }
    } catch (e) {
      debugPrint('Initialization error: $e');
      // Still navigate even if there's an error
      if (mounted && !_isTransitioning) {
        await _navigateToNextScreen();
      }
    }
  }

  final int _startTime = DateTime.now().millisecondsSinceEpoch;

  /// Configure system UI overlay style based on theme
  Future<void> _configureSystemUI() async {
    if (!mounted) return;

    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);

    // Determine current theme mode
    final isLightMode =
        themeProvider.themeMode == ThemeMode.light ||
        (themeProvider.themeMode == ThemeMode.system &&
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.light);

    // Configure system UI overlay style for both status bar and navigation bar
    SystemChrome.setSystemUIOverlayStyle(
      isLightMode
          ? SystemUiOverlayStyle.dark.copyWith(
            // Status bar configuration
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
            // System navigation bar configuration
            systemNavigationBarColor: const Color(
              0xFFF8F9FA,
            ), // Light background
            systemNavigationBarIconBrightness: Brightness.dark,
            systemNavigationBarDividerColor: Colors.transparent,
          )
          : SystemUiOverlayStyle.light.copyWith(
            // Status bar configuration
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
            // System navigation bar configuration
            systemNavigationBarColor: const Color(
              0xFF1A1A1A,
            ), // Dark background
            systemNavigationBarIconBrightness: Brightness.light,
            systemNavigationBarDividerColor: Colors.transparent,
          ),
    );
  }

  /// Update progress with smooth animation
  Future<void> _updateProgress(int stepIndex, String text) async {
    if (!mounted) return;

    setState(() {
      _completedSteps = stepIndex + 1;
      _loadingText = text;
      _currentProgress = (_completedSteps / _initializationSteps.length);
    });

    // Animate progress bar smoothly
    _progressController.reset();
    await _progressController.forward();
  }

  /// Navigate to the next screen with smooth transition
  Future<void> _navigateToNextScreen() async {
    setState(() {
      _isTransitioning = true;
      _loadingText = 'Welcome to CTF Events!';
    });

    // Final progress update
    setState(() {
      _currentProgress = 1.0;
    });

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => widget.nextScreen),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF1A1A1A) : const Color(0xFFF8F9FA),
      body: SizedBox(
        width: size.width,
        height: size.height,
        child: SafeArea(
          child: Column(
            children: [
              // Top spacing
              const Spacer(flex: 2),

              // Logo section
              _buildLogoSection(isDark),

              // Middle spacing
              const Spacer(flex: 1),

              // Loading section
              _buildLoadingSection(isDark),

              // Bottom spacing
              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogoSection(bool isDark) {
    return Column(
      children: [
        // Logo with subtle fade animation
        AnimatedBuilder(
              animation: _fadeAnimation,
              builder: (context, child) {
                return Opacity(
                  opacity: _fadeAnimation.value,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color:
                              isDark
                                  ? Colors.black.withOpacity(0.3)
                                  : Colors.grey.withOpacity(0.15),
                          blurRadius: 16,
                          spreadRadius: 0,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.asset(
                        'assets/icons/logo.png',
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                );
              },
            )
            .animate()
            .fadeIn(duration: 800.ms, curve: Curves.easeOut)
            .scale(
              begin: const Offset(0.9, 0.9),
              end: const Offset(1.0, 1.0),
              duration: 1000.ms,
              curve: Curves.easeOut,
            ),

        const SizedBox(height: 32),

        // App name with professional typography
        Text(
              'CTF Events',
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF2C3E50),
                fontSize: 28,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
                height: 1.2,
              ),
            )
            .animate()
            .fadeIn(delay: 600.ms, duration: 800.ms)
            .slideY(
              begin: 0.2,
              end: 0,
              duration: 800.ms,
              curve: Curves.easeOut,
            ),

        const SizedBox(height: 8),

        // Tagline with subtle animation
        Text(
              'Your guide to CTF events',
              style: TextStyle(
                color:
                    isDark
                        ? Colors.white.withOpacity(0.7)
                        : const Color(0xFF7F8C8D),
                fontSize: 15,
                fontWeight: FontWeight.w400,
                letterSpacing: 0.1,
              ),
            )
            .animate()
            .fadeIn(delay: 800.ms, duration: 800.ms)
            .slideY(
              begin: 0.1,
              end: 0,
              duration: 800.ms,
              curve: Curves.easeOut,
            ),
      ],
    );
  }

  Widget _buildLoadingSection(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 48),
      child: Column(
        children: [
          // Loading text with smooth transition
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            transitionBuilder: (Widget child, Animation<double> animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.05),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(parent: animation, curve: Curves.easeOut),
                  ),
                  child: child,
                ),
              );
            },
            child: Text(
              _loadingText,
              key: ValueKey(_loadingText),
              textAlign: TextAlign.center,
              style: TextStyle(
                color:
                    isDark
                        ? Colors.white.withOpacity(0.8)
                        : const Color(0xFF5A6C7D),
                fontSize: 14,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
                height: 1.4,
              ),
            ),
          ).animate().fadeIn(delay: 1000.ms, duration: 800.ms),

          const SizedBox(height: 12),

          // Step indicator
          if (_completedSteps < _initializationSteps.length)
            Text(
              'Step ${_completedSteps + 1} of ${_initializationSteps.length}',
              style: TextStyle(
                color:
                    isDark
                        ? Colors.white.withOpacity(0.5)
                        : const Color(0xFF95A5A6),
                fontSize: 11,
                fontWeight: FontWeight.w400,
                letterSpacing: 0.3,
              ),
            ).animate().fadeIn(delay: 1200.ms, duration: 800.ms),

          const SizedBox(height: 32),

          // Professional progress bar
          _buildProgressBar(isDark),

          const SizedBox(height: 16),

          // Progress percentage
          Text(
            '${(_currentProgress * 100).toInt()}%',
            style: TextStyle(
              color:
                  isDark
                      ? Colors.white.withOpacity(0.6)
                      : const Color(0xFF7F8C8D),
              fontSize: 12,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
            ),
          ).animate().fadeIn(delay: 1200.ms, duration: 800.ms),
        ],
      ),
    );
  }

  Widget _buildProgressBar(bool isDark) {
    return Container(
          width: double.infinity,
          height: 4,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            color:
                isDark
                    ? Colors.white.withOpacity(0.1)
                    : const Color(0xFFE9ECEF),
          ),
          child: Stack(
            children: [
              // Progress fill with smooth animation
              AnimatedContainer(
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeInOut,
                width:
                    MediaQuery.of(context).size.width * _currentProgress * 0.84,
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color:
                      isDark
                          ? const Color(0xFF3498DB)
                          : const Color(0xFF2980B9),
                ),
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(delay: 1200.ms, duration: 800.ms)
        .slideX(begin: -0.05, end: 0, duration: 800.ms, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _progressController.dispose();
    _fadeController.dispose();
    super.dispose();
  }
}

/// Data class for initialization steps
class InitializationStep {
  final String title;
  final String description;

  const InitializationStep(this.title, this.description);
}
