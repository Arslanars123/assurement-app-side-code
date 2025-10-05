import 'dart:convert';
import 'package:assurement/config/api_config.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'add_static_control_plan_screen.dart';

class Profession {
  final String id;
  final String groupName;

  Profession({required this.id, required this.groupName});

  factory Profession.fromJson(Map<String, dynamic> json) {
    return Profession(
      id: json['_id'] ?? '',
      groupName: json['GroupName'] ?? '',
    );
  }
}

class StaticControlPlan {
  final String id;
  final String item;
  final Profession? profession;
  final String? independentController;
  final String? x;
  final String? text;
  final String? exc;
  final String? cc;
  final String? name;
  final String? email;
  final String? point;
  final List<String>? projectsId;
  final String? companyId;
  final String? picture;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  StaticControlPlan({
    required this.id,
    required this.item,
    this.profession,
    this.independentController,
    this.x,
    this.text,
    this.exc,
    this.cc,
    this.name,
    this.email,
    this.point,
    this.projectsId,
    this.companyId,
    this.picture,
    this.createdAt,
    this.updatedAt,
  });

  factory StaticControlPlan.fromJson(Map<String, dynamic> json) {
    return StaticControlPlan(
      id: json['_id'] ?? '',
      item: json['item'] ?? '',
      profession: json['profession'] != null 
          ? Profession.fromJson(json['profession']) 
          : null,
      independentController: json['independentController']?['name'],
      x: json['x'],
      text: json['text'],
      exc: json['exc'],
      cc: json['cc'],
      name: json['name'],
      email: json['email'],
      point: json['point'],
      projectsId: json['projectsId'] != null 
          ? List<String>.from(json['projectsId'])
          : null,
      companyId: json['companyId'],
      picture: json['picture'],
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : null,
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt']) 
          : null,
    );
  }
}

class StaticControlPlanDataTableScreen extends StatefulWidget {
  const StaticControlPlanDataTableScreen({super.key});

  @override
  State<StaticControlPlanDataTableScreen> createState() => _StaticControlPlanDataTableScreenState();
}

class _StaticControlPlanDataTableScreenState extends State<StaticControlPlanDataTableScreen> {
  List<StaticControlPlan> _allControlPlans = [];
  List<StaticControlPlan> _filteredControlPlans = [];
  bool _isLoading = true;
  String _error = '';
  String _searchQuery = '';
  int _currentPage = 0;
  final int _rowsPerPage = 10;
  
  // IDs from SharedPreferences
  String? companyId;
  String? projectId;
  String? currentProjectName;

  @override
  void initState() {
    super.initState();
    _initializeIds();
  }

