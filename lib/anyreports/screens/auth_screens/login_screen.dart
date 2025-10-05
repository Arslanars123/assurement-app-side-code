// import 'dart:convert';
// import 'package:assurement/anyreports/screens/project/projects_list.dart';
// import 'package:assurement/services/user_service.dart';
// import 'package:assurement/services/role_determination_service.dart';
// import 'package:assurement/widgets/role_picker_dialog.dart';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:http/http.dart' as http;
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:connectivity_plus/connectivity_plus.dart';
// import 'package:assurement/anyreports/screens/admin/companies/company_registration.dart';
// import 'package:assurement/anyreports/screens/admin/companies/admin_company_list_screen.dart';
// import '../../../config/api_config.dart';
// import 'email_verification_screen.dart';
// import 'set_password_screen.dart';
// import 'forgot_password_screen.dart';

// class WorkerLoginScreen extends StatefulWidget {
//   const WorkerLoginScreen({super.key});

//   @override
//   State<WorkerLoginScreen> createState() => _WorkerLoginScreenState();
// }

// class _WorkerLoginScreenState extends State<WorkerLoginScreen> {
//   final _formKey = GlobalKey<FormState>();
//   final _usernameController = TextEditingController();
//   final _passwordController = TextEditingController();
//   bool _obscurePassword = true;
//   bool _isLoading = false;
//   bool _rememberMe = false;
//   bool _isAdminLogin = false;
  
//   // Use centralized API configuration
//   String get baseUrl => ApiConfig.baseUrl;

//   @override
//   void initState() {
//     super.initState();
//     _loadSavedCredentials();
//   }

//   Future<void> _loadSavedCredentials() async {

    
//     final prefs = await SharedPreferences.getInstance();
//     final savedUsername = prefs.getString('saved_username');
//     final savedPassword = prefs.getString('saved_password');
//     final rememberMe = prefs.getBool('remember_me') ?? false;
    
//     if (rememberMe && savedUsername != null && savedPassword != null) {
//       setState(() {
//         _usernameController.text = savedUsername;
//         _passwordController.text = savedPassword;
//         _rememberMe = rememberMe;
//       });
//     }
//   }

//   Future<void> _saveCredentials() async {
//     final prefs = await SharedPreferences.getInstance();
//     if (_rememberMe) {
//       await prefs.setString('saved_username', _usernameController.text.trim());
//       await prefs.setString('saved_password', _passwordController.text);
//       await prefs.setBool('remember_me', true);
//     } else {
//       await prefs.remove('saved_username');
//       await prefs.remove('saved_password');
//       await prefs.setBool('remember_me', false);
//     }
//   }

//   Future<bool> _checkConnectivity() async {
//     final connectivity = await Connectivity().checkConnectivity();
//     return connectivity != ConnectivityResult.none;
//   }

//   Future<bool> _checkServerAvailability() async {
//     try {
//       // Try health endpoint first
//       final healthResponse = await http.get(
//         Uri.parse('${ApiConfig.baseUrl}/health'),
//         headers: {'Accept': 'application/json'},
//       ).timeout(const Duration(seconds: 5));
      
//       if (healthResponse.statusCode == 200) {
//         return true;
//       }
//     } catch (e) {
//       print('Health endpoint failed, trying alternative check: $e');
//     }
    
//     // Fallback: try a simple GET request to the base URL
//     try {
//       final response = await http.get(
//         Uri.parse(baseUrl),
//         headers: {'Accept': 'application/json'},
//       ).timeout(const Duration(seconds: 5));
      
//       // Any response means server is reachable
//       return response.statusCode < 500;
//     } catch (e) {
//       print('Server availability check failed: $e');
//       return false;
//     }
//   }

//   Future<void> _handleLogin() async {
//     if (!_formKey.currentState!.validate()) {
//       return;
//     }

//     // Check internet connectivity
//     if (!await _checkConnectivity()) {
//       _showSnackBar('No internet connection. Please check your network.', Colors.red);
//       return;
//     }

//     setState(() {
//       _isLoading = true;
//     });
    
//     // Show initial loading message
//     _showSnackBar('Checking user verification status...', Colors.blue);

//     // Check server availability first
//     if (!await _checkServerAvailability()) {
//       _showSnackBar('Server is not responding. Please try again later.', Colors.red);
//       setState(() {
//         _isLoading = false;
//       });
//       return;
//     }

//     // Check user verification status before attempting login
//     try {
//       final verificationResponse = await http.post(
//         Uri.parse(ApiConfig.checkUserVerificationStatusEndpoint()),
//         headers: {
//           'Content-Type': 'application/json',
//           'Accept': 'application/json',
//         },
//         body: json.encode({
//           'email': _usernameController.text.trim(),
//         }),
//       ).timeout(const Duration(seconds: 30));

//       final verificationData = json.decode(verificationResponse.body);
      
//       if (verificationResponse.statusCode == 200) {
//         if (verificationData['status'] == 'userNotFound') {
//           _showSnackBar('No user found with this email address.', Colors.red);
//           setState(() {
//             _isLoading = false;
//           });
//           return;
//         } else if (verificationData['status'] == 'unverified') {
//           // User needs verification, redirect to verification screen
//           if (mounted) {
//             _showSnackBar(
//               'Please verify your email address before logging in.',
//               Colors.orange,
//             );
            
//             final verificationResult = await Navigator.push(
//               context,
//               MaterialPageRoute(
//                 builder: (context) => EmailVerificationScreen(
//                   email: _usernameController.text.trim(),
//                 ),
//               ),
//             );
            
//             // If verification was successful, redirect to set password screen
//             if (verificationResult == true) {
//               if (mounted) {
//                 Navigator.pushReplacement(
//                   context,
//                   MaterialPageRoute(
//                     builder: (context) => SetPasswordScreen(
//                       email: _usernameController.text.trim(),
//                       verificationCode: '', // Not needed for this flow
//                     ),
//                   ),
//                 );
//               }
//               return;
//             } else {
//               // Verification failed or was cancelled
//               setState(() {
//                 _isLoading = false;
//               });
//               return;
//             }
//           }
//         }
//         // If verified, continue with normal login
//       } else {
//         _showSnackBar('Failed to check verification status. Please try again.', Colors.red);
//         setState(() {
//           _isLoading = false;
//         });
//         return;
//       }
//     } catch (e) {
//       print('Verification check error: $e');
//       _showSnackBar('Failed to check verification status. Please try again.', Colors.red);
//       setState(() {
//         _isLoading = false;
//       });
//       return;
//     }

//     // Show connecting message for login
//     _showSnackBar('Connecting to server...', Colors.blue);

//     int retryCount = 0;
//     const maxRetries = 3;

//     while (retryCount < maxRetries) {
//       try {
//         print('=== LOGIN DEBUG INFO ===');
//         print('Username: ${_usernameController.text.trim()}');
//         print('Admin login checkbox: $_isAdminLogin');
//         print('Login endpoint: ${ApiConfig.baseUrl}/users/login');
//         print('Base URL: ${ApiConfig.baseUrl}');
//         print('Attempt ${retryCount + 1} of $maxRetries');
//         print('========================');
        
