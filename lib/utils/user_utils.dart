import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/user_service.dart';

class UserUtils {
  static final UserService _userService = UserService();

  /// Get complete user object from local storage
  static Future<Map<String, dynamic>?> getCompleteUserData() async {
    return await _userService.getUserFromLocal();
  }

  /// Get user ID from local storage
  static Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_id');
  }

  /// Get user name from local storage
  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_name');
  }

  /// Get user email from local storage
  static Future<String?> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_email');
  }

  /// Get user role from local storage
  static Future<String?> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_role');
  }

  /// Get user username from local storage
  static Future<String?> getUserUsername() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_username');
  }

  /// Get user phone from local storage
  static Future<String?> getUserPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_phone');
  }

  /// Get user company ID from local storage
  static Future<String?> getUserCompanyId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_companyId');
  }

  /// Get user status from local storage
  static Future<String?> getUserStatus() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_status');
  }

  /// Get user projects from local storage
  static Future<List<String>> getUserProjects() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('user_projects') ?? [];
  }

  /// Get user professions from local storage
  static Future<List<Map<String, dynamic>>> getUserProfessions() async {
    final prefs = await SharedPreferences.getInstance();
    final professionsString = prefs.getString('user_professions');
    
    if (professionsString != null) {
      try {
        final professions = json.decode(professionsString);
        if (professions is List) {
          return professions.cast<Map<String, dynamic>>();
        }
      } catch (e) {
        print('Error parsing user professions: $e');
      }
    }
    
    return [];
  }

  /// Check if user has complete data locally
  static Future<bool> hasCompleteUserData() async {
    return await _userService.hasCompleteUserData();
  }

  /// Refresh user data from server
  static Future<Map<String, dynamic>?> refreshUserData() async {
    return await _userService.fetchAndSaveUser();
  }

  /// Get specific user field from complete user data
  static Future<dynamic> getUserField(String fieldName) async {
    final userData = await getCompleteUserData();
    return userData?[fieldName];
  }

  /// Check if user is logged in
  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('is_logged_in') ?? false;
  }

  /// Get user token
  static Future<String?> getUserToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  /// Check if user logged in as admin
  static Future<bool> isAdminLogin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('is_admin_login') ?? false;
  }

  /// Clear all user data (logout)
  static Future<void> clearUserData() async {
    await _userService.clearUserData();
  }

  /// Print complete user data for debugging
  static Future<void> printUserData() async {
    final userData = await getCompleteUserData();
    if (userData != null) {
      print('=== Complete User Data ===');
      userData.forEach((key, value) {
        print('$key: $value');
      });
      print('=========================');
    } else {
      print('No complete user data found');
    }
  }
} 