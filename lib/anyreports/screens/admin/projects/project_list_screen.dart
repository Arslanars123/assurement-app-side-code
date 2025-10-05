import 'package:assurement/project_creation/screens/basic_details_screen.dart';
import 'package:assurement/config/api_config.dart';
import 'package:assurement/views/homescree.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/views/home_view.dart';
import '../admin_dashboard.dart';
class Project {
  final String id;
  final String name;
  final String address;
  final String postCode;
  final String city;
  final String startDate;
  final String projectDeadLine;
  final String govtDocDeadLine;
  final String functionalTestDeadLine;
  final String caseNo;
  final String companyId;
  final List<Map<String, dynamic>> checks;
  final DateTime createdAt;
  final String status;

  Project({
    required this.id,
    required this.name,
    required this.address,
    required this.postCode,
    required this.city,
    required this.startDate,
    this.projectDeadLine = '',
    this.govtDocDeadLine = '',
    this.functionalTestDeadLine = '',
    this.caseNo = '',
    required this.companyId,
    this.checks = const [],
    required this.createdAt,
    this.status = 'Active',
  });

  factory Project.fromJson(Map<String, dynamic> json) {
    return Project(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      address: json['address'] ?? '',
      postCode: json['postCode'] ?? '',
      city: json['city'] ?? '',
      startDate: json['startDate'] ?? '',
      projectDeadLine: json['projectDeadLine'] ?? '',
      govtDocDeadLine: json['govtDocDeadLine'] ?? '',
      functionalTestDeadLine: json['functionalTestDeadLine'] ?? '',
      caseNo: json['case_no'] ?? '',
      companyId: json['companyId'] ?? '',
      checks: List<Map<String, dynamic>>.from(json['checks'] ?? []),
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt'].toString())
          : DateTime.now(),
      status: json['status'] ?? 'Active',
    );
  }
}

class ProjectListScreenCompany extends StatefulWidget {
   ProjectListScreenCompany({super.key});

  @override
  State<ProjectListScreenCompany> createState() => _ProjectListScreenState();
}