//         // Use the correct login endpoint
//         final response = await http.post(
//           Uri.parse('${ApiConfig.baseUrl}/users/login'),
//           headers: {
//             'Content-Type': 'application/json',
//             'Accept': 'application/json',
//           },
//           body: json.encode({
//             'username': _usernameController.text.trim(),
//             'password': _passwordController.text,
//           }),
//         ).timeout(
//           const Duration(seconds: 60), // Increased timeout
//           onTimeout: () {
//             throw Exception('Request timeout. Please try again.');
//           },
//         );

//         print('Response status: ${response.statusCode}');
//         print('Response body: ${response.body}');

//         final responseData = json.decode(response.body);
        
//         // Debug the response structure
//         print('=== LOGIN RESPONSE DEBUG ===');
//         print('Response data type: ${responseData.runtimeType}');
//         print('Response data keys: ${responseData.keys.toList()}');
//         if (responseData['user'] != null) {
//           print('User data type: ${responseData['user'].runtimeType}');
//           print('User data keys: ${responseData['user'].keys.toList()}');
//           print('User ID field: ${responseData['user']['_id']}');
//           print('User ID field (alt): ${responseData['user']['id']}');
//         }
//         print('=== END LOGIN RESPONSE DEBUG ===');

//         if (response.statusCode == 200) {
//           // Successful login
//           await _saveCredentials();
//           await _saveUserSession(responseData);
          
//           _showSnackBar(
//             responseData['message'] ?? 'Login successful!', 
//             Colors.green,
//           );
          
//           // Check user roles and navigate accordingly
//           if (mounted) {
//             final userEmail = _usernameController.text.trim();
//             await _handleRoleDeterminationAndNavigation(userEmail, responseData);
//           }
          
//           // Success - break out of retry loop
//           break;
          
//         } else if (response.statusCode == 404) {
//           _showSnackBar('Invalid username or password. Please try again.', Colors.red);
//           break; // Don't retry for invalid credentials
//         } else if (response.statusCode == 403) {
//           String errorMessage = responseData['error'] ?? 'Access forbidden';
          
//           // Check if this is a verification requirement
//           if (responseData['requiresVerification'] == true) {
//             // User needs to verify email
//             if (mounted) {
//               _showSnackBar(
//                 'Please verify your email address before logging in.',
//                 Colors.orange,
//               );
              
//               // Navigate to verification screen
//               final verificationResult = await Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) => EmailVerificationScreen(
//                     email: responseData['email'] ?? _usernameController.text.trim(),
//                   ),
//                 ),
//               );
              
//               // If verification was successful, try logging in again
//               if (verificationResult == true) {
//                 _showSnackBar(
//                   'Email verified! Please log in again.',
//                   Colors.green,
//                 );
//                 // Clear password field for security
//                 _passwordController.clear();
//               }
//             }
//             break; // Don't retry for verification requirement
//           } else if (errorMessage.contains('deactivated')) {
//             _showDialogWithMessage(
//               'Account Deactivated',
//               errorMessage,
//               'Contact your administrator to reactivate your account.',
//             );
//           } else {
//             _showSnackBar(errorMessage, Colors.red);
//           }
//           break; // Don't retry for forbidden access
//         } else if (response.statusCode == 500) {
//           // Server error - retry
//           retryCount++;
//           if (retryCount >= maxRetries) {
//             _showSnackBar('Server error. Please try again later.', Colors.red);
//           } else {
//             print('Server error, retrying... (${retryCount}/$maxRetries)');
//             _showSnackBar('Server error, retrying... (${retryCount}/$maxRetries)', Colors.orange);
//             await Future.delayed(Duration(seconds: retryCount * 2)); // Exponential backoff
//             continue;
//           }
//         } else {
//           _showSnackBar(
//             responseData['error'] ?? 'Login failed. Please try again.',
//             Colors.red,
//           );
//           break; // Don't retry for other errors
//         }
//       } catch (e) {
//         print('Login error: $e');
//         retryCount++;
        
//         if (retryCount >= maxRetries) {
//           String errorMessage = 'Connection error. Please try again.';
          
//           if (e.toString().contains('timeout')) {
//             errorMessage = 'Request timeout. Please check your internet connection.';
//           } else if (e.toString().contains('SocketException')) {
//             errorMessage = 'Unable to connect to server. Please check your internet connection.';
//           }
          
//           _showSnackBar(errorMessage, Colors.red);
//         } else {
//           print('Connection error, retrying... (${retryCount}/$maxRetries)');
//           _showSnackBar('Connection error, retrying... (${retryCount}/$maxRetries)', Colors.orange);
//           await Future.delayed(Duration(seconds: retryCount * 2)); // Exponential backoff
//           continue;
//         }
//       }
//     }
    
//     if (mounted) {
//       setState(() {
//         _isLoading = false;
//       });
//     }
//   }

//   Future<void> _handleRoleDeterminationAndNavigation(String email, Map<String, dynamic> responseData) async {
//     try {
//       print('=== HANDLING ROLE DETERMINATION ===');
//       print('Email: $email');
      
//       // Determine user roles based on email
//       final roleData = await RoleDeterminationService.determineUserRoles(email);
      
//       print('Role determination result: $roleData');
      
//       if (!roleData['success']) {
//         print('Role determination failed, using fallback');
//         _showSnackBar('Unable to determine user roles. Using default access.', Colors.orange);
//         Navigator.pushReplacement(
//           context,
//           MaterialPageRoute(builder: (context) => const ProjectListView()),
//         );
//         return;
//       }

//       final roles = List<String>.from(roleData['roles']);
//       final roleDetails = Map<String, Map<String, dynamic>>.from(roleData['roleDetails']);
//       final hasMultipleRoles = roleData['hasMultipleRoles'] as bool;

//       print('Available roles: $roles');
//       print('Has multiple roles: $hasMultipleRoles');

//       // Save user data with roles
//       await _saveUserSessionWithRoles(responseData, roles);

//       if (hasMultipleRoles) {
//         // Show role picker for multiple roles
//         await _showRolePickerDialog(roles, roleDetails);
//       } else {
//         // Single role - navigate directly
//         final selectedRole = roles.isNotEmpty ? roles.first : 'Worker';
//         await _navigateBasedOnRole(selectedRole);
//       }

//     } catch (e) {
//       print('Error in role determination: $e');
//       _showSnackBar('Error determining user roles. Please try again.', Colors.red);
//       // Fallback navigation
//         Navigator.pushReplacement(
//           context,
//         MaterialPageRoute(builder: (context) => const ProjectListView()),
//       );
//     }
//   }

//   Future<void> _showRolePickerDialog(List<String> roles, Map<String, Map<String, dynamic>> roleDetails) async {
//     if (!mounted) return;

//     await showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (BuildContext context) {
//         return RolePickerDialog(
//           availableRoles: roles,
//           roleDetails: roleDetails,
//           onRoleSelected: (selectedRole) async {
//             print('User selected role: $selectedRole');
//             await _navigateBasedOnRole(selectedRole);
//           },
//           onCancel: () {
//             print('User cancelled role selection');
//                 // Logout and return to login screen
//                 SessionManager.logout();
//             Navigator.pushReplacement(
//               context,
//               MaterialPageRoute(builder: (context) => const WorkerLoginScreen()),
//             );
//           },
//         );
//       },
//     );
//   }

//   Future<void> _navigateBasedOnRole(String role) async {
//     print('Navigating based on role: $role');
    
//     // Save the selected role
//     await SessionManager.saveSelectedRole(role.toLowerCase().replaceAll(' ', '_'));
    
