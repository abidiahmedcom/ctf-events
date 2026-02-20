import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// UserProvider manages user-related data and preferences.
/// 
/// This provider handles user profile information and app preferences,
/// persisting them using SharedPreferences.
class UserProvider with ChangeNotifier {
  // Storage keys
  static const String _keyPrefix = 'user_';
  static const String _userNameKey = '${_keyPrefix}name';
  static const String _userEmailKey = '${_keyPrefix}email';
  static const String _notificationsEnabledKey = '${_keyPrefix}notifications_enabled';
  
  // User data
  String _userName = '';
  String _userEmail = '';
  bool _notificationsEnabled = true;
  
  // Getters
  String get userName => _userName;
  String get userEmail => _userEmail;
  bool get notificationsEnabled => _notificationsEnabled;
  
  /// Initializes the provider by loading data from SharedPreferences.
  /// 
  /// Should be called when the app starts.
  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      _userName = prefs.getString(_userNameKey) ?? '';
      _userEmail = prefs.getString(_userEmailKey) ?? '';
      _notificationsEnabled = prefs.getBool(_notificationsEnabledKey) ?? true;
      
      notifyListeners();
    } catch (e) {
      // Use default values if there's an error
    }
  }
  
  /// Updates the user profile information.
  /// 
  /// Accepts optional name and email parameters. Only provided values will be updated.
  Future<void> updateProfile({String? name, String? email}) async {
    bool hasChanges = false;
    
    if (name != null && name != _userName) {
      _userName = name;
      hasChanges = true;
    }
    
    if (email != null && email != _userEmail) {
      _userEmail = email;
      hasChanges = true;
    }
    
    if (hasChanges) {
      await _savePreferences();
      notifyListeners();
    }
  }
  
  /// Toggles the notification settings.
  /// 
  /// Returns the new notification state.
  Future<bool> toggleNotifications() async {
    _notificationsEnabled = !_notificationsEnabled;
    await _savePreferences();
    notifyListeners();
    return _notificationsEnabled;
  }
  
  /// Saves all preferences to SharedPreferences.
  Future<void> _savePreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      await prefs.setString(_userNameKey, _userName);
      await prefs.setString(_userEmailKey, _userEmail);
      await prefs.setBool(_notificationsEnabledKey, _notificationsEnabled);
    } catch (e) {
      // Silently handle preference saving errors
    }
  }
  
  /// Clears all user data and resets to default values.
  Future<void> clearUserData() async {
    _userName = '';
    _userEmail = '';
    // Keep notification preferences as they are
    
    await _savePreferences();
    notifyListeners();
  }
} 