class _ProjectListScreenState extends State<ProjectListScreenCompany> {
  List<Project> _projects = [];
  bool _isLoading = true;
  String searchQuery = '';
  String? selectedStatus;

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  Future<void> _loadProjects() async {
    try {
      // Get company ID from shared preferences
      final prefs = await SharedPreferences.getInstance();
      final companyId = prefs.getString('company_id') ?? prefs.getString('companyId') ?? '6818f8963183bce6ec70c141';
      
      print('=== LOADING PROJECTS ===');
      print('Company ID: $companyId');
      print('API URL: ${ApiConfig.baseUrl}/get-projects?companyId=$companyId');
      
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-projects?companyId=$companyId'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      print('Response Status: ${response.statusCode}');
      print('Response Body: ${response.body}');

      if (mounted) {
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          print('Parsed data: $data');
          
          if (data is List && data.isNotEmpty) {
            setState(() {
              _projects = data.map((json) => Project.fromJson(json)).toList();
              _isLoading = false;
            });
            print('Loaded ${_projects.length} real projects');
          } else {
            print('No projects found in API response');
            setState(() {
              _projects = [];
              _isLoading = false;
            });
          }
        } else {
          print('API Error: ${response.statusCode} - ${response.body}');
          setState(() {
            _projects = [];
            _isLoading = false;
          });
          // Don't load mock projects, show error instead
          _showErrorSnackBar('Failed to load projects: ${response.statusCode}');
        }
      }
    } catch (e) {
      print('Error loading projects: $e');
      if (mounted) {
        setState(() {
          _projects = [];
          _isLoading = false;
        });
        // Don't load mock projects, show error instead
        _showErrorSnackBar('Error loading projects: $e');
      }
    }
  }



  List<Project> get _filteredProjects {
    return _projects.where((project) {
      // Filter by search query
      final matchesSearch = searchQuery.isEmpty ||
          project.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
          project.address.toLowerCase().contains(searchQuery.toLowerCase()) ||
          project.city.toLowerCase().contains(searchQuery.toLowerCase()) ||
          project.caseNo.toLowerCase().contains(searchQuery.toLowerCase());

      // Filter by status
      final matchesStatus = selectedStatus == null ||
          project.status.toLowerCase() == selectedStatus!.toLowerCase();

      return matchesSearch && matchesStatus;
    }).toList();
  }

  void _navigateToAdminDashboard() {
    // Navigate back to admin dashboard
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const AdminDashboard(),
      ),
    );
  }

  void _navigateToHomeScreen(Project project) async {
    try {
      // Save project ID and name as current project in local storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('current_project_id', project.id);
      await prefs.setString('projectId', project.id); // Also save as projectId for compatibility
      await prefs.setString('current_project_name', project.name);
      await prefs.setString('projectName', project.name); // Also save as projectName for compatibility
      
      print('=== PROJECT SELECTION ===');
      print('Selected Project ID: ${project.id}');
      print('Project Name: ${project.name}');
      print('Saved to current_project_id: ${prefs.getString('current_project_id')}');
      print('Saved to projectId: ${prefs.getString('projectId')}');
      print('Saved to current_project_name: ${prefs.getString('current_project_name')}');
      print('Saved to projectName: ${prefs.getString('projectName')}');
      print('=== END PROJECT SELECTION ===');
      
      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Selected project: ${project.name}',
              style: GoogleFonts.lato(fontWeight: FontWeight.w600),
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 2),
          ),
        );
      }
      
      // Navigate to home screen with drawer
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => HomeScreenWithDrawer(),
        ),
      );
    } catch (e) {
      print('Error saving project ID: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error saving project selection: $e',
              style: GoogleFonts.lato(fontWeight: FontWeight.w600),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _showProjectDetails(Project project) {
    // Navigate to home screen with drawer
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const HomeView(),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.lato(fontWeight: FontWeight.w600),
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              '$label:',
              style: GoogleFonts.lato(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF6B7280),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: GoogleFonts.lato(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF374151),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectCard(Project project) {
    Color statusColor;
    IconData statusIcon;
    
    switch (project.status.toLowerCase()) {
      case 'active':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      case 'planning':
        statusColor = Colors.blue;
        statusIcon = Icons.schedule;
        break;
      case 'completed':
        statusColor = Colors.grey;
        statusIcon = Icons.done_all;
        break;
      default:
        statusColor = Colors.orange;
        statusIcon = Icons.pending;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
          padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with Name and Status
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF001F54).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF001F54).withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      project.name,
                      style: GoogleFonts.lato(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF001F54),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: statusColor.withOpacity(0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        statusIcon,
                        color: statusColor,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        project.status,
                        style: GoogleFonts.lato(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Project details
            Row(
              children: [
                // Expanded(
                //   child: _buildInfoRow('Case No', project.caseNo),
                // ),
                const SizedBox(width: 16),
                
              ],
            ),
            _buildInfoRow('City', project.city),
            const SizedBox(height: 8),
            _buildInfoRow('Address', project.address),
            const SizedBox(height: 8),
          _buildInfoRow('Deadline', project.projectDeadLine),
          const SizedBox(height: 8),
             _buildInfoRow('Start Date', project.startDate),
            const SizedBox(height: 8),
            
            
            const SizedBox(height: 20),
            
            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _navigateToAdminDashboard(),
                    icon: const Icon(Icons.home, size: 18),
                    label: Text(
                      'Go to Home',
                      style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF001F54),
                      side: const BorderSide(color: Color(0xFF001F54)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _navigateToHomeScreen(project),
                    icon: const Icon(Icons.edit, size: 18),
                    label: Text(
                      'Manage',
                      style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF001F54),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: GoogleFonts.lato(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: GoogleFonts.lato(
                fontSize: 13,
                color: Colors.grey.shade800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
     floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) =>  BasicDetailsScreen(),
            ),
          );
        },
        backgroundColor: const Color(0xFF001F54),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(
          'Add Project',
          style: GoogleFonts.lato(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadProjects,
        color: const Color(0xFF001F54),
        backgroundColor: Colors.white,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              // Search and Filter Section
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Search Bar
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Search projects...',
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
                      onChanged: (value) {
                        setState(() {
                          searchQuery = value;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    // Status Filter
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Filter by Status',
                        labelStyle: GoogleFonts.lato(
                          color: const Color(0xFF6B7280),
                          fontWeight: FontWeight.w500,
                        ),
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
                      value: selectedStatus,
                      items: [
                        DropdownMenuItem<String>(
                          value: null,
                          child: Text(
                            'All Statuses',
                            style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                          ),
                        ),
                        DropdownMenuItem<String>(
                          value: 'Active',
                          child: Text(
                            'Active',
                            style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                          ),
                        ),
                        DropdownMenuItem<String>(
                          value: 'Planning',
                          child: Text(
                            'Planning',
                            style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                          ),
                        ),
                        DropdownMenuItem<String>(
                          value: 'Completed',
                          child: Text(
                            'Completed',
                            style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          selectedStatus = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              // Cards List
              _isLoading
                  ? SizedBox(
                      height: MediaQuery.of(context).size.height * 0.6,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 20,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const CircularProgressIndicator(
                                color: Color(0xFF001F54),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Loading projects...',
                              style: GoogleFonts.lato(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _filteredProjects.isEmpty
                      ? SizedBox(
                          height: MediaQuery.of(context).size.height * 0.6,
                          child: Center(
                            child: Container(
                              margin: const EdgeInsets.all(16),
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 20,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEE2E2),
                                      borderRadius: BorderRadius.circular(50),
                                    ),
                                    child: const Icon(
                                      Icons.work_off,
                                      size: 48,
                                      color: Color(0xFFEF4444),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No Projects Found',
                                    style: GoogleFonts.lato(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFFEF4444),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'No projects were found for your company',
                                    style: GoogleFonts.lato(
                                      fontSize: 14,
                                      color: const Color(0xFF6B7280),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Check your company ID or create a new project',
                                    style: GoogleFonts.lato(
                                      fontSize: 12,
                                      color: const Color(0xFF9CA3AF),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: _filteredProjects.map((project) => _buildProjectCard(project)).toList(),
                          ),
                        ),
            ],
          ),
        ),
      ),
    );
  }
} 