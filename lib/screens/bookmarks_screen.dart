import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/ctf_provider.dart';
import '../widgets/event_card.dart';
import '../widgets/shimmer_widgets.dart';
import '../utils/route_transitions.dart';
import 'event_details_screen.dart';

class BookmarksScreen extends StatefulWidget {
  final VoidCallback? onNavigateToEvents;

  const BookmarksScreen({super.key, this.onNavigateToEvents});

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  @override
  Widget build(BuildContext context) {
    return Consumer<CTFProvider>(
      builder: (context, ctfProvider, _) {
        // Bookmarks screen should only show shimmer if there are absolutely no events
        // and we're in the very initial state (app just started)
        final shouldShowShimmer =
            ctfProvider.events.isEmpty &&
            ctfProvider.status == LoadingStatus.initial;

        if (shouldShowShimmer) {
          return ShimmerWidgets.eventListShimmer(itemCount: 4);
        }

        final bookmarkedEvents =
            ctfProvider.events.where((event) => event.isBookmarked).toList();

        if (bookmarkedEvents.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.bookmark_border,
                    size: 64,
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withOpacity(0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No bookmarked events yet',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Bookmark CTF events you\'re interested in to find them quickly here.',
                    style: Theme.of(context).textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: widget.onNavigateToEvents,
                    icon: const Icon(Icons.event),
                    label: const Text('Browse Events'),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 16),
          // Optimized caching settings
          addAutomaticKeepAlives: false,
          addRepaintBoundaries: true,
          cacheExtent: 600, // Cache widgets 600px beyond visible area
          itemCount: bookmarkedEvents.length,
          itemBuilder: (context, index) {
            final event = bookmarkedEvents[index];
            return EventCard(
              event: event,
              onTap: () {
                Navigator.push(
                  context,
                  RouteTransitions.eventDetailsTransition(
                    EventDetailsScreen(event: event),
                  ),
                );
              },
              onBookmarkTap: () async {
                await ctfProvider.toggleBookmark(event);
                setState(() {});
              },
            );
          },
        );
      },
    );
  }
}
