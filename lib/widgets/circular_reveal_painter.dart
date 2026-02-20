import 'package:flutter/material.dart';
import 'dart:ui' as ui;

class CircularRevealPainter extends CustomPainter {
  final ui.Image image;    // Captured screenshot of old theme
  final double radius;     // Current animation radius
  final Offset center;     // Animation center point (button position)
  final double progress;   // Animation progress (0.0 to 1.0)

  CircularRevealPainter({
    required this.image,
    required this.radius,
    required this.center,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Create circular path that grows with animation
    final Path circlePath = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));

    // Create path covering entire screen
    final Path screenPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    // Calculate the difference: screen minus circle
    // This creates a "hole" in the shape of the expanding circle
    final Path clipPath = Path.combine(
      PathOperation.difference,
      screenPath,
      circlePath,
    );

    // Save canvas state for transformation
    canvas.save();

    // Clip to only show old theme outside the circle
    canvas.clipPath(clipPath);

    // Calculate scaling to prevent image distortion
    final double scaleX = size.width / image.width;
    final double scaleY = size.height / image.height;
    canvas.scale(scaleX, scaleY);

    // Draw the captured image (old theme)
    final paint = Paint();
    canvas.drawImage(image, Offset.zero, paint);

    // Restore canvas state
    canvas.restore();
  }

  @override
  bool shouldRepaint(CircularRevealPainter oldDelegate) {
    // Only repaint when animation values change
    return oldDelegate.radius != radius ||
           oldDelegate.image != image ||
           oldDelegate.center != center ||
           oldDelegate.progress != progress;
  }
} 