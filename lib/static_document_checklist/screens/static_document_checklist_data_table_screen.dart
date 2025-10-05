import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';import 'static_document_checklist_submit_screen.dart';
import 'package:assurement/config/api_config.dart';
class StaticDocumentChecklistDataTableScreen extends StatefulWidget {
  const StaticDocumentChecklistDataTableScreen({super.key});

  @override
  State<StaticDocumentChecklistDataTableScreen> createState() => _StaticDocumentChecklistDataTableScreenState();
}

class _StaticDocumentChecklistDataTableScreenState extends State<StaticDocumentChecklistDataTableScreen> {
  final TextEditingController _searchController = TextEditingController();
  String? selectedProfession;
  List<Map<String, dynamic>> checkList = [];
  Map<String, dynamic> allCheckList = {};
  List<String> professionKeys = [];
  List<String> submittedChecklistIds = [];
  Map<String, dynamic> approvalStatus = {};
  bool isLoading = true;
  String? error;

  // Dynamic values from SharedPreferences
  String? projectId;
  String? companyId;
  String? userId;
  String? userRole;
  bool isIndependentController = false;


  @override
  void initState() {
    super.initState();
    print("=== INITIALIZING STATIC DOCUMENT CHECKLIST ===");
    _loadSavedData();
  }

  Future<void> _loadSavedData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load saved project and user data
      projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
      companyId = prefs.getString('companyId');
      userId = prefs.getString('userId');
      userRole = prefs.getString('user_role_in_project');
      isIndependentController = prefs.getBool('is_independent_controller_in_project') ?? false;
      
      print("=== LOADED DATA FROM SHARED PREFERENCES ===");
      print("Project ID: $projectId");
      print("Company ID: $companyId");
      print("User ID: $userId");
      print("User Role: $userRole");
      print("Is Independent Controller: $isIndependentController");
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
      
