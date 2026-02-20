import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:iconsax/iconsax.dart';
import 'dart:ui' as ui;
import 'dart:math';

import '../providers/theme_provider.dart';
import '../utils/screen_capture_provider.dart';
import 'circular_reveal_painter.dart';

class AnimatedThemeSwitch extends StatefulWidget {
  const AnimatedThemeSwitch({super.key});

  @override
  AnimatedThemeSwitchState createState() => AnimatedThemeSwitchState();
}

class AnimatedThemeSwitchState extends State<AnimatedThemeSwitch>
    with SingleTickerProviderStateMixin {
  // Animation Controller - manages the timeline of the animation
  late AnimationController _animationController;
  late Animation<double> _animation;
  final Duration _animationDuration = const Duration(milliseconds: 1200);

  // Animation State Management
  Offset? _buttonPosition; // Center point of the button for animation origin
  Size? _screenSize; // Screen dimensions for radius calculation
  ui.Image? _capturedImage; // Snapshot of current UI state
  bool _isAnimating = false; // Prevents multiple simultaneous animations
  OverlayEntry? _overlayEntry; // Direct overlay entry

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: _animationDuration,
    );

    // Curved animation for smooth, natural motion
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOutCubic, // Creates smooth acceleration/deceleration
    );

    // Listen for animation completion to clean up resources
    _animationController.addStatusListener(_handleAnimationStatus);
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() {
        _isAnimating = false;
        _capturedImage = null; // Release memory
      });
      _hideOverlay();
      _animationController.reset();
    }
  }

  void _showOverlay(Widget overlayWidget) {
    _hideOverlay(); // Remove any existing overlay

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned.fill(child: overlayWidget),
    );

    // Insert into Flutter's overlay system
    Overlay.of(context).insert(_overlayEntry!);
  }

  void _hideOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _updatePositionAndSize(BuildContext context) {
    final RenderBox box = context.findRenderObject() as RenderBox;

    // Calculate center point of the button in global coordinates
    _buttonPosition =
        box.localToGlobal(Offset.zero) +
        Offset(box.size.width / 2, box.size.height / 2);

    // Get screen dimensions for radius calculations
    _screenSize = MediaQuery.of(context).size;
  }

  double _calculateMaxRadius() {
    if (_screenSize == null || _buttonPosition == null) return 0;

    // Calculate distances to all four corners of the screen
    final double topLeft = _buttonPosition!.distance;
    final double topRight =
        Offset(
          _screenSize!.width - _buttonPosition!.dx,
          _buttonPosition!.dy,
        ).distance;
    final double bottomLeft =
        Offset(
          _buttonPosition!.dx,
          _screenSize!.height - _buttonPosition!.dy,
        ).distance;
    final double bottomRight =
        Offset(
          _screenSize!.width - _buttonPosition!.dx,
          _screenSize!.height - _buttonPosition!.dy,
        ).distance;

    // Return maximum distance + 10% safety margin
    return [topLeft, topRight, bottomLeft, bottomRight].reduce(max) * 1.1;
  }

  Widget _buildThemeAnimation({required bool isDarkMode}) {
    final double maxRadius = _calculateMaxRadius();

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return CustomPaint(
          painter: CircularRevealPainter(
            image: _capturedImage!,
            radius: maxRadius * _animation.value, // Animated radius
            center: _buttonPosition!,
            progress: _animation.value,
          ),
          child: const SizedBox.expand(), // Fill entire screen
        );
      },
    );
  }

  void _toggleTheme() async {
    if (_isAnimating) return; // Prevent multiple animations

    // Capture current theme state
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final isDarkMode = themeProvider.isDarkMode;

    // Provide haptic feedback immediately for better UX
    HapticFeedback.mediumImpact();

    // Calculate button position for animation origin immediately
    _updatePositionAndSize(context);

    // Set animating flag without setState to avoid rebuild delay
    _isAnimating = true;

    // Start screen capture immediately without waiting
    final captureState = ScreenCaptureProvider.of(context);

    // If we can capture, start the process in parallel
    if (captureState != null) {
      // Start capture process (non-blocking)
      final captureTask = captureState.captureScreen();

      // Wait for the next frame to ensure any UI updates are complete
      await WidgetsBinding.instance.endOfFrame;

      // Wait for screen capture to complete
      _capturedImage = await captureTask;
    }

    if (_capturedImage != null &&
        _buttonPosition != null &&
        _screenSize != null &&
        mounted) {
      // Show overlay with captured image
      if (mounted) {
        _showOverlay(_buildThemeAnimation(isDarkMode: isDarkMode));

        // Change theme immediately (new theme renders underneath overlay)
        themeProvider.toggleThemeImmediate();

        // Start the reveal animation immediately
        _animationController.forward(from: 0.0);
      }
    } else {
      // Fallback: direct theme change without animation
      themeProvider.toggleTheme();
      if (mounted) {
        _isAnimating = false;
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _hideOverlay(); // Clean up any existing overlay
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (Widget child, Animation<double> animation) {
            return RotationTransition(
              turns: animation,
              child: ScaleTransition(scale: animation, child: child),
            );
          },
          child: IconButton(
            key: ValueKey<bool>(themeProvider.isDarkMode),
            icon: Icon(
              themeProvider.isDarkMode ? Iconsax.sun_15 : Iconsax.moon5,
            ),
            onPressed: () {
              if (!_isAnimating) {
                _toggleTheme();
              }
              // If animating, do nothing but don't disable the button
            },
            tooltip:
                themeProvider.isDarkMode
                    ? 'Switch to light mode'
                    : 'Switch to dark mode',
          ),
        );
      },
    );
  }
}
