import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';

class ChecklistItem {
  final String id;
  final String name;
  final DateTime? createdAt;
  final DateTime? approvedDate;
  final bool isApproved;
  final String? approvalNote;

  ChecklistItem({
    required this.id,
    required this.name,
    this.createdAt,
    this.approvedDate,
    required this.isApproved,
    this.approvalNote,
  });

  factory ChecklistItem.fromJson(Map<String, dynamic> json) {
    return ChecklistItem(
      id: _safeString(json['_id'] ?? json['id']),
      name: _safeString(json['name']),
      createdAt: _safeDateTime(json['createdAt'] ?? json['created_at']),
      approvedDate: _safeDateTime(json['approvedDate'] ?? json['approved_date']),
      isApproved: _safeBool(json['isAproved'] ?? json['isApproved'] ?? json['is_approved']),
      approvalNote: _safeString(json['approvalNote'] ?? json['approval_note']),
    );
  }

  static String _safeString(dynamic value) {
    if (value == null) return '';
    return value.toString();
  }

  static DateTime? _safeDateTime(dynamic value) {
    if (value == null) return null;
    if (value is String) {
      return DateTime.tryParse(value);
    }
    if (value is int) {
      // Handle timestamp in milliseconds
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return null;
  }

  static bool _safeBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is String) {
      return value.toLowerCase() == 'true' || value == '1';
    }
    if (value is int) return value == 1;
    return false;
  }
}

class CheckListScreen extends StatefulWidget {
  const CheckListScreen({super.key});

  @override
  State<CheckListScreen> createState() => _CheckListScreenState();
}

class _CheckListScreenState extends State<CheckListScreen> {
  List<ChecklistItem> checkList = [];
  bool isLoading = true;
  String? errorMessage;
  String searchFieldValue = '';
  final TextEditingController _searchController = TextEditingController();
  
  // Local storage variables
  String? _projectId;
  String? _companyId;
  String? _userId;
  String? _currentProjectName;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    await _loadUserData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _loadUserData() async {
    print('Loading user data...');
    final prefs = await SharedPreferences.getInstance();
    
    _projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
    _companyId = prefs.getString('companyId');
    _userId = prefs.getString('userId');
    _currentProjectName = prefs.getString('current_project_name');
    
    print('Loaded Project ID: $_projectId');
    print('Loaded Company ID: $_companyId');
    print('Loaded User ID: $_userId');
    print('Loaded Project Name: $_currentProjectName');
    
    if (_projectId == null || _projectId!.isEmpty) {
      print('Project ID is null or empty');
      setState(() {
        errorMessage = 'Project ID not found. Please select a project first.';
        isLoading = false;
      });
      return;
    }
    
    if (_companyId == null || _companyId!.isEmpty) {
      print('Company ID is null or empty');
      setState(() {
        errorMessage = 'Company ID not found. Please login again.';
        isLoading = false;
      });
      return;
    }
    
    await checkListTableApi();
  }

