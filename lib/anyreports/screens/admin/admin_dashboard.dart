import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'professions/professions_management.dart';
import 'projects/project_list_screen.dart';
import 'users/users_management.dart';
import 'companies/admin_company_list_screen.dart';
import 'package:assurement/anyreports/screens/auth_screens/login_screen.dart';
import 'package:assurement/anyreports/screens/settings/settings.dart';
import 'package:assurement/config/api_config.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;
  String? companyId;
  String? userName;
  String? userRole;
  String? companyLogo;
  String? companyName;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _initializeAndOpenDrawer();
  }

  Future<void> _initializeAndOpenDrawer() async {
    print('=== INITIALIZING ADMIN DASHBOARD ===');
    
    // Load user data first
    await _loadUserData();
    
    print('After _loadUserData - companyName: $companyName');
    
    // Force a rebuild to ensure state is updated
    if (mounted) {
      setState(() {});
    }
    
    // Then open drawer after data is loaded
    WidgetsBinding.instance.addPostFrameCallback((_) {
      print('Opening drawer - companyName: $companyName');
      _scaffoldKey.currentState?.openDrawer();
    });
  }
var savedName;
var savedUserName;
var savedUserRole;

  Future<void> _loadUserData() async {
    
    try {
        
      final prefs = await SharedPreferences.getInstance();
      final companyIdFromPrefs = prefs.getString('company_id');
      savedName = prefs.getString('selected_company_name');
      savedUserName = prefs.getString('user_name');
      savedUserRole = prefs.getString('user_role');
      print('Saved company name: $savedName');
      print('Saved user name: $savedUserName');
      print('Saved user role: $savedUserRole');
      // Debug: Print all available keys
      print('=== ADMIN DASHBOARD DEBUG ===');
      final keys = prefs.getKeys();
      print('Available keys: $keys');
      for (final key in keys) {
        try {
          final value = prefs.getString(key);
          if (value != null && value.isNotEmpty) {
            print('$key: $value');
          }
        } catch (e) {
          // Skip non-string values
          continue;
        }
      }
      
      // Check specifically for company name keys
      final selectedCompanyName = prefs.getString('selected_company_name');
      final companyNameKey = prefs.getString('company_name');
      final companyNameKey2 = prefs.getString('companyName');
      final companyKey = prefs.getString('company');
      
      print('=== COMPANY NAME DEBUG ===');
      print('selected_company_name: $selectedCompanyName');
      print('company_name: $companyNameKey');
      print('companyName: $companyNameKey2');
      print('company: $companyKey');
      print('=== END COMPANY NAME DEBUG ===');
      
      // Set company name first
      final finalCompanyName = selectedCompanyName ?? 
                              companyNameKey ?? 
                              companyNameKey2 ?? 
                              companyKey ?? 
                              'Company Name';
      
      print('Setting company name to: $finalCompanyName');
      
      setState(() {
        companyId = companyIdFromPrefs;
        userName = prefs.getString('user_name') ?? 'Admin User';
        userRole = prefs.getString('user_role') ?? 'Admin';
        companyName = finalCompanyName;
      });
      
      print('Final loaded company name: $companyName');
      print('Loaded user name: $userName');
      print('Loaded user role: $userRole');
      print('=== END DEBUG ===');
      
      // Fetch company logo if companyId is available
      print('Company ID from prefs: $companyIdFromPrefs');
      if (companyIdFromPrefs != null) {
        print('Fetching company logo for ID: $companyIdFromPrefs');
        _fetchCompanyLogo(companyIdFromPrefs);
      } else {
        print('No company ID found, cannot fetch logo');
      }
    } catch (e) {
      print('Error loading user data: $e');
    }
    }
  
  Future<void> _fetchCompanyLogo(String companyId) async {
    try {
      print('=== FETCHING COMPANY LOGO ===');
      print('Company ID: $companyId');
      print('API URL: ${ApiConfig.baseUrl}/get-company-detail/${companyId}');
      
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-company-detail/${companyId}'),
      );
      
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');
      
      if (response.statusCode == 200) {
        final companyData = json.decode(response.body);
        print('Company data received: $companyData');
        
        setState(() {
          // Update company logo
          if (companyData['picture'] != null && companyData['picture'].toString().isNotEmpty) {
            companyLogo = companyData['picture'];
            print('Company picture loaded: $companyLogo');
            print('Full logo URL: ${ApiConfig.baseUrl}/uploads/$companyLogo');
          } else {
            print('No picture found in company data');
          }
          
          // Update company name
          if (companyData['name'] != null && companyData['name'].toString().isNotEmpty) {
            companyName = companyData['name'];
            print('Company name loaded: $companyName');
            
            // Also save to SharedPreferences for future use
            _saveCompanyName(companyData['name']);
          }
        });
      } else {
        print('Failed to fetch company data: ${response.statusCode}');
        print('Response body: ${response.body}');
      }
    } catch (e) {
      print('Error fetching company logo: $e');
    }
  }
  
  Future<void> _saveCompanyName(String name) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_company_name', name);
      await prefs.setString('company_name', name); // Also save to company_name for compatibility
      print('Company name saved to SharedPreferences: $name');
    } catch (e) {
      print('Error saving company name: $e');
    }
  }
  
  void _onItemTapped(int index, {bool isNavigation = false}) {
    if (isNavigation) {
      // Navigate to company list screen
      Navigator.of(context).pop(); // Close drawer first
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const AdminCompanyListScreen(),
        ),
      );
    } else {
      setState(() {
        _selectedIndex = index;
      });
      // Close drawer when menu item is tapped
      Navigator.of(context).pop();
    }
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return const ProfessionsManagement();
      case 1:
        return const UsersManagement();
      case 2:
        return ProjectListScreenCompany();
      default:
        return const ProfessionsManagement();
    }
  }

  Widget _buildDrawer() {
    return Drawer(
      width: MediaQuery.of(context).size.width, // Take complete width
      child: Container(
        color: const Color(0xFF001F54),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.only(top: 60, bottom: 20, left: 20, right: 20),
              decoration: BoxDecoration(
                color: const Color(0xFF001F54),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Company Logo
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: companyLogo != null ? Colors.transparent : Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: companyLogo != null
                        ? ClipOval(
                            child: Image.network(
                              '${ApiConfig.baseUrl}/uploads/$companyLogo',
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(40),
                                  ),
                                  child: const Icon(
                                    Icons.business_center,
                                    color: Colors.white,
                                    size: 40,
                                  ),
                                );
                              },
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(40),
                                  ),
                                  child: const CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                );
                              },
                            ),
                          )
                        : const Icon(
                            Icons.business_center,
                            color: Colors.white,
                            size: 40,
                          ),
                  ),
                  const SizedBox(height: 16),
                  // Company Name (no heading)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          savedName ?? 'Company Name',
                          style: GoogleFonts.lato(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                   ],
                  ),
                  const SizedBox(height: 12),
                  // User Name
                  Text(
                    savedUserName ?? 'Admin User',
                    style: GoogleFonts.lato(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  // User Role
                  Text(
                    savedUserRole ?? 'Admin',
                    style: GoogleFonts.lato(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                
                ],
              ),
            ),
            
            // Menu Items
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _buildMenuItem(
                    icon: Icons.work,
                    title: 'Company Professions',
                    subtitle: 'Manage company professions',
                    index: 0,
                  ),
                  _buildMenuItem(
                    icon: Icons.people,
                    title: 'Company Users',
                    subtitle: 'Manage company users',
                    index: 1,
                  ),
                  _buildMenuItem(
                    icon: Icons.construction,
                    title: 'Company Organization',
                    subtitle: 'Manage company organization',
                    index: 2,
                  ),
                  _buildMenuItem(
                    icon: Icons.business,
                    title: 'Change Company',
                    subtitle: 'Switch to different company',
                    index: 3,
                    isNavigation: true,
                  ),
                ],
              ),
            ),
            
            // Settings Section
            Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Divider(color: Colors.white24),
                  const SizedBox(height: 16),
                  ListTile(
                    leading: const Icon(
                      Icons.settings,
                      color: Colors.white70,
                      size: 24,
                    ),
                    title: Text(
                      'Settings',
                      style: GoogleFonts.lato(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(context).pop(); // Close drawer first
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SettingsScreen(),
                        ),
                      );
                    },
                    contentPadding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required int index,
    bool isNavigation = false,
  }) {
    final isSelected = _selectedIndex == index;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isSelected ? Colors.white.withOpacity(0.2) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: isSelected ? const Color(0xFF001F54) : Colors.white,
            size: 24,
          ),
        ),
        title: Text(
          title,
          style: GoogleFonts.lato(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: GoogleFonts.lato(
            fontSize: 12,
            color: Colors.white.withOpacity(0.7),
          ),
        ),
        onTap: () => _onItemTapped(index, isNavigation: isNavigation),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }


  String _getPageTitle() {
    switch (_selectedIndex) {
      case 0:
        return 'Company Professions';
      case 1:
        return 'Company Organization';
      case 2:
        return 'Company Organization';
      default:
        return 'Admin Dashboard';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: Text(
          _getPageTitle(),
          style: GoogleFonts.lato(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF001F54),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () {
              // Refresh current page
              setState(() {});
            },
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SettingsScreen(),
                ),
              );
            },
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: _buildBody(),
    );
  }
} 