  Future<void> _initializeIds() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      companyId = prefs.getString('companyId');
      projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
      currentProjectName = prefs.getString('current_project_name');
    });
    
    if (companyId != null && projectId != null) {
      _loadControlPlans();
    } else {
      setState(() {
        _isLoading = false;
        _error = 'Company ID or Project ID not found in preferences';
      });
    }
  }

  Future<void> _loadControlPlans() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      if (companyId == null || projectId == null) {
        throw Exception('Company ID or Project ID not found');
      }
      
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-gammas?companyId=$companyId&projectId=$projectId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _allControlPlans = data.map((json) => StaticControlPlan.fromJson(json)).toList();
          _filteredControlPlans = List.from(_allControlPlans);
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = 'Failed to load control plans: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error loading control plans: $e';
        _isLoading = false;
      });
    }
  }

  void _filterControlPlans(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredControlPlans = List.from(_allControlPlans);
      } else {
        _filteredControlPlans = _allControlPlans.where((plan) {
          final searchLower = query.toLowerCase();
          return (plan.profession?.groupName.toLowerCase().contains(searchLower) ?? false) ||
                 plan.item.toLowerCase().contains(searchLower) ||
                 (plan.independentController?.toLowerCase().contains(searchLower) ?? false) ||
                 (plan.x?.toLowerCase().contains(searchLower) ?? false) ||
                 (plan.text?.toLowerCase().contains(searchLower) ?? false);
        }).toList();
      }
      _currentPage = 0; // Reset to first page when filtering
    });
  }

  void _viewControlPlanDetails(StaticControlPlan plan) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Static Control Plan Details'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDetailRow('Profession:', plan.profession?.groupName ?? 'N/A'),
                _buildDetailRow('Item:', plan.item),
                _buildDetailRow('Independent Controller:', plan.independentController ?? 'N/A'),
                _buildDetailRow('Number X:', plan.x ?? 'N/A'),
                _buildDetailRow('Text:', plan.text ?? 'N/A'),
                _buildDetailRow('EXC:', plan.exc ?? 'N/A'),
                _buildDetailRow('CC:', plan.cc ?? 'N/A'),
                _buildDetailRow('Created:', plan.createdAt?.toString().split('.')[0] ?? 'N/A'),
                _buildDetailRow('Updated:', plan.updatedAt?.toString().split('.')[0] ?? 'N/A'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteControlPlan(StaticControlPlan plan) async {
    // Show confirmation dialog
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Delete Control Plan',
            style: GoogleFonts.lato(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to delete this control plan?',
                style: GoogleFonts.lato(fontSize: 16),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Item: ${plan.item}',
                      style: GoogleFonts.lato(
                        fontWeight: FontWeight.w600,
                        color: Colors.red.shade800,
                      ),
                    ),
                    if (plan.profession?.groupName != null)
                      Text(
                        'Profession: ${plan.profession!.groupName}',
                        style: GoogleFonts.lato(
                          color: Colors.red.shade700,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'This action cannot be undone.',
                style: GoogleFonts.lato(
                  fontSize: 14,
                  color: Colors.red.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: GoogleFonts.lato(fontWeight: FontWeight.w600),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Delete',
                style: GoogleFonts.lato(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        // Show loading indicator
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return AlertDialog(
              content: Row(
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(width: 16),
                  Text(
                    'Deleting control plan...',
                    style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            );
          },
        );

        // Make delete API call
        final response = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/delete-gamma/${plan.id}'),
          headers: {'Content-Type': 'application/json'},
        );

        // Close loading dialog
        Navigator.of(context).pop();

        if (response.statusCode == 200) {
          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Control plan deleted successfully',
                      style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );

          // Refresh the list
          _loadControlPlans();
        } else {
          // Show error message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Failed to delete control plan: ${response.statusCode}',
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
        // Close loading dialog
        Navigator.of(context).pop();

        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Error deleting control plan: $e',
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
    }
  }

  Widget _buildControlPlanCard(StaticControlPlan plan) {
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
            // Header with Item and Status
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
                      plan.item,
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
                    color: Colors.blue.shade100,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withOpacity(0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.assignment,
                        color: Colors.blue.shade700,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Control Plan',
                        style: GoogleFonts.lato(
                          color: Colors.blue.shade700,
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
            
            // Main Information Cards
            Row(
              children: [
                // Profession Card
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.work,
                              size: 16,
                              color: Colors.orange.shade700,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Profession',
                              style: GoogleFonts.lato(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.orange.shade700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          plan.profession?.groupName ?? 'N/A',
                          style: GoogleFonts.lato(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Colors.orange.shade800,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Independent Controller Card
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.person,
                              size: 16,
                              color: Colors.green.shade700,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Controller',
                              style: GoogleFonts.lato(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          plan.independentController ?? 'N/A',
                          style: GoogleFonts.lato(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Colors.green.shade800,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Additional Details
            if (plan.text != null && plan.text!.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Description',
                      style: GoogleFonts.lato(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      plan.text!,
                      style: GoogleFonts.lato(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF374151),
                      ),
                    ),
                  ],
                ),
              ),
            
            const SizedBox(height: 20),
            
            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _viewControlPlanDetails(plan),
                    icon: const Icon(Icons.visibility, size: 18),
                    label: Text(
                      'View',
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
                    onPressed: () => _deleteControlPlan(plan),
                    icon: const Icon(Icons.delete, size: 18),
                    label: Text(
                      'Delete',
                      style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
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

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: GoogleFonts.lato(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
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

  List<StaticControlPlan> get _paginatedData {
    final startIndex = _currentPage * _rowsPerPage;
    final endIndex = (startIndex + _rowsPerPage).clamp(0, _filteredControlPlans.length);
    return _filteredControlPlans.sublist(startIndex, endIndex);
  }

  int get _totalPages => (_filteredControlPlans.length / _rowsPerPage).ceil();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          if (companyId != null && projectId != null) {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AddStaticControlPlanScreen(
                  companyId: companyId!,
                  projectId: projectId!,
                ),
              ),
            );
            
            // Refresh the list if a new control plan was added
            if (result == true) {
              _loadControlPlans();
            }
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Company ID or Project ID not found. Please try again.'),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        backgroundColor: const Color(0xFF001F54),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(
          'Add Control Plan',
          style: GoogleFonts.lato(
            fontWeight: FontWeight.w600,
          ),
        ),
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadControlPlans,
        color: const Color(0xFF001F54),
        backgroundColor: Colors.white,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              // Current Project Information
              if (currentProjectName != null && currentProjectName!.isNotEmpty)
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF001F54),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.business,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Current Project',
                              style: GoogleFonts.lato(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withOpacity(0.8),
                              ),
                            ),
                            Text(
                              currentProjectName!,
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              
              // Search Section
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
                        hintText: 'Search control plans...',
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
                      onChanged: _filterControlPlans,
                    ),
                    
                    // Results Count
                    if (_searchQuery.isNotEmpty || _filteredControlPlans.length != _allControlPlans.length)
                      Container(
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F9FF),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF0EA5E9)),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16,
                              color: const Color(0xFF0EA5E9),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Showing ${_paginatedData.length} of ${_filteredControlPlans.length} control plans',
                                style: GoogleFonts.lato(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF0EA5E9),
                                ),
                              ),
                            ),
                            if (_searchQuery.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0EA5E9),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Filtered',
                                  style: GoogleFonts.lato(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              
              // Control Plans List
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
                              'Loading control plans...',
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
                  : _error.isNotEmpty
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
                                      Icons.error,
                                      size: 48,
                                      color: Color(0xFFEF4444),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Error Loading Data',
                                    style: GoogleFonts.lato(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFFEF4444),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _error,
                                    style: GoogleFonts.lato(
                                      fontSize: 14,
                                      color: const Color(0xFF6B7280),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 16),
                                  ElevatedButton(
                                    onPressed: _loadControlPlans,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF001F54),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      'Retry',
                                      style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : _filteredControlPlans.isEmpty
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
                                          color: const Color(0xFFF0F9FF),
                                          borderRadius: BorderRadius.circular(50),
                                        ),
                                        child: const Icon(
                                          Icons.inbox_outlined,
                                          size: 48,
                                          color: Color(0xFF0EA5E9),
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        _searchQuery.isNotEmpty
                                            ? 'No Control Plans Found'
                                            : 'No Control Plans Available',
                                        style: GoogleFonts.lato(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFF0EA5E9),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        _searchQuery.isNotEmpty
                                            ? 'No control plans found matching "$_searchQuery"'
                                            : 'No control plans available for this project',
                                        style: GoogleFonts.lato(
                                          fontSize: 14,
                                          color: const Color(0xFF6B7280),
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 16),
                                      ElevatedButton.icon(
                                        onPressed: () async {
                                          if (companyId != null && projectId != null) {
                                            final result = await Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => AddStaticControlPlanScreen(
                                                  companyId: companyId!,
                                                  projectId: projectId!,
                                                ),
                                              ),
                                            );
                                            
                                            if (result == true) {
                                              _loadControlPlans();
                                            }
                                          }
                                        },
                                        icon: const Icon(Icons.add),
                                        label: Text(
                                          'Add First Control Plan',
                                          style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                                        ),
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
                              ),
                            )
                          : Column(
                              children: [
                                ..._paginatedData.map((plan) => _buildControlPlanCard(plan)),
                                
                                // Pagination
                                if (_totalPages > 1)
                                  Container(
                                    margin: const EdgeInsets.all(16),
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.05),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Page ${_currentPage + 1} of $_totalPages',
                                          style: GoogleFonts.lato(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: const Color(0xFF6B7280),
                                          ),
                                        ),
                                        Row(
                                          children: [
                                            IconButton(
                                              onPressed: _currentPage > 0
                                                  ? () => setState(() => _currentPage--)
                                                  : null,
                                              icon: Icon(
                                                Icons.chevron_left,
                                                color: _currentPage > 0 
                                                    ? const Color(0xFF001F54) 
                                                    : Colors.grey.shade400,
                                              ),
                                            ),
                                            IconButton(
                                              onPressed: _currentPage < _totalPages - 1
                                                  ? () => setState(() => _currentPage++)
                                                  : null,
                                              icon: Icon(
                                                Icons.chevron_right,
                                                color: _currentPage < _totalPages - 1 
                                                    ? const Color(0xFF001F54) 
                                                    : Colors.grey.shade400,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                
                                const SizedBox(height: 100), // Space for FAB
                              ],
                            ),
            ],
          ),
        ),
      ),
    );
  }
} 