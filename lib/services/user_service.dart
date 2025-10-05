import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:assurement/config/api_config.dart';

class UserService {
  static final UserService _instance = UserService._internal();
  factory UserService() => _instance;
  UserService._internal();

  /// Fetch complete user object from users collection using userOid
  Future<Map<String, dynamic>?> fetchUserById(String userId) async {
    try {
      print('Fetching user with ID: $userId');
      
      final response = await http.get(
        Uri.parse(ApiConfig.getUserDetailEndpoint(userId)),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Request timeout. Please try again.');
        },
      );

      print('User fetch response status: ${response.statusCode}');
      print('User fetch response body: ${response.body}');

      if (response.statusCode == 200) {
        final userData = json.decode(response.body);
        print('Successfully fetched user data: $userData');
        return userData;
      } else if (response.statusCode == 404) {
        print('User not found with ID: $userId');
        return null;
      } else {
        throw Exception('Failed to fetch user: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching user: $e');
      throw Exception('Failed to fetch user: $e');
    }
  }

  /// Save complete user object to local storage
  Future<void> saveUserLocally(Map<String, dynamic> userData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Save the complete user object
      await prefs.setString('complete_user_data', json.encode(userData));
      
      // Also save individual fields for backward compatibility
      await prefs.setString('user_id', userData['_id'] ?? userData['id'] ?? '');
      await prefs.setString('user_name', userData['name'] ?? '');
      await prefs.setString('user_email', userData['email'] ?? '');
      await prefs.setString('user_role', userData['role'] ?? '');
      await prefs.setString('user_username', userData['username'] ?? '');
      await prefs.setString('user_phone', userData['phone'] ?? '');
      await prefs.setString('user_companyId', userData['companyId'] ?? '');
      await prefs.setString('user_status', userData['status'] ?? '');
      
      // Save projects if available
      if (userData['projectsId'] != null) {
        await prefs.setStringList(
          'user_projects', 
          List<String>.from(userData['projectsId']),
        );
      }
      
      // Save user professions if available
      if (userData['userProfession'] != null) {
        await prefs.setString('user_professions', json.encode(userData['userProfession']));
      }
      
      print('User data saved locally successfully');
    } catch (e) {
      print('Error saving user data locally: $e');
      throw Exception('Failed to save user data locally: $e');
    }
  }

  /// Get complete user object from local storage
  Future<Map<String, dynamic>?> getUserFromLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString('complete_user_data');
      
      if (userDataString != null) {
        final userData = json.decode(userDataString);
        print('Retrieved user data from local storage: $userData');
        return userData;
      }
      
      return null;
    } catch (e) {
      print('Error getting user data from local storage: $e');
      return null;
    }
  }

  /// Fetch and save complete user object using saved userOid
  Future<Map<String, dynamic>?> fetchAndSaveUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');
      
      if (userId == null || userId.isEmpty) {
        print('No user ID found in local storage');
        return null;
      }
      
      print('Fetching complete user data for ID: $userId');
      
      // Fetch complete user object from API
      final userData = await fetchUserById(userId);
      
      if (userData != null) {
        // Save complete user object locally
        await saveUserLocally(userData);
        print('Complete user data fetched and saved successfully');
        return userData;
      } else {
        print('Failed to fetch user data');
        return null;
      }
    } catch (e) {
      print('Error in fetchAndSaveUser: $e');
      throw Exception('Failed to fetch and save user: $e');
    }
  }

  /// Clear all user data from local storage
  Future<void> clearUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Remove all user-related data
      await prefs.remove('complete_user_data');
      await prefs.remove('user_id');
      await prefs.remove('user_name');
      await prefs.remove('user_email');
      await prefs.remove('user_role');
      await prefs.remove('user_username');
      await prefs.remove('user_phone');
      await prefs.remove('user_companyId');
      await prefs.remove('user_status');
      await prefs.remove('user_projects');
      await prefs.remove('user_professions');
      
      print('User data cleared from local storage');
    } catch (e) {
      print('Error clearing user data: $e');
      throw Exception('Failed to clear user data: $e');
    }
  }

  /// Check if complete user data exists locally
  Future<bool> hasCompleteUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString('complete_user_data');
      return userDataString != null && userDataString.isNotEmpty;
    } catch (e) {
      print('Error checking complete user data: $e');
      return false;
    }
  }
} 