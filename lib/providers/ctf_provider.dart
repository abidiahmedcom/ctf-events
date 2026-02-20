import 'package:flutter/foundation.dart';
import '../models/ctf_event.dart';
import '../services/ctf_service.dart';
import '../services/connectivity_service.dart';

enum LoadingStatus { initial, loading, loaded, error }

enum FilterType { all, upcoming, past, bookmarked }

class CTFProvider with ChangeNotifier {
  final CTFService _ctfService = CTFService();
  final ConnectivityService _connectivityService = ConnectivityService();

  List<CTFEvent> _events = [];
  List<CTFEvent> _filteredEvents = [];
  String _searchQuery = '';
  String _errorMessage = '';
  LoadingStatus _status = LoadingStatus.initial;
  FilterType _currentFilter = FilterType.upcoming;
  DateTime? _startDate;
  DateTime? _endDate;
  String? _formatFilter;
  String? _statusFilter;
  bool _eventsLoaded = false;
  DateTime? _lastRefreshTime;
  bool? _isOnsiteFilter;
  bool _isRefreshing = false;
  bool _isOfflineWithNoCache = false;

  // Getters
  List<CTFEvent> get events => _events;
  List<CTFEvent> get filteredEvents => _filteredEvents;
  String get errorMessage => _errorMessage;
  LoadingStatus get status => _status;
  FilterType get currentFilter => _currentFilter;
  String get searchQuery => _searchQuery;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  String? get formatFilter => _formatFilter;
  String? get statusFilter => _statusFilter;
  bool get eventsLoaded => _eventsLoaded;
  DateTime? get lastRefreshTime => _lastRefreshTime;
  bool? get isOnsiteFilter => _isOnsiteFilter;
  bool get isRefreshing => _isRefreshing;
  bool get isOfflineWithNoCache => _isOfflineWithNoCache;

  // Initialize the provider
  Future<void> initialize() async {
    await _connectivityService.initialize();

    // Only fetch events once during initialization
    if (!_eventsLoaded) {
      await fetchEvents();
      _eventsLoaded = true;
    }

    // Only listen for connectivity restoration, not continuous updates
    _connectivityService.connectionStatus.listen((isConnected) {
      if (isConnected && _status == LoadingStatus.error) {
        // Only refresh data when connection is restored after an error
        fetchEvents();
      }
    });
  }

  // Fetch events from API or cache
  Future<void> fetchEvents() async {
    _status = LoadingStatus.loading;
    _errorMessage = '';
    _isOfflineWithNoCache = false;
    notifyListeners();

    try {
      bool isConnected = await _connectivityService.isConnected();
      print('CTF Provider: isConnected = $isConnected'); // Debug log

      if (isConnected) {
        // Fetch from API if connected
        _events = await _ctfService.getUpcomingEvents();
        // Cache events for offline use
        await _connectivityService.cacheEvents(_events);
        _lastRefreshTime = DateTime.now();
        _isOfflineWithNoCache = false;
      } else {
        // Use cached events if offline
        _events = await _connectivityService.getCachedEvents();
        print(
          'CTF Provider: Offline - cached events count = ${_events.length}',
        ); // Debug log
        if (_events.isEmpty) {
          _errorMessage = 'No internet connection and no cached data available';
          _isOfflineWithNoCache = true;
          _status = LoadingStatus.error;
          print(
            'CTF Provider: Setting status to error due to no cache',
          ); // Debug log
        } else {
          _isOfflineWithNoCache = false;
          print('CTF Provider: Using cached events'); // Debug log
        }
      }

      // Apply current filters
      _applyFilters();

      if (_status != LoadingStatus.error) {
        _status = LoadingStatus.loaded;
      }
    } catch (e) {
      _errorMessage = 'Error loading events: $e';
      _status = LoadingStatus.error;

      // Try to load from cache if API fails
      _events = await _connectivityService.getCachedEvents();
      if (_events.isNotEmpty) {
        _applyFilters();
        _status = LoadingStatus.loaded;
        _isOfflineWithNoCache = false;
      } else {
        _isOfflineWithNoCache = true;
      }
    }

    notifyListeners();
  }

  // Toggle bookmark status for an event
  Future<void> toggleBookmark(CTFEvent event) async {
    try {
      final isBookmarked = await _ctfService.toggleBookmark(event.id);

      // Update event in lists
      final index = _events.indexWhere((e) => e.id == event.id);
      if (index != -1) {
        _events[index] = event.copyWith(isBookmarked: isBookmarked);
      }

      final filteredIndex = _filteredEvents.indexWhere((e) => e.id == event.id);
      if (filteredIndex != -1) {
        _filteredEvents[filteredIndex] = event.copyWith(
          isBookmarked: isBookmarked,
        );
      }

      // Reapply filters if we're in bookmarked filter
      if (_currentFilter == FilterType.bookmarked) {
        _applyFilters();
      }

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error toggling bookmark: $e';
      notifyListeners();
    }
  }

