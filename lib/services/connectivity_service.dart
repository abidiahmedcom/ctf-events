import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/ctf_event.dart';

class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  final Connectivity _connectivity = Connectivity();
  final StreamController<bool> _connectionStatusController = StreamController<bool>.broadcast();
  
  Stream<bool> get connectionStatus => _connectionStatusController.stream;
  static const String _cachedEventsKey = 'cached_events';
  static const String _lastCacheTimeKey = 'last_cache_time';

  // Initialize the connectivity service
  Future<void> initialize() async {
    // Check initial connection status
    ConnectivityResult result = await _connectivity.checkConnectivity();
    _handleConnectivityChange(result);

    // Listen for connectivity changes
    _connectivity.onConnectivityChanged.listen(_handleConnectivityChange);
  }

  // Handle connectivity changes
  void _handleConnectivityChange(ConnectivityResult result) {
    bool isConnected = result != ConnectivityResult.none;
    _connectionStatusController.add(isConnected);
  }

  // Check if device is currently connected
  Future<bool> isConnected() async {
    ConnectivityResult result = await _connectivity.checkConnectivity();
    return result != ConnectivityResult.none;
  }

  // Cache events for offline access
  Future<void> cacheEvents(List<CTFEvent> events) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final eventsJson = events.map((event) => event.toJson()).toList();
      final eventsString = json.encode(eventsJson);
      
      await prefs.setString(_cachedEventsKey, eventsString);
      await prefs.setInt(_lastCacheTimeKey, DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      // Silently handle cache errors
    }
  }

  // Get cached events
  Future<List<CTFEvent>> getCachedEvents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final eventsString = prefs.getString(_cachedEventsKey);
      
      if (eventsString == null || eventsString.isEmpty) {
        return [];
      }
      
      final List<dynamic> eventsJson = json.decode(eventsString);
      return eventsJson
          .map((eventJson) => CTFEvent.fromJson(eventJson))
          .toList();
    } catch (e) {
      // Return empty list if there's an error retrieving cache
      return [];
    }
  }

  // Clear cached events
  Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cachedEventsKey);
      await prefs.remove(_lastCacheTimeKey);
    } catch (e) {
      // Silently handle cache errors
    }
  }

  // Dispose resources
  void dispose() {
    _connectionStatusController.close();
  }
} 