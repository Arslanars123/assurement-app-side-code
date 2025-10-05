import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';
class StaticDocumentChecklistSubmitScreen extends StatefulWidget {
  final Map<String, dynamic> checklistItem;
  final String? profession;

  const StaticDocumentChecklistSubmitScreen({
    super.key,
    required this.checklistItem,
    this.profession,
  });

  @override
  State<StaticDocumentChecklistSubmitScreen> createState() => _StaticDocumentChecklistSubmitScreenState();
}

class _StaticDocumentChecklistSubmitScreenState extends State<StaticDocumentChecklistSubmitScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  
  Map<String, dynamic>? selectedProfession;
  String? selectedControlPlan;
  String? selectedDate;
  Map<String, dynamic>? selectedProjectManager;
  
  List<Map<String, dynamic>> professions = [];
  List<Map<String, dynamic>> projectManagers = [];
  
  bool isLoading = false;
  bool isSubmitting = false;
  String? error;

  // Dynamic values from SharedPreferences
  String? projectId;
  String? companyId;
  String? userId;
  String? userEmail;
  String? currentUserRole;

  static const String baseUrl = "${ApiConfig.baseUrl}";

  final List<String> controlPlanOptions = [
    'understood and is buildable',
    'Approved',
    'is not clearly described',
    'Accepted',
    'Follows the project material'
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    
    _loadSavedDataAndFetch();
  }

  @override
  void dispose() {
    _commentController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedDataAndFetch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load saved project and user data
      projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
      companyId = prefs.getString('companyId');
      userId = prefs.getString('userId');
      currentUserRole = prefs.getString('current_user_role');
      
      // Get user email from user data
      final userDataString = prefs.getString('user_data');
      if (userDataString != null) {
        final userData = jsonDecode(userDataString);
        userEmail = userData['username'];
      }
      
      print("=== LOADED DATA FOR SUBMIT SCREEN ===");
      print("Project ID: $projectId");
      print("Company ID: $companyId");
      print("User ID: $userId");
      print("User Email: $userEmail");
      print("Current User Role: $currentUserRole");
      print("=== END LOADED DATA ===");
      
      // Validate required data
      if (projectId == null || projectId!.isEmpty) {
        setState(() {
          error = 'Project ID not found. Please select a project first.';
          isLoading = false;
        });
        return;
      }
      
      if (companyId == null || companyId!.isEmpty) {
        setState(() {
          error = 'Company ID not found. Please login again.';
          isLoading = false;
        });
        return;
      }
      
      // Proceed with loading data
      await _loadData();
      _animationController.forward();
      
    } catch (e) {
      print('Error loading saved data: $e');
      setState(() {
        error = 'Failed to load saved data: ${e.toString()}';
        isLoading = false;
      });
    }
  }

  Future<void> _loadData() async {
    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      // Load professions and project managers in parallel
      await Future.wait([
        _fetchProfessions(),
        _fetchProjectManagers(),
      ]);

      setState(() {
        isLoading = false;
      });
    } catch (e) {
      print('Error loading data: $e');
      setState(() {
        error = 'Failed to load form data: ${e.toString()}';
        isLoading = false;
      });
    }
  }

  Future<void> _fetchProfessions() async {
    try {
      print('=== FETCHING PROFESSIONS ===');
      print('Company ID: $companyId');
      print('Project ID: $projectId');
      
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-company-professions?companyId=$companyId&projectId=$projectId'),
      );

      print('Professions response status: ${response.statusCode}');
      print('Professions response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          professions = List<Map<String, dynamic>>.from(data);
        });
        print('✅ Loaded ${professions.length} professions');
      } else {
        print('❌ Failed to load professions');
      }
    } catch (e) {
      print('❌ Error fetching professions: $e');
    }
  }

  Future<void> _fetchProjectManagers() async {
    try {
      print('=== FETCHING PROJECT MANAGERS ===');
      print('Company ID: $companyId');
      print('Project ID: $projectId');
      print('Current User Role: $currentUserRole');
      print('User Email: $userEmail');
      
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-project-managers?companyId=$companyId&projectId=$projectId&userRole=Project Manager'),
      );

      print('Project managers response status: ${response.statusCode}');
      print('Project managers response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<Map<String, dynamic>> allProjectManagers = List<Map<String, dynamic>>.from(data);
        
        // Filter project managers based on user role
        if (currentUserRole?.toLowerCase() == 'project_manager' || currentUserRole?.toLowerCase() == 'project manager') {
          // If user is Project Manager, filter to show only their own record
          if (userEmail != null) {
            projectManagers = allProjectManagers.where((manager) {
              final managerEmail = manager['username'] ?? manager['email'];
              final isMatch = managerEmail == userEmail;
              print('Checking manager: ${manager['name']} (${managerEmail}) vs user email: $userEmail -> $isMatch');
              return isMatch;
            }).toList();
            print('✅ Filtered to ${projectManagers.length} project managers (only current user)');
            
            // Auto-select the Project Manager if only one match found
            if (projectManagers.length == 1) {
              selectedProjectManager = projectManagers.first;
              print('✅ Auto-selected Project Manager: ${selectedProjectManager!['name']}');
              print('✅ Auto-selected Project Manager ID: ${selectedProjectManager!['_id']}');
              print('✅ Auto-selected Project Manager Email: ${selectedProjectManager!['username']}');
              
              // Trigger rebuild to update form validation
              setState(() {});
            } else {
              print('❌ No auto-selection: projectManagers.length = ${projectManagers.length}');
            }
          } else {
            print('❌ User email not found, showing all project managers');
            projectManagers = allProjectManagers;
          }
        } else {
          // If user is not Project Manager, show all project managers
          projectManagers = allProjectManagers;
          print('✅ User is not Project Manager, showing all ${projectManagers.length} project managers');
        }
        
        setState(() {});
        print('✅ setState called after project managers loaded');
      } else {
        print('❌ Failed to load project managers');
      }
    } catch (e) {
      print('❌ Error fetching project managers: $e');
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: const Color(0xFF001F54),
              onPrimary: Colors.white,
              onSurface: const Color(0xFF374151),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF001F54),
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        selectedDate = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  bool get _isFormValid {
    // Check if Project Manager is auto-selected (hidden field)
    final isProjectManager = currentUserRole?.toLowerCase() == 'project_manager' || currentUserRole?.toLowerCase() == 'project manager';
    final hasOnlyOneManager = isProjectManager && projectManagers.length == 1 && selectedProjectManager != null;
    
    // Debug logging
    print('=== FORM VALIDATION DEBUG ===');
    print('selectedProfession: ${selectedProfession != null}');
    print('selectedControlPlan: ${selectedControlPlan != null}');
    print('comment: ${_commentController.text.isNotEmpty}');
    print('selectedDate: ${selectedDate != null}');
    print('selectedProjectManager: ${selectedProjectManager != null}');
    print('isProjectManager: $isProjectManager');
    print('projectManagers.length: ${projectManagers.length}');
    print('hasOnlyOneManager: $hasOnlyOneManager');
    print('currentUserRole: $currentUserRole');
    print('userEmail: $userEmail');
    print('=== END VALIDATION DEBUG ===');
    
    final isValid = selectedProfession != null &&
           selectedControlPlan != null &&
           _commentController.text.isNotEmpty &&
           selectedDate != null &&
           (selectedProjectManager != null || hasOnlyOneManager);
    
    print('=== FINAL VALIDATION RESULT: $isValid ===');
    
    return isValid;
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate() || !_isFormValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.warning, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                'Please fill in all required fields',
                style: GoogleFonts.lato(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() {
      isSubmitting = true;
      error = null;
    });

    final payload = {
      'projectId': projectId,
      'staticDocumentCheckListId': widget.checklistItem['_id'],
      'profession': selectedProfession,
      'controlPlan': selectedControlPlan,
      'comment': _commentController.text,
      'date': selectedDate,
      'projectManager': selectedProjectManager,
      'approvedDate': null, // Initially null, will be set when approved
    };

    print('=== SUBMITTING CHECKLIST ===');
    print('Payload: $payload');

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/submit-static-document-checklist'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(payload),
      );

      print('Submit response status: ${response.statusCode}');
      print('Submit response body: ${response.body}');

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        print('✅ Submit successful: $result');
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  'Static document checklist submitted successfully!',
                  style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        
        Navigator.pop(context, true); // Return true to indicate success
      } else {
        final errorData = jsonDecode(response.body);
        setState(() {
          error = errorData['error'] ?? 'Failed to submit checklist';
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Error: ${errorData['error'] ?? 'Failed to submit checklist'}',
                    style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      print('❌ Submit error: $e');
      setState(() {
        error = 'Network error: ${e.toString()}';
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                'Network error: $e',
                style: GoogleFonts.lato(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }

    setState(() {
      isSubmitting = false;
    });
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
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

  Widget _buildDropdownField<T>({
    required String label,
    required dynamic value,
    required String hint,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    IconData? icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFF001F54).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: const Color(0xFF001F54),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: GoogleFonts.lato(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF374151),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: DropdownButtonFormField<T>(
            value: value as T?,
            hint: Text(
              hint,
              style: GoogleFonts.lato(
                color: const Color(0xFF9CA3AF),
                fontWeight: FontWeight.w500,
              ),
            ),
            isExpanded: true,
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            items: items,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildProjectManagerField() {
    // Check if user is Project Manager and only one manager is available
    final isProjectManager = currentUserRole?.toLowerCase() == 'project_manager' || currentUserRole?.toLowerCase() == 'project manager';
    final hasOnlyOneManager = isProjectManager && projectManagers.length == 1 && selectedProjectManager != null;
    
    if (hasOnlyOneManager) {
      // Completely hide the field when auto-selected for Project Manager
      return const SizedBox.shrink();
    } else {
      // Show dropdown for other roles or when multiple managers available
      return _buildDropdownField(
        label: 'Select Project Manager *',
        value: selectedProjectManager,
        hint: 'Choose a project manager...',
        icon: Icons.person,
        items: projectManagers.map((manager) {
          return DropdownMenuItem<Map<String, dynamic>>(
            value: manager,
            child: Text(
              manager['name'] ?? '',
              style: GoogleFonts.lato(fontWeight: FontWeight.w500),
            ),
          );
        }).toList(),
        onChanged: (value) {
          setState(() {
            selectedProjectManager = value;
          });
        },
      );
    }
  }

  Widget _buildDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFF001F54).withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(
                Icons.calendar_today,
                size: 16,
                color: Color(0xFF001F54),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Select Date *',
              style: GoogleFonts.lato(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF374151),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => _selectDate(context),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  color: selectedDate != null ? const Color(0xFF001F54) : const Color(0xFF9CA3AF),
                  size: 20,
                ),
                const SizedBox(width: 12),
                Text(
                  selectedDate ?? 'Choose a date...',
                  style: GoogleFonts.lato(
                    color: selectedDate != null ? const Color(0xFF374151) : const Color(0xFF9CA3AF),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProjectInfo() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF001F54).withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF001F54).withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
              Text(
                'Current Project Information',
                style: GoogleFonts.lato(
                  fontSize: 14,
              fontWeight: FontWeight.w600,
                  color: const Color(0xFF001F54),
                ),
          ),
          const SizedBox(height: 12),
          _buildInfoRow('Project ID', projectId ?? 'Not loaded'),
          _buildInfoRow('Company ID', companyId ?? 'Not loaded'),
          if (userId != null) _buildInfoRow('User ID', userId!),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Submit Static Document Checklist',
          style: GoogleFonts.lato(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF001F54),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _loadSavedDataAndFetch(),
            tooltip: 'Refresh Data',
          ),
        ],
      ),
      body: isLoading
          ? Center(
              child: FadeTransition(
                opacity: _fadeAnimation,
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
                      'Loading form data...',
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
          : error != null
              ? Center(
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
                            Icons.error_outline,
                            size: 48,
                            color: Color(0xFFEF4444),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Error Loading Form',
                          style: GoogleFonts.lato(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFFEF4444),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          error!,
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            color: const Color(0xFF6B7280),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: _loadSavedDataAndFetch,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF001F54),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : FadeTransition(
                  opacity: _fadeAnimation,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      children: [
                        // Debug info (remove in production)
                        // if (projectId != null || companyId != null) _buildProjectInfo(),
                        
                        Form(
                          key: _formKey,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Checklist Item Info Card
                                Container(
                                  width: double.infinity,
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
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF001F54).withOpacity(0.1),
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: const Color(0xFF001F54).withOpacity(0.3),
                                                ),
                                              ),
                                              child: Text(
                                                widget.checklistItem['DS_GroupId'] ?? 'No Special Text',
                                                style: GoogleFonts.lato(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                  color: const Color(0xFF001F54),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Text(
                                              'Checklist Item Details',
                                              style: GoogleFonts.lato(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                color: const Color(0xFF001F54),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 20),
                                        _buildInfoRow('Special Text', widget.checklistItem['DS_GroupId'] ?? '—'),
                                        _buildInfoRow('Subject Matter', widget.checklistItem['SubjectMatterId'] ?? '—'),
                                        _buildInfoRow('Control Of', widget.checklistItem['Contol of'] ?? '—'),
                                        _buildInfoRow('Subject', widget.checklistItem['Subject'] ?? '—'),
                                        _buildInfoRow('Construction Part', widget.checklistItem['Construction part'] ?? '—'),
                                        _buildInfoRow('Control Method', widget.checklistItem['Control methode'] ?? '—'),
                                      ],
                                    ),
                                  ),
                                ),
                                
                                const SizedBox(height: 24),

                                // Form Fields Card
                                Container(
                                  width: double.infinity,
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
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF001F54).withOpacity(0.1),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: const Icon(
                                                Icons.edit_note,
                                                color: Color(0xFF001F54),
                                                size: 20,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Text(
                                              'Submission Details',
                                              style: GoogleFonts.lato(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                color: const Color(0xFF001F54),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 24),

                                        // Profession Selection
                                        _buildDropdownField(
                                          label: 'Select Profession *',
                                          value: selectedProfession,
                                          hint: 'Choose a profession...',
                                          icon: Icons.work,
                                          items: professions.map((profession) {
                                            return DropdownMenuItem<Map<String, dynamic>>(
                                              value: profession,
                                              child: Text(
                                                profession['GroupName'] ?? '',
                                                style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                                              ),
                                            );
                                          }).toList(),
                                          onChanged: (value) {
                                            if (value != null) {
                                              final euroCode = value['EuroCode']?.toString() ?? '';
                                              final staticReport = value['Static_report']?.toString() ?? '';
                                              
                                              if (euroCode.isNotEmpty && staticReport == 'Y') {
                                                setState(() {
                                                  selectedProfession = value;
                                                });
                                              } else {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(
                                                    content: Row(
                                                      children: [
                                                        const Icon(Icons.warning, color: Colors.white),
                                                        const SizedBox(width: 8),
                                                        Text(
                                                          "You can't submit this checklist against this profession",
                                                          style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                                                        ),
                                                      ],
                                                    ),
                                                    backgroundColor: Colors.orange,
                                                    behavior: SnackBarBehavior.floating,
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                                  ),
                                                );
                                              }
                                            }
                                          },
                                        ),

                                        const SizedBox(height: 20),

                                        // Control Plan Selection
                                        _buildDropdownField(
                                          label: 'Select Control Plan *',
                                          value: selectedControlPlan,
                                          hint: 'Choose a control plan...',
                                          icon: Icons.rule,
                                          items: controlPlanOptions.map((option) {
                                            return DropdownMenuItem<String>(
                                              value: option,
                                              child: Text(
                                                option,
                                                style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                                              ),
                                            );
                                          }).toList(),
                                          onChanged: (value) {
                                            setState(() {
                                              selectedControlPlan = value;
                                            });
                                          },
                                        ),

                                        const SizedBox(height: 20),

                                        // Project Manager Selection
                                        _buildProjectManagerField(),

                                       const SizedBox(height: 20),

                                       // Date Selection
                                       _buildDateField(),

                                       const SizedBox(height: 20),

                                       // Comment Field
                                       Column(
                                         crossAxisAlignment: CrossAxisAlignment.start,
                                         children: [
                                           Row(
                                             children: [
                                               Container(
                                                 padding: const EdgeInsets.all(4),
                                                 decoration: BoxDecoration(
                                                   color: const Color(0xFF001F54).withOpacity(0.1),
                                                   borderRadius: BorderRadius.circular(6),
                                                 ),
                                                 child: const Icon(
                                                   Icons.comment,
                                                   size: 16,
                                                   color: Color(0xFF001F54),
                                                 ),
                                               ),
                                               const SizedBox(width: 8),
                                               Text(
                                                 'Comment *',
                                                 style: GoogleFonts.lato(
                                                   fontSize: 14,
                                                   fontWeight: FontWeight.w600,
                                                   color: const Color(0xFF374151),
                                                 ),
                                               ),
                                             ],
                                           ),
                                           const SizedBox(height: 8),
                                           TextFormField(
                                             controller: _commentController,
                                             decoration: InputDecoration(
                                               hintText: 'Add your comments here...',
                                               hintStyle: GoogleFonts.lato(
                                                 color: const Color(0xFF9CA3AF),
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
                                             maxLines: 4,
                                             style: GoogleFonts.lato(
                                               fontSize: 14,
                                               fontWeight: FontWeight.w500,
                                               color: const Color(0xFF374151),
                                             ),
                                             validator: (value) {
                                               if (value == null || value.isEmpty) {
                                                 return 'Please enter a comment';
                                               }
                                               return null;
                                             },
                                           ),
                                         ],
                                       ),

                                       const SizedBox(height: 32),

                                       // Form Validation Indicator
                                       Container(
                                         padding: const EdgeInsets.all(16),
                                         decoration: BoxDecoration(
                                           color: _isFormValid 
                                               ? Colors.green.shade50 
                                               : Colors.orange.shade50,
                                           borderRadius: BorderRadius.circular(12),
                                           border: Border.all(
                                             color: _isFormValid 
                                                 ? Colors.green.shade200 
                                                 : Colors.orange.shade200,
                                           ),
                                         ),
                                         child: Row(
                                           children: [
                                             Icon(
                                               _isFormValid ? Icons.check_circle : Icons.warning,
                                               color: _isFormValid 
                                                   ? Colors.green.shade700 
                                                   : Colors.orange.shade700,
                                               size: 20,
                                             ),
                                             const SizedBox(width: 12),
                                             Expanded(
                                               child: Text(
                                                 _isFormValid 
                                                     ? 'All required fields are completed. Ready to submit!'
                                                     : 'Please complete all required fields marked with *',
                                                 style: GoogleFonts.lato(
                                                   fontSize: 14,
                                                   fontWeight: FontWeight.w600,
                                                   color: _isFormValid 
                                                       ? Colors.green.shade700 
                                                       : Colors.orange.shade700,
                                                 ),
                                               ),
                                             ),
                                           ],
                                         ),
                                       ),

                                       const SizedBox(height: 24),

                                       // Submit Button
                                       SizedBox(
                                         width: double.infinity,
                                         child: ElevatedButton(
                                           onPressed: _isFormValid && !isSubmitting ? _submitForm : null,
                                           style: ElevatedButton.styleFrom(
                                             backgroundColor: const Color(0xFF001F54),
                                             foregroundColor: Colors.white,
                                             disabledBackgroundColor: const Color(0xFF6B7280),
                                             padding: const EdgeInsets.symmetric(vertical: 16),
                                             shape: RoundedRectangleBorder(
                                               borderRadius: BorderRadius.circular(12),
                                             ),
                                             elevation: _isFormValid ? 2 : 0,
                                           ),
                                           child: isSubmitting
                                               ? Row(
                                                   mainAxisAlignment: MainAxisAlignment.center,
                                                   children: [
                                                     const SizedBox(
                                                       width: 20,
                                                       height: 20,
                                                       child: CircularProgressIndicator(
                                                         strokeWidth: 2,
                                                         valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                                       ),
                                                     ),
                                                     const SizedBox(width: 12),
                                                     Text(
                                                       'Submitting...',
                                                       style: GoogleFonts.lato(
                                                         fontSize: 16,
                                                         fontWeight: FontWeight.bold,
                                                       ),
                                                     ),
                                                   ],
                                                 )
                                               : Row(
                                                   mainAxisAlignment: MainAxisAlignment.center,
                                                   children: [
                                                     const Icon(Icons.upload, size: 18),
                                                     const SizedBox(width: 8),
                                                     Text(
                                                       'Submit Checklist',
                                                       style: GoogleFonts.lato(
                                                         fontSize: 16,
                                                         fontWeight: FontWeight.bold,
                                                       ),
                                                     ),
                                                   ],
                                                 ),
                                         ),
                                       ),

                                       const SizedBox(height: 16),

                                       // Cancel Button
                                       SizedBox(
                                         width: double.infinity,
                                         child: TextButton(
                                           onPressed: isSubmitting ? null : () => Navigator.pop(context),
                                           style: TextButton.styleFrom(
                                             padding: const EdgeInsets.symmetric(vertical: 16),
                                             shape: RoundedRectangleBorder(
                                               borderRadius: BorderRadius.circular(12),
                                             ),
                                           ),
                                           child: Text(
                                             'Cancel',
                                             style: GoogleFonts.lato(
                                               fontSize: 16,
                                               fontWeight: FontWeight.w600,
                                               color: const Color(0xFF6B7280),
                                             ),
                                           ),
                                         ),
                                       ),
                                     ],
                                   ),
                                 ),
                               ),
                             ],
                           ),
                         ),
                       ),
                     ],
                   ),
                 ),
               ),
   );
 }
}