  // Search events
  Future<void> searchEvents(String query) async {
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  // Set filter type
  void setFilterType(FilterType filterType) {
    _currentFilter = filterType;
    _applyFilters();
    notifyListeners();
  }

  // Set date filters
  void setDateFilter(DateTime? start, DateTime? end) {
    _startDate = start;
    _endDate = end;
    _applyFilters();
    notifyListeners();
  }

  // Set format filter
  void setFormatFilter(String? format) {
    _formatFilter = format;
    _applyFilters();
    notifyListeners();
  }

  // Set status filter
  void setStatusFilter(String? status) {
    _statusFilter = status;
    _applyFilters();
    notifyListeners();
  }

  // Set onsite/online filter
  void setIsOnsiteFilter(bool? isOnsite) {
    _isOnsiteFilter = isOnsite;
    _applyFilters();
    notifyListeners();
  }

  // Clear all filters
  void clearFilters() {
    _searchQuery = '';
    _startDate = null;
    _endDate = null;
    _formatFilter = null;
    _statusFilter = null;
    _isOnsiteFilter = null;
    _currentFilter = FilterType.upcoming;
    _applyFilters();
    notifyListeners();
  }

  // Apply all current filters
  void _applyFilters() {
    // Start with all events
    _filteredEvents = List.from(_events);

    // Apply filter type
    switch (_currentFilter) {
      case FilterType.upcoming:
        final now = DateTime.now();
        _filteredEvents =
            _filteredEvents
                .where(
                  (event) =>
                      event.startTime.isAfter(now) ||
                      (event.startTime.isBefore(now) &&
                          event.endTime.isAfter(now)),
                )
                .toList();
        break;
      case FilterType.past:
        final now = DateTime.now();
        _filteredEvents =
            _filteredEvents
                .where((event) => event.endTime.isBefore(now))
                .toList();
        break;
      case FilterType.bookmarked:
        _filteredEvents =
            _filteredEvents.where((event) => event.isBookmarked).toList();
        break;
      case FilterType.all:
        // No filtering needed
        break;
    }

    // Apply onsite/online filter
    if (_isOnsiteFilter != null) {
      _filteredEvents =
          _filteredEvents
              .where((event) => event.isOnsite == _isOnsiteFilter)
              .toList();
    }

    // Apply date filters
    if (_startDate != null) {
      _filteredEvents =
          _filteredEvents
              .where(
                (event) =>
                    event.startTime.isAfter(_startDate!) ||
                    event.startTime.isAtSameMomentAs(_startDate!),
              )
              .toList();
    }

    if (_endDate != null) {
      _filteredEvents =
          _filteredEvents
              .where(
                (event) =>
                    event.startTime.isBefore(_endDate!) ||
                    event.startTime.isAtSameMomentAs(_endDate!),
              )
              .toList();
    }

    // Apply format filter
    if (_formatFilter != null && _formatFilter!.isNotEmpty) {
      _filteredEvents =
          _filteredEvents
              .where(
                (event) =>
                    event.format.toLowerCase() == _formatFilter!.toLowerCase(),
              )
              .toList();
    }

    // Apply status filter
    if (_statusFilter != null && _statusFilter!.isNotEmpty) {
      final now = DateTime.now();
      switch (_statusFilter) {
        case 'Live Now':
          _filteredEvents =
              _filteredEvents
                  .where(
                    (event) =>
                        event.startTime.isBefore(now) &&
                        event.endTime.isAfter(now),
                  )
                  .toList();
          break;
        case 'Upcoming':
          _filteredEvents =
              _filteredEvents
                  .where((event) => event.startTime.isAfter(now))
                  .toList();
          break;
        case 'Ended':
          _filteredEvents =
              _filteredEvents
                  .where((event) => event.endTime.isBefore(now))
                  .toList();
          break;
      }
    }

    // Apply search query
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      _filteredEvents =
          _filteredEvents
              .where(
                (event) =>
                    event.title.toLowerCase().contains(query) ||
                    event.description.toLowerCase().contains(query) ||
                    event.organizers.any(
                      (org) => org.name.toLowerCase().contains(query),
                    ),
              )
              .toList();
    }

    // Sort by start date (upcoming first)
    _filteredEvents.sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  // Get event by ID
  Future<CTFEvent?> getEventById(int id) async {
    try {
      // First check if it's in our local list
      final localEvent = _events.firstWhere(
        (event) => event.id == id,
        orElse:
            () => CTFEvent(
              id: 0,
              title: '',
              description: '',
              url: '',
              logoUrl: '',
              format: '',
              ctfTimeUrl: '',
              isOnsite: false,
              isVotingEnabled: false,
              isPublic: true,
              startTime: DateTime.now(),
              endTime: DateTime.now(),
              duration: 0,
              weight: 0,
              tags: [],
              organizers: [],
              restrictions: [],
            ),
      );

      if (localEvent.id != 0) {
        return localEvent;
      }

      // If not found locally, fetch from API
      return await _ctfService.getEventById(id);
    } catch (e) {
      _errorMessage = 'Error fetching event details: $e';
      notifyListeners();
      return null;
    }
  }

  // Refresh events
  Future<void> refreshEvents() async {
    _isRefreshing = true;
    _status = LoadingStatus.loading;
    _errorMessage = '';
    notifyListeners();

    try {
      bool isConnected = await _connectivityService.isConnected();

      if (isConnected) {
        // Always fetch fresh data from API during refresh
        _events = await _ctfService.getUpcomingEvents();
        // Cache events for offline use
        await _connectivityService.cacheEvents(_events);
        _lastRefreshTime = DateTime.now();
      } else {
        // Use cached events if offline
        _events = await _connectivityService.getCachedEvents();
        if (_events.isEmpty) {
          _errorMessage = 'No internet connection and no cached data available';
        }
      }

      // Apply current filters
      _applyFilters();

      _status = LoadingStatus.loaded;
    } catch (e) {
      _errorMessage = 'Error refreshing events: $e';
      _status = LoadingStatus.error;

      // Try to load from cache if API fails
      _events = await _connectivityService.getCachedEvents();
      if (_events.isNotEmpty) {
        _applyFilters();
        _status = LoadingStatus.loaded;
      }
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  // Check if events need refreshing
  bool needsRefresh() {
    if (_status == LoadingStatus.error) return true;
    if (_lastRefreshTime == null) return true;
    return DateTime.now().difference(_lastRefreshTime!).inMinutes > 15;
  }
}
