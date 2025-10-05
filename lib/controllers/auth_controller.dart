import 'package:flutter/material.dart';
import '../models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class AuthController extends ChangeNotifier {
  User? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser?.isAuthenticated ?? false;

  // Load user data from shared preferences
  Future<void> loadUserFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString('user_data');
      final userName = prefs.getString('user_name');
      final userEmail = prefs.getString('user_email');
      final isLoggedIn = prefs.getBool('is_logged_in') ?? false;
      
      if (isLoggedIn && (userDataString != null || userName != null)) {
        if (userDataString != null) {
          final userData = json.decode(userDataString);
          _currentUser = User(
            id: userData['id'] ?? userData['_id'] ?? '1',
            email: userData['email'] ?? userData['username'] ?? userEmail ?? '',
            name: userData['name'] ?? userName ?? 'User',
            isAuthenticated: true,
          );
        } else if (userName != null) {
          _currentUser = User(
            id: '1',
            email: userEmail ?? '',
            name: userName,
            isAuthenticated: true,
          );
        }
        notifyListeners();
      }
    } catch (e) {
      print('Error loading user from storage: $e');
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _errorMessage = error;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _setLoading(true);
    _setError(null);

    try {
      // Simulate API call delay
      await Future.delayed(const Duration(seconds: 2));

      // Simple validation
      if (email.isEmpty || password.isEmpty) {
        _setError('Email and password are required');
        _setLoading(false);
        return false;
      }

      if (!email.contains('@')) {
        _setError('Please enter a valid email');
        _setLoading(false);
        return false;
      }

      if (password.length < 6) {
        _setError('Password must be at least 6 characters');
        _setLoading(false);
        return false;
      }

      // Simulate successful login
      _currentUser = User(
        id: '1',
        email: email,
        name: email.split('@')[0],
        isAuthenticated: true,
      );

      _setLoading(false);
      return true;
    } catch (e) {
      _setError('Login failed. Please try again.');
      _setLoading(false);
      return false;
    }
  }

  void logout() {
    _currentUser = null;
    _setError(null);
    notifyListeners();
  }

  void clearError() {
    _setError(null);
  }
} 