//     // Also save the role in the keys that the home screen looks for
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setString('user_role_in_project', role.toLowerCase());
//     await prefs.setString('user_role', role.toLowerCase());
//     await prefs.setString('current_user_role', role.toLowerCase());
    
//     // Set role-specific flags
//     await prefs.setBool('is_admin_in_project', role.toLowerCase() == 'admin');
//     await prefs.setBool('is_worker_in_project', role.toLowerCase() == 'worker');
//     await prefs.setBool('is_project_manager_in_project', role.toLowerCase() == 'project manager');
//     await prefs.setBool('is_independent_controller_in_project', false);
    
//     // Clear admin login flag if user selected a different role
//     if (role.toLowerCase() != 'admin') {
//       await prefs.setBool('is_admin_login', false);
//       print('Cleared admin login flag for role: ${role.toLowerCase()}');
//     }
    
//     // If user selected Worker role, we need to switch to the Worker user ID
//     if (role.toLowerCase() == 'worker') {
//       // Get the Worker user ID from the companies and projects API response
//       // This should be stored in SharedPreferences from the previous API call
//       final workerUserId = prefs.getString('worker_user_id');
//       if (workerUserId != null) {
//         await prefs.setString('user_id', workerUserId);
//         await prefs.setString('userId', workerUserId);
//         print('Switched to Worker user ID: $workerUserId');
//       } else {
//         print('WARNING: Worker user ID not found, using current user ID');
//       }
//     }
    
//     print('Saved role data: user_role_in_project=${role.toLowerCase()}, user_role=${role.toLowerCase()}, current_user_role=${role.toLowerCase()}');
    
//     switch (role.toLowerCase()) {
//       case 'admin':
//             Navigator.pushReplacement(
//               context,
//               MaterialPageRoute(builder: (context) => const AdminCompanyListScreen()),
//             );
//         break;
//       case 'project manager':
//         Navigator.pushReplacement(
//           context,
//           MaterialPageRoute(builder: (context) => const ProjectListView()),
//         );
//         break;
//       case 'independent controller':
//         Navigator.pushReplacement(
//           context,
//           MaterialPageRoute(builder: (context) => const ProjectListView()),
//         );
//         break;
//       case 'worker':
//       default:
//         Navigator.pushReplacement(
//           context,
//           MaterialPageRoute(builder: (context) => const ProjectListView()),
//         );
//         break;
//     }
//   }

//   Future<void> _saveUserSessionWithRoles(Map<String, dynamic> responseData, List<String> roles) async {
//     final prefs = await SharedPreferences.getInstance();
    
//     // Save essential session data
//     await prefs.setString('token', responseData['token']);
//     await prefs.setString('user_data', json.encode(responseData['user']));
//     await prefs.setStringList('user_roles', roles);
    
//     // Handle both MongoDB '_id' and regular 'id' fields
//     final userId = responseData['user']['_id'] ?? responseData['user']['id'];
//     if (userId != null) {
//       await prefs.setString('user_id', userId.toString());
//       print('User ID saved: $userId');
//     }
    
//     // Save company ID
//     final companyId = responseData['user']['companyId'] ?? '';
//     await prefs.setString('company_id', companyId);
//     await prefs.setString('companyId', companyId);
    
//     // Determine if user is admin
//     final isAdmin = roles.contains('Admin');
//     await prefs.setBool('is_admin_login', isAdmin);
//     final primaryRole = roles.isNotEmpty ? roles.first : 'Worker';
//     await prefs.setString('user_role', isAdmin ? 'admin' : primaryRole.toLowerCase());
    
//     await prefs.setBool('is_logged_in', true);
//     await prefs.setString('login_time', DateTime.now().toIso8601String());
    
//     print('=== SAVED USER SESSION WITH ROLES ===');
//     print('Roles: $roles');
//     print('Is Admin: $isAdmin');
//     print('Company ID: $companyId');
//     print('=====================================');
//   }


//   Future<void> _saveUserSession(Map<String, dynamic> responseData) async {
//     final prefs = await SharedPreferences.getInstance();
    
//     // Save essential session data
//     await prefs.setString('token', responseData['token']);
//     await prefs.setString('user_data', json.encode(responseData['user']));
    
//     // Handle both MongoDB '_id' and regular 'id' fields
//     final userId = responseData['user']['_id'] ?? responseData['user']['id'];
//     if (userId != null) {
//       await prefs.setString('user_id', userId.toString());
//       print('User ID saved: $userId');
//     } else {
//       print('WARNING: No user ID found in response!');
//       print('Available user fields: ${responseData['user'].keys.toList()}');
//     }
    
//     // Check if user is actually an admin based on their role
//     final userRole = responseData['user']['role'];
//     final isActuallyAdmin = userRole?.toString().toLowerCase() == 'admin';
    
//     print('=== SAVE USER SESSION DEBUG ===');
//     print('User Role from API: $userRole');
//     print('Is Actually Admin: $isActuallyAdmin');
//     print('Admin Checkbox Checked: $_isAdminLogin');
//     print('Final Admin Decision: ${_isAdminLogin || isActuallyAdmin}');
//     print('=== END SAVE USER SESSION DEBUG ===');
    
//     // Handle company ID and role based on login type and actual user role
//     if (_isAdminLogin || isActuallyAdmin) {
//       // For admin login or users who are actually admins
//       print('Setting admin flags and clearing project data...');
//       final companyId = responseData['user']['companyId'] ?? '';
//       await prefs.setString('company_id', companyId);
//       await prefs.setString('companyId', companyId); // Also save to companyId for compatibility
//       await prefs.setString('user_role', 'admin'); // Force admin role for admin login
//       await prefs.setBool('is_admin_login', true);
//       // Clear any project-related flags for admin users
//       await prefs.remove('selected_project_role');
//       await prefs.remove('projectId');
//       await prefs.remove('current_project_id');
//       await prefs.remove('current_project_name');
//       await prefs.remove('current_project_data');
//       await prefs.remove('user_role_in_project');
//       await prefs.remove('is_admin_in_project');
//       await prefs.remove('is_worker_in_project');
//       await prefs.remove('is_project_manager_in_project');
//       await prefs.remove('is_independent_controller_in_project');
//       print('Admin flags set successfully');
//       print('Company ID saved: $companyId');
//     } else {
//       // For regular user login, save the company ID and user role
//       print('Setting regular user flags...');
//       final companyId = responseData['user']['companyId'] ?? '';
//       await prefs.setString('company_id', companyId);
//       await prefs.setString('companyId', companyId); // Also save to companyId for compatibility
//       await prefs.setString('user_role', responseData['user']['role']);
//       await prefs.setBool('is_admin_login', false);
//       print('Regular user flags set successfully');
//       print('Company ID saved: $companyId');
//     }
    
//     await prefs.setBool('is_logged_in', true);
//     await prefs.setString('login_time', DateTime.now().toIso8601String());
    
//     // Debug: Print all stored values for troubleshooting
//     print('=== STORED VALUES DEBUG ===');
//     print('company_id: ${prefs.getString('company_id')}');
//     print('companyId: ${prefs.getString('companyId')}');
//     print('user_role: ${prefs.getString('user_role')}');
//     print('is_admin_login: ${prefs.getBool('is_admin_login')}');
//     print('is_logged_in: ${prefs.getBool('is_logged_in')}');
//     print('=== END STORED VALUES DEBUG ===');
    
