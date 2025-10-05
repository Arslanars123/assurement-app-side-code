import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:assurement/config/api_config.dart';
import '../admin_dashboard.dart';
import '../../auth_screens/login_screen.dart';
import '../../settings/settings.dart';

class AdminCompanyListScreen extends StatefulWidget {
  const AdminCompanyListScreen({super.key});

  @override
  State<AdminCompanyListScreen> createState() => _AdminCompanyListScreenState();
}

class _AdminCompanyListScreenState extends State<AdminCompanyListScreen> {
  List<Map<String, dynamic>> _companies = [];
  bool _isLoading = true;
  String? _userEmail;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    await _loadUserData();
    // Only fetch companies after email is loaded
    if (_userEmail != null && _userEmail!.isNotEmpty) {
      await _fetchCompanies();
    }
  }

  Future<void> _loadUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Debug: Print all available keys
      final keys = prefs.getKeys();
      print('=== SHARED PREFERENCES DEBUG ===');
      print('Available keys: $keys');
      for (final key in keys) {
        try {
          final value = prefs.getString(key);
          if (value != null && value.contains('@')) {
            print('$key: $value');
          }
        } catch (e) {
          // Skip non-string values
          continue;
        }
      }
      print('=== END SHARED PREFERENCES DEBUG ===');
      
      // Try to get from user_data JSON first since we know it contains the email
      final userDataString = prefs.getString('user_data');
      if (userDataString != null) {
        try {
          final userData = json.decode(userDataString);
          final emailFromData = userData['username'] ?? userData['email'];
          print('Found email in user_data: $emailFromData');
          setState(() {
            _userEmail = emailFromData;
          });
          return;
        } catch (e) {
          print('Error parsing user_data: $e');
        }
      }
      
      // Fallback to individual key checks
      String? userEmail;
      
      userEmail = prefs.getString('user_email');
      print('user_email: $userEmail');
      
      if (userEmail == null) {
        userEmail = prefs.getString('username');
        print('username: $userEmail');
      }
      
      if (userEmail == null) {
        userEmail = prefs.getString('user_username');
        print('user_username: $userEmail');
      }
      
      if (userEmail == null) {
        userEmail = prefs.getString('email');
        print('email: $userEmail');
      }
      
      if (userEmail == null) {
        userEmail = prefs.getString('user_data_email');
        print('user_data_email: $userEmail');
      }
      
      print('Direct email retrieval: $userEmail');
      
      setState(() {
        _userEmail = userEmail;
      });
      
      print('Final loaded user email: $_userEmail');
    } catch (e) {
      print('Error loading user data: $e');
    }
  }

  Future<void> _fetchCompanies() async {
    try {
      setState(() {
        _isLoading = true;
      });

      print('=== FETCHING COMPANIES FOR ADMIN ===');
      print('User Email: $_userEmail');

      if (_userEmail == null || _userEmail!.isEmpty) {
        print('ERROR: User email is null or empty');
        setState(() {
          _isLoading = false;
        });
        // Show error in UI instead of SnackBar during initState
        return;
      }

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-user-companies-projects'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'email': _userEmail,
          'selectedRole': 'admin',
        }),
      );

      print('Response Status: ${response.statusCode}');
      print('Response Body: ${response.body}');

      if (mounted) {
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          print('Parsed data: $data');
          
          if (data['companies'] != null && data['companies'] is List) {
            setState(() {
              _companies = List<Map<String, dynamic>>.from(data['companies']);
              _isLoading = false;
            });
            print('Loaded ${_companies.length} companies');
          } else {
            print('No companies found in API response');
            setState(() {
              _companies = [];
              _isLoading = false;
            });
          }
        } else {
          print('API Error: ${response.statusCode} - ${response.body}');
          setState(() {
            _companies = [];
            _isLoading = false;
          });
          _showErrorSnackBar('Failed to load companies: ${response.statusCode}');
        }
      }
    } catch (e) {
      print('Error fetching companies: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showErrorSnackBar('Error loading companies: $e');
      }
    }
  }

  Future<void> _selectCompany(Map<String, dynamic> company) async {
    try {
      print('=== SELECTING COMPANY ===');
      print('Company: ${company['company']['companyName']}');
      print('Company ID: ${company['company']['companyId']}');

      // Save selected company data
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('company_id', company['company']['companyId']);
      await prefs.setString('companyId', company['company']['companyId']);
      await prefs.setString('selected_company_name', company['company']['companyName']);
      await prefs.setString('selected_company_data', json.encode(company['company']));

      print('Company data saved successfully');
      print('Saved company name: ${company['company']['companyName']}');
      print('Saved company ID: ${company['company']['companyId']}');
      
      // Verify the data was saved
      final savedName = prefs.getString('selected_company_name');
      final savedId = prefs.getString('company_id');
      print('Verification - saved name: $savedName');
      print('Verification - saved ID: $savedId');
      
      // Additional verification - check all company-related keys
      print('=== ALL COMPANY KEYS VERIFICATION ===');
      final allKeys = prefs.getKeys();
      for (final key in allKeys) {
        if (key.contains('company') || key.contains('Company')) {
          final value = prefs.getString(key);
          print('$key: $value');
        }
      }
      print('=== END VERIFICATION ===');

      // Navigate to admin dashboard
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const AdminDashboard(),
          ),
        );
      }
    } catch (e) {
      print('Error selecting company: $e');
      _showErrorSnackBar('Error selecting company: $e');
    }
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Select Company',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF001F54),
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false, // Remove back button
        actions: [
          IconButton(
            icon: const Icon(
              Icons.settings,
              color: Colors.white,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SettingsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF001F54)),
              ),
            )
          : _userEmail == null || _userEmail!.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 80,
                        color: Colors.red[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'User Email Not Found',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                          color: Colors.red[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Please log in again to access your companies',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.grey[500],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: () {
                          // Navigate back to login screen
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (context) => const WorkerLoginScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.login),
                        label: const Text('Go to Login'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF001F54),
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                )
              : _companies.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.business_outlined,
                            size: 80,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No Companies Found',
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'You are not assigned as Admin to any companies',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: _fetchCompanies,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Refresh'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF001F54),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    )
              : RefreshIndicator(
                  onRefresh: _fetchCompanies,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _companies.length,
                    itemBuilder: (context, index) {
                      final company = _companies[index];
                      final companyData = company['company'];
                      final projects = company['projects'] as List? ?? [];
                      
                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: InkWell(
                          onTap: () => _selectCompany(company),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 50,
                                      height: 50,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF001F54).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.business,
                                        color: Color(0xFF001F54),
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            companyData['companyName'] ?? 'Unknown Company',
                                            style: GoogleFonts.poppins(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w600,
                                              color: const Color(0xFF001F54),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            companyData['city'] ?? 'Unknown City',
                                            style: GoogleFonts.poppins(
                                              fontSize: 14,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.arrow_forward_ios,
                                      color: Color(0xFF001F54),
                                      size: 16,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.location_on,
                                      size: 16,
                                      color: Colors.grey[500],
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        companyData['address'] ?? 'No address',
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.work,
                                      size: 16,
                                      color: Colors.grey[500],
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${projects.length} Project${projects.length != 1 ? 's' : ''}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
