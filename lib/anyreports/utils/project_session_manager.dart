import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ProjectSessionManager {
  static const String _projectIdKey = 'current_project_id';
  static const String _projectNameKey = 'current_project_name';
  static const String _projectDataKey = 'current_project_data';
  static const String _companyIdKey = 'companyId';
  static const String _userIdKey = 'userId';
  static const String _userRoleInProjectKey = 'user_role_in_project';
  static const String _userRolesInProjectKey = 'user_roles_in_project'; // New key for multiple roles
  static const String _isWorkerKey = 'is_worker_in_project';
  static const String _isProjectManagerKey = 'is_project_manager_in_project';
  static const String _isIndependentControllerKey = 'is_independent_controller_in_project';
  static const String _userProfessionIdsKey = 'user_profession_ids';
  static const String _userProfessionsDataKey = 'user_professions_data';
  static const String _userSubjectMatterIdsKey = 'user_subject_matter_ids';
  static const String _userSubjectMatterDataKey = 'user_subject_matter_data';

  // Get current project ID
  static Future<String?> getCurrentProjectId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_projectIdKey);
  }

  // Get current project name
  static Future<String?> getCurrentProjectName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_projectNameKey);
  }

  // Get current project data
  static Future<Map<String, dynamic>?> getCurrentProjectData() async {
    final prefs = await SharedPreferences.getInstance();
    final projectDataString = prefs.getString(_projectDataKey);
    if (projectDataString != null) {
      return json.decode(projectDataString);
    }
    return null;
  }

  // Get company ID
  static Future<String?> getCompanyId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_companyIdKey);
  }

  // Get user ID
  static Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey);
  }

  // Get user role in current project
  static Future<String?> getUserRoleInProject() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userRoleInProjectKey);
  }

  // Get all user roles in current project as a list
  static Future<List<String>> getUserRolesInProject() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_userRolesInProjectKey) ?? [];
  }

  // Get primary role (first role in the list, or fallback to old method)
  static Future<String> getPrimaryRoleInProject() async {
    final roles = await getUserRolesInProject();
    if (roles.isNotEmpty) {
      return roles.first;
    }
    
    // Fallback to old method
    final role = await getUserRoleInProject();
    return role ?? 'Worker';
  }

  // Check if user has specific role in current project
  static Future<bool> hasRoleInProject(String role) async {
    final roles = await getUserRolesInProject();
    return roles.any((r) => r.toLowerCase() == role.toLowerCase());
  }

  // Check if user has any role in current project
  static Future<bool> hasAnyRoleInProject() async {
    final isWorker = await isWorkerInProject();
    final isProjectManager = await isProjectManagerInProject();
    final isIndependentController = await isIndependentControllerInProject();
    
    return isWorker || isProjectManager || isIndependentController;
  }

  // Check if user is worker in current project
  static Future<bool> isWorkerInProject() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isWorkerKey) ?? false;
  }

  // Check if user is project manager in current project
  static Future<bool> isProjectManagerInProject() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isProjectManagerKey) ?? false;
  }

  // Check if user is independent controller in current project
  static Future<bool> isIndependentControllerInProject() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isIndependentControllerKey) ?? false;
  }

  // Get user profession IDs
  static Future<List<String>> getUserProfessionIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_userProfessionIdsKey) ?? [];
  }

  // Get user professions data
  static Future<List<Map<String, dynamic>>> getUserProfessionsData() async {
    final prefs = await SharedPreferences.getInstance();
    final professionsDataString = prefs.getString(_userProfessionsDataKey);
    if (professionsDataString != null) {
      final data = json.decode(professionsDataString);
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      } else if (data is Map) {
        return [Map<String, dynamic>.from(data)];
      }
    }
    return [];
  }

  // Get user subject matter IDs
  static Future<List<String>> getUserSubjectMatterIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_userSubjectMatterIdsKey) ?? [];
  }

  // Get user subject matter data
  static Future<List<String>> getUserSubjectMatterData() async {
    final prefs = await SharedPreferences.getInstance();
    final subjectMatterDataString = prefs.getString(_userSubjectMatterDataKey);
    if (subjectMatterDataString != null) {
      final data = json.decode(subjectMatterDataString);
      if (data is List) {
        return List<String>.from(data);
      }
    }
    return [];
  }

  // Clear all project session data
  static Future<void> clearProjectSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_projectIdKey);
    await prefs.remove(_projectNameKey);
    await prefs.remove(_projectDataKey);
    await prefs.remove(_userRoleInProjectKey);
    await prefs.remove(_userRolesInProjectKey); // Clear new key
    await prefs.remove(_isWorkerKey);
    await prefs.remove(_isProjectManagerKey);
    await prefs.remove(_isIndependentControllerKey);
    await prefs.remove(_userProfessionIdsKey);
    await prefs.remove(_userProfessionsDataKey);
    await prefs.remove(_userSubjectMatterIdsKey);
    await prefs.remove(_userSubjectMatterDataKey);
  }

  // Print all stored project session data for debugging
  static Future<void> printProjectSessionData() async {
    final prefs = await SharedPreferences.getInstance();
    
    print('=== PROJECT SESSION DATA ===');
    print('Project ID: ${prefs.getString(_projectIdKey)}');
    print('Project Name: ${prefs.getString(_projectNameKey)}');
    print('Company ID: ${prefs.getString(_companyIdKey)}');
    print('User ID: ${prefs.getString(_userIdKey)}');
    print('User Role in Project: ${prefs.getString(_userRoleInProjectKey)}');
    print('User Roles in Project: ${prefs.getStringList(_userRolesInProjectKey)}'); // Print new key
    print('Is Worker: ${prefs.getBool(_isWorkerKey)}');
    print('Is Project Manager: ${prefs.getBool(_isProjectManagerKey)}');
    print('Is Independent Controller: ${prefs.getBool(_isIndependentControllerKey)}');
    print('User Profession IDs: ${prefs.getStringList(_userProfessionIdsKey)}');
    print('User Subject Matter IDs: ${prefs.getStringList(_userSubjectMatterIdsKey)}');
    print('=== END PROJECT SESSION DATA ===');
  }
} 