//     // Save projects info for quick access (only for non-admin users)
//     if (!(_isAdminLogin || isActuallyAdmin) && responseData['user']['projectsId'] != null) {
//       // Filter out null values and convert to strings
//       final projectsList = (responseData['user']['projectsId'] as List)
//           .where((project) => project != null)
//           .map((project) => project.toString())
//           .toList();
      
//       if (projectsList.isNotEmpty) {
//         await prefs.setStringList('user_projects', projectsList);
//       }
//     }
    
//     // Fetch and save complete user object from users collection
//     try {
//       final userService = UserService();
      
//       final userId = responseData['user']['_id'] ?? responseData['user']['id'];
      
//       if (userId != null && userId.toString().isNotEmpty) {
//         print('Fetching complete user data for ID: $userId');
//         final completeUserData = await userService.fetchAndSaveUser();
        
//         if (completeUserData != null) {
//           print('Complete user data fetched and saved successfully');
//           print('User data: $completeUserData');
//         } else {
//           print('Failed to fetch complete user data, but login continues');
//         }
//       } else {
//         print('WARNING: No user ID available for fetching complete user data');
//       }
//     } catch (e) {
//       print('Error fetching complete user data: $e');
//       // Don't fail the login if fetching complete user data fails
//     }
//   }

//   void _showSnackBar(String message, Color color) {
//     if (mounted) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             message,
//             style: GoogleFonts.lato(
//               color: Colors.white,
//               fontSize: 14,
//             ),
//           ),
//           backgroundColor: color,
//           duration: const Duration(seconds: 4),
//           behavior: SnackBarBehavior.floating,
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(8),
//           ),
//         ),
//       );
    
//     }
//   }

//   void _showDialogWithMessage(String title, String message, String? subtitle) {
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (BuildContext context) {
//         return AlertDialog(
//           title: Text(
//             title,
//             style: GoogleFonts.lato(
//               fontWeight: FontWeight.bold,
//               color: const Color(0xFF001F54),
//             ),
//           ),
//           content: Column(
//             mainAxisSize: MainAxisSize.min,
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 message,
//                 style: GoogleFonts.lato(fontSize: 16),
//               ),
//               if (subtitle != null) ...[
//                 const SizedBox(height: 12),
//                 Text(
//                   subtitle,
//                   style: GoogleFonts.lato(
//                     fontSize: 14,
//                     color: Colors.grey[600],
//                   ),
//                 ),
//               ],
//             ],
//           ),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.of(context).pop(),
//               child: Text(
//                 'OK',
//                 style: GoogleFonts.lato(
//                   color: const Color(0xFF001F54),
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//             ),
//           ],
//         );
//       },
//     );
//   }



//   String? _validateUsername(String? value) {
//     if (value == null || value.isEmpty) {
//       return 'Please enter your username or email';
//     }
//     if (value.length < 3) {
//       return 'Username must be at least 3 characters';
//     }
//     return null;
//   }

//   String? _validatePassword(String? value) {
//     if (value == null || value.isEmpty) {
//       return 'Please enter your password';
//     }
//     if (value.length < 4) {
//       return 'Password must be at least 4 characters';
//     }
//     return null;
//   }

//   Widget _buildTextField({
//     required TextEditingController controller,
//     required String hint,
//     required IconData prefixIcon,
//     bool obscureText = false,
//     Widget? suffixIcon,
//     TextInputType? keyboardType,
//     String? Function(String?)? validator,
//     required bool isTablet,
//   }) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 16),
//       child: TextFormField(
//         controller: controller,
//         obscureText: obscureText,
//         keyboardType: keyboardType,
//         validator: validator,
//         style: GoogleFonts.lato(
//           fontSize: isTablet ? 25 : 16,
//           color: Colors.black87,
//         ),
//         decoration: InputDecoration(
//           hintText: hint,
//           hintStyle: GoogleFonts.lato(
//             fontSize: isTablet ? 25 : 16,
//             color: Colors.grey[600],
//           ),
//           prefixIcon: Icon(
//             prefixIcon,
//             size: isTablet ? 30 : 24,
//             color: const Color(0xFF001F54),
//           ),
//           suffixIcon: suffixIcon,
//           contentPadding: EdgeInsets.symmetric(
//             vertical: isTablet ? 20 : 16,
//             horizontal: 16,
//           ),
//           border: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(12),
//             borderSide: const BorderSide(color: Color(0xFF001F54)),
//           ),
//           enabledBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(12),
//             borderSide: BorderSide(color: Colors.grey[300]!),
//           ),
//           focusedBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(12),
//             borderSide: const BorderSide(
//               color: Color(0xFF001F54),
//               width: 2,
//             ),
//           ),
//           errorBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(12),
//             borderSide: const BorderSide(color: Colors.red),
//           ),
//           focusedErrorBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(12),
//             borderSide: const BorderSide(color: Colors.red, width: 2),
//           ),
//         ),
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final media = MediaQuery.of(context);
//     final height = media.size.height;
//     final width = media.size.width;
//     final scale = media.textScaleFactor;
//     final isTablet = width >= 600;

//     return Scaffold(
//       backgroundColor: const Color(0xFF001F54),
//       body: SafeArea(
//         child: Column(
//           children: [
//             if (!isTablet) SizedBox(height: height / 30),
            
//             // Logo Section
//             Container(
//               width: width,
//               height: isTablet ? height * 0.22 : height * 0.15,
//               alignment: Alignment.center,
//               padding: const EdgeInsets.symmetric(horizontal: 20),
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   // Logo
//                   Container(
//                     padding: const EdgeInsets.all(12),
//                     decoration: BoxDecoration(
//                       borderRadius: BorderRadius.circular(20),
//                     ),
//                     child: Image.asset(
//                       'assets/images/logo.png',
//                       height: isTablet ? 100 : MediaQuery.of(context).size.height/10,

//                       width: isTablet ? 200 : double.infinity/2,
//                       errorBuilder: (context, error, stackTrace) {
//                         return Icon(
//                           Icons.business_center,
//                           size: isTablet ? 100 : 60,
//                           color: Colors.white,
//                         );
//                       },
//                     ),
//                   ),
//                 ],
//               ),
//             ),
            
//             const SizedBox(height: 10),
            
//             // Login Form Section
//             Expanded(
//               child: Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
//                 decoration: const BoxDecoration(
//                   color: Colors.white,
//                   borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
//                 ),
//                 child: Form(
//                   key: _formKey,
//                   child: SingleChildScrollView(
//                     padding: const EdgeInsets.only(bottom: 20),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         // Title
//                         Center(
//                           child: Column(
//                             children: [
//                               Text(
//                                 'Welcome Back',
//                                 textScaleFactor: scale,
//                                 style: GoogleFonts.lato(
//                                   fontSize: isTablet ? 36 : 28,
//                                   fontWeight: FontWeight.bold,
//                                   color: const Color(0xFF001F54),
//                                 ),
//                               ),
//                               const SizedBox(height: 8),
//                               Text(
//                                 'Sign in to your account',
//                                 textScaleFactor: scale,
//                                 style: GoogleFonts.lato(
//                                   fontSize: isTablet ? 18 : 16,
//                                   color: Colors.grey[600],
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
                        
//                         SizedBox(height: isTablet ? 40 : 30),

//                         // Username Field
//                         _buildTextField(
//                           controller: _usernameController,
//                           hint: 'Username or Email',
//                           prefixIcon: Icons.person_outline,
//                           keyboardType: TextInputType.emailAddress,
//                           validator: _validateUsername,
//                           isTablet: isTablet,
//                         ),

//                         // Password Field
//                         _buildTextField(
//                           controller: _passwordController,
//                           hint: 'Password',
//                           prefixIcon: Icons.lock_outline,
//                           obscureText: _obscurePassword,
//                           validator: _validatePassword,
//                           isTablet: isTablet,
//                           suffixIcon: IconButton(
//                             icon: Icon(
//                               _obscurePassword ? Icons.visibility_off : Icons.visibility,
//                               size: isTablet ? 30 : 24,
//                               color: const Color(0xFF001F54),
//                             ),
//                             onPressed: () {
//                               setState(() {
//                                 _obscurePassword = !_obscurePassword;
//                               });
//                             },
//                           ),
//                         ),

//                         // Admin Login Checkbox
//                      const SizedBox(height: 20),

//                         // Login Button
//                         SizedBox(
//                           height: isTablet ? 90 : 55,
//                           width: double.infinity,
//                           child: ElevatedButton(
//                             style: ElevatedButton.styleFrom(
//                               backgroundColor: const Color(0xFF001F54),
//                               foregroundColor: Colors.white,
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(25),
//                               ),
//                               elevation: 3,
//                               shadowColor: Colors.black26,
//                             ),
//                             onPressed: _isLoading ? null : _handleLogin,
//                             child: _isLoading
//                                 ? SizedBox(
//                                     height: isTablet ? 35 : 25,
//                                     width: isTablet ? 35 : 25,
//                                     child: const CircularProgressIndicator(
//                                       color: Colors.white,
//                                       strokeWidth: 2,
//                                     ),
//                                   )
//                                 : Row(
//                                     mainAxisAlignment: MainAxisAlignment.center,
//                                     children: [
//                                       Icon(
//                                         Icons.login,
//                                         size: isTablet ? 28 : 22,
//                                       ),
//                                       const SizedBox(width: 12),
//                                       Text(
//                                         'Sign In',
//                                         style: GoogleFonts.lato(
//                                           fontSize: isTablet ? 25 : 18,
//                                           fontWeight: FontWeight.w700,
//                                           letterSpacing: 0.5,
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                           ),
//                         ),