  Future<void> checkListTableApi() async {
    print('Loading checklist...');
    print('Project ID: $_projectId');
    print('Company ID: $_companyId');
    print('User ID: $_userId');
    
    if (_projectId == null || _companyId == null) {
      print('Project ID or Company ID is null, skipping load');
      return;
    }
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      print('Fetching project details for projectId: $_projectId');
      
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-project-detail'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'projectId': _projectId,
          'companyId': _companyId,
          'userId': _userId,
        }),
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Decoded data: $data');
        
        // Handle different possible response structures
        List<dynamic>? checksData;
        
        if (data is Map<String, dynamic>) {
          checksData = data['checks'] as List<dynamic>?;
        } else if (data is List) {
          checksData = data;
        }
        
        print('Checks data: $checksData');
        
        setState(() {
          if (checksData != null) {
            checkList = checksData.map((item) {
              try {
                print('Processing item: $item');
                return ChecklistItem.fromJson(item as Map<String, dynamic>);
              } catch (e) {
                print('Error parsing item: $item, Error: $e');
                // Create a fallback item if parsing fails
                return ChecklistItem(
                  id: item['_id']?.toString() ?? item['id']?.toString() ?? '',
                  name: item['name']?.toString() ?? 'Unknown',
                  isApproved: false,
                );
              }
            }).toList();
          } else {
            checkList = [];
          }
          isLoading = false;
        });
      } else {
        setState(() {
          errorMessage = 'Failed to load checklist: ${response.statusCode}\nResponse: ${response.body}';
          isLoading = false;
        });
      }
    } catch (e) {
      print('Exception in checkListTableApi: $e');
      setState(() {
        errorMessage = 'Error fetching checklist: $e';
        isLoading = false;
      });
    }
  }

  Future<void> approvedCheckList(String checkId) async {
    // Show approval modal with note field
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return ApprovalNoteModal(
          onApprove: (String note) async {
            try {
              final payload = {
                'checkId': checkId,
                'projectId': _projectId,
                'companyId': _companyId,
                'userId': _userId,
                'note': note,
              };

              final response = await http.post(
                Uri.parse('${ApiConfig.baseUrl}/submit-checklist'),
                headers: {'Content-Type': 'application/json'},
                body: json.encode(payload),
              );

              if (response.statusCode == 200) {
                Navigator.of(context).pop(); // Close modal
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Checklist approved successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );
                checkListTableApi(); // Refresh data
              } else {
                Navigator.of(context).pop(); // Close modal
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Failed to approve checklist'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            } catch (error) {
              Navigator.of(context).pop(); // Close modal
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error approving checklist: $error'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
        );
      },
    );
  }

  void _viewCheck(String checkId) {
    final viewUrl = '/dashboard/checks/view/$checkId';
    Navigator.pushNamed(context, viewUrl);
  }

  List<ChecklistItem> get filteredCheckList {
    if (searchFieldValue.isEmpty) {
      return checkList;
    }
    return checkList.where((check) {
      return check.name.toLowerCase().contains(searchFieldValue.toLowerCase());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filteredChecks = filteredCheckList;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: RefreshIndicator(
        onRefresh: checkListTableApi,
        child: Column(
          children: [
            // Header Section
            Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Checklist',
                    style: GoogleFonts.lato(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF001F54),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'All checklist items for this project are listed below',
                    style: GoogleFonts.lato(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

            // Current Project Information
            if (_currentProjectName != null && _currentProjectName!.isNotEmpty)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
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
                    const Icon(
                      Icons.work,
                      color: Colors.white,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Current Project',
                            style: GoogleFonts.lato(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            _currentProjectName!,
                            style: GoogleFonts.lato(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 16),

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    searchFieldValue = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search checklist items...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              searchFieldValue = '';
                            });
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Results Count
            if (!isLoading && filteredChecks.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Text(
                      'Showing ${filteredChecks.length} of ${checkList.length} items',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 8),

            // List
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : errorMessage != null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                errorMessage!,
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 16,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: checkListTableApi,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        )
                      : filteredChecks.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.checklist_outlined,
                                    size: 64,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _searchController.text.isNotEmpty
                                        ? 'No items found matching "${_searchController.text}"'
                                        : 'No Checklist Items Found',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _searchController.text.isNotEmpty
                                        ? 'Try a different search term'
                                        : 'No checklist items available for this project',
                                    style: TextStyle(
                                      color: Colors.grey[500],
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: filteredChecks.length,
                              itemBuilder: (context, index) {
                                final check = filteredChecks[index];
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  elevation: 2,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: InkWell(
                                    onTap: () => _viewCheck(check.id),
                                    borderRadius: BorderRadius.circular(12),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          // Title and Status Row
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  check.name,
                                                  style: GoogleFonts.lato(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 16,
                                                    color: const Color(0xFF001F54),
                                                  ),
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                                decoration: BoxDecoration(
                                                  color: check.isApproved ? Colors.green[100] : Colors.orange[100],
                                                  borderRadius: BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  check.isApproved ? 'Approved' : 'Pending',
                                                  style: GoogleFonts.lato(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: check.isApproved ? Colors.green[700] : Colors.orange[700],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          
                                          const SizedBox(height: 12),
                                          
                                          // Dates Row - Flexible Layout
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              // Received Date
                                              Row(
                                                children: [
                                                  Icon(Icons.event, size: 16, color: Colors.grey[500]),
                                                  const SizedBox(width: 8),
                                                  Flexible(
                                                    child: Text(
                                                      'Received: ${_formatDate(check.createdAt)}',
                                                      style: TextStyle(
                                                        color: Colors.grey[600],
                                                        fontSize: 14,
                                                        fontWeight: FontWeight.w500,
                                                      ),
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              // Approved Date (if exists)
                                              if (check.approvedDate != null) ...[
                                                const SizedBox(height: 4),
                                                Row(
                                                  children: [
                                                    Icon(Icons.check_circle, size: 16, color: Colors.grey[500]),
                                                    const SizedBox(width: 8),
                                                    Flexible(
                                                      child: Text(
                                                        'Approved: ${_formatDate(check.approvedDate)}',
                                                        style: TextStyle(
                                                          color: Colors.grey[600],
                                                          fontSize: 14,
                                                          fontWeight: FontWeight.w500,
                                                        ),
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ],
                                          ),
                                          
                                          const SizedBox(height: 12),
                                          
                                          // Action Buttons Row - Better Layout
                                          Column(
                                            children: [
                                              if (!check.isApproved)
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: ElevatedButton.icon(
                                                        onPressed: () => approvedCheckList(check.id),
                                                        icon: const Icon(Icons.check, size: 16),
                                                        label: const Text('Approve'),
                                                        style: ElevatedButton.styleFrom(
                                                          backgroundColor: const Color(0xFF001F54),
                                                          foregroundColor: Colors.white,
                                                          padding: const EdgeInsets.symmetric(vertical: 8),
                                                          shape: RoundedRectangleBorder(
                                                            borderRadius: BorderRadius.circular(8),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: OutlinedButton.icon(
                                                        onPressed: () => _viewCheck(check.id),
                                                        icon: const Icon(Icons.visibility, size: 16),
                                                        label: const Text('View Details'),
                                                        style: OutlinedButton.styleFrom(
                                                          foregroundColor: const Color(0xFF001F54),
                                                          padding: const EdgeInsets.symmetric(vertical: 8),
                                                          shape: RoundedRectangleBorder(
                                                            borderRadius: BorderRadius.circular(8),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              if (check.isApproved) ...[
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: OutlinedButton.icon(
                                                        onPressed: null,
                                                        icon: const Icon(Icons.check_circle, size: 16),
                                                        label: const Text('Already Approved'),
                                                        style: OutlinedButton.styleFrom(
                                                          foregroundColor: Colors.grey[600],
                                                          padding: const EdgeInsets.symmetric(vertical: 8),
                                                          shape: RoundedRectangleBorder(
                                                            borderRadius: BorderRadius.circular(8),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: OutlinedButton.icon(
                                                        onPressed: () => _viewCheck(check.id),
                                                        icon: const Icon(Icons.visibility, size: 16),
                                                        label: const Text('View Details'),
                                                        style: OutlinedButton.styleFrom(
                                                          foregroundColor: const Color(0xFF001F54),
                                                          padding: const EdgeInsets.symmetric(vertical: 8),
                                                          shape: RoundedRectangleBorder(
                                                            borderRadius: BorderRadius.circular(8),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ],
                                          ),
                                          
                                          const SizedBox(height: 8),
                                          
                                          // Tap hint
                                          Row(
                                            children: [
                                              Icon(Icons.touch_app, size: 12, color: Colors.grey[400]),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Tap to view details',
                                                style: TextStyle(
                                                  color: Colors.grey[400],
                                                  fontSize: 11,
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
          ],
        ),
      ),
    );
  }
}

// Approval Note Modal Widget
class ApprovalNoteModal extends StatefulWidget {
  final Function(String) onApprove;

  const ApprovalNoteModal({
    Key? key,
    required this.onApprove,
  }) : super(key: key);

  @override
  State<ApprovalNoteModal> createState() => _ApprovalNoteModalState();
}

class _ApprovalNoteModalState extends State<ApprovalNoteModal> {
  final TextEditingController _noteController = TextEditingController();
  bool isSubmitting = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Approve Checklist Item',
        style: GoogleFonts.lato(
          fontWeight: FontWeight.bold,
          color: const Color(0xFF001F54),
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Please provide a note for this approval:',
            style: GoogleFonts.lato(
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _noteController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Enter approval note...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              filled: true,
              fillColor: Colors.grey[50],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: isSubmitting ? null : () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: GoogleFonts.lato(
              color: Colors.grey[600],
            ),
          ),
        ),
        ElevatedButton(
          onPressed: isSubmitting ? null : () {
            if (_noteController.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Please enter a note before approving'),
                  backgroundColor: Colors.orange,
                ),
              );
              return;
            }
            setState(() {
              isSubmitting = true;
            });
            widget.onApprove(_noteController.text.trim());
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF001F54),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Text(
                  'Approve',
                  style: GoogleFonts.lato(
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ],
    );
  }
}

// Usage example in your app - No longer needs parameters
