import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/ctf_event.dart';
import '../utils/date_utils.dart';
import '../theme/app_theme.dart';
import 'shimmer_widgets.dart';

class EventCard extends StatefulWidget {
  final CTFEvent event;
  final VoidCallback onTap;
  final VoidCallback onBookmarkTap;

  const EventCard({
    super.key,
    required this.event,
    required this.onTap,
    required this.onBookmarkTap,
  });

  @override
  State<EventCard> createState() => _EventCardState();
}

class _EventCardState extends State<EventCard> {
  bool _isProcessingTap = false;
  DateTime? _lastTapTime;
  static const Duration _tapDebounceTime = Duration(milliseconds: 300);

  void _handleTap() async {
    // Prevent rapid multiple taps
    final now = DateTime.now();
    if (_lastTapTime != null &&
        now.difference(_lastTapTime!) < _tapDebounceTime) {
      return;
    }

    if (_isProcessingTap) return;

    setState(() {
      _isProcessingTap = true;
      _lastTapTime = now;
    });

    try {
      // Add subtle feedback delay to show user interaction was registered
      await Future.delayed(const Duration(milliseconds: 50));
      widget.onTap();
    } finally {
      // Reset processing state after a short delay
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          setState(() {
            _isProcessingTap = false;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final now = DateTime.now();
    final isOngoing =
        widget.event.startTime.isBefore(now) &&
        widget.event.endTime.isAfter(now);
    final isUpcoming = widget.event.startTime.isAfter(now);

    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color:
                isDarkMode
                    ? theme.colorScheme.surface.withOpacity(
                      _isProcessingTap ? 0.7 : 0.9,
                    )
                    : Colors.white.withOpacity(_isProcessingTap ? 0.8 : 0.95),
            border: Border.all(
              color:
                  isDarkMode
                      ? Colors.white.withOpacity(0.1)
                      : Colors.black.withOpacity(0.08),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color:
                    isDarkMode
                        ? Colors.black.withOpacity(0.3)
                        : Colors.black.withOpacity(0.08),
                blurRadius: _isProcessingTap ? 8 : 16,
                spreadRadius: 0,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _isProcessingTap ? null : _handleTap,
              borderRadius: BorderRadius.circular(24),
              splashColor: theme.colorScheme.primary.withOpacity(0.1),
              highlightColor: theme.colorScheme.primary.withOpacity(0.05),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 150),
                opacity: _isProcessingTap ? 0.7 : 1.0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Event header with logo and bookmark button
                    _buildEventHeader(theme, isDarkMode),

                    // Event details
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Event title
                          Text(
                            widget.event.title,
                            style: AppTheme.titleMedium.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),

                          const SizedBox(height: 12),

                          // Event date and time
                          _buildInfoRow(
                            theme,
                            isDarkMode,
                            Icons.schedule_rounded,
                            DateTimeUtils.formatDateRange(
                              widget.event.startTime,
                              widget.event.endTime,
                            ),
                          ),

                          const SizedBox(height: 8),

                          // Event format
                          _buildInfoRow(
                            theme,
                            isDarkMode,
                            Icons.category_rounded,
                            widget.event.format,
                          ),

                          const SizedBox(height: 16),

                          // Event status and countdown
                          _buildEventStatus(
                            theme,
                            isDarkMode,
                            isOngoing,
                            isUpcoming,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    ThemeData theme,
    bool isDarkMode,
    IconData icon,
    String text,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: theme.colorScheme.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: AppTheme.bodyMedium.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.75),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEventHeader(ThemeData theme, bool isDarkMode) {
    return Stack(
      children: [
        // Event logo or placeholder
        Container(
          height: 120,
          width: double.infinity,
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Background with gradient
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        theme.colorScheme.primary.withOpacity(0.8),
                        theme.colorScheme.primary.withOpacity(0.6),
                        theme.colorScheme.secondary.withOpacity(0.4),
                      ],
                    ),
                  ),
                ),

                // Event logo if available
                if (widget.event.logoUrl.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: widget.event.logoUrl,
                    fit: BoxFit.cover,
                    // Optimized caching settings
                    cacheKey: 'event_logo_${widget.event.id}',
                    memCacheWidth: 600, // Reasonable memory cache size
                    memCacheHeight: 240,
                    maxWidthDiskCache: 800, // Reasonable disk cache size
                    maxHeightDiskCache: 400,
                    fadeInDuration: const Duration(milliseconds: 250),
                    placeholderFadeInDuration: const Duration(
                      milliseconds: 150,
                    ),
                    placeholder:
                        (context, url) => ShimmerWidgets.imageShimmer(
                          context: context,
                          width: double.infinity,
                          height: 120,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(24),
                            topRight: Radius.circular(24),
                          ),
                        ),
                    errorWidget: (context, url, error) {
                      return Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              theme.colorScheme.primary.withOpacity(0.8),
                              theme.colorScheme.secondary.withOpacity(0.6),
                            ],
                          ),
                        ),
                        child: Icon(
                          Iconsax.flag5,
                          size: 40,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      );
                    },
                    // Enable all caching features
                    useOldImageOnUrlChange: true,
                    filterQuality: FilterQuality.medium,
                  ),

