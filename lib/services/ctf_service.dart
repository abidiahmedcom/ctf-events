import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ctf_event.dart';

class CTFService {
  static const String _baseUrl = 'https://ctftime.org/api/v1';
  static const String _eventsEndpoint = '/events';
  static const String _bookmarkedEventsKey = 'bookmarked_events';

  // Helper function to sanitize image URLs
  String _sanitizeImageUrl(dynamic logoUrl) {
    if (logoUrl == null) return '';

    String url = logoUrl.toString().trim();

    // If empty, return empty string
    if (url.isEmpty) return '';

    // Check if URL is valid
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      // Try to fix the URL by adding https://
      if (url.startsWith('//')) {
        url = 'https:$url';
      } else {
        url = 'https://$url';
      }
    }

    return url;
  }

  /// Fetches upcoming CTF events from the CTFtime API
  Future<List<CTFEvent>> fetchEvents({
    int limit = 100,
    int? start,
    int? end,
  }) async {
    try {
      // Check for internet connectivity
      final connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult == ConnectivityResult.none) {
        throw Exception('No internet connection');
      }

      // Build URL with optional parameters
      String url = '$_baseUrl$_eventsEndpoint/?limit=$limit';
      if (start != null) url += '&start=$start';
      if (end != null) url += '&finish=$end';

      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'CTF Events App'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> eventsJson = json.decode(response.body);
        final List<CTFEvent> events = [];
        final bookmarkedIds = await _getBookmarkedEventIds();

        for (var eventJson in eventsJson) {
          try {
            final event = CTFEvent.fromJson(eventJson);
            final bool isBookmarked = bookmarkedIds.contains(event.id);
            events.add(event.copyWith(isBookmarked: isBookmarked));
          } catch (e) {
            // Silently skip events that can't be parsed
          }
        }

        return events;
      } else {
        throw Exception('Failed to load events: ${response.statusCode}');
      }
    } on SocketException catch (e) {
      throw Exception('No internet connection: $e');
    } catch (e) {
      throw Exception('Error fetching events: $e');
    }
  }

  /// Toggles the bookmark status of an event
  Future<bool> toggleBookmark(int eventId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bookmarkedIds = await _getBookmarkedEventIds();

      final bool isCurrentlyBookmarked = bookmarkedIds.contains(eventId);

      if (isCurrentlyBookmarked) {
        bookmarkedIds.remove(eventId);
      } else {
        bookmarkedIds.add(eventId);
      }

      await prefs.setStringList(
        _bookmarkedEventsKey,
        bookmarkedIds.map((id) => id.toString()).toList(),
      );

      return !isCurrentlyBookmarked;
    } catch (e) {
      throw Exception('Error toggling bookmark: $e');
    }
  }

  /// Gets the list of bookmarked event IDs
  Future<Set<int>> _getBookmarkedEventIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bookmarkedIdsStrings =
          prefs.getStringList(_bookmarkedEventsKey) ?? [];

      return bookmarkedIdsStrings
          .map((idString) => int.tryParse(idString))
          .where((id) => id != null)
          .map((id) => id!)
          .toSet();
    } catch (e) {
      return {};
    }
  }

  /// Gets the minimum of two integers
  int min(int a, int b) {
    return a < b ? a : b;
  }

  // Fetch upcoming events
  Future<List<CTFEvent>> getUpcomingEvents({int limit = 100}) async {
    try {
      // Get current year
      final now = DateTime.now();

      // CTFtime API requires a start and end parameter
      final start =
          now.subtract(const Duration(days: 30)).millisecondsSinceEpoch ~/ 1000;
      final end =
          now.add(const Duration(days: 365)).millisecondsSinceEpoch ~/ 1000;

      final url =
          '$_baseUrl$_eventsEndpoint/?limit=$limit&start=$start&finish=$end';

      // Add cache-busting parameter to ensure fresh data
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final finalUrl = '$url&_t=$timestamp';

      final response = await http.get(
        Uri.parse(finalUrl),
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
          'Accept': 'application/json',
          'Cache-Control': 'no-cache, no-store, must-revalidate',
          'Pragma': 'no-cache',
          'Expires': '0',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> eventsJson = json.decode(response.body);
        final List<CTFEvent> events = [];
        final bookmarkedIds = await _getBookmarkedEventIds();

        for (var eventJson in eventsJson) {
          try {
            // Sanitize the logo URL before creating the event
            if (eventJson.containsKey('logo')) {
              eventJson['logo'] = _sanitizeImageUrl(eventJson['logo']);
            }

            final event = CTFEvent.fromJson(eventJson);
            // Check if the event is bookmarked
            final isBookmarked = bookmarkedIds.contains(event.id);
            events.add(event.copyWith(isBookmarked: isBookmarked));
          } catch (e) {
            // Silently skip events that can't be parsed
          }
        }

        return events;
      } else {
        throw Exception('Failed to load events: ${response.statusCode}');
      }
    } on SocketException catch (e) {
      throw Exception('No internet connection: $e');
    } catch (e) {
      throw Exception('Error fetching events: $e');
    }
  }

  // Get event details by ID
  Future<CTFEvent> getEventById(int id) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl$_eventsEndpoint/$id/'),
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final eventJson = json.decode(response.body);

        // Sanitize the logo URL before creating the event
        if (eventJson.containsKey('logo')) {
          eventJson['logo'] = _sanitizeImageUrl(eventJson['logo']);
        }

        final event = CTFEvent.fromJson(eventJson);
        final bookmarkedIds = await _getBookmarkedEventIds();
        final isBookmarked = bookmarkedIds.contains(event.id);
        return event.copyWith(isBookmarked: isBookmarked);
      } else {
        throw Exception('Failed to load event details: ${response.statusCode}');
      }
    } on SocketException {
      throw Exception('No internet connection');
    } catch (e) {
      throw Exception('Error fetching event details: $e');
    }
  }

  // Get all bookmarked events
  Future<List<CTFEvent>> getBookmarkedEvents() async {
    try {
      final bookmarkedIds = await _getBookmarkedEventIds();
      final List<CTFEvent> bookmarkedEvents = [];

      // If there are no bookmarked events, return empty list
      if (bookmarkedIds.isEmpty) {
        return [];
      }

      // Fetch all events and filter bookmarked ones
      final allEvents = await getUpcomingEvents();
      for (var event in allEvents) {
        if (bookmarkedIds.contains(event.id)) {
          bookmarkedEvents.add(event.copyWith(isBookmarked: true));
        }
      }

      return bookmarkedEvents;
    } catch (e) {
      throw Exception('Error fetching bookmarked events: $e');
    }
  }

  // Search events by query
  Future<List<CTFEvent>> searchEvents(String query) async {
    try {
      final allEvents = await getUpcomingEvents();
      if (query.isEmpty) {
        return allEvents;
      }

      final queryLower = query.toLowerCase();
      return allEvents.where((event) {
        return event.title.toLowerCase().contains(queryLower) ||
            event.description.toLowerCase().contains(queryLower) ||
            event.format.toLowerCase().contains(queryLower) ||
            event.organizers.any(
              (org) => org.name.toLowerCase().contains(queryLower),
            );
      }).toList();
    } catch (e) {
      throw Exception('Error searching events: $e');
    }
  }

  // Filter events by criteria
  Future<List<CTFEvent>> filterEvents({
    DateTime? startDate,
    DateTime? endDate,
    String? format,
    bool? onlyBookmarked,
  }) async {
    try {
      List<CTFEvent> events;

      if (onlyBookmarked == true) {
        events = await getBookmarkedEvents();
      } else {
        events = await getUpcomingEvents();
      }

      return events.where((event) {
        bool matchesStartDate = true;
        bool matchesEndDate = true;
        bool matchesFormat = true;

        if (startDate != null) {
          matchesStartDate =
              event.startTime.isAfter(startDate) ||
              event.startTime.isAtSameMomentAs(startDate);
        }

        if (endDate != null) {
          matchesEndDate =
              event.startTime.isBefore(endDate) ||
              event.startTime.isAtSameMomentAs(endDate);
        }

        if (format != null && format.isNotEmpty) {
          matchesFormat = event.format.toLowerCase() == format.toLowerCase();
        }

        return matchesStartDate && matchesEndDate && matchesFormat;
      }).toList();
    } catch (e) {
      throw Exception('Error filtering events: $e');
    }
  }
}
