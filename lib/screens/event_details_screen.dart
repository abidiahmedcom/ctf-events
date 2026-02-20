import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/ctf_event.dart';
import '../providers/ctf_provider.dart';
import '../providers/premium_provider.dart';
import '../services/calendar_service.dart';
import '../services/notification_service.dart';
import '../services/ad_service.dart';
import '../widgets/shimmer_widgets.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';

class EventDetailsScreen extends StatefulWidget {
  final CTFEvent event;

  const EventDetailsScreen({super.key, required this.event});

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen>
    with TickerProviderStateMixin {
  final CalendarService _calendarService = CalendarService();
  final NotificationService _notificationService = NotificationService();
  final AdService _adService = AdService();
  bool _isReminderSet = false;

  late AnimationController _contentAnimationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _checkReminderStatus();
    _maybeShowInterstitialAd();

    // Initialize animations
    _contentAnimationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _contentAnimationController,
        curve: const Interval(0.3, 1.0, curve: Curves.easeOut),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _contentAnimationController,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    // Start content animation after a slight delay
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) {
        _contentAnimationController.forward();
      }
    });
  }

  @override
  void dispose() {
    _contentAnimationController.dispose();
    super.dispose();
  }

  Future<void> _checkReminderStatus() async {
    final isSet = await _notificationService.isReminderSet(widget.event.id);
    if (mounted) {
      setState(() {
        _isReminderSet = isSet;
      });
    }
  }

  Future<void> _maybeShowInterstitialAd() async {
    // Only show interstitial ad if user is not premium
    final isPremium =
        Provider.of<PremiumProvider>(context, listen: false).isPremium;
    if (!isPremium) {
      // Show interstitial ad with a 20% chance when opening event details
      // This ensures ads aren't shown too frequently
      if (DateTime.now().millisecondsSinceEpoch % 5 == 0) {
        await _adService.showInterstitialAd();
      }
    }
  }

  Future<void> _toggleReminder() async {
    if (_isReminderSet) {
      await _notificationService.cancelEventReminder(widget.event.id);
    } else {
      await _notificationService.scheduleEventReminder(widget.event);
    }

    await _checkReminderStatus();
  }

  Future<void> _addToCalendar() async {
    await _calendarService.addEventToCalendar(widget.event);
  }

  Future<void> _launchURL(String url) async {
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not launch URL')));
      }
    }
  }

  void _toggleBookmark() async {
    final isPremium =
        Provider.of<PremiumProvider>(context, listen: false).isPremium;
    final ctfProvider = Provider.of<CTFProvider>(context, listen: false);

    // Check current bookmark status to determine if we're adding or removing
    final isCurrentlyBookmarked =
        ctfProvider.events
            .firstWhere(
              (e) => e.id == widget.event.id,
              orElse: () => widget.event,
            )
            .isBookmarked;

    // Only show ad when adding a bookmark (not when removing)
    if (!isPremium && !isCurrentlyBookmarked) {
      // Show interstitial ad for non-premium users when adding a bookmark
      final bool adShown = await _adService.showInterstitialAd(forceShow: true);
      debugPrint('Interstitial ad shown when bookmarking: $adShown');

      // If ad isn't ready yet, preload it for next time but continue with bookmark
      if (!adShown && !_adService.isInterstitialAdReady) {
        // Show loading indicator
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Iconsax.timer_1, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                const Text('Loading, please try again in a moment...'),
              ],
            ),
            duration: const Duration(seconds: 1),
          ),
        );

        // Wait a moment to give feedback to user
        await Future.delayed(const Duration(milliseconds: 300));
      }
    }

    // Toggle the bookmark
    await ctfProvider.toggleBookmark(widget.event);

    // Force a rebuild
    setState(() {});

    // Show feedback to the user
    final isNowBookmarked = widget.event.isBookmarked;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isNowBookmarked
              ? 'Event added to bookmarks'
              : 'Event removed from bookmarks',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // Helper method to create animated sections
  Widget _buildAnimatedSection({required Widget child, double delay = 0.0}) {
    return AnimatedBuilder(
      animation: _contentAnimationController,
      builder: (context, _) {
        final delayedAnimation = CurvedAnimation(
          parent: _contentAnimationController,
          curve: Interval(delay, 1.0, curve: Curves.easeOutCubic),
        );

        return FadeTransition(
          opacity: delayedAnimation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.2),
              end: Offset.zero,
            ).animate(delayedAnimation),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = Provider.of<PremiumProvider>(context).isPremium;
    final bannerAd = _adService.getBannerAdWidget();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(
            child: AnimatedBuilder(
              animation: _fadeAnimation,
              builder: (context, child) {
                return FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: _buildEventDetails(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Banner ad for free users
          if (!isPremium && bannerAd != null) bannerAd,

          // Bottom action bar
          _buildBottomBar(),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      flexibleSpace: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double percent =
              (constraints.maxHeight - kToolbarHeight) / (200 - kToolbarHeight);
          final double rightPadding = 140 - (percent * (140 - 56));

          return FlexibleSpaceBar(
            centerTitle: true,
            titlePadding: EdgeInsets.only(
              left: 56,
              right: rightPadding,
              bottom: 16,
            ),
            title: Text(
              widget.event.title,
              style: AppTheme.titleMedium.copyWith(
                color: Colors.white,
                shadows: [
                  Shadow(
                    color: Colors.black.withOpacity(0.7),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            background: Stack(
              fit: StackFit.expand,
              children: [
                // Event logo or gradient background
                widget.event.logoUrl.isNotEmpty
                    ? CachedNetworkImage(
                      imageUrl: widget.event.logoUrl,
                      fit: BoxFit.cover,
                      placeholder:
                          (context, url) => Stack(
                            fit: StackFit.expand,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Theme.of(context).colorScheme.primary,
                                      Theme.of(
                                        context,
                                      ).colorScheme.primary.withOpacity(0.8),
                                    ],
                                  ),
                                ),
                              ),
                              ShimmerWidgets.appBarImageShimmer(context),
                            ],
                          ),
                      errorWidget: (context, url, error) {
                        return Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Theme.of(context).colorScheme.primary,
                                Theme.of(
                                  context,
                                ).colorScheme.primary.withOpacity(0.8),
                              ],
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Iconsax.flag5,
                              size: 48,
                              color: Colors.white70,
                            ),
                          ),
                        );
                      },
                      fadeInDuration: const Duration(milliseconds: 300),
                      memCacheWidth: 1200,
                      maxHeightDiskCache: 1000,
                    )
                    : Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Theme.of(context).colorScheme.primary,
                            Theme.of(
                              context,
                            ).colorScheme.primary.withOpacity(0.8),
                          ],
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Iconsax.flag5,
                          size: 48,
                          color: Colors.white70,
                        ),
                      ),
                    ),

                // Subtle gradient overlay for better text readability
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.5),
                      ],
                      stops: const [0.7, 1.0],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      actions: [
        Consumer<CTFProvider>(
          builder: (context, ctfProvider, child) {
            // We need to find the most up-to-date version of this event in the provider
            final currentEvent = ctfProvider.events.firstWhere(
              (e) => e.id == widget.event.id,
              orElse: () => widget.event,
            );
            final isBookmarked = currentEvent.isBookmarked;

            return IconButton(
              icon: Icon(
                isBookmarked ? Iconsax.bookmark_25 : Iconsax.bookmark,
                color: Colors.white,
              ),
              onPressed: _toggleBookmark,
              tooltip:
                  isBookmarked ? 'Remove from bookmarks' : 'Add to bookmarks',
            );
          },
        ),
        IconButton(
          icon: Icon(
            _isReminderSet ? Iconsax.notification5 : Iconsax.notification,
            color: Colors.white,
          ),
          onPressed: _toggleReminder,
          tooltip: _isReminderSet ? 'Remove reminder' : 'Set reminder',
        ),
        IconButton(
          icon: const Icon(Iconsax.calendar, color: Colors.white),
          onPressed: _addToCalendar,
          tooltip: 'Add to calendar',
        ),
      ],
    );
  }

  Widget _buildEventDetails() {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Event status and countdown - appears first
          _buildAnimatedSection(delay: 0.0, child: _buildEventStatus()),

          const SizedBox(height: 32),

          // Event date and time - second
          _buildAnimatedSection(
            delay: 0.1,
            child: _buildInfoRow(
              icon: Iconsax.calendar,
              title: 'Event Schedule',
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Starts: ${DateTimeUtils.formatDateTime(widget.event.startTime)}',
                    style: AppTheme.bodyMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Ends: ${DateTimeUtils.formatDateTime(widget.event.endTime)}',
                    style: AppTheme.bodyMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Duration: ${DateTimeUtils.formatDurationExtended(widget.event.duration)}',
                    style: AppTheme.bodyMedium.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Event format and weight - third
          _buildAnimatedSection(
            delay: 0.2,
            child: _buildInfoRow(
              icon: Iconsax.category,
              title: 'Competition Details',
              content: Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: theme.colorScheme.primary.withOpacity(0.2),
                      ),
                    ),
                    child: Text(
                      widget.event.format,
                      style: AppTheme.bodyMedium.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (widget.event.weight > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: theme.colorScheme.secondary.withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Iconsax.star,
                            size: 14,
                            color: theme.colorScheme.secondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${widget.event.weight} pts',
                            style: AppTheme.bodyMedium.copyWith(
                              color: theme.colorScheme.secondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Event location - fourth
          _buildAnimatedSection(
            delay: 0.3,
            child: _buildInfoRow(
              icon: Iconsax.location,
              title: 'Location',
              content: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color:
                      widget.event.isOnsite
                          ? theme.colorScheme.tertiary.withOpacity(0.1)
                          : theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      widget.event.isOnsite ? Iconsax.building : Iconsax.global,
                      size: 16,
                      color:
                          widget.event.isOnsite
                              ? theme.colorScheme.tertiary
                              : theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      widget.event.isOnsite ? 'On-site' : 'Online',
                      style: AppTheme.bodyMedium.copyWith(
                        color:
                            widget.event.isOnsite
                                ? theme.colorScheme.tertiary
                                : theme.colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Event organizers - fifth (if present)
          if (widget.event.organizers.isNotEmpty)
            _buildAnimatedSection(
              delay: 0.4,
              child: _buildInfoRow(
                icon: Iconsax.people,
                title: 'Organizers',
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children:
                      widget.event.organizers.map((organizer) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest
                                  .withOpacity(0.5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Iconsax.user,
                                  size: 16,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    organizer.country != null
                                        ? '${organizer.name} (${organizer.country})'
                                        : organizer.name,
                                    style: AppTheme.bodyMedium.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                    softWrap: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                ),
              ),
            ),

          if (widget.event.organizers.isNotEmpty) const SizedBox(height: 24),

          // Event tags - sixth (if present)
          if (widget.event.tags.isNotEmpty)
            _buildAnimatedSection(
              delay: widget.event.organizers.isNotEmpty ? 0.5 : 0.4,
              child: _buildInfoRow(
                icon: Iconsax.tag,
                title: 'Tags',
                content: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children:
                      widget.event.tags.map((tag) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest
                                .withOpacity(0.7),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            tag,
                            style: AppTheme.bodySmall.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        );
                      }).toList(),
                ),
              ),
            ),

          if (widget.event.tags.isNotEmpty) const SizedBox(height: 24),

          // Event description - last
          _buildAnimatedSection(
            delay:
                widget.event.organizers.isNotEmpty &&
                        widget.event.tags.isNotEmpty
                    ? 0.6
                    : widget.event.organizers.isNotEmpty ||
                        widget.event.tags.isNotEmpty
                    ? 0.5
                    : 0.4,
            child: _buildInfoRow(
              icon: Iconsax.document_text,
              title: 'Description',
              content: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.colorScheme.outline.withOpacity(0.2),
                  ),
                ),
                child: Text(
                  widget.event.description.isNotEmpty
                      ? widget.event.description
                      : 'No description available for this event.',
                  style: AppTheme.bodyMedium.copyWith(height: 1.5),
                ),
              ),
            ),
          ),

          const SizedBox(height: 100), // Extra space for bottom bar
        ],
      ),
    );
  }

  Widget _buildEventStatus() {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final isOngoing =
        widget.event.startTime.isBefore(now) &&
        widget.event.endTime.isAfter(now);
    final isUpcoming = widget.event.startTime.isAfter(now);

    Color statusColor;
    String statusText;
    String timeText;
    IconData statusIcon;

    if (isOngoing) {
      statusColor = AppTheme.successColor;
      statusText = "Live Now";
      timeText = "Ends ${DateTimeUtils.getRelativeTime(widget.event.endTime)}";
      statusIcon = Iconsax.play;
    } else if (isUpcoming) {
      statusColor = AppTheme.infoColor;
      statusText = "Upcoming";
      timeText =
          "Starts ${DateTimeUtils.getRelativeTime(widget.event.startTime)}";
      statusIcon = Iconsax.clock;
    } else {
      statusColor = AppTheme.subtitleColor;
      statusText = "Event Ended";
      timeText = "Ended ${DateTimeUtils.getRelativeTime(widget.event.endTime)}";
      statusIcon = Iconsax.tick_circle;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withOpacity(0.2), width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(statusIcon, color: statusColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusText,
                  style: AppTheme.titleMedium.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  timeText,
                  style: AppTheme.bodyMedium.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ),
          if (isUpcoming || isOngoing)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isUpcoming
                    ? DateTimeUtils.getCountdown(widget.event.startTime)
                    : DateTimeUtils.getCountdown(widget.event.endTime),
                style: AppTheme.labelLarge.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    required Widget content,
  }) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: theme.colorScheme.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: AppTheme.titleSmall.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Padding(padding: const EdgeInsets.only(left: 8), child: content),
      ],
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  if (widget.event.url.isNotEmpty) {
                    _launchURL(widget.event.url);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('No registration URL available'),
                      ),
                    );
                  }
                },
                icon: const Icon(Iconsax.login, size: 20),
                label: const Text(
                  'Register',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  if (widget.event.ctfTimeUrl.isNotEmpty) {
                    _launchURL(widget.event.ctfTimeUrl);
                  } else {
                    _launchURL('https://ctftime.org/event/${widget.event.id}');
                  }
                },
                icon: const Icon(Iconsax.global, size: 20),
                label: const Text(
                  'CTFtime',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