//                         const SizedBox(height: 16),

//                         // Forgot Password Button
//                         Center(
//                           child: TextButton(
//                             onPressed: () {
//                               Navigator.push(
//                                 context,
//                                 MaterialPageRoute(
//                                   builder: (context) => const ForgotPasswordScreen(),
//                                 ),
//                               );
//                             },
//                             child: Text(
//                               'Forgot Password?',
//                               style: GoogleFonts.lato(
//                                 fontSize: isTablet ? 18 : 16,
//                                 color: const Color(0xFF001F54),
//                                 fontWeight: FontWeight.w600,
//                                 decoration: TextDecoration.underline,
//                               ),
//                             ),
//                           ),
//                         ),

//                         SizedBox(height: isTablet ? 40 : 30),

//                         // Divider
//                         Row(
//                           children: [
//                             Expanded(
//                               child: Divider(
//                                 color: Colors.grey[300],
//                                 thickness: 1,
//                               ),
//                             ),
//                             Padding(
//                               padding: const EdgeInsets.symmetric(horizontal: 16),
//                               child: Text(
//                                 'OR',
//                                 style: GoogleFonts.lato(
//                                   fontSize: isTablet ? 16 : 14,
//                                   color: Colors.grey[600],
//                                   fontWeight: FontWeight.w500,
//                                 ),
//                               ),
//                             ),
//                             Expanded(
//                               child: Divider(
//                                 color: Colors.grey[300],
//                                 thickness: 1,
//                               ),
//                             ),
//                           ],
//                         ),

//                         const SizedBox(height: 20),

//                         // Registration Link
//                         Center(
//                           child: Column(
//                             children: [
//                               Text(
//                                 "Don't have an account?",
//                                 style: GoogleFonts.lato(
//                                   fontSize: isTablet ? 18 : 16,
//                                   color: Colors.grey[600],
//                                 ),
//                               ),
//                               const SizedBox(height: 8),
//                               OutlinedButton(
//                                 style: OutlinedButton.styleFrom(
//                                   side: const BorderSide(color: Color(0xFF001F54)),
//                                   shape: RoundedRectangleBorder(
//                                     borderRadius: BorderRadius.circular(25),
//                                   ),
//                                   padding: EdgeInsets.symmetric(
//                                     horizontal: isTablet ? 40 : 30,
//                                     vertical: isTablet ? 20 : 12,
//                                   ),
//                                 ),
//                                 onPressed: () {
//                                   // Navigate to company registration screen
//                                   Navigator.push(
//                                     context,
//                                     MaterialPageRoute(
//                                       builder: (context) => const CompanyRegistrationScreen(),
//                                     ),
//                                   );
//                                 },
//                                 child: Text(
//                                   'Create New Account',
//                                   style: GoogleFonts.lato(
//                                     fontSize: isTablet ? 18 : 16,
//                                     color: const Color(0xFF001F54),
//                                     fontWeight: FontWeight.w600,
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),

//                         const SizedBox(height: 20),

//                         // Footer
//                         Center(
//                           child: Text(
//                             '© 2024 Quality Assurance App',
//                             style: GoogleFonts.lato(
//                               fontSize: isTablet ? 14 : 12,
//                               color: Colors.grey[500],
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   @override
//   void dispose() {
//     _usernameController.dispose();
//     _passwordController.dispose();
//     super.dispose();
//   }
// }

// // Helper Functions for Session Management

// class SessionManager {
//   static Future<bool> isLoggedIn() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getBool('is_logged_in') ?? false;
//   }

//   static Future<Map<String, dynamic>?> getUserData() async {
//     final prefs = await SharedPreferences.getInstance();
//     final userDataString = prefs.getString('user_data');
//     if (userDataString != null) {
//       return json.decode(userDataString);
//     }
//     return null;
//   }

//   static Future<String?> getToken() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString('token');
//   }

//   static Future<String?> getUserId() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString('user_id');
//   }

//   static Future<String?> getCompanyId() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString('company_id');
//   }

//   static Future<bool> isAdminLogin() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getBool('is_admin_login') ?? false;
//   }

//   static Future<List<String>?> getUserProjects() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getStringList('user_projects');
//   }

//   static Future<void> logout() async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.remove('token');
//     await prefs.remove('user_data');
//     await prefs.remove('user_id');
//     await prefs.remove('user_role');
//     await prefs.remove('user_roles');
//     await prefs.remove('company_id');
//     await prefs.remove('user_projects');
//     await prefs.remove('selected_login_role');
//     await prefs.remove('is_admin_login');
//     await prefs.setBool('is_logged_in', false);
//     await prefs.remove('login_time');
//   }

//   static Future<void> saveSelectedRole(String role) async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setString('selected_login_role', role);
//   }

//   static Future<String?> getSelectedRole() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString('selected_login_role');
//   }

//   static Future<List<String>> getUserRoles() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getStringList('user_roles') ?? [];
//   }

