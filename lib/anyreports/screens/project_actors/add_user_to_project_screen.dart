import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';

class AddUserToProjectScreen extends StatefulWidget {
  final String userType;
  final int tabIndex;
  final Color userTypeColor;

  const AddUserToProjectScreen({
    super.key,
    required this.userType,
    required this.tabIndex,
    required this.userTypeColor,
  });

  @override
  State<AddUserToProjectScreen> createState() => _AddUserToProjectScreenState();
}

class _AddUserToProjectScreenState extends State<AddUserToProjectScreen> {
  bool isLoading = true;
  bool isSubmitting = false;
  String? error;
  List<Map<String, dynamic>> availableUsers = [];
  List<Map<String, dynamic>> selectedUsers = [];

  // IDs from SharedPreferences
  String? companyId;
  String? projectId;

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
    });
    
    if (companyId != null && projectId != null) {
      _loadAvailableUsers();
    } else {
      setState(() {
        isLoading = false;
        error = 'Company ID or Project ID not found in preferences';
      });
    }
  }

  Future<void> _loadAvailableUsers() async {
    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      print('=== LOADING AVAILABLE USERS FOR ${widget.userType.toUpperCase()} ===');
      print('Company ID: $companyId');
      print('Project ID: $projectId');
      
      String endpoint = _getEndpointForUserType();
      
      // Special handling for Project Managers - get workers and subcontractors with isProjectManager: true
      if (widget.userType.toLowerCase() == 'project managers') {
        await _loadProjectManagerCandidates();
        return;
      }
      
      // Get all users of this type from the company
      final allUsersResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}$endpoint?companyId=$companyId'),
      );

      // Get users already in this project
      final projectUsersResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}$endpoint?companyId=$companyId&projectId=$projectId'),
      );

      print('All users response status: ${allUsersResponse.statusCode}');
      print('Project users response status: ${projectUsersResponse.statusCode}');

      if (allUsersResponse.statusCode == 200 && projectUsersResponse.statusCode == 200) {
        final List<dynamic> allUsersData = json.decode(allUsersResponse.body);
        final List<dynamic> projectUsersData = json.decode(projectUsersResponse.body);
        
        print('All users data length: ${allUsersData.length}');
        print('Project users data length: ${projectUsersData.length}');
        
        // Filter out users who are already in the project
        final List<Map<String, dynamic>> allUsers = allUsersData.cast<Map<String, dynamic>>();
        final List<Map<String, dynamic>> projectUsers = projectUsersData.cast<Map<String, dynamic>>();
        
        final List<Map<String, dynamic>> availableUsers = allUsers.where((user) {
          return !projectUsers.any((projectUser) => projectUser['_id'] == user['_id']);
        }).toList();

        setState(() {
          this.availableUsers = availableUsers;
          isLoading = false;
        });
        
        print('Total ${widget.userType}: ${allUsers.length}');
        print('Already in project: ${projectUsers.length}');
        print('Available to add: ${availableUsers.length}');
      } else {
        setState(() {
          error = 'Failed to load users: ${allUsersResponse.statusCode} or ${projectUsersResponse.statusCode}';
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading available users: $e');
      setState(() {
        error = 'Error loading available users: $e';
        isLoading = false;
      });
    }
  }

  Future<void> _loadProjectManagerCandidates() async {
    try {
      print('=== LOADING PROJECT MANAGER CANDIDATES ===');
      
      // Get workers with isProjectManager: true
      final workersResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-workers?companyId=$companyId'),
      );
      
      // Get subcontractors with isProjectManager: true
      final subsResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-subs?companyId=$companyId'),
      );
      
      // Get existing project managers in this project
      final existingPMsResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-project-managers?companyId=$companyId&projectId=$projectId&userRole=Project Manager'),
      );
      
      print('Workers response status: ${workersResponse.statusCode}');
      print('Subs response status: ${subsResponse.statusCode}');
      print('Existing PMs response status: ${existingPMsResponse.statusCode}');
      
      List<Map<String, dynamic>> allCandidates = [];
      
      if (workersResponse.statusCode == 200) {
        final List<dynamic> workersData = json.decode(workersResponse.body);
        final workers = workersData.cast<Map<String, dynamic>>();
        
        print('=== WORKERS DEBUG ===');
        print('Total workers: ${workers.length}');
        if (workers.isNotEmpty) {
          print('First worker keys: ${workers.first.keys.toList()}');
          print('First worker data: ${json.encode(workers.first)}');
          
          // Check for various possible project manager fields
          final firstWorker = workers.first;
          print('isProjectManager: ${firstWorker['isProjectManager']}');
          print('isProjectManager type: ${firstWorker['isProjectManager'].runtimeType}');
          print('canBeProjectManager: ${firstWorker['canBeProjectManager']}');
          print('projectManager: ${firstWorker['projectManager']}');
          print('isPM: ${firstWorker['isPM']}');
          print('pm: ${firstWorker['pm']}');
        }
        
        // Filter workers with isProjectManager: true (try multiple variations)
        final pmWorkers = workers.where((worker) {
          return worker['isProjectManager'] == true || 
                 worker['isProjectManager'] == 'true' ||
                 worker['isProjectManager'] == 1 ||
                 worker['canBeProjectManager'] == true ||
                 worker['canBeProjectManager'] == 'true' ||
                 worker['canBeProjectManager'] == 1 ||
                 worker['projectManager'] == true ||
                 worker['projectManager'] == 'true' ||
                 worker['projectManager'] == 1;
        }).toList();
        
        print('Workers with isProjectManager: ${pmWorkers.length}');
        allCandidates.addAll(pmWorkers);
      }
      
      if (subsResponse.statusCode == 200) {
        final List<dynamic> subsData = json.decode(subsResponse.body);
        final subs = subsData.cast<Map<String, dynamic>>();
        
        print('=== SUBCONTRACTORS DEBUG ===');
        print('Total subcontractors: ${subs.length}');
        if (subs.isNotEmpty) {
          print('First subcontractor keys: ${subs.first.keys.toList()}');
          print('First subcontractor data: ${json.encode(subs.first)}');
          
          // Check for various possible project manager fields
          final firstSub = subs.first;
          print('isProjectManager: ${firstSub['isProjectManager']}');
          print('isProjectManager type: ${firstSub['isProjectManager'].runtimeType}');
          print('canBeProjectManager: ${firstSub['canBeProjectManager']}');
          print('projectManager: ${firstSub['projectManager']}');
          print('isPM: ${firstSub['isPM']}');
          print('pm: ${firstSub['pm']}');
        }
        
        // Filter subcontractors with isProjectManager: true (try multiple variations)
        final pmSubs = subs.where((sub) {
          return sub['isProjectManager'] == true || 
                 sub['isProjectManager'] == 'true' ||
                 sub['isProjectManager'] == 1 ||
                 sub['canBeProjectManager'] == true ||
                 sub['canBeProjectManager'] == 'true' ||
                 sub['canBeProjectManager'] == 1 ||
                 sub['projectManager'] == true ||
                 sub['projectManager'] == 'true' ||
                 sub['projectManager'] == 1;
        }).toList();
        
        print('Subcontractors with isProjectManager: ${pmSubs.length}');
        allCandidates.addAll(pmSubs);
      }
      
      // Get existing project managers to filter them out
      List<String> existingPMIds = [];
      if (existingPMsResponse.statusCode == 200) {
        final List<dynamic> existingPMsData = json.decode(existingPMsResponse.body);
        existingPMIds = existingPMsData.map((pm) => pm['_id'] as String).toList();
      }
      
      print('Existing PM IDs: $existingPMIds');
      
      // Filter out users who are already project managers in this project
      final availableCandidates = allCandidates.where((candidate) {
        return !existingPMIds.contains(candidate['_id']);
      }).toList();
      
      print('Total candidates: ${allCandidates.length}');
      print('Available candidates: ${availableCandidates.length}');
      
      setState(() {
        this.availableUsers = availableCandidates;
        isLoading = false;
      });
      
    } catch (e) {
      print('Error loading project manager candidates: $e');
      setState(() {
        error = 'Error loading project manager candidates: $e';
        isLoading = false;
      });
    }
  }

  String _getEndpointForUserType() {
    switch (widget.userType.toLowerCase()) {
      case 'workers':
        return '/get-workers';
      case 'sub contractors':
        return '/get-subs';
      case 'Main contractor / Costumers':
        return '/get-mains';
      case 'safety coordinators':
        return '/get-safety';
      case 'advisors':
        return '/get-advisors';
      case 'construction managers':
        return '/get-cons';
      case 'project managers':
        return '/get-project-managers';
      case 'inspectors':
        return '/get-inspectors';
      case 'independent controllers':
        return '/get-independent-controller';
      default:
        return '/get-workers';
    }
  }

  Future<void> _addUsersToProject() async {
    if (selectedUsers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one user'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      final userIds = selectedUsers.map((user) => user['_id']).toList();
      
      Map<String, dynamic> payload = {
        'userIds': userIds,
        'projectId': projectId,
      };

      // Add userRole for Project Managers (following dashboard pattern)
      if (widget.userType.toLowerCase() == 'project managers') {
        payload['userRole'] = 'Project Manager';
      }

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/updateUser'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode(payload),
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${widget.userType} added successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop(true); // Return true to indicate success
      } else {
        setState(() {
          error = 'Failed to add users: ${response.statusCode}';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add ${widget.userType}: ${response.statusCode}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      setState(() {
        error = 'Error adding users: $e';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error adding ${widget.userType}: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        isSubmitting = false;
      });
    }
  }

  Widget _buildUserCard(Map<String, dynamic> user, bool isSelected) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      color: isSelected ? widget.userTypeColor.withOpacity(0.1) : Colors.white,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: widget.userTypeColor.withOpacity(0.2),
          child: Icon(
            Icons.person,
            color: widget.userTypeColor,
          ),
        ),
        title: Text(
          user['name'] ?? 'Unknown',
          style: GoogleFonts.lato(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF001F54),
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              user['email'] ?? user['username'] ?? 'No email',
              style: GoogleFonts.lato(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
            if (user['phone'] != null)
              Text(
                'Phone: ${user['phone']}',
                style: GoogleFonts.lato(
                  fontSize: 12,
                  color: Colors.grey[500],
                ),
              ),
          ],
        ),
        trailing: Checkbox(
          value: isSelected,
          onChanged: (value) {
            setState(() {
              if (value == true) {
                selectedUsers.add(user);
              } else {
                selectedUsers.removeWhere((u) => u['_id'] == user['_id']);
              }
            });
          },
          activeColor: widget.userTypeColor,
        ),
        onTap: () {
          setState(() {
            if (selectedUsers.any((u) => u['_id'] == user['_id'])) {
              selectedUsers.removeWhere((u) => u['_id'] == user['_id']);
            } else {
              selectedUsers.add(user);
            }
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: Text(
          'Add ${widget.userType} to Project',
          style: GoogleFonts.lato(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: widget.userTypeColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Header info
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: widget.userTypeColor,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Available ${widget.userType}',
                        style: GoogleFonts.lato(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF001F54),
                        ),
                      ),
                      Text(
                        'Select users to add to this project',
                        style: GoogleFonts.lato(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: widget.userTypeColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${selectedUsers.length} selected',
                    style: GoogleFonts.lato(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: widget.userTypeColor,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Users list
          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline, size: 60, color: Colors.grey[600]),
                            const SizedBox(height: 16),
                            Text(
                              'Failed to load users',
                              style: GoogleFonts.lato(
                                fontSize: 18,
                                color: Colors.grey[700],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              error!,
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _loadAvailableUsers,
                              child: Text('Retry', style: GoogleFonts.lato()),
                            ),
                          ],
                        ),
                      )
                                         : availableUsers.isEmpty
                         ? Center(
                             child: Column(
                               mainAxisAlignment: MainAxisAlignment.center,
                               children: [
                                 Icon(
                                   Icons.check_circle_outline,
                                   size: 64,
                                   color: Colors.green[300],
                                 ),
                                 const SizedBox(height: 16),
                                 Text(
                                   'All ${widget.userType} already added',
                                   style: GoogleFonts.lato(
                                     fontSize: 18,
                                     color: Colors.grey[600],
                                     fontWeight: FontWeight.w500,
                                   ),
                                 ),
                                 const SizedBox(height: 8),
                                 Text(
                                   'All available ${widget.userType} are already assigned to this project',
                                   style: GoogleFonts.lato(
                                     fontSize: 14,
                                     color: Colors.grey[500],
                                   ),
                                   textAlign: TextAlign.center,
                                 ),
                                 const SizedBox(height: 16),
                                 ElevatedButton.icon(
                                   onPressed: () => Navigator.of(context).pop(),
                                   icon: const Icon(Icons.arrow_back),
                                   label: Text('Go Back'),
                                   style: ElevatedButton.styleFrom(
                                     backgroundColor: widget.userTypeColor,
                                     foregroundColor: Colors.white,
                                   ),
                                 ),
                               ],
                             ),
                           )
                        : ListView.builder(
                            itemCount: availableUsers.length,
                            itemBuilder: (context, index) {
                              final user = availableUsers[index];
                              final isSelected = selectedUsers.any((u) => u['_id'] == user['_id']);
                              return _buildUserCard(user, isSelected);
                            },
                          ),
          ),

          // Bottom action bar
          if (availableUsers.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${selectedUsers.length} user(s) selected',
                      style: GoogleFonts.lato(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF001F54),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: selectedUsers.isEmpty || isSubmitting ? null : _addUsersToProject,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.userTypeColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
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
                            'Add to Project',
                            style: GoogleFonts.lato(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
} 