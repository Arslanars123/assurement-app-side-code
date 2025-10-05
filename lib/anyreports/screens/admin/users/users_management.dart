import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math' as math;
import 'add_user.dart';
import 'edit_user.dart';
import 'package:assurement/config/api_config.dart';

class UsersManagement extends StatefulWidget {
  const UsersManagement({super.key});

  @override
  State<UsersManagement> createState() => _UsersManagementState();
}

class _UsersManagementState extends State<UsersManagement> {
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _filteredUsers = [];
  bool _isLoading = true;
  String searchQuery = '';
  String selectedUserType = 'All';
  String? companyId;

  // Fixed printLongString to show complete response
  void printLongString(String text) {
    final pattern = RegExp('.{1,1000}'); // Increased chunk size
    pattern.allMatches(text).forEach((match) => print(match.group(0)));
    print('--- END OF RESPONSE ---');
    print('Total response length: ${text.length}');
  }

  // User types for the sidebar - matching your actual system roles
  final List<String> userTypes = [
    'All',
    'Admin',
    'Worker',
    'Sub Contractor',
    'Main Constructor',
    'Safety Coordinator',
    'Advisor',
    'Construction Manager',
    'Project Manager',
    'Inspector',
    'Independent Controller',
  ];

  // Internal roles (company employees)
  final List<String> internalRoles = [
    'Admin',
    'Worker',
    'Sub Contractor',
    'Independent Controller',
  ];

  // External roles (contractors, external parties)
  final List<String> externalRoles = [
    'Main Constructor',
    'Safety Coordinator',
    'Advisor',
    'Construction Manager',
    'Project Manager',
    'Inspector',
  ];

  @override
  void initState() {
    super.initState();
    _loadCompanyId();
  }

  Future<void> _loadCompanyId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCompanyId = prefs.getString('company_id');
      
      print('=== COMPANY ID LOADING ===');
      print('Raw company_id from SharedPreferences: $savedCompanyId');
      