//   static Future<bool> hasRole(String role) async {
//     final roles = await getUserRoles();
//     return roles.any((r) => r.toLowerCase() == role.toLowerCase());
//   }

//   static Future<bool> isSessionValid() async {
//     final prefs = await SharedPreferences.getInstance();
//     final loginTimeString = prefs.getString('login_time');
//     final token = prefs.getString('token');
    
//     if (loginTimeString == null || token == null) {
//       return false;
//     }
    
//     final loginTime = DateTime.parse(loginTimeString);
//     final now = DateTime.now();
//     final difference = now.difference(loginTime);
    
//     // Session expires after 24 hours
//     return difference.inHours < 24;
//   }
// }
import 'dart:convert';
import 'package:assurement/anyreports/screens/project/projects_list.dart';
import 'package:assurement/services/user_service.dart';
import 'package:assurement/services/role_determination_service.dart';
import 'package:assurement/widgets/role_picker_dialog.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:assurement/anyreports/screens/admin/companies/company_registration.dart';
import 'package:assurement/anyreports/screens/admin/companies/admin_company_list_screen.dart';
import '../../../config/api_config.dart';
import 'email_verification_screen.dart';
import 'set_password_screen.dart';
import 'forgot_password_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class WorkerLoginScreen extends StatefulWidget {
  const WorkerLoginScreen({super.key});

  @override
  State<WorkerLoginScreen> createState() => _WorkerLoginScreenState();
}

