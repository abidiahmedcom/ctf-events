import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerWidgets {
  // Standardized shimmer periods for consistency and performance
  static const Duration _fastPeriod = Duration(milliseconds: 1000);
  static const Duration _standardPeriod = Duration(milliseconds: 1200);

  /// Creates a shimmer effect widget that adapts to the current theme
  /// Optimized for performance with consistent timing
  static Widget shimmerWrapper({
    required Widget child,
    required BuildContext context,
    Duration? period,
  }) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Shimmer.fromColors(
      baseColor: isDarkMode ? Colors.grey[800]! : Colors.grey[300]!,
      highlightColor: isDarkMode ? Colors.grey[700]! : Colors.grey[100]!,
      period: period ?? _standardPeriod, // Consistent timing
      child: child,
    );
  }

  /// Gets the appropriate shimmer placeholder color based on theme
  static Color _getShimmerColor(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return isDarkMode ? Colors.grey[800]! : Colors.grey[300]!;
  }

  /// Optimized shimmer placeholder for event cards
  static Widget eventCardShimmer(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              // Simplified background instead of heavy glass morphism
              color:
                  isDarkMode
                      ? Colors.grey[850]!.withOpacity(0.6)
                      : Colors.grey[100]!.withOpacity(0.8),
              border: Border.all(
                color:
                    isDarkMode
                        ? Colors.white.withOpacity(0.08)
                        : Colors.black.withOpacity(0.05),
                width: 1,
              ),
              // Reduced box shadow complexity
              boxShadow: [
                BoxShadow(
                  color:
                      isDarkMode
                          ? Colors.black.withOpacity(0.2)
                          : Colors.black.withOpacity(0.08),
                  blurRadius: 12,
                  spreadRadius: 0,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header image placeholder
                _buildShimmerHeader(context, isDarkMode),

                // Content area
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Event title placeholder
                      _buildShimmerTitle(context),

                      const SizedBox(height: 12),

                      // Date row placeholder
                      _buildShimmerInfoRow(context, 160),

                      const SizedBox(height: 8),

                      // Format row placeholder
                      _buildShimmerInfoRow(context, 80),

                      const SizedBox(height: 16),

                      // Status row placeholder
                      _buildShimmerStatusRow(context, isDarkMode),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Optimized shimmer header section
  static Widget _buildShimmerHeader(BuildContext context, bool isDarkMode) {
    return Stack(
      children: [
        // Main header image placeholder
        shimmerWrapper(
          context: context,
          period: _fastPeriod,
          child: Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
              // Simplified gradient
              color:
                  isDarkMode
                      ? Colors.grey[700]!.withOpacity(0.4)
                      : Colors.grey[300]!.withOpacity(0.6),
            ),
          ),
        ),

        // Optimized bookmark button placeholder
        Positioned(
          top: 12,
          right: 12,
          child: shimmerWrapper(
            context: context,
            period: _fastPeriod,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                // Removed expensive BackdropFilter
                color:
                    isDarkMode
                        ? Colors.black.withOpacity(0.4)
                        : Colors.white.withOpacity(0.7),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color:
                      isDarkMode
                          ? Colors.white.withOpacity(0.1)
                          : Colors.black.withOpacity(0.1),
                  width: 1,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Optimized shimmer title section
  static Widget _buildShimmerTitle(BuildContext context) {
    return shimmerWrapper(
      context: context,
      period: _fastPeriod,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 20,
            width: double.infinity,
            decoration: BoxDecoration(
              color: _getShimmerColor(context),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            height: 20,
            width: 220,
            decoration: BoxDecoration(
              color: _getShimmerColor(context),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ],
      ),
    );
  }

  /// Optimized shimmer info row
  static Widget _buildShimmerInfoRow(BuildContext context, double textWidth) {
    return shimmerWrapper(
      context: context,
      period: _fastPeriod,
      child: Row(
        children: [
          // Icon container placeholder
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: _getShimmerColor(context).withOpacity(0.3),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 12),
          // Text placeholder
          Container(
            height: 16,
            width: textWidth,
            decoration: BoxDecoration(
              color: _getShimmerColor(context),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }

  /// Optimized shimmer status row
  static Widget _buildShimmerStatusRow(BuildContext context, bool isDarkMode) {
    return shimmerWrapper(
      context: context,
      period: _fastPeriod,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Status chip placeholder - removed expensive BackdropFilter
          Container(
            height: 28,
            width: 100,
            decoration: BoxDecoration(
              color: _getShimmerColor(context).withOpacity(0.3),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _getShimmerColor(context).withOpacity(0.4),
                width: 1,
              ),
            ),
          ),

          // Countdown placeholder - simplified background
          Container(
            height: 20,
            width: 80,
            decoration: BoxDecoration(
              color:
                  isDarkMode
                      ? Colors.white.withOpacity(0.08)
                      : Colors.black.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color:
                    isDarkMode
                        ? Colors.white.withOpacity(0.1)
                        : Colors.black.withOpacity(0.1),
                width: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Optimized shimmer placeholder for image loading
  static Widget imageShimmer({
    required BuildContext context,
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
    BorderRadius? borderRadius,
  }) {
    return shimmerWrapper(
      context: context,
      period: _fastPeriod,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: _getShimmerColor(context),
          borderRadius: borderRadius,
        ),
      ),
    );
  }

  /// Optimized shimmer placeholder for circular image/avatar
  static Widget circularImageShimmer({
    required BuildContext context,
    double radius = 28,
  }) {
    return shimmerWrapper(
      context: context,
      period: _fastPeriod,
      child: Container(
        width: radius * 2,
        height: radius * 2,
        decoration: BoxDecoration(
          color: _getShimmerColor(context),
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  /// Optimized list of shimmer event cards for loading state
  static Widget eventListShimmer({int itemCount = 6}) {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80),
      itemCount: itemCount,
      // Performance optimizations
      addAutomaticKeepAlives: false,
      addRepaintBoundaries: true,
      cacheExtent: 200, // Reduced cache extent
      itemBuilder: (context, index) => eventCardShimmer(context),
    );
  }

  /// Optimized shimmer placeholder for app bar header image
  static Widget appBarImageShimmer(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return shimmerWrapper(
      context: context,
      period: _standardPeriod,
      child: Container(
        decoration: BoxDecoration(
          color: _getShimmerColor(context),
          // Simplified gradient
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors:
                isDarkMode
                    ? [Colors.grey[800]!, Colors.grey[900]!]
                    : [Colors.grey[300]!, Colors.grey[400]!],
          ),
        ),
        child: Center(
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _getShimmerColor(context).withOpacity(0.3),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }

  /// Optimized shimmer placeholder for text lines
  static Widget textLineShimmer({
    required BuildContext context,
    double height = 14,
    double? width,
    BorderRadius? borderRadius,
  }) {
    return shimmerWrapper(
      context: context,
      period: _fastPeriod,
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: _getShimmerColor(context),
          borderRadius: borderRadius ?? BorderRadius.circular(4),
        ),
      ),
    );
  }

  /// Optimized shimmer placeholder for rectangular containers
  static Widget containerShimmer({
    required BuildContext context,
    required double width,
    required double height,
    BorderRadius? borderRadius,
  }) {
    return shimmerWrapper(
      context: context,
      period: _fastPeriod,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: _getShimmerColor(context),
          borderRadius: borderRadius ?? BorderRadius.circular(8),
        ),
      ),
    );
  }
}