                // Default icon if no logo
                if (widget.event.logoUrl.isEmpty)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        Iconsax.flag5,
                        size: 32,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ),

                // Glassmorphic overlay for better text contrast
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.1),
                        Colors.black.withOpacity(0.3),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Bookmark button with optimized background
        Positioned(
          top: 12,
          right: 12,
          child: Container(
            decoration: BoxDecoration(
              color:
                  isDarkMode
                      ? Colors.black.withOpacity(0.4)
                      : Colors.white.withOpacity(0.85),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color:
                    isDarkMode
                        ? Colors.white.withOpacity(0.15)
                        : Colors.black.withOpacity(0.1),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onBookmarkTap,
                borderRadius: BorderRadius.circular(16),
                splashColor: theme.colorScheme.primary.withOpacity(0.2),
                highlightColor: theme.colorScheme.primary.withOpacity(0.1),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  child: Icon(
                    widget.event.isBookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color:
                        widget.event.isBookmarked
                            ? theme.colorScheme.primary
                            : (isDarkMode
                                ? Colors.white.withOpacity(0.9)
                                : Colors.black.withOpacity(0.7)),
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEventStatus(
    ThemeData theme,
    bool isDarkMode,
    bool isOngoing,
    bool isUpcoming,
  ) {
    Color statusColor;
    String statusText;
    IconData statusIcon;

    if (isOngoing) {
      statusColor = AppTheme.successColor;
      statusText = "Live Now";
      statusIcon = Icons.play_circle_filled_rounded;
    } else if (isUpcoming) {
      statusColor = AppTheme.infoColor;
      statusText = "Upcoming";
      statusIcon = Icons.schedule_rounded;
    } else {
      statusColor = AppTheme.subtitleColor;
      statusText = "Ended";
      statusIcon = Icons.check_circle_rounded;
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Status chip with optimized background
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.2),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: statusColor.withOpacity(0.4), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(statusIcon, size: 14, color: statusColor),
              const SizedBox(width: 6),
              Text(
                statusText,
                style: AppTheme.labelSmall.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        // Countdown with optimized background
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color:
                isDarkMode
                    ? theme.colorScheme.surface.withOpacity(0.8)
                    : Colors.grey.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color:
                  isDarkMode
                      ? Colors.white.withOpacity(0.1)
                      : Colors.black.withOpacity(0.1),
              width: 0.5,
            ),
          ),
          child: Text(
            isUpcoming
                ? DateTimeUtils.getCountdown(widget.event.startTime)
                : isOngoing
                ? "Ends in ${DateTimeUtils.getCountdown(widget.event.endTime)}"
                : "Ended",
            style: AppTheme.bodySmall.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.7),
              fontWeight: FontWeight.w500,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }
}
