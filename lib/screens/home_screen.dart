import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:iconsax/iconsax.dart';
import '../providers/ctf_provider.dart';
import '../widgets/event_card.dart';
import '../widgets/shimmer_widgets.dart';
import '../widgets/filter_bottom_sheet.dart';
import '../widgets/connectivity_bubble.dart';
import '../theme/app_theme.dart';
import '../services/ad_service.dart';
import '../providers/premium_provider.dart';
import '../utils/route_transitions.dart';
import 'event_details_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _wasInactive = false;
  CTFProvider? _ctfProvider;
  bool _isInitialized = false;
  int _lastEventCount = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _ctfProvider = Provider.of<CTFProvider>(context, listen: false);
      _isInitialized = true;
      _lastEventCount = _ctfProvider?.events.length ?? 0;

      // Initialize CTF provider and schedule the reset and fetch for the next frame
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (mounted && _ctfProvider != null) {
          // Initialize the CTF provider first
          await _ctfProvider!.initialize();

          // Then perform additional operations
          _searchController.clear();
          _ctfProvider!.searchEvents('');
        }
      });
    } else {
      // Check if event count has changed
      final currentCount = _ctfProvider?.events.length ?? 0;
      if (currentCount != _lastEventCount) {
        _lastEventCount = currentCount;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _ctfProvider?.fetchEvents();
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _scrollController.removeListener(_onScroll);
    _searchController.dispose();
    _scrollController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      _wasInactive = true;
    } else if (state == AppLifecycleState.resumed && _wasInactive) {
      _wasInactive = false;
      if (mounted) {
        final currentCount = _ctfProvider?.events.length ?? 0;
        if (currentCount != _lastEventCount) {
          _lastEventCount = currentCount;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _searchController.clear();
              _ctfProvider?.searchEvents('');
              _ctfProvider?.fetchEvents();
            }
          });
        }
      }
    }
  }

  void _onScroll() {
    // Scroll listener can be used for other features if needed
  }

  void _onSearchChanged() {
    if (!mounted) return;
    _ctfProvider?.searchEvents(_searchController.text);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(body: _buildBody());
  }

  Widget _buildBody() {
    return Stack(
      children: [
        GestureDetector(
          onTap: () {
            // Unfocus the search bar when tapping anywhere else on the screen
            FocusScope.of(context).unfocus();
          },
          child: Consumer<CTFProvider>(
            builder: (context, ctfProvider, child) {
              return _buildEventsList(ctfProvider);
            },
          ),
        ),
        // Connectivity bubble overlay
        ConnectivityBubble(
          onRetry: () {
            // Retry fetching events when user taps retry
            final ctfProvider = Provider.of<CTFProvider>(
              context,
              listen: false,
            );
            ctfProvider.fetchEvents();
          },
        ),
      ],
    );
  }

  Widget _buildAppBar(CTFProvider ctfProvider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(color: Colors.transparent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tappable area above search bar
          GestureDetector(
            onTap: () {
              FocusScope.of(context).unfocus();
            },
            child: Container(height: 8, color: Colors.transparent),
          ),
          // Search bar
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search CTF events...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_searchController.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                        },
                      ),
                    IconButton(
                      icon: const Icon(Icons.filter_list),
                      onPressed: () {
                        FocusScope.of(context).unfocus();
                        FilterBottomSheet.show(context);
                      },
                      tooltip: 'Filter events',
                    ),
                  ],
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 16,
                ),
              ),
            ),
          ),
          // Tappable area below search bar
          GestureDetector(
            onTap: () {
              FocusScope.of(context).unfocus();
            },
            child: Container(height: 8, color: Colors.transparent),
          ),
        ],
      ),
    );
  }

  Widget _buildEventsList(CTFProvider ctfProvider) {
    // Get reference to premium provider and ad service
    final premiumProvider = Provider.of<PremiumProvider>(
      context,
      listen: false,
    );
    final adService = AdService();
    final bool isPremium = premiumProvider.isPremium;

    if (ctfProvider.status == LoadingStatus.initial) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ctfProvider.fetchEvents();
        }
      });
      return RefreshIndicator(
        onRefresh: () => ctfProvider.refreshEvents(),
        child: ListView.builder(
          controller: _scrollController,
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top,
            bottom: 80,
          ),
          // Optimized caching settings for shimmer loading
          addAutomaticKeepAlives: false,
          addRepaintBoundaries: true,
          cacheExtent: 400,
          itemCount: 1 + 6, // Search bar + 6 shimmer cards
          itemBuilder: (context, index) {
            if (index == 0) {
              return _buildAppBar(ctfProvider);
            }
            return ShimmerWidgets.eventCardShimmer(context);
          },
        ),
      );
    }

    switch (ctfProvider.status) {
      case LoadingStatus.loading:
        // Show shimmer during pull-to-refresh
        if (ctfProvider.isRefreshing) {
          return RefreshIndicator(
            onRefresh: () => ctfProvider.refreshEvents(),
            child: ListView.builder(
              controller: _scrollController,
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top,
                bottom: 80,
              ),
              // Optimized caching settings for shimmer loading
              addAutomaticKeepAlives: false,
              addRepaintBoundaries: true,
              cacheExtent: 400,
              itemCount: 1 + 8, // Search bar + 8 shimmer cards
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _buildAppBar(ctfProvider);
                }
                return ShimmerWidgets.eventCardShimmer(context);
              },
            ),
          );
        }

        // If we already have events, show them while loading (background loading scenario)
        if (ctfProvider.events.isNotEmpty) {
          return RefreshIndicator(
            onRefresh: () => ctfProvider.refreshEvents(),
            child: ListView.builder(
              controller: _scrollController,
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top,
                bottom: 80,
              ),
              // Optimized caching settings
              addAutomaticKeepAlives: false,
              addRepaintBoundaries: true,
              cacheExtent: 600, // Cache widgets 600px beyond visible area
              itemCount:
                  1 + // Search bar
                  ctfProvider.filteredEvents.length +
                  (isPremium
                      ? 0
                      : _calculateAdInsertions(
                        ctfProvider.filteredEvents.length,
                      )),
              itemBuilder: (context, index) {
                // First item is the search bar
                if (index == 0) {
                  return _buildAppBar(ctfProvider);
                }

                // Adjust index for event items
                final adjustedIndex = index - 1;

                // Calculate actual event index based on ad insertions
                final int eventIndex = _getAdjustedEventIndex(
                  adjustedIndex,
                  isPremium,
                );

                // Show ad at the right positions
                if (!isPremium && _shouldShowAdAt(adjustedIndex)) {
                  // Show a native ad card
                  return _buildNativeAdCard();
                }

                // Show event at adjusted index
                final event = ctfProvider.filteredEvents[eventIndex];
                return EventCard(
                  event: event,
                  onTap: () async {
                    // Show interstitial ad before navigating (for free users)
                    // Don't await to prevent blocking navigation
                    if (!isPremium && adjustedIndex % 5 == 0) {
                      // Show ad without blocking navigation
                      adService.showInterstitialAd().then((_) {
                        // Ad shown or failed, but navigation continues
                      });
                    }

                    // Navigate immediately - don't wait for ad
                    Navigator.push(
                      context,
                      RouteTransitions.eventDetailsTransition(
                        EventDetailsScreen(event: event),
                      ),
                    );
                  },
                  onBookmarkTap: () {
                    // Show interstitial ad for non-premium users when they bookmark
                    if (!isPremium) {
                      adService.showInterstitialAd(forceShow: true);
                    }
                    // Then toggle the bookmark
                    ctfProvider.toggleBookmark(event);
                  },
                );
              },
            ),
          );
        }

        // Only show shimmer if we have no events yet (true initial loading)
        return RefreshIndicator(
          onRefresh: () => ctfProvider.refreshEvents(),
          child: ListView.builder(
            controller: _scrollController,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top,
              bottom: 80,
            ),
            // Optimized caching settings for shimmer loading
            addAutomaticKeepAlives: false,
            addRepaintBoundaries: true,
            cacheExtent: 400,
            itemCount: 1 + 6, // Search bar + 6 shimmer cards
            itemBuilder: (context, index) {
              if (index == 0) {
                return _buildAppBar(ctfProvider);
              }
              return ShimmerWidgets.eventCardShimmer(context);
            },
          ),
        );

      case LoadingStatus.error:
        return RefreshIndicator(
          onRefresh: () => ctfProvider.refreshEvents(),
          child: ListView(
            controller: _scrollController,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top,
              bottom: 80,
            ),
            children: [
              _buildAppBar(ctfProvider),
              SizedBox(height: MediaQuery.of(context).size.height * 0.3),
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Iconsax.warning_2,
                      size: 48,
                      color: AppTheme.errorColor,
                    ),
                    const SizedBox(height: 16),
                    Text('Error loading events', style: AppTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(
                      ctfProvider.errorMessage,
                      style: AppTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => ctfProvider.fetchEvents(),
                          icon: const Icon(Iconsax.refresh, size: 18),
                          label: const Text('Retry'),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton.icon(
                          onPressed: () => ctfProvider.refreshEvents(),
                          icon: const Icon(Iconsax.refresh_circle, size: 18),
                          label: const Text('Refresh'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

      case LoadingStatus.loaded:
        if (ctfProvider.filteredEvents.isEmpty) {
          // Check if this is due to offline with no cache vs normal filtering
          if (ctfProvider.isOfflineWithNoCache) {
            // This case should be handled by LoadingStatus.error,
            // but if we end up here, redirect to error handling
            return RefreshIndicator(
              onRefresh: () => ctfProvider.refreshEvents(),
              child: ListView(
                controller: _scrollController,
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top,
                  bottom: 80,
                ),
                children: [
                  _buildAppBar(ctfProvider),
                  SizedBox(height: MediaQuery.of(context).size.height * 0.3),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Iconsax.wifi_square,
                          size: 48,
                          color: AppTheme.errorColor,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No Internet Connection',
                          style: AppTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Please check your internet connection and try again',
                          style: AppTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => ctfProvider.fetchEvents(),
                          icon: const Icon(Iconsax.refresh, size: 18),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          // Normal "no events found" case due to filtering
          return RefreshIndicator(
            onRefresh: () => ctfProvider.refreshEvents(),
            child: ListView(
              controller: _scrollController,
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top,
                bottom: 80,
              ),
              children: [
                _buildAppBar(ctfProvider),
                SizedBox(height: MediaQuery.of(context).size.height * 0.3),
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Iconsax.search_status,
                        size: 48,
                        color: AppTheme.subtitleColor,
                      ),
                      const SizedBox(height: 16),
                      Text('No events found', style: AppTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(
                        'Try adjusting your filters or search query',
                        style: AppTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => ctfProvider.clearFilters(),
                        icon: const Icon(Iconsax.trash, size: 18),
                        label: const Text('Clear Filters'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => ctfProvider.refreshEvents(),
          child: ListView.builder(
            controller: _scrollController,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top,
              bottom: 80,
            ),
            // Optimized caching settings
            addAutomaticKeepAlives: false,
            addRepaintBoundaries: true,
            cacheExtent: 600, // Cache widgets 600px beyond visible area
            itemCount:
                1 + // Search bar
                ctfProvider.filteredEvents.length +
                (isPremium
                    ? 0
                    : _calculateAdInsertions(
                      ctfProvider.filteredEvents.length,
                    )),
            itemBuilder: (context, index) {
              // First item is the search bar
              if (index == 0) {
                return _buildAppBar(ctfProvider);
              }

              // Adjust index for event items
              final adjustedIndex = index - 1;

              // Calculate actual event index based on ad insertions
              final int eventIndex = _getAdjustedEventIndex(
                adjustedIndex,
                isPremium,
              );

              // Show ad at the right positions
              if (!isPremium && _shouldShowAdAt(adjustedIndex)) {
                // Show a native ad card
                return _buildNativeAdCard();
              }

              // Show event at adjusted index
              final event = ctfProvider.filteredEvents[eventIndex];
              return EventCard(
                event: event,
                onTap: () async {
                  // Show interstitial ad before navigating (for free users)
                  // Don't await to prevent blocking navigation
                  if (!isPremium && adjustedIndex % 5 == 0) {
                    // Show ad without blocking navigation
                    adService.showInterstitialAd().then((_) {
                      // Ad shown or failed, but navigation continues
                    });
                  }

                  // Navigate immediately - don't wait for ad
                  Navigator.push(
                    context,
                    RouteTransitions.eventDetailsTransition(
                      EventDetailsScreen(event: event),
                    ),
                  );
                },
                onBookmarkTap: () {
                  // Show interstitial ad for non-premium users when they bookmark
                  if (!isPremium) {
                    adService.showInterstitialAd(forceShow: true);
                  }
                  // Then toggle the bookmark
                  ctfProvider.toggleBookmark(event);
                },
              );
            },
          ),
        );

      case LoadingStatus.initial:
        return const Center(child: CircularProgressIndicator());
    }
  }

  // Calculate how many ads to insert based on the number of events
  int _calculateAdInsertions(int eventCount) {
    // Show an ad after every 4 events
    return eventCount ~/ 4;
  }

  // Check if an ad should be shown at this position
  bool _shouldShowAdAt(int index) {
    // Show an ad after every 4 events starting at position 4
    return index > 0 && (index + 1) % 5 == 0;
  }

  // Get the actual event index accounting for ad insertions
  int _getAdjustedEventIndex(int listIndex, bool isPremium) {
    if (isPremium) return listIndex;

    // Calculate how many ads appear before this position
    return listIndex - (listIndex ~/ 5);
  }

  // Build an attractive ad card that matches the app's design
  Widget _buildNativeAdCard() {
    final adService = AdService();
    final adWidget = adService.getNativeAdWidget();

    // If we can't get an ad widget, return a smaller placeholder
    if (adWidget == null) {
      return const SizedBox(height: 8);
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      // Use a container with padding to properly display the banner ad
      child: Container(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sponsored label
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  const Icon(
                    Icons.card_giftcard,
                    size: 14,
                    color: AppTheme.subtitleColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Sponsored',
                    style: AppTheme.bodySmall.copyWith(
                      color: AppTheme.subtitleColor,
                    ),
                  ),
                ],
              ),
            ),
            // Ad content - centered in card
            Center(child: adWidget),
          ],
        ),
      ),
    );
  }
}
