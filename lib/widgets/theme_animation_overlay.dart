import 'package:flutter/material.dart';

class ThemeAnimationOverlay extends StatefulWidget {
  // Global key allows access from anywhere in the app
  static final GlobalKey<ThemeAnimationOverlayState> overlayKey =
      GlobalKey<ThemeAnimationOverlayState>();

  const ThemeAnimationOverlay({super.key});

  @override
  ThemeAnimationOverlayState createState() => ThemeAnimationOverlayState();
}

class ThemeAnimationOverlayState extends State<ThemeAnimationOverlay> {
  OverlayEntry? _overlayEntry;

  void showOverlay(Widget overlayWidget) {
    hideOverlay(); // Remove any existing overlay
    
    // Create new overlay entry that fills the entire screen
    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned.fill(child: overlayWidget),
    );

    // Insert into Flutter's overlay system
    if (mounted) {
      final overlay = Overlay.of(context, rootOverlay: true);
      overlay.insert(_overlayEntry!);
    }
  }

  void hideOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  Widget build(BuildContext context) {
    // This widget is invisible and just provides overlay functionality
    return const SizedBox.shrink();
  }

  @override
  void dispose() {
    hideOverlay();
    super.dispose();
  }
}

// Convenient extension methods for easy access
extension ThemeOverlayExtension on BuildContext {
  void showThemeOverlay(Widget overlayWidget) {
    final overlayState = ThemeAnimationOverlay.overlayKey.currentState;
    overlayState?.showOverlay(overlayWidget);
  }

  void hideThemeOverlay() {
    final overlayState = ThemeAnimationOverlay.overlayKey.currentState;
    overlayState?.hideOverlay();
  }
} 