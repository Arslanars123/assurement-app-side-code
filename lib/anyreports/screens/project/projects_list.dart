import 'dart:convert';
import 'package:assurement/views/homescree.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/anyreports/utils/project_session_manager.dart';
import 'package:assurement/config/api_config.dart';
import 'package:assurement/anyreports/screens/settings/settings.dart';

// Import your HomeWithDrawerScreen here
// import 'home_with_drawer_screen.dart';

class ProjectListView extends StatefulWidget {
  const ProjectListView({super.key});

  @override
  State<ProjectListView> createState() => _ProjectListViewState();
}

class _ProjectListViewState extends State<ProjectListView> {
  List<Map<String, dynamic>> projects = [];
  bool isLoading = true;
  String searchQuery = '';
  String userName = 'User';
  String userRole = 'Worker';
  
  // Use global API configuration
  String get baseUrl => ApiConfig.baseUrl;

  @override
  void initState() {
    super.initState();
    
    // Add error handling for the entire widget
    FlutterError.onError = (FlutterErrorDetails details) {
      print('Flutter error caught: ${details.exception}');
      print('Stack trace: ${details.stack}');
      // Continue execution instead of crashing
    };
    
    _loadUserData();
    _fetchUserProjects();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString('user_data');
    final selectedRole = prefs.getString('selected_login_role');
    
    if (userDataString != null) {
      final userData = json.decode(userDataString);
      setState(() {
        userName = userData['name'] ?? 'User';
        
        // Check if user has multiple roles by looking at stored project role info
        final userRolesInProject = prefs.getStringList('user_roles_in_project');
        if (userRolesInProject != null && userRolesInProject.isNotEmpty) {
          // Use the new role structure
          if (userRolesInProject.length > 1) {
            userRole = userRolesInProject.join(' & ');
          } else {
            userRole = userRolesInProject.first;
          }
        } else {
          // Fallback to old method
          final userRoleInProject = prefs.getString('user_role_in_project');
          if (userRoleInProject != null && userRoleInProject.toLowerCase() == 'both') {
            userRole = 'Worker & Project Manager';
          } else {
            // Check if user is both worker and project manager based on user data
            final isProjectManager = userData['isProjectManager'] != null && 
                                   userData['isProjectManager'] is List && 
                                   userData['isProjectManager'].any((pm) => pm['_id'] == 'yes');
            
            if (userData['role'] == 'Worker' && isProjectManager) {
              userRole = 'Worker & Project Manager';
            } else {
              userRole = _formatRole(selectedRole ?? userData['role'] ?? 'Worker');
            }
          }
        }
      });
    }
  }