class _WorkerLoginScreenState extends State<WorkerLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _rememberMe = false;
  bool _isAdminLogin = false;

  String get baseUrl => ApiConfig.baseUrl;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUsername = prefs.getString('saved_username');
    final savedPassword = prefs.getString('saved_password');
    final rememberMe = prefs.getBool('remember_me') ?? false;

    if (rememberMe && savedUsername != null && savedPassword != null) {
      setState(() {
        _usernameController.text = savedUsername;
        _passwordController.text = savedPassword;
        _rememberMe = rememberMe;
      });
    }
  }

  Future<void> _saveCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    if (_rememberMe) {
      await prefs.setString('saved_username', _usernameController.text.trim());
      await prefs.setString('saved_password', _passwordController.text);
      await prefs.setBool('remember_me', true);
    } else {
      await prefs.remove('saved_username');
      await prefs.remove('saved_password');
      await prefs.setBool('remember_me', false);
    }
  }

  Future<bool> _checkConnectivity() async {
    final connectivity = await Connectivity().checkConnectivity();
    return connectivity != ConnectivityResult.none;
  }

  Future<bool> _checkServerAvailability() async {
    try {
      final healthResponse = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/health'),
              headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 5));
      if (healthResponse.statusCode == 200) return true;
    } catch (_) {}
    try {
      final response = await http
          .get(Uri.parse(baseUrl), headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 5));
      return response.statusCode < 500;
    } catch (_) {
      return false;
    }
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    if (!await _checkConnectivity()) {
      _showSnackBar('No internet connection. Please check your network.', Colors.red);
      return;
    }

    setState(() => _isLoading = true);
    _showSnackBar('Checking user verification status...', Colors.blue);

    if (!await _checkServerAvailability()) {
      _showSnackBar('Server is not responding. Please try again later.', Colors.red);
      setState(() => _isLoading = false);
      return;
    }

    try {
      final verificationResponse = await http
          .post(
            Uri.parse(ApiConfig.checkUserVerificationStatusEndpoint()),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: json.encode({'email': _usernameController.text.trim()}),
          )
          .timeout(const Duration(seconds: 30));

      final verificationData = json.decode(verificationResponse.body);

      if (verificationResponse.statusCode == 200) {
        if (verificationData['status'] == 'userNotFound') {
          _showSnackBar('No user found with this email address.', Colors.red);
          setState(() => _isLoading = false);
          return;
        } else if (verificationData['status'] == 'unverified') {
          if (mounted) {
            _showSnackBar('Please verify your email address before logging in.', Colors.orange);
            final verificationResult = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => EmailVerificationScreen(
                  email: _usernameController.text.trim(),
                ),
              ),
            );
            if (verificationResult == true) {
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SetPasswordScreen(
                      email: _usernameController.text.trim(),
                      verificationCode: '',
                    ),
                  ),
                );
              }
              return;
            } else {
              setState(() => _isLoading = false);
              return;
            }
          }
        }
      } else {
        _showSnackBar('Failed to check verification status. Please try again.', Colors.red);
        setState(() => _isLoading = false);
        return;
      }
    } catch (e) {
      _showSnackBar('Failed to check verification status. Please try again.', Colors.red);
      setState(() => _isLoading = false);
      return;
    }

    _showSnackBar('Connecting to server...', Colors.blue);

    int retryCount = 0;
    const maxRetries = 3;

    while (retryCount < maxRetries) {
      try {
        final response = await http
            .post(
              Uri.parse('${ApiConfig.baseUrl}/users/login'),
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
              },
              body: json.encode({
                'username': _usernameController.text.trim(),
                'password': _passwordController.text,
              }),
            )
            .timeout(const Duration(seconds: 60), onTimeout: () {
          throw Exception('Request timeout. Please try again.');
        });

        final responseData = json.decode(response.body);

        if (response.statusCode == 200) {
          await _saveCredentials();
          await _saveUserSession(responseData);

          _showSnackBar(responseData['message'] ?? 'Login successful!', Colors.green);

          if (mounted) {
            final userEmail = _usernameController.text.trim();
            await _handleRoleDeterminationAndNavigation(userEmail, responseData);
          }
          break;
        } else if (response.statusCode == 404) {
          _showSnackBar('Invalid username or password. Please try again.', Colors.red);
          break;
        } else if (response.statusCode == 403) {
          String errorMessage = responseData['error'] ?? 'Access forbidden';
          if (responseData['requiresVerification'] == true) {
            if (mounted) {
              _showSnackBar('Please verify your email address before logging in.', Colors.orange);
              final verificationResult = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => EmailVerificationScreen(
                    email: responseData['email'] ?? _usernameController.text.trim(),
                  ),
                ),
              );
              if (verificationResult == true) {
                _showSnackBar('Email verified! Please log in again.', Colors.green);
                _passwordController.clear();
              }
            }
            break;
          } else if (errorMessage.contains('deactivated')) {
            _showDialogWithMessage('Account Deactivated', errorMessage,
                'Contact your administrator to reactivate your account.');
          } else {
            _showSnackBar(errorMessage, Colors.red);
          }
          break;
        } else if (response.statusCode == 500) {
          retryCount++;
          if (retryCount >= maxRetries) {
            _showSnackBar('Server error. Please try again later.', Colors.red);
          } else {
            _showSnackBar('Server error, retrying... (${retryCount}/$maxRetries)', Colors.orange);
            await Future.delayed(Duration(seconds: retryCount * 2));
            continue;
          }
        } else {
          _showSnackBar(responseData['error'] ?? 'Login failed. Please try again.', Colors.red);
          break;
        }
      } catch (e) {
        retryCount++;
        if (retryCount >= maxRetries) {
          String errorMessage = 'Connection error. Please try again.';
          if (e.toString().contains('timeout')) {
            errorMessage = 'Request timeout. Please check your internet connection.';
          } else if (e.toString().contains('SocketException')) {
            errorMessage = 'Unable to connect to server. Please check your internet connection.';
          }
          _showSnackBar(errorMessage, Colors.red);
        } else {
          _showSnackBar('Connection error, retrying... (${retryCount}/$maxRetries)', Colors.orange);
          await Future.delayed(Duration(seconds: retryCount * 2));
          continue;
        }
      }
    }

    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _handleRoleDeterminationAndNavigation(
      String email, Map<String, dynamic> responseData) async {
    try {
      final roleData = await RoleDeterminationService.determineUserRoles(email);

      if (!roleData['success']) {
        _showSnackBar('Unable to determine user roles. Using default access.', Colors.orange);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ProjectListView()),
        );
        return;
      }

      final roles = List<String>.from(roleData['roles']);
      final roleDetails = Map<String, Map<String, dynamic>>.from(roleData['roleDetails']);
      final hasMultipleRoles = roleData['hasMultipleRoles'] as bool;

      await _saveUserSessionWithRoles(responseData, roles);

      if (hasMultipleRoles) {
        await _showRolePickerDialog(roles, roleDetails);
      } else {
        final selectedRole = roles.isNotEmpty ? roles.first : 'Worker';
        await _navigateBasedOnRole(selectedRole);
      }
    } catch (e) {
      _showSnackBar('Error determining user roles. Please try again.', Colors.red);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const ProjectListView()),
      );
    }
  }

  Future<void> _showRolePickerDialog(
      List<String> roles, Map<String, Map<String, dynamic>> roleDetails) async {
    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return RolePickerDialog(
          availableRoles: roles,
          roleDetails: roleDetails,
          onRoleSelected: (selectedRole) async {
            await _navigateBasedOnRole(selectedRole);
          },
          onCancel: () {
            SessionManager.logout();
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const WorkerLoginScreen()),
            );
          },
        );
      },
    );
  }

  Future<void> _navigateBasedOnRole(String role) async {
    await SessionManager.saveSelectedRole(role.toLowerCase().replaceAll(' ', '_'));

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_role_in_project', role.toLowerCase());
    await prefs.setString('user_role', role.toLowerCase());
    await prefs.setString('current_user_role', role.toLowerCase());

    await prefs.setBool('is_admin_in_project', role.toLowerCase() == 'admin');
    await prefs.setBool('is_worker_in_project', role.toLowerCase() == 'worker');
    await prefs.setBool('is_project_manager_in_project', role.toLowerCase() == 'project manager');
    await prefs.setBool('is_independent_controller_in_project', false);

    if (role.toLowerCase() != 'admin') {
      await prefs.setBool('is_admin_login', false);
    }

    if (role.toLowerCase() == 'worker') {
      final workerUserId = prefs.getString('worker_user_id');
      if (workerUserId != null) {
        await prefs.setString('user_id', workerUserId);
        await prefs.setString('userId', workerUserId);
      }
    }

    switch (role.toLowerCase()) {
      case 'admin':
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const AdminCompanyListScreen()),
        );
        break;
      case 'project manager':
      case 'independent controller':
      case 'worker':
      default:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ProjectListView()),
        );
        break;
    }
  }

  Future<void> _saveUserSessionWithRoles(
      Map<String, dynamic> responseData, List<String> roles) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', responseData['token']);
    await prefs.setString('user_data', json.encode(responseData['user']));
    await prefs.setStringList('user_roles', roles);

    final userId = responseData['user']['_id'] ?? responseData['user']['id'];
    if (userId != null) {
      await prefs.setString('user_id', userId.toString());
    }

    final companyId = responseData['user']['companyId'] ?? '';
    await prefs.setString('company_id', companyId);
    await prefs.setString('companyId', companyId);

    final isAdmin = roles.contains('Admin');
    await prefs.setBool('is_admin_login', isAdmin);
    final primaryRole = roles.isNotEmpty ? roles.first : 'Worker';
    await prefs.setString('user_role', isAdmin ? 'admin' : primaryRole.toLowerCase());

    await prefs.setBool('is_logged_in', true);
    await prefs.setString('login_time', DateTime.now().toIso8601String());
  }

  Future<void> _saveUserSession(Map<String, dynamic> responseData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', responseData['token']);
    await prefs.setString('user_data', json.encode(responseData['user']));

    final userId = responseData['user']['_id'] ?? responseData['user']['id'];
    if (userId != null) {
      await prefs.setString('user_id', userId.toString());
    }

    final userRole = responseData['user']['role'];
    final isActuallyAdmin = userRole?.toString().toLowerCase() == 'admin';

    if (_isAdminLogin || isActuallyAdmin) {
      final companyId = responseData['user']['companyId'] ?? '';
      await prefs.setString('company_id', companyId);
      await prefs.setString('companyId', companyId);
      await prefs.setString('user_role', 'admin');
      await prefs.setBool('is_admin_login', true);
      await prefs.remove('selected_project_role');
      await prefs.remove('projectId');
      await prefs.remove('current_project_id');
      await prefs.remove('current_project_name');
      await prefs.remove('current_project_data');
      await prefs.remove('user_role_in_project');
      await prefs.remove('is_admin_in_project');
      await prefs.remove('is_worker_in_project');
      await prefs.remove('is_project_manager_in_project');
      await prefs.remove('is_independent_controller_in_project');
    } else {
      final companyId = responseData['user']['companyId'] ?? '';
      await prefs.setString('company_id', companyId);
      await prefs.setString('companyId', companyId);
      await prefs.setString('user_role', responseData['user']['role']);
      await prefs.setBool('is_admin_login', false);
    }

    await prefs.setBool('is_logged_in', true);
    await prefs.setString('login_time', DateTime.now().toIso8601String());

    if (!(_isAdminLogin || isActuallyAdmin) && responseData['user']['projectsId'] != null) {
      final projectsList = (responseData['user']['projectsId'] as List)
          .where((project) => project != null)
          .map((project) => project.toString())
          .toList();
      if (projectsList.isNotEmpty) {
        await prefs.setStringList('user_projects', projectsList);
      }
    }

    try {
      final userService = UserService();
      final userId = responseData['user']['_id'] ?? responseData['user']['id'];
      if (userId != null && userId.toString().isNotEmpty) {
        await userService.fetchAndSaveUser();
      }
    } catch (_) {}
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.lato(
            color: Colors.white,
            fontSize: 14.sp,
          ),
        ),
        backgroundColor: color,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.r),
        ),
      ),
    );
  }

  void _showDialogWithMessage(String title, String message, String? subtitle) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            title,
            style: GoogleFonts.lato(
              fontWeight: FontWeight.bold,
              fontSize: 20.sp,
              color: const Color(0xFF001F54),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message, style: GoogleFonts.lato(fontSize: 16.sp)),
              if (subtitle != null) ...[
                SizedBox(height: 12.h),
                Text(
                  subtitle,
                  style: GoogleFonts.lato(
                    fontSize: 14.sp,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'OK',
                style: GoogleFonts.lato(
                  fontSize: 16.sp,
                  color: const Color(0xFF001F54),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  String? _validateUsername(String? value) {
    if (value == null || value.isEmpty) return 'Please enter your username or email';
    if (value.length < 3) return 'Username must be at least 3 characters';
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Please enter your password';
    if (value.length < 4) return 'Password must be at least 4 characters';
    return null;
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData prefixIcon,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    required bool isTablet,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        validator: validator,
        style: GoogleFonts.lato(
          fontSize: isTablet ? 25.sp : 16.sp,
          color: Colors.black87,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.lato(
            fontSize: isTablet ? 25.sp : 16.sp,
            color: Colors.grey[600],
          ),
          prefixIcon: Icon(
            prefixIcon,
            size: isTablet ? 30.sp : 24.sp,
            color: const Color(0xFF001F54),
          ),
          suffixIcon: suffixIcon,
          contentPadding: EdgeInsets.symmetric(
            vertical: isTablet ? 20.h : 16.h,
            horizontal: 16.w,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: const BorderSide(color: Color(0xFF001F54)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: BorderSide(color: Colors.grey),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: const BorderSide(
              color: Color(0xFF001F54),
              width: 2,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: const BorderSide(color: Colors.red),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: const BorderSide(color: Colors.red, width: 2),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final height = 1.sh; // ScreenUtil height
    final width = 1.sw;  // ScreenUtil width
    final scale = media.textScaleFactor;
    final isTablet = width >= 600.w;

    return Scaffold(
      backgroundColor: const Color(0xFF001F54),
      body: SafeArea(
        child: Column(
          children: [
            if (!isTablet) SizedBox(height: (height / 30).h),

            // Logo Section
            Container(
              width: width,
              height: isTablet ? (height * 0.22) : (height * 0.15),
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Image.asset(
                      'assets/images/logo.png',
                      height: isTablet ? 100.h : 0.10.sh,
                      width: isTablet ? 200.w : 0.5.sw,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.business_center,
                          size: isTablet ? 100.sp : 60.sp,
                          color: Colors.white,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: 10.h),

            // Login Form Section
            Expanded(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(40.r)),
                ),
                child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.only(bottom: 20.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Title
                        Center(
                          child: Column(
                            children: [
                              Text(
                                'Welcome Back',
                                textScaleFactor: scale,
                                style: GoogleFonts.lato(
                                  fontSize: isTablet ? 36.sp : 28.sp,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF001F54),
                                ),
                              ),
                              SizedBox(height: 8.h),
                              Text(
                                'Sign in to your account',
                                textScaleFactor: scale,
                                style: GoogleFonts.lato(
                                  fontSize: isTablet ? 18.sp : 16.sp,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: isTablet ? 40.h : 30.h),

                        // Username Field
                        _buildTextField(
                          controller: _usernameController,
                          hint: 'Username or Email',
                          prefixIcon: Icons.person_outline,
                          keyboardType: TextInputType.emailAddress,
                          validator: _validateUsername,
                          isTablet: isTablet,
                        ),

                        // Password Field
                        _buildTextField(
                          controller: _passwordController,
                          hint: 'Password',
                          prefixIcon: Icons.lock_outline,
                          obscureText: _obscurePassword,
                          validator: _validatePassword,
                          isTablet: isTablet,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword ? Icons.visibility_off : Icons.visibility,
                              size: isTablet ? 30.sp : 24.sp,
                              color: const Color(0xFF001F54),
                            ),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                        ),

                        SizedBox(height: 20.h),

                        // Login Button
                        SizedBox(
                          height: isTablet ? 90.h : 55.h,
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF001F54),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25.r),
                              ),
                              elevation: 3,
                              shadowColor: Colors.black26,
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                            ),
                            onPressed: _isLoading ? null : _handleLogin,
                            child: _isLoading
                                ? SizedBox(
                                    height: isTablet ? 35.h : 25.h,
                                    width: isTablet ? 35.h : 25.h,
                                    child: const CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.login, size: isTablet ? 28.sp : 22.sp),
                                      SizedBox(width: 12.w),
                                      Text(
                                        'Sign In',
                                        style: GoogleFonts.lato(
                                          fontSize: isTablet ? 25.sp : 18.sp,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),

                        SizedBox(height: 16.h),

                        // Forgot Password Button
                        Center(
                          child: TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const ForgotPasswordScreen(),
                                ),
                              );
                            },
                            child: Text(
                              'Forgot Password?',
                              style: GoogleFonts.lato(
                                fontSize: isTablet ? 20.sp : 16.sp,
                                color: const Color(0xFF001F54),
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ),

                        SizedBox(height: isTablet ? 40.h : 30.h),

                        // Divider
                        Row(
                          children: [
                            Expanded(child: Divider(color: Colors.grey[300], thickness: 1.h)),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              child: Text(
                                'OR',
                                style: GoogleFonts.lato(
                                  fontSize: isTablet ? 16.sp : 14.sp,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Expanded(child: Divider(color: Colors.grey[300], thickness: 1.h)),
                          ],
                        ),

                        SizedBox(height: 20.h),

                        // Registration Link
                        Center(
                          child: Column(
                            children: [
                              Text(
                                "Don't have an account?",
                                style: GoogleFonts.lato(
                                  fontSize: isTablet ? 18.sp : 16.sp,
                                  color: Colors.grey[600],
                                ),
                              ),
                              SizedBox(height: 8.h),
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Color(0xFF001F54)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(25.r),
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isTablet ? 40.w : 30.w,
                                    vertical: isTablet ? 20.h : 12.h,
                                  ),
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const CompanyRegistrationScreen(),
                                    ),
                                  );
                                },
                                child: Text(
                                  'Create New Account',
                                  style: GoogleFonts.lato(
                                    fontSize: isTablet ? 18.sp : 16.sp,
                                    color: const Color(0xFF001F54),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: 20.h),

                        // Footer
                        Center(
                          child: Text(
                            '© 2024 Quality Assurance App',
                            style: GoogleFonts.lato(
                              fontSize: isTablet ? 14.sp : 12.sp,
                              color: Colors.grey[500],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}

// ====== SessionManager (unchanged except where necessary) ======
class SessionManager {
  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('is_logged_in') ?? false;
  }

  static Future<Map<String, dynamic>?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString('user_data');
    if (userDataString != null) {
      return json.decode(userDataString);
    }
    return null;
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_id');
  }

  static Future<String?> getCompanyId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('company_id');
  }

  static Future<bool> isAdminLogin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('is_admin_login') ?? false;
  }

  static Future<List<String>?> getUserProjects() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('user_projects');
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user_data');
    await prefs.remove('user_id');
    await prefs.remove('user_role');
    await prefs.remove('user_roles');
    await prefs.remove('company_id');
    await prefs.remove('user_projects');
    await prefs.remove('selected_login_role');
    await prefs.remove('is_admin_login');
    await prefs.setBool('is_logged_in', false);
    await prefs.remove('login_time');
  }

  static Future<void> saveSelectedRole(String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_login_role', role);
  }

  static Future<String?> getSelectedRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('selected_login_role');
  }

  static Future<List<String>> getUserRoles() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('user_roles') ?? [];
  }

  static Future<bool> hasRole(String role) async {
    final roles = await getUserRoles();
    return roles.any((r) => r.toLowerCase() == role.toLowerCase());
  }

  static Future<bool> isSessionValid() async {
    final prefs = await SharedPreferences.getInstance();
    final loginTimeString = prefs.getString('login_time');
    final token = prefs.getString('token');

    if (loginTimeString == null || token == null) return false;

    final loginTime = DateTime.parse(loginTimeString);
    final now = DateTime.now();
    final difference = now.difference(loginTime);

    return difference.inHours < 24;
  }
}
