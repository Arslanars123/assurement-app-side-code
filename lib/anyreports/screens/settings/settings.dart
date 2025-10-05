import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:assurement/utils/user_utils.dart';
import 'package:assurement/anyreports/screens/auth_screens/login_screen.dart';
import 'package:assurement/services/role_determination_service.dart';
import 'package:assurement/widgets/role_picker_dialog.dart';
import 'package:assurement/anyreports/screens/project/projects_list.dart';
import 'package:assurement/anyreports/screens/admin/admin_dashboard.dart';
import 'package:assurement/config/api_config.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _userName;
  String? _userEmail;
  String? _userRole;
  String? _userPicture;
  bool _isLoading = true;
  bool _isLoadingPicture = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Get user data from the stored JSON
      final userDataString = prefs.getString('user_data');
      String? userEmail;
      String? userName;
      String? userRole;
      
      if (userDataString != null) {
        final userData = json.decode(userDataString);
        userEmail = userData['username'] ?? userData['email'];
        userName = userData['name'];
        userRole = userData['role'];
        
        print('🔍 Loaded user data from SharedPreferences:');
        print('Email: $userEmail');
        print('Name: $userName');
        print('Role: $userRole');
      } else {
        // Fallback to UserUtils methods
        userName = await UserUtils.getUserName();
        userEmail = await UserUtils.getUserEmail();
        userRole = await UserUtils.getUserRole();
      }

      if (mounted) {
        setState(() {
          _userName = userName;
          _userEmail = userEmail;
          _userRole = userRole;
          _isLoading = false;
        });
      }

      // Fetch user picture if email is available
      if (userEmail != null && userEmail.isNotEmpty) {
        print('🔍 Fetching picture for email: $userEmail');
        await _loadUserPicture(userEmail);
      } else {
        print('❌ No email found for picture loading');
      }
    } catch (e) {
      print('Error loading user data: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Fetch user picture from users collection - finds first user with valid picture
  Future<void> _loadUserPicture(String email) async {
    try {
      setState(() {
        _isLoadingPicture = true;
      });

      print('🔍 Looking for user with picture for email: $email');

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-user-with-picture?email=$email'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('📋 API Response: ${data.toString()}');
        
        if (data['success'] == true && data['user'] != null) {
          final userData = data['user'];
          final picture = userData['picture'];
          
          print('✅ Found user with picture: $picture');
          
          if (mounted) {
            setState(() {
              // Construct full URL if picture is just a filename
              if (picture != null && picture.isNotEmpty) {
                if (picture.startsWith('http')) {
                  // Already a full URL
                  _userPicture = picture;
                  print('✅ Using full URL: $_userPicture');
                } else {
                  // Construct full URL with base URL
                  _userPicture = '${ApiConfig.baseUrl}/uploads/$picture';
                  print('✅ Constructed URL: $_userPicture');
                }
              } else {
                _userPicture = null;
                print('❌ No picture available');
              }
              _isLoadingPicture = false;
            });
          }
        } else {
          print('⚠️ No user found with valid picture: ${data['message']}');
          if (mounted) {
            setState(() {
              _userPicture = null;
              _isLoadingPicture = false;
            });
          }
        }
      } else {
        print('❌ API Error: ${response.statusCode}');
        if (mounted) {
          setState(() {
            _userPicture = null;
            _isLoadingPicture = false;
          });
        }
      }
    } catch (e) {
      print('❌ Error loading user picture: $e');
      if (mounted) {
        setState(() {
          _userPicture = null;
          _isLoadingPicture = false;
        });
      }
    }
  }

  Future<void> _showLogoutDialog() async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                Icons.logout,
                color: Colors.red,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                'Logout',
                style: GoogleFonts.lato(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to logout?',
            style: GoogleFonts.lato(
              fontSize: 16,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: GoogleFonts.lato(
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await _logout();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Logout',
                style: GoogleFonts.lato(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _logout() async {
    try {
      // Clear all user data
      await UserUtils.clearUserData();
      
      // Navigate to login screen
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => WorkerLoginScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      print('Error during logout: $e');
      // Still navigate to login screen even if there's an error
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => WorkerLoginScreen()),
          (route) => false,
        );
      }
    }
  }

  Future<void> _showChangeRoleDialog() async {
    try {
      // Get user email from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString('user_data');
      
      if (userDataString == null) {
        _showErrorSnackBar('User data not found. Please login again.');
        return;
      }

      final userData = json.decode(userDataString);
      final userEmail = userData['username'];
      
      if (userEmail == null) {
        _showErrorSnackBar('User email not found. Please login again.');
        return;
      }

      // Show loading indicator
      _showLoadingSnackBar('Determining available roles...');

      // Determine user roles using the same service as login
      final roleData = await RoleDeterminationService.determineUserRoles(userEmail);
      
      if (!roleData['success']) {
        _showErrorSnackBar('Unable to determine user roles. Please try again.');
        return;
      }

      final roles = List<String>.from(roleData['roles']);
      final roleDetails = Map<String, Map<String, dynamic>>.from(roleData['roleDetails']);
      final hasMultipleRoles = roleData['hasMultipleRoles'] as bool;

      if (!hasMultipleRoles || roles.length <= 1) {
        _showErrorSnackBar('You only have one role available: ${roles.first}');
        return;
      }

      // Show role picker dialog
      await _showRolePickerDialog(roles, roleDetails);

    } catch (e) {
      print('Error showing change role dialog: $e');
      _showErrorSnackBar('Error loading roles. Please try again.');
    }
  }

  Future<void> _showRolePickerDialog(List<String> roles, Map<String, Map<String, dynamic>> roleDetails) async {
    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return RolePickerDialog(
          availableRoles: roles,
          roleDetails: roleDetails,
          onRoleSelected: (selectedRole) async {
            print('User selected role: $selectedRole');
            await _navigateBasedOnRole(selectedRole);
          },
          onCancel: () {
            print('User cancelled role selection');
            // Dialog will be dismissed automatically by RolePickerDialog
          },
        );
      },
    );
  }

  Future<void> _navigateBasedOnRole(String role) async {
    try {
      print('Navigating based on role: $role');
      
      // Save the selected role
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_login_role', role.toLowerCase().replaceAll(' ', '_'));
      
      // Also save the role in the keys that the home screen looks for
      await prefs.setString('user_role_in_project', role.toLowerCase());
      await prefs.setString('user_role', role.toLowerCase());
      await prefs.setString('current_user_role', role.toLowerCase());
      
      // Set role-specific flags
      await prefs.setBool('is_admin_in_project', role.toLowerCase() == 'admin');
      await prefs.setBool('is_worker_in_project', role.toLowerCase() == 'worker');
      await prefs.setBool('is_project_manager_in_project', role.toLowerCase() == 'project manager');
      await prefs.setBool('is_independent_controller_in_project', false);
      
      // Clear admin login flag if user selected a different role
      if (role.toLowerCase() != 'admin') {
        await prefs.setBool('is_admin_login', false);
        print('Cleared admin login flag for role: ${role.toLowerCase()}');
      }
      
      print('Saved role data: user_role_in_project=${role.toLowerCase()}, user_role=${role.toLowerCase()}, current_user_role=${role.toLowerCase()}');
      
      // Navigate based on role
      if (mounted) {
        switch (role.toLowerCase()) {
          case 'admin':
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const AdminDashboard()),
              (route) => false,
            );
            break;
          case 'project manager':
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const ProjectListView()),
              (route) => false,
            );
            break;
          case 'worker':
          default:
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const ProjectListView()),
              (route) => false,
            );
            break;
        }
      }
    } catch (e) {
      print('Error navigating based on role: $e');
      _showErrorSnackBar('Error switching role. Please try again.');
    }
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _showLoadingSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.blue,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showPrivacyPolicy() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                Icons.privacy_tip,
                color: Colors.blue,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                'Privacy Policy',
                style: GoogleFonts.lato(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Privacy Policy',
                  style: GoogleFonts.lato(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'This privacy policy describes how we collect, use, and protect your personal information when you use our application.',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Information We Collect:',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '• Personal identification information (name, email, phone number)\n'
                  '• Project and company information\n'
                  '• Usage data and app interactions\n'
                  '• Device information and logs',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'How We Use Your Information:',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '• To provide and maintain our services\n'
                  '• To notify you about changes to our services\n'
                  '• To provide customer support\n'
                  '• To detect and prevent fraud',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Close',
                style: GoogleFonts.lato(
                  color: Colors.blue,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showTermsAndConditions() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                Icons.description,
                color: Colors.green,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                'Terms & Conditions',
                style: GoogleFonts.lato(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Terms and Conditions',
                  style: GoogleFonts.lato(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'By using this application, you agree to the following terms and conditions:',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Acceptance of Terms:',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'By accessing and using this application, you accept and agree to be bound by the terms and provision of this agreement.',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Use License:',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Permission is granted to temporarily use this application for personal, non-commercial transitory viewing only.',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Disclaimer:',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'The materials on this application are provided on an "as is" basis. We make no warranties, expressed or implied.',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Close',
                style: GoogleFonts.lato(
                  color: Colors.green,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          'Settings',
          style: GoogleFonts.lato(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF001F54),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User Profile Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildUserAvatar(),
                        const SizedBox(height: 16),
                        Text(
                          _userName ?? 'User Name',
                          style: GoogleFonts.lato(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _userEmail ?? 'user@email.com',
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF001F54).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _userRole ?? 'User Role',
                            style: GoogleFonts.lato(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF001F54),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Settings Options
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Privacy Policy
                        _buildSettingItem(
                          icon: Icons.privacy_tip,
                          title: 'Privacy Policy',
                          subtitle: 'Read our privacy policy',
                          color: const Color(0xFF001F54),
                          onTap: _showPrivacyPolicy,
                        ),
                        const Divider(height: 1, indent: 60),
                        
                        // Terms & Conditions
                        _buildSettingItem(
                          icon: Icons.description,
                          title: 'Terms & Conditions',
                          subtitle: 'Read our terms and conditions',
                          color: const Color(0xFF001F54),
                          onTap: _showTermsAndConditions,
                        ),
                        const Divider(height: 1, indent: 60),
                        
                        // Change Role
                        _buildSettingItem(
                          icon: Icons.swap_horiz,
                          title: 'Change Role',
                          subtitle: 'Switch between your available roles',
                          color: const Color(0xFF001F54),
                          onTap: _showChangeRoleDialog,
                        ),
                        const Divider(height: 1, indent: 60),
                        
                        // Logout
                        _buildSettingItem(
                          icon: Icons.logout,
                          title: 'Logout',
                          subtitle: 'Sign out of your account',
                          color: const Color(0xFF001F54),
                          onTap: _showLogoutDialog,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // App Version
                  Center(
                    child: Text(
                      'Version 1.0.0',
                      style: GoogleFonts.lato(
                        fontSize: 12,
                        color: Colors.grey[500],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: color,
          size: 24,
        ),
      ),
      title: Text(
        title,
        style: GoogleFonts.lato(
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.lato(
          fontSize: 14,
          color: Colors.grey[600],
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color: Colors.grey[400],
      ),
      onTap: onTap,
    );
  }

  /// Build user avatar with picture or fallback
  Widget _buildUserAvatar() {
    return Stack(
      children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: const Color(0xFF001F54).withOpacity(0.1),
          backgroundImage: _userPicture != null && 
                          _userPicture!.isNotEmpty && 
                          _userPicture!.startsWith('http')
              ? NetworkImage(_userPicture!)
              : null,
          child: _userPicture != null && 
                 _userPicture!.isNotEmpty && 
                 _userPicture!.startsWith('http')
              ? null
              : Icon(
                  Icons.person,
                  size: 40,
                  color: const Color(0xFF001F54),
                ),
        ),
        if (_isLoadingPicture)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
} 