  String _formatRole(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return 'Admin';
      case 'project_manager':
        return 'Project Manager';
      case 'worker':
        return 'Worker';
      case 'both':
        return 'Worker & Project Manager';
      default:
        return role;
    }
  }

  /// Update user role display based on project-specific roles
  Future<void> _updateUserRoleDisplay() async {
    final prefs = await SharedPreferences.getInstance();
    final userRolesInProject = prefs.getStringList('user_roles_in_project');
    
    if (userRolesInProject != null && userRolesInProject.isNotEmpty) {
      setState(() {
        if (userRolesInProject.length > 1) {
          // Display multiple roles
          userRole = userRolesInProject.join(' & ');
        } else {
          // Display single role
          userRole = userRolesInProject.first;
        }
      });
    } else {
      // Fallback to old method for backward compatibility
      final userRoleInProject = prefs.getString('user_role_in_project');
      
      if (userRoleInProject != null) {
        setState(() {
          switch (userRoleInProject.toLowerCase()) {
            case 'both':
              userRole = 'Worker & Project Manager';
              break;
            case 'worker':
              userRole = 'Worker';
              break;
            case 'project manager':
              userRole = 'Project Manager';
              break;
            case 'independent controller':
              userRole = 'Independent Controller';
              break;
            default:
              userRole = 'Worker';
          }
        });
      } else {
        // If no project-specific role, check user data for multiple roles
        final userDataString = prefs.getString('user_data');
        if (userDataString != null) {
          final userData = json.decode(userDataString);
          final isProjectManager = userData['isProjectManager'] != null && 
                                 userData['isProjectManager'] is List && 
                                 userData['isProjectManager'].any((pm) => pm['_id'] == 'yes');
          
          if (userData['role'] == 'Worker' && isProjectManager) {
            setState(() {
              userRole = 'Worker & Project Manager';
            });
          }
        }
      }
    }
  }

  Future<void> _fetchUserProjects() async {
      print('=== FETCHING USER COMPANIES AND PROJECTS ===');
      
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString('user_data');
      final selectedRole = prefs.getString('selected_login_role');
      print('User data from SharedPreferences: $userDataString');
      print('Selected login role: $selectedRole');
      
      if (userDataString == null) {
        print('ERROR: User data is null!');
        _showError('User not found. Please login again.');
        return;
      }

      final userData = json.decode(userDataString);
      final userEmail = userData['username'];
      
      if (userEmail == null) {
        print('ERROR: User email is null!');
        _showError('User email not found. Please login again.');
        return;
      }

      print('Fetching companies and projects for email: $userEmail');

      final requestBody = {
        'email': userEmail,
        'selectedRole': selectedRole,
      };
      print('API Request URL: ${ApiConfig.getUserCompaniesProjectsEndpoint()}');
      print('API Request Body: ${json.encode(requestBody)}');
      
      final response = await http.post(
        Uri.parse(ApiConfig.getUserCompaniesProjectsEndpoint()),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode(requestBody),
      ).timeout(const Duration(seconds: 30));

      print('Companies and projects response status: ${response.statusCode}');
      print('Companies and projects response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Raw API response data: $data');
        print('API response data type: ${data.runtimeType}');
        
        final companiesList = List<Map<String, dynamic>>.from(data['companies'] ?? []);
        
        // Extract Worker user ID from the users array
        String? workerUserId;
        for (final company in companiesList) {
          if (company is Map<String, dynamic> && company['users'] != null) {
            final users = List<Map<String, dynamic>>.from(company['users'] ?? []);
            for (final user in users) {
              if (user is Map<String, dynamic> && user['role'] == 'Worker') {
                workerUserId = user['userId']?.toString();
                print('Found Worker user ID: $workerUserId');
                break;
              }
            }
            if (workerUserId != null) break;
          }
        }
        
        // Store Worker user ID for later use
        if (workerUserId != null) {
          await prefs.setString('worker_user_id', workerUserId);
          print('Stored Worker user ID: $workerUserId');
        }
        
        // Extract all projects from all companies
        final allProjects = <Map<String, dynamic>>[];
        for (final company in companiesList) {
          if (company is Map<String, dynamic> && company['projects'] != null) {
            final companyProjects = List<Map<String, dynamic>>.from(company['projects'] ?? []);
            for (final project in companyProjects) {
              if (project is Map<String, dynamic>) {
                // Add company info to each project
                final projectWithCompany = Map<String, dynamic>.from(project);
                projectWithCompany['companyName'] = company['company']?['companyName'] ?? 'Unknown Company';
                projectWithCompany['companyId'] = company['company']?['companyId'] ?? '';
                allProjects.add(projectWithCompany);
              }
            }
          }
        }
        
        // Debug data structure
        print('=== FETCHED COMPANIES AND PROJECTS DEBUG ===');
        print('Companies count: ${companiesList.length}');
        print('Total projects count: ${allProjects.length}');
        if (allProjects.isNotEmpty) {
          print('First project with company: ${allProjects.first}');
        }
        print('=== END FETCHED COMPANIES AND PROJECTS DEBUG ===');
        
        // Filter projects based on selected role
        List<Map<String, dynamic>> filteredProjects = allProjects;
        
        if (selectedRole == 'Project Manager') {
          print('=== FILTERING FOR PROJECT MANAGER ROLE ===');
          print('Selected role: $selectedRole');
          print('Total projects before filtering: ${allProjects.length}');
          
          // Get user's assigned project IDs from role determination
          final userRolesString = prefs.getString('user_roles');
          List<String> assignedProjectIds = [];
          
          if (userRolesString != null) {
            try {
              final userRolesData = json.decode(userRolesString);
              final roleDetails = userRolesData['roleDetails'];
              if (roleDetails != null && roleDetails['Project Manager'] != null) {
                // Get project IDs from the role determination response
                // We need to fetch this from the user's projectsId array
                final userData = json.decode(userDataString);
                assignedProjectIds = List<String>.from(userData['projectsId'] ?? []);
                // Filter out invalid project IDs
                assignedProjectIds = assignedProjectIds.where((id) => 
                  id != null && id != 'undefined' && id != 'null' && id.isNotEmpty
                ).toList();
              }
            } catch (e) {
              print('Error parsing user roles: $e');
            }
          }
          
          print('Assigned project IDs: $assignedProjectIds');
          
          // Filter projects to only show those where user is project manager
          filteredProjects = allProjects.where((project) {
            final projectId = project['projectId']?.toString() ?? project['_id']?.toString() ?? '';
            final isAssigned = assignedProjectIds.contains(projectId);
            print('Project ${project['projectName']} (ID: $projectId): assigned=$isAssigned');
            return isAssigned;
          }).toList();
          
          print('Filtered projects count: ${filteredProjects.length}');
          print('=== END FILTERING FOR PROJECT MANAGER ROLE ===');
        } else if (selectedRole == 'Independent Controller' || selectedRole == 'independent controller') {
          print('=== FILTERING FOR INDEPENDENT CONTROLLER ROLE ===');
          print('Selected role: $selectedRole');
          print('Total projects before filtering: ${allProjects.length}');
          
          // For Independent Controller, we need to check if the user is actually assigned to projects
          // as an Independent Controller, not just because they have the role in their user record
          // The API should only return projects where the user is assigned as Independent Controller
          
          // Since the API already filters projects based on user access, if the user is not
          // assigned to any projects as Independent Controller, the API should return empty projects
          // If projects are returned, it means the user has access to them as Independent Controller
          
          print('Projects returned by API for Independent Controller: ${allProjects.length}');
          print('Project details: ${allProjects.map((p) => p['projectName']).toList()}');
          
          // For now, show all projects returned by the API (they should already be filtered)
          // In a proper implementation, you might want to add additional filtering here
          filteredProjects = allProjects;
          
          print('Filtered projects count for Independent Controller: ${filteredProjects.length}');
          print('=== END FILTERING FOR INDEPENDENT CONTROLLER ROLE ===');
        } else if (selectedRole == 'Worker') {
          print('=== FILTERING FOR WORKER ROLE ===');
          print('Selected role: $selectedRole');
          print('Total projects before filtering: ${allProjects.length}');
          
          // For Worker role, we need to check which projects the user is assigned to as a worker
          // This would typically come from the user's assigned projects or company projects
          // For now, we'll show all projects that the user has access to (as they're already filtered by the API)
          // In a real implementation, you might want to add a specific field for worker assignments
          
          // Get user's assigned project IDs from user data
          List<String> assignedProjectIds = [];
          try {
            final userData = json.decode(userDataString);
            // Check if user has specific worker project assignments
            assignedProjectIds = List<String>.from(userData['assignedProjects'] ?? userData['projectsId'] ?? []);
            // Filter out invalid project IDs
            assignedProjectIds = assignedProjectIds.where((id) => 
              id != null && id != 'undefined' && id != 'null' && id.isNotEmpty
            ).toList();
          } catch (e) {
            print('Error parsing user data for worker projects: $e');
          }
          
          print('Worker assigned project IDs: $assignedProjectIds');
          
          // If user has specific worker assignments, filter by those
          // Otherwise, show all projects (as the API already filters by user access)
          if (assignedProjectIds.isNotEmpty) {
            filteredProjects = allProjects.where((project) {
              final projectId = project['projectId']?.toString() ?? project['_id']?.toString() ?? '';
              final isAssigned = assignedProjectIds.contains(projectId);
              print('Project ${project['projectName']} (ID: $projectId): worker assigned=$isAssigned');
              return isAssigned;
            }).toList();
          } else {
            // If no specific worker assignments, show all projects the user has access to
            print('No specific worker assignments found, showing all accessible projects');
            filteredProjects = allProjects;
          }
          
          print('Filtered projects count for worker: ${filteredProjects.length}');
          print('=== END FILTERING FOR WORKER ROLE ===');
        }
        
        setState(() {
          projects = filteredProjects;
          isLoading = false;
        });
        
        print('Loaded ${filteredProjects.length} projects from ${companiesList.length} companies');
      } else {
        final errorData = json.decode(response.body);
        _showError(errorData['error'] ?? 'Failed to load companies and projects');
        setState(() {
          isLoading = false;
        });
      }
  }

  /// Check user's role in the selected project and verify Project Manager status
  /// 
  /// DEPRECATED: This method is no longer used. Use _navigateDirectlyWithRole instead.
  /// This method is kept for backward compatibility but should not be called.
  /// 
  /// Flow:
  /// 1. Get basic role info from old API (/check-user-project-role)
  /// 2. Get current user's base role from stored data (e.g., "Worker", "Independent Controller")
  /// 3. Check if current user is a Project Manager using new API (/get-project-managers)
  /// 4. Show role dialog with combined roles
  /// 5. Save roles based on specific rules
  Future<void> _checkUserProjectRole(Map<String, dynamic> project) async {
    try {
      // Debug project data structure first
      print('=== PROJECT DATA INSPECTION ===');
      print('Project type: ${project.runtimeType}');
      print('Project keys: ${project.keys.toList()}');
      print('Project data: $project');
      print('=== END PROJECT DATA INSPECTION ===');
      
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');
      
      String projectId;
      try {
        projectId = project['projectId']?.toString() ?? project['_id']?.toString() ?? '';
        print('Successfully extracted project ID: $projectId');
      } catch (e) {
        print('Error extracting project ID: $e');
        print('Project keys available: ${project.keys.toList()}');
        projectId = '';
      }
      
      final isAdminLogin = prefs.getBool('is_admin_login') ?? false;
      final selectedRole = prefs.getString('selected_login_role');
      
      if (userId == null) {
        _showToast('User not found. Please login again.', Colors.red);
        return;
      }

      if (projectId.isEmpty) {
        _showToast('Project ID not found or invalid.', Colors.red);
        return;
      }

      // Validate project data structure
      if (project.isEmpty) {
        _showToast('Invalid project data.', Colors.red);
        return;
      }

      // Ensure project is a valid Map
      if (project is! Map<String, dynamic>) {
        print('Project is not a valid Map: ${project.runtimeType}');
        _showToast('Invalid project data format.', Colors.red);
        return;
      }

      // If user is admin, skip role checking and directly navigate
      if (isAdminLogin) {
        print('=== ADMIN LOGIN DETECTED ===');
        print('Skipping role check for admin user');
        print('Directly navigating to project as admin');
        print('=== END ADMIN LOGIN ===');
        
        await _saveDataAndNavigateAsAdmin(project);
        return;
      }

      // If user is logged in as Project Manager, skip role checking and directly navigate
      if (selectedRole == 'Project Manager' || selectedRole == 'project_manager') {
        print('=== PROJECT MANAGER LOGIN DETECTED ===');
        print('Skipping role check for Project Manager user');
        print('Directly navigating to project as Project Manager');
        print('=== END PROJECT MANAGER LOGIN ===');
        
        await _saveDataAndNavigateAsProjectManager(project);
        return;
      }

      // If user is logged in as Worker, skip role checking and directly navigate
      if (selectedRole == 'Worker' || selectedRole == 'worker') {
        print('=== WORKER LOGIN DETECTED ===');
        print('Skipping role check for Worker user');
        print('Directly navigating to project as Worker');
        print('=== END WORKER LOGIN ===');
        
        await _saveDataAndNavigateAsWorker(project);
        return;
      }

      // Note: Independent Controller check is now handled in _onProjectTap method

      // Show loading indicator
      _showToast('Checking your role...', Colors.blue);

      // Since we're using the new /get-user-companies-projects API that already filters
      // projects the user has access to, we can skip the old access check and directly
      // determine the user's role based on their stored data and project manager status
      
      // Get the current user's base role from stored data
      final userDataString = prefs.getString('user_data');
      String currentUserRole = 'Worker'; // Default fallback
      if (userDataString != null) {
        final userData = json.decode(userDataString);
        currentUserRole = userData['role'] ?? 'Worker';
      }
      
      // If user selected Worker role, switch to Worker user ID
      if (selectedRole == 'worker') {
        final workerUserId = prefs.getString('worker_user_id');
        if (workerUserId != null) {
          await prefs.setString('user_id', workerUserId);
          await prefs.setString('userId', workerUserId);
          print('Switched to Worker user ID in project list: $workerUserId');
        }
      }
      
      // Set default values based on selected role, not stored user data
      String userRole = selectedRole ?? 'worker'; // Use selected role
      bool isWorker = userRole.toLowerCase() == 'worker';
      bool isProjectManager = userRole.toLowerCase() == 'project_manager' || userRole.toLowerCase() == 'project manager';
      bool isIndependentController = userRole.toLowerCase() == 'independent_controller' || userRole.toLowerCase() == 'independent controller';
      
      // Print the user role information
      print('=== USER ROLE FROM STORED DATA ===');
      print('Base User Role: $currentUserRole');
      print('Selected Role: $selectedRole');
      print('Derived User Role: $userRole');
      print('Is Worker: $isWorker');
      print('Is Project Manager: $isProjectManager');
      print('Is Independent Controller: $isIndependentController');
      print('=== END USER ROLE ===');
        
                  // Now check if user is a Project Manager using the new API endpoint
          bool isConfirmedProjectManager = false;
          try {
            // Debug project data structure
            print('=== PROJECT DATA DEBUG ===');
            print('Project keys: ${project.keys.toList()}');
            
            String companyId;
            try {
              companyId = project['companyId']?.toString() ?? '';
              print('Company ID from project: $companyId');
              print('Company ID type: ${project['companyId']?.runtimeType}');
            } catch (e) {
              print('Error extracting company ID: $e');
              print('Project keys available: ${project.keys.toList()}');
              companyId = '';
            }
            
            print('Project ID: $projectId');
            print('User Role being checked: "$userRole"');
            print('Expected userRole for Project Manager check: "Project Manager"');
            print('Are they the same? ${userRole == "Project Manager"}');
            
            print('Current user base role from stored data: "$currentUserRole"');
            print('Project-specific role from stored data: "$userRole"');
            print('Using current user base role for Project Manager check: "$currentUserRole"');
            print('=== END PROJECT DATA DEBUG ===');
            
            if (companyId.isNotEmpty) {
              // Check if current user is a Project Manager using the Project Manager API
              // Note: The API endpoint /get-project-managers with userRole=Project%20Manager
              // checks if the CURRENT USER is a Project Manager of the specific project
              // We always use "Project Manager" as the userRole parameter
              isConfirmedProjectManager = await _checkProjectManagerStatus(
                companyId,
                projectId,
                "Project Manager"  // Always use "Project Manager" to check if current user is PM
              ).timeout(const Duration(seconds: 10));
            } else {
              print('Company ID is empty, skipping Project Manager check');
              isConfirmedProjectManager = false;
            }
          } catch (timeoutError) {
            print('Project Manager check timed out, proceeding with basic role: $timeoutError');
            // If timeout, proceed with basic role information
            isConfirmedProjectManager = false;
          } catch (e) {
            print('Error during Project Manager check: $e');
            print('Stack trace: ${StackTrace.current}');
            // If error, proceed with basic role information
            isConfirmedProjectManager = false;
          }
          
          print('=== PROJECT MANAGER VERIFICATION ===');
          print('Is Confirmed Project Manager: $isConfirmedProjectManager');
          print('=== END PROJECT MANAGER VERIFICATION ===');
          
          // Show role dialog with updated roles
          await _showRoleDialog(
            userRole, 
            isWorker, 
            isConfirmedProjectManager, 
            isIndependentController, 
            project
          );
    } catch (e) {
      print('Error checking user project role: $e');
      print('Stack trace: ${StackTrace.current}');
      
      // Fallback: try to show role dialog with basic information
      try {
        print('Attempting fallback role dialog...');
        await _showRoleDialog(
          'worker', // Default fallback role
          true,     // Assume worker
          false,    // Assume not project manager
          false,    // Assume not independent controller
          project
        );
      } catch (fallbackError) {
        print('Fallback also failed: $fallbackError');
        _showToast('Failed to check role. Please try again.', Colors.red);
      }
    }
  }

  /// Check if the user is confirmed as a Project Manager using the dedicated API endpoint
  /// 
  /// API Behavior (based on actual API response):
  /// - When user IS a Project Manager: Returns array with user objects containing isProjectManager field
  /// - When user is NOT a Project Manager: Returns empty array []
  /// 
  /// Important: This API always uses userRole=Project%20Manager to check if the CURRENT USER
  /// is a Project Manager of the specific project, regardless of the user's base role.
  /// 
  /// Logic:
  /// 1. Call API with userRole=Project%20Manager
  /// 2. If response is empty array [] → Current user is NOT a Project Manager
  /// 3. If response has users → Check if current user's ID exists in the response
  /// 4. If current user found in response → They ARE a Project Manager
  /// 5. If current user NOT found in response → They are NOT a Project Manager
  /// 
  /// Example responses:
  /// - Not Project Manager: []
  /// - Is Project Manager: [{_id: "current_user_id", username: "...", isProjectManager: "yes", userRole: "Project Manager", ...}]
  /// 
  /// Test cases:
  /// - GET /get-project-managers?companyId=...&projectId=...&userRole=Project%20Manager → Returns array if current user is PM, empty array if not
  /// - The userRole parameter is always "Project Manager" - it's not about checking if someone with a different role is PM
  Future<bool> _checkProjectManagerStatus(String companyId, String projectId, String userRole) async {
    try {
      if (companyId.isEmpty || projectId.isEmpty) {
        print('Company ID or Project ID is empty, cannot check Project Manager status');
        return false;
      }

      print('Checking Project Manager status for:');
      print('Company ID: $companyId (type: ${companyId.runtimeType})');
      print('Project ID: $projectId (type: ${projectId.runtimeType})');
      print('User Role: $userRole (type: ${userRole.runtimeType})');
      print('User Role (URL encoded): ${Uri.encodeComponent(userRole)}');
      print('Expected test URL: get-project-managers?companyId=68900ef5fc507de8357b8175&projectId=689018a115c271b4cd0a0c0e&userRole=Project%20Manager');
      print('Your test shows: userRole=Project%20Manager should return array with users, not empty array');

      final url = ApiConfig.getProjectManagersEndpoint(companyId, projectId, userRole);
      print('Full URL: $url');
      print('Expected behavior: If user is Project Manager → array with users, if not → empty array []');

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));

      print('Project Manager check response status: ${response.statusCode}');
      print('Project Manager check response body: ${response.body}');

      if (response.statusCode == 200) {
        try {
          final data = json.decode(response.body);
          print('Decoded response data: $data');
          print('Response data type: ${data.runtimeType}');
          
          // Get current user ID to check if they exist in the response
          final prefs = await SharedPreferences.getInstance();
          final currentUserId = prefs.getString('user_id') ?? '';
          print('Current user ID: $currentUserId');
          
          // Based on the API response structure:
          // - Empty array [] means user is NOT a Project Manager
          // - Non-empty array means we need to check if current user exists in the response
          bool isProjectManager = false;
          
          print('=== API RESPONSE INTERPRETATION ===');
          print('Raw response: $data');
          print('Response type: ${data.runtimeType}');
          
          if (data is List) {
            print('Response is a List with ${data.length} items');
            
            if (data.isNotEmpty) {
              // Check if current user exists in the response array
              bool userFoundInResponse = false;
              for (int i = 0; i < data.length; i++) {
                final user = data[i];
                if (user is Map<String, dynamic> && user['_id'] == currentUserId) {
                  userFoundInResponse = true;
                  print('Found current user at index $i: ${user['_id']}');
                  break;
                }
              }
              
              isProjectManager = userFoundInResponse;
              print('Current user found in Project Manager response: $userFoundInResponse');
            } else {
              print('Response array is empty - user is not a Project Manager');
              isProjectManager = false;
            }
            
            print('User is Project Manager: $isProjectManager');
          } else if (data is Map<String, dynamic>) {
            print('Response is a Map with keys: ${data.keys.toList()}');
            // If response is wrapped in an object, check for projects array
            if (data.containsKey('projects') && data['projects'] is List) {
              final projectsList = data['projects'] as List;
              
              if (projectsList.isNotEmpty) {
                // Check if current user exists in the projects array
                bool userFoundInResponse = false;
                for (int i = 0; i < projectsList.length; i++) {
                  final user = projectsList[i];
                  if (user is Map<String, dynamic> && user['_id'] == currentUserId) {
                    userFoundInResponse = true;
                    print('Found current user in projects array at index $i: ${user['_id']}');
                    break;
                  }
                }
                
                isProjectManager = userFoundInResponse;
                print('Current user found in projects array: $userFoundInResponse');
              } else {
                print('Projects array is empty - user is not a Project Manager');
                isProjectManager = false;
              }
            } else {
              print('No projects array found in response');
              isProjectManager = false;
            }
          } else {
            print('Unexpected response data type: ${data.runtimeType}');
            isProjectManager = false;
          }
          
          print('=== END API RESPONSE INTERPRETATION ===');
          print('Final result - User confirmed as Project Manager: $isProjectManager');
          return isProjectManager;
        } catch (parseError) {
          print('Error parsing response JSON: $parseError');
          print('Raw response body: ${response.body}');
          return false;
        }
      } else {
        print('Failed to check Project Manager status: ${response.statusCode}');
        print('Error response: ${response.body}');
        return false;
      }
    } catch (e) {
      print('Error checking Project Manager status: $e');
      print('Stack trace: ${StackTrace.current}');
      return false;
    }
  }

  Future<void> _showRoleDialog(String userRole, bool isWorker, bool isProjectManager, bool isIndependentController, Map<String, dynamic> project) async {
    List<String> roles = [];
    
    // Determine roles based on API response and Project Manager verification
    if (userRole == 'both') {
      roles.add('Project Manager');
      roles.add('Worker');
    } else if (userRole == 'worker') {
      roles.add('Worker');
      // If API confirms Project Manager status, add it
      if (isProjectManager) {
        roles.add('Project Manager');
      }
    } else if (userRole == 'project manager') {
      roles.add('Project Manager');
    } else if (userRole == 'independent controller' || isIndependentController) {
      roles.add('Independent Controller');
      // If API confirms Project Manager status, add it
      if (isProjectManager) {
        roles.add('Project Manager');
      }
    } else if (isProjectManager) {
      // If user has no other role but API confirms Project Manager status
      roles.add('Project Manager');
    }
    
    if (roles.isEmpty) {
      _showToast('No roles found for this project', Colors.orange);
      return;
    }

    // Update the user role display to show multiple roles if applicable
    if (roles.length > 1) {
      await _updateUserRoleDisplay();
    }

    // Show role selection dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Your Role in ${project['projectName'] ?? 'Project'}',
            style: GoogleFonts.lato(
              fontWeight: FontWeight.bold,
              color: const Color(0xFF001F54),
              fontSize: 18,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'You have the following role(s) in this project:',
                style: GoogleFonts.lato(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 16),
              ...roles.map((role) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _getRoleColor(role).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _getRoleColor(role), width: 1),
                ),
                child: Row(
                  children: [
                    Icon(
                      _getRoleIcon(role),
                      color: _getRoleColor(role),
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        role,
                        style: GoogleFonts.lato(
                          fontWeight: FontWeight.w600,
                          color: _getRoleColor(role),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              )).toList(),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(
                'Cancel',
                style: GoogleFonts.lato(
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                // Pass the confirmed Project Manager status to the save method
                await _saveDataAndNavigate(userRole, project, isProjectManager);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF001F54),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Continue',
                style: GoogleFonts.lato(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );
  }

  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'project manager':
        return const Color(0xFF2E7D32);
      case 'worker':
        return const Color(0xFF1976D2);
      case 'independent controller':
        return const Color(0xFF7B1FA2);
      default:
        return const Color(0xFF6B7280);
    }
  }

  IconData _getRoleIcon(String role) {
    switch (role.toLowerCase()) {
      case 'project manager':
        return Icons.manage_accounts;
      case 'worker':
        return Icons.work;
      case 'independent controller':
        return Icons.security;
      default:
        return Icons.person;
    }
  }

  Future<void> _saveDataAndNavigateAsAdmin(Map<String, dynamic> project) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Extract project data
      final projectId = project['projectId']?.toString() ?? project['_id']?.toString() ?? '';
      final projectName = project['projectName']?.toString() ?? '';
      final companyId = project['companyId']?.toString() ?? '';
      final userId = prefs.getString('user_id') ?? '';
      
      // Save all project and user related data for admin
      await prefs.setString('selected_project_role', 'admin');
      await prefs.setString('projectId', projectId);
      await prefs.setString('current_project_id', projectId);
      await prefs.setString('current_project_name', projectName);
      await prefs.setString('current_project_data', json.encode(project));
      await prefs.setString('companyId', companyId);
      await prefs.setString('userId', userId);
      
      // Save admin role information
      await prefs.setString('current_user_role', 'admin');
      await prefs.setString('user_role_in_project', 'admin');
      await prefs.setBool('is_admin_in_project', true);
      await prefs.setBool('is_worker_in_project', false);
      await prefs.setBool('is_project_manager_in_project', false);
      await prefs.setBool('is_independent_controller_in_project', false);
      
      // Debug logging
      print('=== SAVED ADMIN PROJECT DATA ===');
      print('Project ID: $projectId');
      print('Project Name: $projectName');
      print('Company ID: $companyId');
      print('User ID: $userId');
      print('Role: admin');
      print('=== END ADMIN PROJECT DATA ===');
      
      // Print session data for debugging
      await ProjectSessionManager.printProjectSessionData();
      
      // Show success message for admin
      _showToast('👨‍💼 Accessing as Admin\nNavigating to $projectName...', Colors.green);
      
      // Small delay for user feedback
      await Future.delayed(const Duration(milliseconds: 1500));
      
      // Navigate to home screen with drawer
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => HomeScreenWithDrawer(),
          ),
        );
      }
    } catch (e) {
      print('Error saving admin data and navigating: $e');
      _showToast('Error navigating. Please try again.', Colors.red);
    }
  }

  Future<void> _saveDataAndNavigateAsProjectManager(Map<String, dynamic> project) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final selectedRole = prefs.getString('selected_login_role');
      
      // Extract project data
      final projectId = project['projectId']?.toString() ?? project['_id']?.toString() ?? '';
      final projectName = project['projectName']?.toString() ?? '';
      final companyId = project['companyId']?.toString() ?? '';
      final userId = prefs.getString('user_id') ?? '';
      
      // Fetch all users assigned to this project and find the project manager
      await _fetchProjectManagerUserData(projectId, companyId, selectedRole, project);
      
      // Save all project and user related data for project manager
      await prefs.setString('selected_project_role', 'project_manager');
      await prefs.setString('projectId', projectId);
      await prefs.setString('current_project_id', projectId);
      await prefs.setString('current_project_name', projectName);
      await prefs.setString('current_project_data', json.encode(project));
      await prefs.setString('companyId', companyId);
      await prefs.setString('userId', userId);
      
      // Save project manager role information
      await prefs.setString('current_user_role', 'project_manager');
      await prefs.setString('user_role_in_project', 'project_manager');
      await prefs.setBool('is_admin_in_project', false);
      await prefs.setBool('is_worker_in_project', false);
      await prefs.setBool('is_project_manager_in_project', true);
      await prefs.setBool('is_independent_controller_in_project', false);
      
      // Debug logging
      print('=== SAVED PROJECT MANAGER PROJECT DATA ===');
      print('Project ID: $projectId');
      print('Project Name: $projectName');
      print('Company ID: $companyId');
      print('User ID: $userId');
      print('Role: project_manager');
      print('=== END PROJECT MANAGER PROJECT DATA ===');
      
      // Print session data for debugging
      await ProjectSessionManager.printProjectSessionData();
      
      // Show success message for project manager
      _showToast('👨‍💼 Project Manager data loaded successfully!', Colors.green);
      
      // Note: Navigation will be handled by the dialog's Continue button
    } catch (e) {
      print('Error saving project manager data and navigating: $e');
      _showToast('Error navigating. Please try again.', Colors.red);
    }
  }

  Future<void> _saveDataAndNavigateAsWorker(Map<String, dynamic> project) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final selectedRole = prefs.getString('selected_login_role');
      
      // Extract project data
      final projectId = project['projectId']?.toString() ?? project['_id']?.toString() ?? '';
      final projectName = project['projectName']?.toString() ?? '';
      final companyId = project['companyId']?.toString() ?? '';
      final userId = prefs.getString('user_id') ?? '';
      
      // Save all project and user related data for worker
      await prefs.setString('selected_project_role', 'worker');
      await prefs.setString('projectId', projectId);
      await prefs.setString('current_project_id', projectId);
      await prefs.setString('current_project_name', projectName);
      await prefs.setString('current_project_data', json.encode(project));
      await prefs.setString('companyId', companyId);
      await prefs.setString('userId', userId);
      
      // Save worker role information
      await prefs.setString('current_user_role', 'worker');
      await prefs.setString('user_role_in_project', 'worker');
      await prefs.setBool('is_admin_in_project', false);
      await prefs.setBool('is_worker_in_project', true);
      await prefs.setBool('is_project_manager_in_project', false);
      await prefs.setBool('is_independent_controller_in_project', false);
      
      // Fetch complete user object with professions
      await _fetchWorkerUserData(projectId, companyId, selectedRole);
      
      // Debug logging
      print('=== SAVED WORKER PROJECT DATA ===');
      print('Project ID: $projectId');
      print('Project Name: $projectName');
      print('Company ID: $companyId');
      print('User ID: $userId');
      print('Role: worker');
      print('=== END WORKER PROJECT DATA ===');
      
      // Print session data for debugging
      await ProjectSessionManager.printProjectSessionData();
      
      // Show success message for worker
      _showToast('👷 Accessing as Worker\nNavigating to $projectName...', Colors.green);
      
      // Small delay for user feedback
      await Future.delayed(const Duration(milliseconds: 1500));
      
      // Navigate to home screen with drawer
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => HomeScreenWithDrawer(),
          ),
        );
      }
    } catch (e) {
      print('Error saving worker data and navigating: $e');
      _showToast('Error navigating. Please try again.', Colors.red);
    }
  }

  /// Navigate directly to HomeScreenWithDrawer with the selected role
  /// No role dialogs, just use the role from the role picker
  Future<void> _navigateDirectlyWithRole(Map<String, dynamic> project, String? selectedRole) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Extract project data
      final projectId = project['projectId']?.toString() ?? project['_id']?.toString() ?? '';
      final projectName = project['projectName']?.toString() ?? '';
      final companyId = project['companyId']?.toString() ?? '';
      final userId = prefs.getString('user_id') ?? '';
      
      // Normalize role name
      String normalizedRole = 'worker'; // default
      if (selectedRole != null) {
        switch (selectedRole.toLowerCase()) {
          case 'admin':
            normalizedRole = 'admin';
            break;
          case 'project manager':
          case 'project_manager':
            normalizedRole = 'project_manager';
            break;
          case 'independent controller':
          case 'independent_controller':
            normalizedRole = 'independent_controller';
            break;
          case 'worker':
            normalizedRole = 'worker';
            break;
          default:
            normalizedRole = 'worker';
        }
      }
      
      // Save all project and user related data
      await prefs.setString('selected_project_role', normalizedRole);
      await prefs.setString('projectId', projectId);
      await prefs.setString('current_project_id', projectId);
      await prefs.setString('current_project_name', projectName);
      await prefs.setString('current_project_data', json.encode(project));
      await prefs.setString('companyId', companyId);
      await prefs.setString('userId', userId);
      
      // Save role information
      await prefs.setString('current_user_role', normalizedRole);
      await prefs.setString('user_role_in_project', normalizedRole);
      await prefs.setBool('is_admin_in_project', normalizedRole == 'admin');
      await prefs.setBool('is_worker_in_project', normalizedRole == 'worker');
      await prefs.setBool('is_project_manager_in_project', normalizedRole == 'project_manager');
      await prefs.setBool('is_independent_controller_in_project', normalizedRole == 'independent_controller');
      
      // Debug logging
      print('=== DIRECT NAVIGATION DATA SAVED ===');
      print('Project ID: $projectId');
      print('Project Name: $projectName');
      print('Company ID: $companyId');
      print('User ID: $userId');
      print('Role: $normalizedRole');
      print('=== END DIRECT NAVIGATION DATA ===');
      
      // Show success message
      _showToast('🔒 Accessing as ${selectedRole ?? 'Worker'}\nNavigating to $projectName...', Colors.green);
      
      // Small delay for user feedback
      await Future.delayed(const Duration(milliseconds: 1500));
      
      // Navigate to home screen with drawer
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => HomeScreenWithDrawer(),
          ),
        );
      }
    } catch (e) {
      print('Error in direct navigation: $e');
      _showToast('Error navigating. Please try again.', Colors.red);
    }
  }

  Future<void> _saveDataAndNavigateAsIndependentController(Map<String, dynamic> project) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final selectedRole = prefs.getString('selected_login_role');
      
      // Extract project data
      final projectId = project['projectId']?.toString() ?? project['_id']?.toString() ?? '';
      final projectName = project['projectName']?.toString() ?? '';
      final companyId = project['companyId']?.toString() ?? '';
      final userId = prefs.getString('user_id') ?? '';
      
      // Save all project and user related data for independent controller
      await prefs.setString('selected_project_role', 'independent_controller');
      await prefs.setString('projectId', projectId);
      await prefs.setString('current_project_id', projectId);
      await prefs.setString('current_project_name', projectName);
      await prefs.setString('current_project_data', json.encode(project));
      await prefs.setString('companyId', companyId);
      await prefs.setString('userId', userId);
      
      // Save independent controller role information
      await prefs.setString('current_user_role', 'independent_controller');
      await prefs.setString('user_role_in_project', 'independent_controller');
      await prefs.setBool('is_admin_in_project', false);
      await prefs.setBool('is_worker_in_project', false);
      await prefs.setBool('is_project_manager_in_project', false);
      await prefs.setBool('is_independent_controller_in_project', true);
      
      // Fetch complete user object with professions
      await _fetchIndependentControllerUserData(projectId, companyId, selectedRole);
      
      // Debug logging
      print('=== SAVED INDEPENDENT CONTROLLER PROJECT DATA ===');
      print('Project ID: $projectId');
      print('Project Name: $projectName');
      print('Company ID: $companyId');
      print('User ID: $userId');
      print('Role: independent_controller');
      print('=== END INDEPENDENT CONTROLLER PROJECT DATA ===');
      
      // Print session data for debugging
      await ProjectSessionManager.printProjectSessionData();
      
      // Show success message for independent controller
      _showToast('🔒 Accessing as Independent Controller\nNavigating to $projectName...', Colors.green);
      
      // Small delay for user feedback
      await Future.delayed(const Duration(milliseconds: 1500));
      
      // Navigate to home screen with drawer
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => HomeScreenWithDrawer(),
          ),
        );
      }
    } catch (e) {
      print('Error saving independent controller data and navigating: $e');
      _showToast('Error navigating. Please try again.', Colors.red);
    }
  }

  Future<void> _fetchIndependentControllerUserData(String projectId, String companyId, String? selectedRole) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString('user_data');
      
      if (userDataString != null) {
        final userData = json.decode(userDataString);
        
        // Save the complete user data for independent controller
        await prefs.setString('user_data', json.encode(userData));
        
        print('=== INDEPENDENT CONTROLLER USER DATA SAVED ===');
        print('User ID: ${userData['_id'] ?? userData['id']}');
        print('Username: ${userData['username']}');
        print('Role: ${userData['role']}');
        print('Company ID: $companyId');
        print('Project ID: $projectId');
        print('=== END INDEPENDENT CONTROLLER USER DATA ===');
      }
    } catch (e) {
      print('Error fetching independent controller user data: $e');
    }
  }

  Future<void> _fetchProjectManagerUserData(String projectId, String companyId, String? selectedRole, Map<String, dynamic> project) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString('user_data');
      
      if (userDataString == null) {
        print('ERROR: User data not found for project manager data fetch');
        return;
      }

      final userData = json.decode(userDataString);
      final userEmail = userData['username'];
      
      if (userEmail == null) {
        print('ERROR: User email not found for project manager data fetch');
        return;
      }

      print('=== FETCHING PROJECT MANAGER USER DATA ===');
      print('User Email: $userEmail');
      print('Company ID: $companyId');
      print('Project ID: $projectId');
      print('Selected Role: $selectedRole');

      // Call API to fetch all users assigned to this project
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-project-users'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({
          'email': userEmail,
          'companyId': companyId,
          'projectId': projectId,
          'roles': ['Worker', 'Subcontractor', 'Admin']
        }),
      ).timeout(const Duration(seconds: 30));

      print('Project users response status: ${response.statusCode}');
      print('Project users response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Project users data: $data');
        
        // Find the project manager from the users list
        List<dynamic> users = data['users'] ?? [];
        Map<String, dynamic>? projectManagerUser;
        
        // Find the user who is the actual Project Manager for this specific project
        for (var user in users) {
          // Check if this user has the projectId in their projectsId array
          // and is marked as Project Manager for this specific project
          if (user['projectsId'] != null && user['projectsId'] is List) {
            List<dynamic> userProjects = user['projectsId'];
            if (userProjects.contains(projectId)) {
              // This user is assigned to this project
              // Now check if they are the Project Manager for this project
              if (user['isProjectManager'] == 'yes' || user['isProjectManager'] == true) {
                projectManagerUser = user;
                print('Found Project Manager for this project: ${user['username']}');
                break;
              }
            }
          }
        }
        
        if (projectManagerUser != null) {
          print('Found Project Manager: ${projectManagerUser['username']}');
          
          // Save the project manager's complete user data
          await prefs.setString('project_manager_user_data', json.encode(projectManagerUser));
          await prefs.setString('project_manager_professions', json.encode(projectManagerUser['userProfession'] ?? []));
          
          // Extract subject matter IDs if available
          List<String> subjectMatterIds = [];
          if (projectManagerUser['userProfession'] != null) {
            for (var prof in projectManagerUser['userProfession']) {
              if (prof['SubjectMatterId'] != null) {
                subjectMatterIds.add(prof['SubjectMatterId'].toString());
              }
            }
          }
          await prefs.setString('project_manager_subject_matter_ids', json.encode(subjectMatterIds));
          
          print('=== PROJECT MANAGER USER DATA SAVED ===');
          print('Project Manager: ${projectManagerUser['username']}');
          print('Professions: ${projectManagerUser['userProfession']}');
          print('Subject Matter IDs: $subjectMatterIds');
          print('=== END PROJECT MANAGER USER DATA ===');
          
          // Show dialog with Project Manager user data
          _showProjectManagerUserDialog(projectManagerUser, subjectMatterIds, project);
        } else {
          print('WARNING: No project manager found for this project');
          _showToast('No Project Manager found for this project', Colors.orange);
        }
      } else {
        print('ERROR: Failed to fetch project users: ${response.statusCode}');
        final errorData = json.decode(response.body);
        print('Error details: ${errorData['error']}');
      }
    } catch (e) {
      print('Error fetching project manager user data: $e');
    }
  }

  Future<void> _fetchWorkerUserData(String projectId, String companyId, String? selectedRole) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString('user_data');
      
      if (userDataString == null) {
        print('ERROR: User data not found for worker data fetch');
        return;
      }

      final userData = json.decode(userDataString);
      final userEmail = userData['username'];
      
      if (userEmail == null) {
        print('ERROR: User email not found for worker data fetch');
        return;
      }

      print('=== FETCHING WORKER USER DATA ===');
      print('User Email: $userEmail');
      print('Company ID: $companyId');
      print('Project ID: $projectId');
      print('Role: Worker');

      // Call API to fetch complete user object with professions
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-worker-user-data'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({
          'email': userEmail,
          'companyId': companyId,
          'role': selectedRole ?? 'Worker',
          'projectId': projectId
        }),
      ).timeout(const Duration(seconds: 30));

      print('Worker user data response status: ${response.statusCode}');
      print('Worker user data response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Worker user data: $data');
        
        // Save complete user object with professions
        await prefs.setString('worker_user_data', json.encode(data['user']));
        await prefs.setString('worker_professions', json.encode(data['professions'] ?? []));
        await prefs.setString('worker_subject_matter_ids', json.encode(data['subjectMatterIds'] ?? []));
        
        print('=== WORKER USER DATA SAVED ===');
        print('User Data: ${data['user']}');
        print('Professions: ${data['professions']}');
        print('Subject Matter IDs: ${data['subjectMatterIds']}');
        print('=== END WORKER USER DATA ===');
        
        // Verify the data was saved correctly
        final savedSubjectMatterIds = prefs.getString('worker_subject_matter_ids');
        print('=== VERIFICATION ===');
        print('Saved worker_subject_matter_ids: $savedSubjectMatterIds');
        print('=== END VERIFICATION ===');
      } else {
        print('ERROR: Failed to fetch worker user data: ${response.statusCode}');
        final errorData = json.decode(response.body);
        print('Error details: ${errorData['error']}');
      }
    } catch (e) {
      print('Error fetching worker user data: $e');
    }
  }

  Future<void> _saveDataAndNavigate(String userRole, Map<String, dynamic> project, bool isProjectManager) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Extract project data
      final projectId = project['projectId']?.toString() ?? project['_id']?.toString() ?? '';
      final projectName = project['projectName']?.toString() ?? '';
      final companyId = project['companyId']?.toString() ?? '';
      final userId = prefs.getString('user_id') ?? '';
      
      // Get user's base role from stored data
      final userDataString = prefs.getString('user_data');
      String baseUserRole = 'Worker'; // Default fallback
      if (userDataString != null) {
        final userData = json.decode(userDataString);
        baseUserRole = userData['role'] ?? 'Worker';
      }
      
      // Determine the roles to save based on the specific rules
      List<String> rolesToSave = [];
      
      // Rule 1: If user is Worker and API confirms Project Manager → save both
      if (baseUserRole.toLowerCase() == 'worker' && isProjectManager) {
        rolesToSave = ['Worker', 'Project Manager'];
      }
      // Rule 2: If user is Worker but not Project Manager → save only Worker
      else if (baseUserRole.toLowerCase() == 'worker' && !isProjectManager) {
        rolesToSave = ['Worker'];
      }
      // Rule 3: If user is Independent Controller and API confirms Project Manager → save both
      else if (baseUserRole.toLowerCase() == 'independent controller' && isProjectManager) {
        rolesToSave = ['Independent Controller', 'Project Manager'];
      }
      // Rule 4: If user is Independent Controller but not Project Manager → save only Independent Controller
      else if (baseUserRole.toLowerCase() == 'independent controller' && !isProjectManager) {
        rolesToSave = ['Independent Controller'];
      }
      // Rule 5: If user has "some other" role and API confirms Project Manager → save only Project Manager
      else if (baseUserRole.toLowerCase() != 'worker' && 
               baseUserRole.toLowerCase() != 'independent controller' && 
               baseUserRole.toLowerCase() != 'admin' && 
               isProjectManager) {
        rolesToSave = ['Project Manager'];
      }
      // Rule 6: If user has "some other" role and API doesn't confirm Project Manager → keep original role
      else if (baseUserRole.toLowerCase() != 'worker' && 
               baseUserRole.toLowerCase() != 'independent controller' && 
               baseUserRole.toLowerCase() != 'admin' && 
               !isProjectManager) {
        rolesToSave = [baseUserRole];
      }
      // Rule 7: Handle special cases like 'both' role
      else if (userRole.toLowerCase() == 'both') {
        rolesToSave = ['Worker', 'Project Manager'];
      }
      // Rule 8: Handle explicit project manager role
      else if (userRole.toLowerCase() == 'project manager') {
        rolesToSave = ['Project Manager'];
      }
      // Default fallback
      else {
        rolesToSave = [baseUserRole];
      }
      
      // Determine the primary role for navigation (first in the list)
      String selectedRole = rolesToSave.isNotEmpty ? rolesToSave.first.toLowerCase() : 'worker';
      
      // Save all project and user related data
      await prefs.setString('selected_project_role', selectedRole);
      await prefs.setString('projectId', projectId);
      await prefs.setString('current_project_id', projectId);
      await prefs.setString('current_project_name', projectName);
      await prefs.setString('current_project_data', json.encode(project));
      await prefs.setString('companyId', companyId);
      await prefs.setString('userId', userId);
      
      // Save the base user role
      await prefs.setString('current_user_role', baseUserRole);
      
      // Save the determined roles information
      await prefs.setString('user_role_in_project', rolesToSave.join(', '));
      await prefs.setBool('is_worker_in_project', rolesToSave.contains('Worker'));
      await prefs.setBool('is_project_manager_in_project', rolesToSave.contains('Project Manager'));
      await prefs.setBool('is_independent_controller_in_project', rolesToSave.contains('Independent Controller'));
      
      // Save the list of roles for future reference
      await prefs.setStringList('user_roles_in_project', rolesToSave);
      
      // If user has Worker role (either alone or combined), fetch and save professions
      if (rolesToSave.contains('Worker')) {
        await _fetchAndSaveUserProfessions(userId, companyId, projectId);
      }
      
      // Debug logging
      print('=== SAVED PROJECT DATA ===');
      print('Project ID: $projectId');
      print('Project Name: $projectName');
      print('Company ID: $companyId');
      print('User ID: $userId');
      print('Base User Role: $baseUserRole');
      print('API User Role: $userRole');
      print('Is Confirmed Project Manager: $isProjectManager');
      print('Roles to Save: $rolesToSave');
      print('Selected Primary Role: $selectedRole');
      print('=== END PROJECT DATA ===');
      
      // Print session data for debugging
      await ProjectSessionManager.printProjectSessionData();
      
      // Show success message based on roles
      String roleMessage;
      if (rolesToSave.length > 1) {
        roleMessage = '👨‍💼 You have multiple roles: ${rolesToSave.join(' & ')}';
      } else {
        switch (rolesToSave.first.toLowerCase()) {
          case 'worker':
            roleMessage = '👷 Accessing as Worker';
            break;
          case 'project manager':
            roleMessage = '👨‍💼 Accessing as Project Manager';
            break;
          case 'independent controller':
            roleMessage = '🔒 Accessing as Independent Controller';
            break;
          default:
            roleMessage = '📋 Accessing as ${rolesToSave.first}';
        }
      }
      
      _showToast('$roleMessage\nNavigating to $projectName...', Colors.green);
      
      // Small delay for user feedback
      await Future.delayed(const Duration(milliseconds: 1500));
      
      // Navigate to home screen with drawer
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => HomeScreenWithDrawer(),
          ),
        );
      }
    } catch (e) {
      print('Error saving data and navigating: $e');
      _showToast('Error navigating. Please try again.', Colors.red);
    }
  }

  Future<void> _fetchAndSaveUserProfessions(String userId, String companyId, String projectId) async {
    try {
      print('Fetching user professions for userId: $userId, companyId: $companyId, projectId: $projectId');
      
      // First, get user details to find their professions
      final userResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-user-detail/$userId'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));

      print('User details response status: ${userResponse.statusCode}');
      print('User details response body: ${userResponse.body}');

      if (userResponse.statusCode == 200) {
        final userData = json.decode(userResponse.body);
        final userProfessions = userData['userProfession'];
        
        print('User professions from API: $userProfessions');
        
        if (userProfessions != null && userProfessions.isNotEmpty) {
          // Extract profession IDs
          List<String> professionIds = [];
          if (userProfessions is List) {
            for (var profession in userProfessions) {
              if (profession['_id'] != null) {
                professionIds.add(profession['_id'].toString());
              }
            }
          } else if (userProfessions is Map && userProfessions['_id'] != null) {
            professionIds.add(userProfessions['_id'].toString());
          }
          
          if (professionIds.isNotEmpty) {
            // Save profession IDs locally
            final prefs = await SharedPreferences.getInstance();
            await prefs.setStringList('user_profession_ids', professionIds);
            await prefs.setString('user_professions_data', json.encode(userProfessions));
            
            print('Saved user profession IDs: $professionIds');
            
            // Fetch subject matter IDs for these professions
            await _fetchSubjectMatterIds(professionIds, companyId, projectId);
          } else {
            print('No valid profession IDs found in user professions data');
          }
        } else {
          print('No professions found for user or professions data is empty');
        }
      } else {
        print('Failed to fetch user details: ${userResponse.statusCode}');
        print('Error response: ${userResponse.body}');
      }
    } catch (e) {
      print('Error fetching user professions: $e');
    }
  }

  Future<void> _fetchSubjectMatterIds(List<String> professionIds, String companyId, String projectId) async {
    try {
      print('Fetching subject matter IDs for professions: $professionIds');
      
      // Get company professions to find subject matter IDs
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-company-professions?companyId=$companyId&projectId=$projectId'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));

      print('Company professions response status: ${response.statusCode}');
      print('Company professions response body: ${response.body}');

      if (response.statusCode == 200) {
        final professions = json.decode(response.body);
        List<String> subjectMatterIds = [];
        
        print('Company professions data: $professions');
        
        // Find subject matter IDs for user's professions
        for (var profession in professions) {
          if (profession['_id'] != null && 
              professionIds.contains(profession['_id'].toString()) &&
              profession['subjectMatterId'] != null) {
            subjectMatterIds.add(profession['subjectMatterId'].toString());
          }
        }
        
        if (subjectMatterIds.isNotEmpty) {
          // Save subject matter IDs locally
          final prefs = await SharedPreferences.getInstance();
          await prefs.setStringList('user_subject_matter_ids', subjectMatterIds);
          await prefs.setString('user_subject_matter_data', json.encode(subjectMatterIds));
          
          print('Saved subject matter IDs: $subjectMatterIds');
        } else {
          print('No subject matter IDs found for user professions');
          print('Available professions in company: ${professions.map((p) => '${p['_id']}: ${p['subjectMatterId']}').toList()}');
        }
      } else {
        print('Failed to fetch company professions: ${response.statusCode}');
        print('Error response: ${response.body}');
      }
    } catch (e) {
      print('Error fetching subject matter IDs: $e');
    }
  }

  void _showToast(String message, Color color) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.lato(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          backgroundColor: color,
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  void _showProjectManagerUserDialog(Map<String, dynamic> userData, List<String> subjectMatterIds, Map<String, dynamic> project) {
    showDialog(
      context: context,
      barrierDismissible: false, // Prevent dismissing by tapping outside
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('👨‍💼 Project Manager User Data'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildInfoRow('Email', userData['username'] ?? 'N/A'),
                _buildInfoRow('Name', userData['name'] ?? 'N/A'),
                _buildInfoRow('Role', userData['role'] ?? 'N/A'),
                _buildInfoRow('Phone', userData['phone'] ?? 'N/A'),
                _buildInfoRow('Company ID', userData['companyId'] ?? 'N/A'),
                _buildInfoRow('Is Project Manager', userData['isProjectManager']?.toString() ?? 'N/A'),
                _buildInfoRow('User ID', userData['_id']?.toString() ?? 'N/A'),
                const SizedBox(height: 10),
                const Text('Professions:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 5),
                if (userData['userProfession'] != null && userData['userProfession'].isNotEmpty)
                  ...userData['userProfession'].map<Widget>((prof) => 
                    Padding(
                      padding: const EdgeInsets.only(left: 10, bottom: 2),
                      child: Text('• ${prof['professionName'] ?? 'Unknown'} (ID: ${prof['SubjectMatterId'] ?? 'N/A'})'),
                    )
                  ).toList()
                else
                  const Text('No professions found', style: TextStyle(fontStyle: FontStyle.italic)),
                const SizedBox(height: 10),
                const Text('Subject Matter IDs:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 5),
                if (subjectMatterIds.isNotEmpty)
                  Text(subjectMatterIds.join(', '))
                else
                  const Text('No subject matter IDs found', style: TextStyle(fontStyle: FontStyle.italic)),
                const SizedBox(height: 10),
                const Text('Projects:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 5),
                if (userData['projectsId'] != null && userData['projectsId'].isNotEmpty)
                  Text(userData['projectsId'].join(', '))
                else
                  const Text('No projects assigned', style: TextStyle(fontStyle: FontStyle.italic)),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close dialog
                _navigateToProjectManagerHome(project); // Navigate to home screen
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToProjectManagerHome(Map<String, dynamic> project) {
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => HomeScreenWithDrawer(),
        ),
      );
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.lato(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: const Color(0xFFEF4444),
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }



  List<Map<String, dynamic>> get filteredProjects {
    if (searchQuery.isEmpty) {
      return projects;
    }
    
    return projects.where((project) {
      final projectName = project['projectName']?.toString().toLowerCase() ?? '';
      final address = project['address']?.toString().toLowerCase() ?? '';
      final city = project['city']?.toString().toLowerCase() ?? '';
      final description = project['description']?.toString().toLowerCase() ?? '';
      
      return projectName.contains(searchQuery.toLowerCase()) ||
             address.contains(searchQuery.toLowerCase()) ||
             city.contains(searchQuery.toLowerCase()) ||
             description.contains(searchQuery.toLowerCase());
    }).toList();
  }

  IconData _getProjectIcon(String? projectName) {
    if (projectName == null) return Icons.work;
    
    final name = projectName.toLowerCase();
    if (name.contains('building') || name.contains('construction')) {
      return Icons.business;
    } else if (name.contains('house') || name.contains('residential')) {
      return Icons.home;
    } else if (name.contains('bridge')) {
      return Icons.account_balance;
    } else if (name.contains('road')) {
      return Icons.alt_route;
    } else if (name.contains('school')) {
      return Icons.school;
    } else if (name.contains('hospital')) {
      return Icons.local_hospital;
    } else {
      return Icons.construction;
    }
  }

  double _calculateProgress(String? startDate, String? endDate) {
    if (startDate == null || endDate == null) return 0.0;
    
    try {
      final start = DateTime.parse(startDate);
      final end = DateTime.parse(endDate);
      final now = DateTime.now();
      
      if (now.isBefore(start)) return 0.0;
      if (now.isAfter(end)) return 1.0;
      
      final totalDuration = end.difference(start).inDays;
      final elapsedDuration = now.difference(start).inDays;
      
      return (elapsedDuration / totalDuration).clamp(0.0, 1.0);
    } catch (e) {
      return 0.0;
    }
  }

  String _getProgressText(double progress) {
    return '${(progress * 100).round()}%';
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'active':
        return const Color(0xFF10B981);
      case 'completed':
        return const Color(0xFF059669);
      case 'on_hold':
        return const Color(0xFFF59E0B);
      case 'cancelled':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF6B7280);
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    final displayProjects = filteredProjects;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFF001F54),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Row(
                children: [
                  Text(
                    'Dashboard',
                    style: GoogleFonts.lato(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: isTablet ? 28 : 22,
                    ),
                  ),
                  const Spacer(),
                  // Settings button
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SettingsScreen(),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.settings,
                        color: Colors.white,
                        size: 24,
                      ),
                      tooltip: 'Settings',
                    ),
                  ),
                ],
              ),
            ),
            
            // Welcome & Search
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              
                  const SizedBox(height: 8),
                  Text(
                    'Select a project from your companies to get started',
                    style: GoogleFonts.lato(
                      fontSize: isTablet ? 16 : 14,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: TextField(
                            onChanged: (value) {
                              setState(() {
                                searchQuery = value;
                              });
                            },
                            decoration: InputDecoration(
                              hintText: 'Search projects...',
                              hintStyle: GoogleFonts.lato(
                                color: const Color(0xFF9CA3AF),
                                fontSize: 14,
                              ),
                              prefixIcon: const Icon(
                                Icons.search,
                                color: Color(0xFF6B7280),
                                size: 20,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            ),
                            style: GoogleFonts.lato(fontSize: 14),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF001F54),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF001F54).withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.refresh, color: Colors.white, size: 20),
                          onPressed: () {
                            setState(() {
                              isLoading = true;
                            });
                            _fetchUserProjects();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            // Projects List
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 15,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          'Your Companies & Projects',
                          style: GoogleFonts.lato(
                            fontWeight: FontWeight.bold,
                            fontSize: isTablet ? 20 : 18,
                            color: const Color(0xFF1F2937),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF001F54).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${displayProjects.length} of ${projects.length}',
                            style: GoogleFonts.lato(
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                              color: const Color(0xFF001F54),
                            ),
                          ),
                        ),
                        if (isLoading) ...[
                          const SizedBox(width: 12),
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF001F54),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: isLoading
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: Color(0xFF001F54),
                              ),
                            )
                          : displayProjects.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(20),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF3F4F6),
                                          borderRadius: BorderRadius.circular(50),
                                        ),
                                        child: Icon(
                                          searchQuery.isNotEmpty ? Icons.search_off : Icons.work_off,
                                          size: 48,
                                          color: const Color(0xFF6B7280),
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        searchQuery.isNotEmpty 
                                            ? 'No projects found'
                                            : 'No projects assigned',
                                        style: GoogleFonts.lato(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFF374151),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        searchQuery.isNotEmpty 
                                            ? 'Try adjusting your search terms'
                                            : 'Contact your administrator for project access',
                                        style: GoogleFonts.lato(
                                          fontSize: 14,
                                          color: const Color(0xFF6B7280),
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                      if (searchQuery.isNotEmpty) ...[
                                        const SizedBox(height: 16),
                                        ElevatedButton(
                                          onPressed: () {
                                            setState(() {
                                              searchQuery = '';
                                            });
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF001F54),
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                          ),
                                          child: Text(
                                            'Clear Search',
                                            style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                )
                              : RefreshIndicator(
                                  onRefresh: _fetchUserProjects,
                                  child: ListView.separated(
                                    itemCount: displayProjects.length,
                                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                                    itemBuilder: (context, idx) {
                                      final project = displayProjects[idx];
                                      final progress = _calculateProgress(
                                        project['startDate'],
                                        project['endDate'],
                                      );
                                      
                                      return InkWell(
                                        onTap: () async {
                                          // Validate project data before proceeding
                                          if (project is Map<String, dynamic> && project.isNotEmpty) {
                                            print('=== TAPPING PROJECT ===');
                                            print('Project data: $project');
                                            print('Project type: ${project.runtimeType}');
                                            print('=== END TAPPING PROJECT ===');
                                            
                                            // Get selected role and navigate directly
                                            final prefs = await SharedPreferences.getInstance();
                                            final selectedRole = prefs.getString('selected_login_role');
                                            
                                            print('=== DIRECT NAVIGATION ===');
                                            print('Selected role: $selectedRole');
                                            print('Navigating directly to HomeScreenWithDrawer');
                                            print('=== END DIRECT NAVIGATION ===');
                                            
                                            await _navigateDirectlyWithRole(project, selectedRole);
                                          } else {
                                            print('Invalid project data in list item: $project');
                                            _showToast('Invalid project data. Please try again.', Colors.red);
                                          }
                                        },
                                        borderRadius: BorderRadius.circular(16),
                                        child: Container(
                                          padding: const EdgeInsets.all(16),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(16),
                                            border: Border.all(
                                              color: const Color(0xFFE5E7EB),
                                              width: 1,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.02),
                                                blurRadius: 4,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(12),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF001F54).withOpacity(0.1),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: Icon(
                                                  _getProjectIcon(project['projectName']),
                                                  color: const Color(0xFF001F54),
                                                  size: 24,
                                                ),
                                              ),
                                              const SizedBox(width: 16),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      project['projectName'] ?? 'Unknown Project',
                                                      style: GoogleFonts.lato(
                                                        fontWeight: FontWeight.w700,
                                                        fontSize: isTablet ? 16 : 15,
                                                        color: const Color(0xFF1F2937),
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      project['companyName'] ?? 'Unknown Company',
                                                      style: GoogleFonts.lato(
                                                        fontSize: isTablet ? 13 : 12,
                                                        color: const Color(0xFF001F54),
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      '${project['city'] ?? ''}, ${project['address'] ?? ''}',
                                                      style: GoogleFonts.lato(
                                                        fontSize: isTablet ? 13 : 12,
                                                        color: const Color(0xFF6B7280),
                                                      ),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    if (project['status'] != null) ...[
                                                      const SizedBox(height: 8),
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                          vertical: 4,
                                                        ),
                                                        decoration: BoxDecoration(
                                                          color: _getStatusColor(project['status']).withOpacity(0.1),
                                                          borderRadius: BorderRadius.circular(12),
                                                        ),
                                                        child: Text(
                                                          project['status'].toString().toUpperCase(),
                                                          style: GoogleFonts.lato(
                                                            fontSize: 10,
                                                            fontWeight: FontWeight.w700,
                                                            color: _getStatusColor(project['status']),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                              Column(
                                                children: [
                                                  Text(
                                                    _getProgressText(progress),
                                                    style: GoogleFonts.lato(
                                                      fontWeight: FontWeight.w700,
                                                      fontSize: isTablet ? 15 : 13,
                                                      color: const Color(0xFF001F54),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  SizedBox(
                                                    width: 60,
                                                    child: ClipRRect(
                                                      borderRadius: BorderRadius.circular(4),
                                                      child: LinearProgressIndicator(
                                                        value: progress,
                                                        backgroundColor: const Color(0xFFE5E7EB),
                                                        color: _getStatusColor(project['status']),
                                                        minHeight: 6,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
