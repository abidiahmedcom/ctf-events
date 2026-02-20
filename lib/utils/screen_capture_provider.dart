import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'dart:ui' as ui;

class ScreenCaptureProvider extends StatefulWidget {
  final Widget child;

  const ScreenCaptureProvider({super.key, required this.child});

  // Static method to find the provider in the widget tree
  static ScreenCaptureProviderState? of(BuildContext context) {
    return context.findAncestorStateOfType<ScreenCaptureProviderState>();
  }

  @override
  ScreenCaptureProviderState createState() => ScreenCaptureProviderState();
}

class ScreenCaptureProviderState extends State<ScreenCaptureProvider> {
  final GlobalKey _repaintBoundaryKey = GlobalKey();
  bool _isCapturing = false;

  Future<ui.Image?> captureScreen() async {
    if (_isCapturing) return null;

    try {
      _isCapturing = true;

      // Find the RepaintBoundary render object
      final boundary =
          _repaintBoundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;

      if (boundary == null) {
        _isCapturing = false;
        return null;
      }

      // Capture the image with optimized pixel ratio for speed vs quality balance
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      _isCapturing = false;
      return image;
    } catch (e) {
      _isCapturing = false;
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Wrap child in RepaintBoundary for efficient capturing
    return RepaintBoundary(key: _repaintBoundaryKey, child: widget.child);
  }
}