      // Proceed with fetching data
      await fetchStaticDocumentChecklist();
      
    } catch (e) {
      print('Error loading saved data: $e');
      setState(() {
        error = 'Failed to load saved data: ${e.toString()}';
        isLoading = false;
      });
    }
  }

  Future<void> fetchStaticDocumentChecklist() async {
    if (projectId == null) {
      setState(() {
        error = 'Project ID is required';
        isLoading = false;
      });
      return;
    }

    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      print("=== FETCHING PROJECT DETAILS ===");
      print("Using Project ID: $projectId");
      
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-project-detail'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'projectId': projectId,
        }),
      );

      print("API Response Status: ${response.statusCode}");
      
      if (response.statusCode == 200) {
        final projectDetail = jsonDecode(response.body);
        print("Project Detail Response: $projectDetail");

        if (projectDetail['professionAssociatedData'] == null) {
          print("No profession data found, fetching global checklist");
          // Fallback to global checklist
          final checklistResponse = await http.get(
            Uri.parse('${ApiConfig.baseUrl}/get-checklist'),
          );

          if (checklistResponse.statusCode == 200) {
            final checklistData = jsonDecode(checklistResponse.body);
            setState(() {
              checkList = (checklistData['data'] as List<dynamic>?)?.map((item) => Map<String, dynamic>.from(item)).toList() ?? [];
              allCheckList = {};
              professionKeys = [];
              selectedProfession = null;
              isLoading = false;
            });
            print("Global checklist loaded: ${checkList.length} items");
          }
        } else {
          final professionData = projectDetail['professionAssociatedData'];
          final keys = professionData.keys.toList();
          final defaultKey = keys.isNotEmpty ? keys[0] : null;

          print("Profession keys found: $keys");
          print("Default profession: $defaultKey");

          setState(() {
            allCheckList = professionData;
            professionKeys = keys;
            selectedProfession = defaultKey;
            final staticList = professionData[defaultKey]?['staticDocumentCheckList'] as List<dynamic>?;
            checkList = staticList?.map((item) => Map<String, dynamic>.from(item)).toList() ?? [];
            isLoading = false;
          });

          print("Checklist loaded: ${checkList.length} items");

          // Fetch submission status for the default profession
          if (defaultKey != null && checkList.isNotEmpty) {
            try {
              await fetchSubmittedStatus(defaultKey, checkList);
            } catch (e) {
              print('Error calling fetchSubmittedStatus: $e');
            }
          }
        }
      } else {
        print("Failed to fetch project details. Status: ${response.statusCode}");
        print("Response body: ${response.body}");
        setState(() {
          error = 'Failed to fetch project details (${response.statusCode})';
          isLoading = false;
        });
      }
    } catch (e) {
      print('Exception in fetchStaticDocumentChecklist: $e');
      setState(() {
        error = 'Network error: ${e.toString()}';
        isLoading = false;
      });
    }
  }

  Future<void> fetchSubmittedStatus(String professionKey, List<Map<String, dynamic>> checklistData) async {
    if (projectId == null) {
      print('❌ Project ID is null, cannot fetch submission status');
      return;
    }

    print('=== START fetchSubmittedStatus ===');
    print('Project ID: $projectId');
    print('Profession key: $professionKey');
    print('checklistData length: ${checklistData.length}');
    
    final professionData = allCheckList[professionKey];
    print('professionData: $professionData');
    print('professionKey: $professionKey');
    
    // Check if professionData has SubjectMatterId directly, then fall back to profession.SubjectMatterId
    final professionId = professionData?['SubjectMatterId'] ?? professionData?['profession']?['SubjectMatterId'];
    print('professionId (SubjectMatterId): $professionId');
    
    // Debug: Show all available professions and their IDs
    print('=== ALL AVAILABLE PROFESSIONS ===');
    allCheckList.forEach((key, value) {
      final id = value?['_id'] ?? value?['profession']?['_id'];
      final subjectMatterId = value?['SubjectMatterId'] ?? value?['profession']?['SubjectMatterId'];
      print('Profession: $key -> ID: $id, SubjectMatterId: $subjectMatterId');
    });
    print('=== END PROFESSIONS ===');

    if (professionId == null) {
      print('❌ No profession ID found');
      return;
    }

    final checklistIds = checklistData.map((item) => item['_id']).toList();
    print('checklistIds: $checklistIds');
    
    // Properly encode the checklistIds array for URL
    final encodedChecklistIds = Uri.encodeComponent(jsonEncode(checklistIds));
    final url = '${ApiConfig.baseUrl}/check-static-document-checklist-status?projectId=$projectId&professionId=$professionId&checklistIds=$encodedChecklistIds';
    print('➡️ API URL: $url');
    print('➡️ Encoded checklistIds: $encodedChecklistIds');

    try {
      final response = await http.get(Uri.parse(url));
      print('API Response Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        print('API response: $result');
        
        if (result['success']) {
          setState(() {
            submittedChecklistIds = List<String>.from(result['submittedChecklistIds'] ?? []);
            approvalStatus = Map<String, dynamic>.from(result['approvalStatus'] ?? {});
          });
          print('✅ Set submittedChecklistIds: $submittedChecklistIds');
          print('✅ Set approvalStatus: $approvalStatus');
          print('✅ Total submitted items: ${submittedChecklistIds.length}');
          print('✅ Total approved items: ${approvalStatus.length}');
        } else {
          print('❌ API returned success: false');
        }
      } else {
        print('❌ Failed to fetch submission status. Status Code: ${response.statusCode}');
        print('Response body: ${response.body}');
      }
    } catch (e) {
      print('❌ Exception in fetchSubmittedStatus: $e');
    }
  }

  Future<void> _onProfessionChanged(String? newProfession) async {
    if (newProfession == null) return;

    try {
      setState(() {
        selectedProfession = newProfession;
        
        final staticList = allCheckList[newProfession]?['staticDocumentCheckList'] as List<dynamic>?;
        print('Static list length: ${staticList?.length ?? 0}');
        
        checkList = staticList?.map((item) {
          print('=== CONVERTING ITEM ===');
          print('Item: $item');
          print('Item type: ${item.runtimeType}');
          
          // Debug every field in the item
          if (item is Map) {
            item.forEach((key, value) {
              print('  Field: $key');
              print('    - Value: $value');
              print('    - Type: ${value.runtimeType}');
              
              // Test boolean conversion for each field
              if (value is String && (value == 'Y' || value == 'N' || value == 'true' || value == 'false')) {
                try {
                  print('    - Testing as bool...');
                  bool testBool = value as bool;
                  print('    - As bool: $testBool');
                } catch (e) {
                  print('    - As bool failed: $e');
                }
              }
            });
          }
          
          try {
            final converted = Map<String, dynamic>.from(item);
            print('Conversion successful');
            return converted;
          } catch (e) {
            print('Conversion failed: $e');
            return <String, dynamic>{};
          }
        }).toList() ?? [];
        print('Check list length: ${checkList.length}');
      });

      // Fetch submission status for the new profession
      if (checkList.isNotEmpty) {
        print('=== CALLING fetchSubmittedStatus ===');
        print('newProfession: $newProfession');
        print('checkList length: ${checkList.length}');
        try {
          await fetchSubmittedStatus(newProfession, checkList);
        } catch (e) {
          print('Error calling fetchSubmittedStatus from _onProfessionChanged: $e');
        }
      } else {
        print('checkList is empty, not calling fetchSubmittedStatus');
      }
    } catch (e) {
      print('Error in _onProfessionChanged: $e');
      print('Error type: ${e.runtimeType}');
    }
  }

  List<Map<String, dynamic>> get filteredCheckList {
    if (_searchController.text.isEmpty) {
      return checkList;
    }
    
    final searchLower = _searchController.text.toLowerCase();
    return checkList.where((item) {
      return (item['DS_GroupId']?.toString().toLowerCase() ?? '').contains(searchLower) ||
             (item['SubjectMatterId']?.toString().toLowerCase() ?? '').contains(searchLower) ||
             (item['Subject']?.toString().toLowerCase() ?? '').contains(searchLower) ||
             (item['Contol of']?.toString().toLowerCase() ?? '').contains(searchLower);
    }).toList();
  }

  bool isSubmitted(String checklistId) {
    print('=== CHECKING SUBMISSION STATUS ===');
    print('Checking checklistId: $checklistId');
    print('submittedChecklistIds: $submittedChecklistIds');
    print('submittedChecklistIds length: ${submittedChecklistIds.length}');
    print('Contains: ${submittedChecklistIds.contains(checklistId)}');
    
    // Also check if any ID matches (in case of type mismatch)
    bool found = submittedChecklistIds.contains(checklistId);
    if (!found) {
      print('Direct match failed, checking for any similar IDs...');
      for (String id in submittedChecklistIds) {
        print('  Comparing: "$checklistId" with "$id" (${checklistId == id})');
        if (checklistId == id) {
          found = true;
          break;
        }
      }
    }
    
    print('Final result: $found');
    return found;
  }

  bool isApproved(String checklistId) {
    final status = approvalStatus[checklistId];
    return status != null && status['approvedBy'] == true;
  }

  void _showApprovalModal(Map<String, dynamic> checklistItem) {
    if (companyId == null || projectId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Missing project or company data. Please restart the app.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return ApprovalModal(
          checklistItem: checklistItem,
          companyId: companyId!,
          projectId: projectId!,
          allCheckList: allCheckList,
          selectedProfession: selectedProfession,
          onApproved: () {
            // Refresh the data after approval
            fetchStaticDocumentChecklist();
          },
        );
      },
    );
  }

  void _navigateToSubmit(Map<String, dynamic> checklistItem) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StaticDocumentChecklistSubmitScreen(
          checklistItem: checklistItem,
          profession: selectedProfession,
        ),
      ),
    ).then((_) {
      // Refresh data when returning from submit screen
      fetchStaticDocumentChecklist();
    });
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

  Widget _buildChecklistCard(Map<String, dynamic> item) {
    final itemId = item['_id']?.toString() ?? '';
    final isItemSubmitted = isSubmitted(itemId);
    final isItemApproved = isApproved(itemId);
    
    print('=== BUILDING CARD FOR ITEM ===');
    print('Item ID: $itemId');
    print('Is Submitted: $isItemSubmitted');
    print('Is Approved: $isItemApproved');
    print('=== END CARD BUILD ===');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isItemApproved 
              ? Colors.blue.shade200 
              : isItemSubmitted 
                  ? Colors.green.shade200 
                  : Colors.blue.shade200,
          width: 1,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              isItemApproved 
                  ? Colors.blue.shade50
                  : isItemSubmitted 
                      ? Colors.green.shade50
                      : Colors.blue.shade50,
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with Special Text and Status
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
                        item['DS_GroupId'] ?? 'No Special Text',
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
                      color: isItemApproved 
                          ? Colors.blue.shade100 
                          : isItemSubmitted 
                              ? Colors.green.shade100 
                              : Colors.blue.shade100,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: (isItemApproved 
                              ? Colors.blue 
                              : isItemSubmitted 
                                  ? Colors.green 
                                  : Colors.blue).withOpacity(0.3),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isItemApproved 
                              ? Icons.verified 
                              : isItemSubmitted 
                                  ? Icons.check_circle 
                                  : Icons.pending,
                          color: isItemApproved 
                              ? Colors.blue.shade700 
                              : isItemSubmitted 
                                  ? Colors.green.shade700 
                                  : Colors.blue.shade700,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isItemApproved 
                              ? 'Approved' 
                              : isItemSubmitted 
                                  ? 'Submitted' 
                                  : 'Pending',
                          style: GoogleFonts.lato(
                            color: isItemApproved 
                                ? Colors.white 
                                : isItemSubmitted 
                                    ? Colors.green.shade700 
                                    : Colors.blue.shade700,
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
              
              // Subject as subtitle
              if (item['Subject'] != null && item['Subject'].toString().isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Text(
                    item['Subject'],
                    style: GoogleFonts.lato(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF374151),
                    ),
                  ),
                ),

              // Information rows
              _buildInfoRow('Subject Matter', item['SubjectMatterId']?.toString() ?? ''),
              _buildInfoRow('Control Of', item['Contol of']?.toString() ?? ''),
              _buildInfoRow('Construction Part', item['Construction part']?.toString() ?? ''),
              _buildInfoRow('Control Method', item['Control methode']?.toString() ?? ''),
              
              const SizedBox(height: 20),
              
              // Action buttons - Different for Independent Controller
              Row(
                children: [
                  if (isIndependentController) ...[
                    // Independent Controller can only approve, not submit
                    if (isItemSubmitted && !isItemApproved) ...[
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _showApprovalModal(item),
                          icon: const Icon(Icons.approval, size: 18),
                          label: Text(
                            'Approve Task',
                            style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 2,
                          ),
                        ),
                      ),
                    ] else if (isItemApproved) ...[
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.blue.shade200,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.verified,
                                color: Colors.blue.shade700,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Approved',
                                style: GoogleFonts.lato(
                                  color: Colors.blue.shade700,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ] else ...[
                      // Not submitted yet - Independent Controller can't submit
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.grey.shade300,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.pending,
                                color: Colors.grey.shade600,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Waiting for Submission',
                                style: GoogleFonts.lato(
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ] else ...[
                    // Regular users (not Independent Controller) - can submit and approve
                    if (!isItemSubmitted)
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _navigateToSubmit(item),
                          icon: const Icon(Icons.upload, size: 18),
                          label: Text(
                            'Submit Task',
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
                      )
                    else ...[
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: isItemApproved ? Colors.blue.shade50 : Colors.green.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isItemApproved ? Colors.blue.shade200 : Colors.green.shade200,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isItemApproved ? Icons.verified : Icons.check_circle,
                                color: isItemApproved ? Colors.blue.shade700 : Colors.green.shade700,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isItemApproved ? 'Approved' : 'Submitted',
                                style: GoogleFonts.lato(
                                  color: isItemApproved ? Colors.blue.shade700 : Colors.green.shade700,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (isItemSubmitted && !isItemApproved) ...[
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: () => _showApprovalModal(item),
                          icon: const Icon(Icons.approval, size: 18),
                          label: Text(
                            'Approve',
                            style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 2,
                          ),
                        ),
                      ],
                    ],
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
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
              fontWeight: FontWeight.bold,
              color: const Color(0xFF001F54),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Project ID: ${projectId ?? 'Not loaded'}',
            style: GoogleFonts.lato(fontSize: 12, color: Colors.grey.shade700),
          ),
          Text(
            'Company ID: ${companyId ?? 'Not loaded'}',
            style: GoogleFonts.lato(fontSize: 12, color: Colors.grey.shade700),
          ),
          if (userId != null)
            Text(
              'User ID: $userId',
              style: GoogleFonts.lato(fontSize: 12, color: Colors.grey.shade700),
            ),
          if (userRole != null)
            Text(
              'User Role: $userRole',
              style: GoogleFonts.lato(fontSize: 12, color: Colors.grey.shade700),
            ),
          Text(
            'Is Independent Controller: $isIndependentController',
            style: GoogleFonts.lato(fontSize: 12, color: Colors.grey.shade700),
          ),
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
          'Static Document Checklist',
          style: GoogleFonts.lato(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor:  Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _loadSavedData(),
            tooltip: 'Refresh Data',
          ),
        ],
      ),
      body: Column(
        children: [
          // Debug info (remove in production)
          // if (projectId != null || companyId != null) _buildProjectInfo(),
          
          // Search and Filter Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search Bar
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search by Special Text, Subject Matter, Subject, or Control Of...',
                    hintStyle: GoogleFonts.lato(color: Colors.grey.shade500),
                    prefixIcon: Icon(Icons.search, color: Colors.grey.shade600),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF001F54)),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Profession Dropdown
                if (professionKeys.isNotEmpty) ...[
                  Text(
                    'Select Profession',
                    style: GoogleFonts.lato(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF001F54),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: DropdownButton<String>(
                      value: selectedProfession,
                      hint: Text(
                        'Choose a profession...',
                        style: GoogleFonts.lato(color: Colors.grey.shade600),
                      ),
                      isExpanded: true,
                      underline: Container(),
                      items: professionKeys.map((key) {
                        return DropdownMenuItem<String>(
                          value: key,
                          child: Text(
                            key,
                            style: GoogleFonts.lato(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: _onProfessionChanged,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Cards Section
          Expanded(
            child: isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(
                          color: Color(0xFF001F54),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Loading checklist data...',
                          style: GoogleFonts.lato(
                            color: Colors.grey.shade600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  )
                : error != null
                    ? Center(
                        child: Container(
                          margin: const EdgeInsets.all(16),
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.error_outline, 
                                size: 64, 
                                color: Colors.red.shade300
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Error Loading Data',
                                style: GoogleFonts.lato(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red.shade700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                error!,
                                style: GoogleFonts.lato(
                                  color: Colors.red.shade600,
                                  fontSize: 14,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 20),
                              ElevatedButton.icon(
                                onPressed: _loadSavedData,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Retry'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF001F54),
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : filteredCheckList.isEmpty
                        ? Center(
                            child: Container(
                              margin: const EdgeInsets.all(16),
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.inbox, 
                                    size: 64, 
                                    color: Colors.grey.shade400
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No Checklist Items',
                                    style: GoogleFonts.lato(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'No checklist items found for the current selection.',
                                    style: GoogleFonts.lato(
                                      fontSize: 14,
                                      color: Colors.grey.shade500,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: filteredCheckList.length,
                            itemBuilder: (context, index) {
                              return _buildChecklistCard(filteredCheckList[index]);
                            },
                          ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

class ApprovalModal extends StatefulWidget {
  final Map<String, dynamic> checklistItem;
  final String baseUrl = ApiConfig.baseUrl;
  final String companyId;
  final String projectId;
  final Map<String, dynamic> allCheckList;
  final String? selectedProfession;
  final VoidCallback onApproved;

  const ApprovalModal({
    super.key,
    required this.checklistItem,

    required this.companyId,
    required this.projectId,
    required this.allCheckList,
    required this.selectedProfession,
    required this.onApproved,
  });

  @override
  State<ApprovalModal> createState() => _ApprovalModalState();
}

class _ApprovalModalState extends State<ApprovalModal> {
  List<Map<String, dynamic>> independentControllers = [];
  Map<String, dynamic>? selectedController;
  bool isLoading = true;
  bool isApproving = false;

  @override
  void initState() {
    super.initState();
    _fetchIndependentControllers();
  }

  Future<void> _fetchIndependentControllers() async {
    try {
      print('=== FETCHING INDEPENDENT CONTROLLERS ===');
      print('Company ID: ${widget.companyId}');
      print('Project ID: ${widget.projectId}');
      
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-independent-controller?companyId=${widget.companyId}&projectId=${widget.projectId}'),
      );

      print('Independent controllers response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          independentControllers = List<Map<String, dynamic>>.from(data);
          isLoading = false;
        });
        print('✅ Loaded ${independentControllers.length} independent controllers');
      } else {
        print('❌ Failed to load independent controllers');
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      print('❌ Error fetching independent controllers: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _approveChecklist() async {
    if (selectedController == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please select an independent controller',
            style: GoogleFonts.lato(fontWeight: FontWeight.w600),
          ),
          backgroundColor: Colors.blue,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
      return;
    }

    setState(() {
      isApproving = true;
    });

    try {
      print('=== APPROVING CHECKLIST ===');
      print('Project ID: ${widget.projectId}');
      print('Checklist ID: ${widget.checklistItem['_id']}');
      print('Selected Profession: ${widget.selectedProfession}');
      print('Selected Controller: ${selectedController!['_id']}');
      
      final professionData = widget.allCheckList[widget.selectedProfession];
      final professionId = professionData?['_id'] ?? professionData?['profession']?['_id'];
      print('Profession ID: $professionId');

      final requestBody = {
        'projectId': widget.projectId,
        'staticDocumentCheckListId': widget.checklistItem['_id'],
        'professionId': professionId,
        'independentControllerId': selectedController!['_id'],
      };
      
      print('Request body: $requestBody');

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/approve-static-document-checklist'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      print('Approval response status: ${response.statusCode}');
      print('Approval response body: ${response.body}');

      if (response.statusCode == 200) {
        Navigator.of(context).pop();
        widget.onApproved();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  'Checklist item approved successfully!',
                  style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
      } else {
        throw Exception('Failed to approve checklist item (${response.statusCode})');
      }
    } catch (e) {
      print('❌ Error approving checklist: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error approving checklist item: $e',
            style: GoogleFonts.lato(fontWeight: FontWeight.w600),
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    } finally {
      setState(() {
        isApproving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
          maxWidth: MediaQuery.of(context).size.width * 0.9,
        ),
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
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.approval,
                    color: Colors.blue.shade700,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Approve Checklist Item',
                    style: GoogleFonts.lato(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1F2937),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: Color(0xFF6B7280)),
                ),
              ],
            ),
            
            const SizedBox(height: 20),
            
            // Item Details
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.blue.shade700,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Item Details',
                        style: GoogleFonts.lato(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.checklistItem['DS_GroupId']} - ${widget.checklistItem['Subject']}',
                    style: GoogleFonts.lato(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF374151),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Controller Selection
            if (isLoading)
              Container(
                padding: const EdgeInsets.all(20),
                child: const Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(color: Color(0xFF001F54)),
                      SizedBox(height: 12),
                      Text('Loading controllers...'),
                    ],
                  ),
                ),
              )
            else if (independentControllers.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning, color: Colors.red.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'No independent controllers found for this project.',
                        style: GoogleFonts.lato(
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select Independent Controller',
                    style: GoogleFonts.lato(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF374151),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: DropdownButtonFormField<Map<String, dynamic>>(
                      value: selectedController,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 30),
                      ),
                      hint: Text(
                        'Choose controller...',
                        style: GoogleFonts.lato(
                          color: const Color(0xFF9CA3AF),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      items: independentControllers.map((controller) {
                        return DropdownMenuItem<Map<String, dynamic>>(
                          value: controller,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                controller['name'] ?? 'Unknown Name',
                                style: GoogleFonts.lato(
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF374151),
                                ),
                              ),
                            
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedController = value;
                        });
                      },
                    ),
                  ),
                ],
              ),
            
            const SizedBox(height: 24),
            
            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Cancel',
                      style: GoogleFonts.lato(
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: isApproving || independentControllers.isEmpty ? null : _approveChecklist,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      disabledBackgroundColor: Colors.blue.withOpacity(0.6),
                    ),
                    child: isApproving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.check_circle, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'Approve',
                                style: GoogleFonts.lato(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }
}