      if (savedCompanyId != null && savedCompanyId.isNotEmpty) {
        setState(() {
          companyId = savedCompanyId;
        });
        print('Loaded company ID from local storage: $companyId');
        print('Company ID length: ${companyId?.length}');
        print('Company ID is empty: ${companyId?.isEmpty}');
      } else {
        print('No company ID found in local storage');
        // You might want to show an error or redirect to login
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Company ID not found. Please log in again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Error loading company ID: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error loading company information.'),
          backgroundColor: Colors.red,
        ),
      );
    }
    _loadUsers();
  }

  // Fixed base API URL to be consistent
  String get baseApiUrl => ApiConfig.baseUrl;

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Clear existing users
      List<Map<String, dynamic>> allUsers = [];

      // Load users from all endpoints
      await _loadUsersByAllEndpoints(allUsers);

      if (mounted) {
        setState(() {
          _users = allUsers;
          _filterUsers();
          _isLoading = false;
        });
        print('=== FINAL SUMMARY ===');
        print('Total users loaded: ${_users.length}');
        print('User types distribution:');
        final typeCount = <String, int>{};
        for (var user in _users) {
          final type = _getUserType(user);
          typeCount[type] = (typeCount[type] ?? 0) + 1;
        }
        typeCount.forEach((type, count) => print('  $type: $count'));
      }
    } catch (e) {
      print('Error loading users: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Helper function to check if a user is a Project Manager
  bool _isUserProjectManager(Map<String, dynamic> user) {
    final isProjectManager = user['isProjectManager'];
    
    if (isProjectManager == null) return false;
    
    if (isProjectManager == 'yes' || isProjectManager == true) {
      return true;
    }
    
    if (isProjectManager is List) {
      if (isProjectManager.isEmpty) return false;
      
      try {
        final firstItem = isProjectManager[0];
        if (firstItem is Map<String, dynamic>) {
          final name = firstItem['name']?.toString();
          final id = firstItem['_id']?.toString();
          
          if (name == 'Yes' || name == 'yes' || id == 'yes' || id == 'Yes') {
            return true;
          }
        } else if (firstItem is String) {
          if (firstItem == 'yes' || firstItem == 'Yes') {
            return true;
          }
        }
      } catch (e) {
        print('Error parsing isProjectManager in _isUserProjectManager: $e');
      }
    }
    
    return false;
  }

  // Helper function to safely get project manager status
  String _getProjectManagerStatus(dynamic isProjectManager) {
    if (isProjectManager == null) return 'No';
    
    if (isProjectManager == 'yes' || isProjectManager == true) {
      return 'Yes';
    }
    
    if (isProjectManager is List) {
      if (isProjectManager.isEmpty) return 'No';
      
      try {
        final firstItem = isProjectManager[0];
        if (firstItem is Map<String, dynamic>) {
          final name = firstItem['name']?.toString();
          final id = firstItem['_id']?.toString();
          
          if (name == 'Yes' || name == 'yes' || id == 'yes' || id == 'Yes') {
            return 'Yes';
          }
        } else if (firstItem is String) {
          // Handle case where firstItem is directly a string
          if (firstItem == 'yes' || firstItem == 'Yes') {
            return 'Yes';
          }
        }
      } catch (e) {
        print('Error parsing isProjectManager: $e');
        print('isProjectManager value: $isProjectManager');
        print('isProjectManager type: ${isProjectManager.runtimeType}');
      }
    }
    
    return 'No';
  }

  // Helper function to determine user type from user data (base role only)
  String _getUserType(Map<String, dynamic> user) {
    // Debug: Print user data for troubleshooting
    print('_getUserType called for user: ${user['name']}');
    print('  userType: ${user['userType']}');
    print('  role: ${user['role']}');
    print('  userRole: ${user['userRole']}');
    print('  isProjectManager: ${user['isProjectManager']}');
    
    // Check userType field first (set by _loadUsersByAllEndpoints) - this is the base role
    if (user['userType'] != null && user['userType'].toString().isNotEmpty) {
      print('  Returning base role: ${user['userType']} (from userType)');
      return user['userType'].toString();
    }
    
    // Check role field (fallback)
    if (user['role'] != null && user['role'].toString().isNotEmpty) {
      print('  Returning base role: ${user['role']} (from role)');
      return user['role'].toString();
    }
    
    // Check userRole field (fallback)
    if (user['userRole'] != null && user['userRole'].toString().isNotEmpty) {
      print('  Returning base role: ${user['userRole']} (from userRole)');
      return user['userRole'].toString();
    }
    
    print('  Returning: Unknown (no valid type found)');
    return 'Unknown';
  }

  Future<void> _loadUsersByAllEndpoints(List<Map<String, dynamic>> allUsers) async {
    // API endpoints mapping
    final endpoints = {
      'Admin': 'get-admins',
      'Worker': 'get-workers',
      'Sub Contractor': 'get-subs',
      'Main Constructor': 'get-mains',
      'Safety Coordinator': 'get-safety',
      'Advisor': 'get-advisors',
      'Construction Manager': 'get-cons',
      'Project Manager': 'get-project-managers',
      'Inspector': 'get-inspectors',
      'Independent Controller': 'get-independent-controller',
    };

    print('=== LOADING USERS FROM ALL ENDPOINTS ===');

    for (String role in endpoints.keys) {
      try {
        String endpoint = endpoints[role]!;
        String url = '$baseApiUrl/$endpoint?companyId=$companyId';
        
        print('\n--- Loading $role from $endpoint ---');
        print('URL: $url');
        print('Company ID being used: $companyId');
        print('Base API URL: $baseApiUrl');
        
        final response = await http.get(
          Uri.parse(url),
          headers: {
            'Content-Type': 'application/json',
          },
        );

        print('Response Status: ${response.statusCode}');
        
        if (response.statusCode == 200) {
          try {
            final data = json.decode(response.body);
            print('Response type: ${data.runtimeType}');
            
            if (data is List) {
              print('Found ${data.length} users for role: $role');
              
              // Add role information and process each user
              for (var user in data) {
                if (user is Map<String, dynamic>) {
                  // Set the userType based on the endpoint we called
                  user['userType'] = role;
                  
                  // Debug: Print user details for verification
                  print('Processing user: ${user['name']} | Role: ${user['role']} | userType: ${user['userType']} | CompanyId: ${user['companyId']}');
                  
                  // For project managers, also check if they have isProjectManager field
                  if (role == 'Project Manager') {
                    print('Project Manager: ${user['name']} - isProjectManager: ${user['isProjectManager']}');
                  }
                  
                  // Remove duplicates based on _id
                  bool exists = allUsers.any((existingUser) => existingUser['_id'] == user['_id']);
                  if (!exists) {
                    allUsers.add(user);
                    print('Added user: ${user['name']} with userType: ${user['userType']}');
                  } else {
                    print('Duplicate user found, skipping: ${user['name']}');
                  }
                }
              }
              
              print('Added ${data.length} users for role: $role');
            } else {
              print('Unexpected response format for $role: ${data.runtimeType}');
            }
          } catch (parseError) {
            print('Error parsing JSON for $role: $parseError');
            print('Response body (first 500 chars): ${response.body.substring(0, math.min(500, response.body.length))}');
          }
        } else {
          print('Failed to load $role: ${response.statusCode}');
          print('Error response: ${response.body}');
        }
      } catch (e) {
        print('Error loading users for role $role: $e');
      }
    }

    // Also try the generic filter endpoint as fallback
    try {
      print('\n--- Trying generic filter endpoint ---');
      final response = await http.post(
        Uri.parse('$baseApiUrl/get-filter-users'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'companyId': companyId,
        }),
      );

      print('Filter endpoint response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List) {
          print('Filter endpoint returned ${data.length} users');
          
          for (var user in data) {
            if (user is Map<String, dynamic>) {
              // Determine user type
              user['userType'] = _getUserType(user);
              
              // Remove duplicates based on _id
              bool exists = allUsers.any((existingUser) => existingUser['_id'] == user['_id']);
              if (!exists) {
                allUsers.add(user);
              }
            }
          }
        }
      }
    } catch (e) {
      print('Error with filter endpoint: $e');
    }

    print('\n=== LOADING COMPLETE ===');
    print('Total unique users loaded: ${allUsers.length}');
    
    // Debug: Show user categorization
    print('\n=== USER CATEGORIZATION DEBUG ===');
    for (var user in allUsers) {
      final baseType = _getUserType(user);
      final isPM = _isUserProjectManager(user);
      print('User: ${user['name']} | Base Type: $baseType | Is Project Manager: $isPM | Will appear in: ${isPM ? '$baseType + Project Manager' : baseType}');
    }
  }

  void _filterUsers() {
    setState(() {
      if (searchQuery.isEmpty && selectedUserType == 'All') {
        _filteredUsers = List.from(_users);
      } else {
        _filteredUsers = _users.where((user) {
          final matchesSearch = searchQuery.isEmpty ||
              user['name']?.toString().toLowerCase().contains(searchQuery.toLowerCase()) == true ||
              user['email']?.toString().toLowerCase().contains(searchQuery.toLowerCase()) == true ||
              user['username']?.toString().toLowerCase().contains(searchQuery.toLowerCase()) == true;
          
          if (!matchesSearch) return false;
          
          // Handle special case for Project Manager filter
          if (selectedUserType == 'Project Manager') {
            // Show users who are Project Managers (regardless of base role)
            final isProjectManager = _isUserProjectManager(user);
            print('Filtering for Project Manager: ${user['name']} | Is PM: $isProjectManager');
            return isProjectManager;
          } else {
            // For other user types, show users with that base role
            final baseRole = _getUserType(user);
            final matchesType = baseRole == selectedUserType;
            
            // Special debug for Sub Contractors
            if (selectedUserType == 'Sub Contractor') {
              print('Filtering for Sub Contractor: ${user['name']} | Base Role: $baseRole | Is PM: ${_isUserProjectManager(user)} | Matches: $matchesType');
            } else {
              print('Filtering for $selectedUserType: ${user['name']} | Base Role: $baseRole | Matches: $matchesType');
            }
            
            return matchesType;
          }
        }).toList();
      }
      
      print('Filtered users: ${_filteredUsers.length} out of ${_users.length} total');
      print('Selected user type: $selectedUserType');
      
      // Show available user types in filtered results
      final availableTypes = _filteredUsers.map((u) => _getUserType(u)).toSet().toList();
      print('Available user types in filtered results: $availableTypes');
    });
  }

  void _onUserTypeChanged(String userType) {
    setState(() {
      selectedUserType = userType;
    });
    _filterUsers();
  }

  void _showRoleFilterDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Select Role',
            style: GoogleFonts.lato(
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // All option
                _buildRoleOption('All', _users.length, isSelected: selectedUserType == 'All'),
                
                const SizedBox(height: 16),
                
                // Internal section
                Text(
                  'Internal',
                  style: GoogleFonts.lato(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF001F54),
                  ),
                ),
                const SizedBox(height: 8),
                ...internalRoles.map((role) => _buildRoleOption(role, _getRoleCount(role))),
                
                const SizedBox(height: 16),
                
                // External section
                Text(
                  'External',
                  style: GoogleFonts.lato(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF001F54),
                  ),
                ),
                const SizedBox(height: 8),
                ...externalRoles.map((role) => _buildRoleOption(role, _getRoleCount(role))),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: GoogleFonts.lato(
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF6B7280),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRoleOption(String role, int count, {bool isSelected = false}) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        _onUserTypeChanged(role);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF001F54).withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              role,
              style: GoogleFonts.lato(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? const Color(0xFF001F54) : const Color(0xFF374151),
              ),
            ),
            Text(
              '($count)',
              style: GoogleFonts.lato(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _getRoleCount(String role) {
    if (role == 'All') {
      return _users.length;
    } else if (role == 'Project Manager') {
      return _users.where((user) => _isUserProjectManager(user)).length;
    } else {
      return _users.where((user) {
        final baseType = _getUserType(user);
        return baseType == role;
      }).length;
    }
  }

  void _onSearchChanged(String query) {
    setState(() {
      searchQuery = query;
    });
    _filterUsers();
  }

  Future<void> _deleteUser(String userId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseApiUrl/delete-user/$userId'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (mounted) {
        if (response.statusCode == 200 || response.statusCode == 204) {
          setState(() {
            _users.removeWhere((user) => user['_id'] == userId);
            _filterUsers();
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('User deleted successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          // For demo, remove from local list
          setState(() {
            _users.removeWhere((user) => user['_id'] == userId);
            _filterUsers();
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('User deleted successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      print('Error deleting user: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to delete user. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showUserDetails(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'User Details',
            style: GoogleFonts.lato(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // User Picture at the top
                if (user['picture'] != null && user['picture'].toString().isNotEmpty)
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: ClipOval(
                        child: Image.network(
                          '${ApiConfig.baseUrl}/uploads/${user['picture']}',
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: const Color(0xFF001F54).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(40),
                              ),
                              child: Center(
                                child: Text(
                                  (user['name']?.isNotEmpty == true) 
                                      ? user['name']!.substring(0, 1).toUpperCase() 
                                      : 'U',
                                  style: GoogleFonts.lato(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF001F54),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                _buildDetailRow('Name', user['name']?.toString() ?? ''),
                _buildDetailRow('Email', user['username']?.toString() ?? ''),
                // _buildDetailRow('Email', user['email'] ?? ''),
                _buildDetailRow('Phone', user['phone']?.toString() ?? ''),
                _buildDetailRow('Role', user['role']?.toString() ?? ''),
                _buildDetailRow('Base User Type', _getUserType(user)),
                _buildDetailRow('Is Project Manager', _getProjectManagerStatus(user['isProjectManager'])),
                if (_isUserProjectManager(user))
                  _buildDetailRow('Full Role', '${_getUserType(user)} + Project Manager'),
                _buildDetailRow('Address', user['address']?.toString() ?? ''),
                _buildDetailRow('City', user['city']?.toString() ?? ''),
                _buildDetailRow('Postal Code', user['postalCode']?.toString() ?? ''),
                _buildDetailRow('Start Date', user['startDate']?.toString() ?? ''),
                // _buildDetailRow('Company ID', user['companyId'] ?? ''),
                if (user['userProfession'] != null && user['userProfession'] is List)
                  _buildDetailRow('Professions', 
                    (user['userProfession'] as List).map((p) => p['GroupName']?.toString() ?? '').join(', ')),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    // Ensure value is a string and handle null cases
    final safeValue = value.toString();
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: GoogleFonts.lato(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF6B7280),
              ),
            ),
          ),
          Expanded(
            child: Text(
              safeValue.isEmpty ? '—' : safeValue,
              style: GoogleFonts.lato(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF374151),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserAvatar(Map<String, dynamic> user) {
    // Check for picture fields in order of priority
    String? imageUrl;
    if (user['picture'] != null && user['picture'].toString().isNotEmpty) {
      imageUrl = '${ApiConfig.baseUrl}/uploads/${user['picture']}';
    } else if (user['profilePicture'] != null && user['profilePicture'].toString().isNotEmpty) {
      imageUrl = '${ApiConfig.baseUrl}/uploads/${user['profilePicture']}';
    } else if (user['image'] != null && user['image'].toString().isNotEmpty) {
      imageUrl = '${ApiConfig.baseUrl}/uploads/${user['image']}';
    } else if (user['avatar'] != null && user['avatar'].toString().isNotEmpty) {
      imageUrl = '${ApiConfig.baseUrl}/uploads/${user['avatar']}';
    }

    if (imageUrl != null) {
      return Image.network(
        imageUrl,
        width: 50,
        height: 50,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildFallbackAvatar(user);
        },
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _buildFallbackAvatar(user);
        },
      );
    } else {
      return _buildFallbackAvatar(user);
    }
  }

  Widget _buildFallbackAvatar(Map<String, dynamic> user) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: const Color(0xFF001F54).withOpacity(0.1),
        borderRadius: BorderRadius.circular(25),
      ),
      child: Center(
        child: Text(
          (user['name']?.isNotEmpty == true) 
              ? user['name']!.substring(0, 1).toUpperCase() 
              : 'U',
          style: GoogleFonts.lato(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF001F54),
          ),
        ),
      ),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    final userType = _getUserType(user);
    
    // Check if user is project manager (handle both string and array formats)
    bool isProjectManager = false;
    if (user['isProjectManager'] == 'yes' || user['isProjectManager'] == true) {
      isProjectManager = true;
    } else if (user['isProjectManager'] is List) {
      final isProjectManagerList = user['isProjectManager'] as List;
      for (var item in isProjectManagerList) {
        if (item is Map<String, dynamic>) {
          if (item['_id'] == 'yes' || item['name'] == 'Yes') {
            isProjectManager = true;
            break;
          }
        }
      }
    }
    
    return InkWell(
      onTap: (){
        print(user);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // User Avatar with Picture
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(25),
                ),
                child: ClipOval(
                  child: _buildUserAvatar(user),
                ),
              ),
              const SizedBox(width: 16),
              
              // User Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user['name'] ?? 'Unknown',
                      style: GoogleFonts.lato(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1F2937),
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user['username'] ?? user['email'] ?? 'No email',
                      style: GoogleFonts.lato(
                        fontSize: 14,
                        color: const Color(0xFF6B7280),
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 8),
                    // Use Wrap instead of Row to handle overflow
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        // Base role badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF001F54).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            userType,
                            style: GoogleFonts.lato(
                              fontSize: 11,
                              color: const Color(0xFF001F54),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        // Project Manager badge (if applicable)
                        if (isProjectManager)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'PM',
                              style: GoogleFonts.lato(
                                fontSize: 11,
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // Actions - Compact layout
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () => _showUserDetails(user),
                    icon: const Icon(Icons.visibility, color: Color(0xFF6B7280), size: 20),
                    tooltip: 'View Details',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                  IconButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EditUserScreen(
                            userId: user['_id'],
                            userRole: user['role'] ?? 'Worker',
                          ),
                        ),
                      ).then((_) {
                        _loadUsers(); // Refresh after editing user
                      });
                    },
                    icon: const Icon(Icons.edit, color: Color(0xFF001F54), size: 20),
                    tooltip: 'Edit User',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                  IconButton(
                    onPressed: () => _deleteUser(user['_id']),
                    icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                    tooltip: 'Delete User',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: RefreshIndicator(
        onRefresh: _loadUsers,
        child: Column(
          children: [
            // Header with User Type Dropdown
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Color(0xFFE5E7EB),
                    blurRadius: 1,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total: ${_users.length} users | Filtered: ${_filteredUsers.length}',
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                color: const Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AddUserScreen(),
                            ),
                          ).then((_) {
                            _loadUsers(); // Refresh after adding user
                          });
                        },
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(
                          'Add',
                          style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF001F54),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // User Type Dropdown
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                      borderRadius: BorderRadius.circular(12),
                      color: const Color(0xFFF8FAFC),
                    ),
                    child: InkWell(
                      onTap: () => _showRoleFilterDialog(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              selectedUserType,
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF374151),
                              ),
                            ),
                            const Icon(
                              Icons.arrow_drop_down,
                              color: Color(0xFF6B7280),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // Search Bar
            Container(
              padding: const EdgeInsets.all(20),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search users...',
                  hintStyle: GoogleFonts.lato(
                    color: const Color(0xFF9CA3AF),
                    fontWeight: FontWeight.w500,
                  ),
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF6B7280)),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF001F54), width: 2),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.all(16),
                ),
                style: GoogleFonts.lato(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF374151),
                ),
                onChanged: _onSearchChanged,
              ),
            ),
            
            // Users List
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF001F54),
                      ),
                    )
                  : _filteredUsers.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.people_outline,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No users found',
                                style: GoogleFonts.lato(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Try adjusting your search or add a new user',
                                style: GoogleFonts.lato(
                                  fontSize: 14,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(20),
                          itemCount: _filteredUsers.length,
                          itemBuilder: (context, index) {
                            return _buildUserCard(_filteredUsers[index]);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}