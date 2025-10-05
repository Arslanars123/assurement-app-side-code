import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class RoleDeterminationService {
  static const String _baseUrl = ApiConfig.baseUrl;

  /// Determines all applicable roles for a user based on their email
  /// Returns a map with role information
  static Future<Map<String, dynamic>> determineUserRoles(String email) async {
    try {
      print('=== ROLE DETERMINATION DEBUG ===');
      print('Email: $email');
      print('Base URL: $_baseUrl');
      print('===============================');

      // Query all documents where email matches
      final response = await http.post(
        Uri.parse(ApiConfig.getDetermineUserRolesEndpoint()),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({
          'email': email,
        }),
      ).timeout(const Duration(seconds: 30));

      print('Role determination response status: ${response.statusCode}');
      print('Role determination response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return _processRoleData(data);
      } else {
        print('Error determining roles: ${response.statusCode}');
        return _getDefaultRoles();
      }
    } catch (e) {
      print('Exception in role determination: $e');
      return _getDefaultRoles();
    }
  }

  /// Process the role data from the API response
  static Map<String, dynamic> _processRoleData(Map<String, dynamic> data) {
    print('Processing role data: $data');
    
    // Extract roles and roleDetails directly from the API response
    final List<dynamic> rolesList = data['roles'] ?? [];
    final Map<String, dynamic> roleDetailsMap = data['roleDetails'] ?? {};
    
    final roles = <String>[];
    final roleDetails = <String, Map<String, dynamic>>{};
    
    // Convert roles list to String list
    for (var role in rolesList) {
      if (role is String) {
        roles.add(role);
      }
    }
    
    // Convert roleDetails map
    roleDetailsMap.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        roleDetails[key] = Map<String, dynamic>.from(value);
      }
    });

    // Determine primary role (highest priority)
    String primaryRole = 'Worker'; // Default
    if (roles.contains('Admin')) {
      primaryRole = 'Admin';
    } else if (roles.contains('Project Manager')) {
      primaryRole = 'Project Manager';
    } else if (roles.contains('Independent Controller')) {
      primaryRole = 'Independent Controller';
    }

    print('Processed roles: $roles');
    print('Processed roleDetails: $roleDetails');
    print('Primary role: $primaryRole');

    return {
      'roles': roles,
      'roleDetails': roleDetails,
      'hasMultipleRoles': roles.length > 1,
      'primaryRole': primaryRole,
      'success': true,
    };
  }

  /// Get default roles if API call fails
  static Map<String, dynamic> _getDefaultRoles() {
    return {
      'roles': ['Worker'],
      'roleDetails': {
        'Worker': {
          'title': 'Worker',
          'description': 'Access assigned projects',
          'icon': 'work',
          'priority': 3,
        }
      },
      'hasMultipleRoles': false,
      'primaryRole': 'Worker',
      'success': false,
    };
  }

  /// Get role priority for sorting
  static int getRolePriority(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return 1;
      case 'project manager':
        return 2;
      case 'worker':
        return 3;
      default:
        return 4;
    }
  }

  /// Check if user has specific role
  static bool hasRole(List<String> roles, String targetRole) {
    return roles.any((role) => role.toLowerCase() == targetRole.toLowerCase());
  }

  /// Get the highest priority role
  static String getHighestPriorityRole(List<String> roles) {
    if (roles.isEmpty) return 'Worker';
    
    roles.sort((a, b) => getRolePriority(a).compareTo(getRolePriority(b)));
    return roles.first;
  }
}
