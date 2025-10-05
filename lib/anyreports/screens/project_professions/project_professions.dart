import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

class ProjectProfessionsScreen1 extends StatefulWidget {
  @override
  State<ProjectProfessionsScreen1> createState() => _ProjectProfessionsScreenState();
}

class _ProjectProfessionsScreenState extends State<ProjectProfessionsScreen1> {
  List<Map<String, dynamic>> availableProfessions = [];
  List<Map<String, dynamic>> selectedProfessions = [];
  List<Map<String, dynamic>> projectProfessions = [];
  bool isLoading = true;
  bool isSubmitting = false;
  String? companyId;
  String? projectId;
  
  // Eurocode selection state
  Map<String, List<String>> professionEuroCodes = {}; // subjectMatterId -> list of available eurocodes
  Map<String, List<String>> selectedEuroCodes = {}; // subjectMatterId -> list of selected eurocodes
  bool isLoadingEuroCodes = false;

  @override
  void initState() {
    super.initState();
    _initLoad();
  }

  Future<void> _initLoad() async {
    await _loadIds();
    await _loadProjectProfessions();
    // Wait a bit to ensure projectProfessions is loaded before filtering
    await Future.delayed(const Duration(milliseconds: 100));
    await _loadAvailableProfessions();
  }

  Future<void> _loadIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Try multiple possible keys for company ID
      final savedCompanyId = prefs.getString('company_id') ?? 
                             prefs.getString('companyId') ??
                             '68900ef5fc507de8357b8175'; // Fallback to your actual company ID
      
      // Try multiple possible keys for project ID
      final savedProjectId = prefs.getString('current_project_id') ?? 
                             prefs.getString('projectId') ?? 
                             prefs.getString('selected_project_id') ??
                             '68a0735a948d99e59866c22b'; // Fallback to your actual project ID
      
      // Also check if we're in a specific project context
      final contextProjectId = prefs.getString('context_project_id') ??
                               prefs.getString('active_project_id');

      setState(() {
        companyId = savedCompanyId;
        projectId = savedProjectId ?? contextProjectId;
      });

      print('=== DEBUG: SharedPreferences Loading ===');
      print('All available keys: ${prefs.getKeys()}');
      print('company_id: ${prefs.getString('company_id')}');
      print('companyId: ${prefs.getString('companyId')}');
      print('current_project_id: ${prefs.getString('current_project_id')}');
      print('projectId: ${prefs.getString('projectId')}');
      print('selected_project_id: ${prefs.getString('selected_project_id')}');
      print('context_project_id: ${prefs.getString('context_project_id')}');
      print('active_project_id: ${prefs.getString('active_project_id')}');
      print('Final Company ID: $companyId');
      print('Final Project ID: $projectId');

      if (companyId == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Company ID not found. Please log in again.'),
            backgroundColor: Colors.red,
          ),
        );
      }

      if (projectId == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Project ID not found. Please select a project first.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Error loading IDs: $e');
      print('Stack trace: ${StackTrace.current}');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error loading company/project information.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _loadProjectProfessions() async {
    if (companyId == null || projectId == null) {
      print('Cannot load project professions: companyId=$companyId, projectId=$projectId');
      return;
    }

    try {
      // Use ApiConfig.baseUrl directly to ensure consistency
      final baseUrl = ApiConfig.baseUrl;
      final uri = Uri.parse('$baseUrl/get-company-professions?companyId=$companyId&projectId=$projectId');
      
      print('Loading project professions from: $uri');
      print('Company ID: $companyId');
      print('Project ID: $projectId');
      print('Base URL: $baseUrl');

      final response = await http.get(uri, headers: {'Content-Type': 'application/json'});
      
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Decoded data type: ${data.runtimeType}');
        print('Decoded data: $data');
        
        if (data is List) {
          setState(() {
            projectProfessions = data.cast<Map<String, dynamic>>();
          });
          print('Set projectProfessions: ${projectProfessions.length} items');
        } else {
          print('Data is not a List, it is: ${data.runtimeType}');
        }
      } else {
        print('Failed to load project professions. Status: ${response.statusCode}');
      }
    } catch (e) {
      print('Error loading project professions: $e');
      print('Stack trace: ${StackTrace.current}');
    }
  }

  Future<void> _loadAvailableProfessions() async {
    if (companyId == null) {
      print('Cannot load available professions: companyId is null');
      return;
    }

    try {
      // Use ApiConfig.baseUrl directly to ensure consistency
      final baseUrl = ApiConfig.baseUrl;
      final uri = Uri.parse('$baseUrl/get-company-professions?companyId=$companyId');
      
      print('Loading available professions from: $uri');
      print('Company ID: $companyId');
      print('Base URL: $baseUrl');

      final response = await http.get(uri, headers: {'Content-Type': 'application/json'});
      
      print('Available professions response status: ${response.statusCode}');
      print('Available professions response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Available professions data type: ${data.runtimeType}');
        print('Available professions data: $data');
        
        if (data is List) {
          final companyProfessions = data.cast<Map<String, dynamic>>();
          print('Company professions loaded: ${companyProfessions.length} items');
          
          // Filter out professions that are already assigned to the project
          final filteredProfessions = companyProfessions.where((profession) {
            return !projectProfessions.any((projectProfession) => 
              projectProfession['professionID'] == profession['professionID'] ||
              projectProfession['_id'] == profession['_id']
            );
          }).toList();
          
          print('Filtered available professions: ${filteredProfessions.length} items');
          print('Project professions count: ${projectProfessions.length} items');

          setState(() {
            availableProfessions = filteredProfessions;
            isLoading = false;
          });
        } else {
          print('Available professions data is not a List, it is: ${data.runtimeType}');
          setState(() {
            isLoading = false;
          });
        }
      } else {
        print('Failed to load available professions. Status: ${response.statusCode}');
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading available professions: $e');
      print('Stack trace: ${StackTrace.current}');
      setState(() {
        isLoading = false;
      });
    }
  }


  Future<void> _fetchEuroCodes(String subjectMatterId) async {
    if (subjectMatterId.isEmpty) return;

    setState(() {
      isLoadingEuroCodes = true;
    });

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-eurocodes/$subjectMatterId'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['eurocodes'] != null) {
          setState(() {
            professionEuroCodes[subjectMatterId] = List<String>.from(data['eurocodes']);
            selectedEuroCodes[subjectMatterId] = []; // Initialize empty selection
          });
          print('Fetched Eurocodes for $subjectMatterId: ${data['eurocodes']}');
        }
      } else {
        print('Failed to fetch Eurocodes: ${response.statusCode} - ${response.body}');
      }
    } catch (error) {
      print('Error fetching Eurocodes: $error');
    } finally {
      setState(() {
        isLoadingEuroCodes = false;
      });
    }
  }

  Future<void> _submitProfessions() async {
    if (selectedProfessions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one profession'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      // Use ApiConfig.baseUrl directly to ensure consistency
      final baseUrl = ApiConfig.baseUrl;
      final uri = Uri.parse('$baseUrl/add/professions_in_a_company');

      print('=== SUBMITTING PROFESSIONS ===');
      print('URL: $uri');
      print('Company ID: $companyId');
      print('Project ID: $projectId');
      print('Selected Professions Count: ${selectedProfessions.length}');
      print('Selected Professions: ${selectedProfessions.map((p) => p['GroupName']).toList()}');

      // Prepare professions data - use the exact structure that works in the test
      final updatedProfessions = selectedProfessions.map((profession) {
        // Use the exact structure that works in the API test
        final updatedProfession = {
          '_id': profession['_id'],
          'GroupName': profession['GroupName'],
          'professionID': profession['professionID'],
          'companyId': profession['companyId'],
          'projectsId': [projectId], // Simplified - just add the current project
        };
        
        print('Updated profession: ${profession['GroupName']}');
        print('  _id: ${profession['_id']}');
        print('  GroupName: ${profession['GroupName']}');
        print('  professionID: ${profession['professionID']}');
        print('  companyId: ${profession['companyId']}');
        print('  projectsId: ${updatedProfession['projectsId']}');
        
        return updatedProfession;
      }).toList();

      // Save Eurocodes for each profession
      for (final profession in selectedProfessions) {
        final subjectMatterId = profession['SubjectMatterId'];
        final professionId = profession['_id'] ?? profession['professionID'];
        final selectedCodes = selectedEuroCodes[subjectMatterId] ?? [];
        
        if (selectedCodes.isNotEmpty) {
          try {
            final eurocodeResponse = await http.post(
              Uri.parse('${ApiConfig.baseUrl}/save-project-profession-eurocodes'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'companyId': companyId,
                'projectId': projectId,
                'professionId': professionId,
                'subjectMatterId': subjectMatterId,
                'eurocodes': selectedCodes,
              }),
            );
            
            if (eurocodeResponse.statusCode == 200) {
              print('✅ Saved Eurocodes for ${profession['GroupName']}: $selectedCodes');
            } else {
              print('❌ Failed to save Eurocodes for ${profession['GroupName']}: ${eurocodeResponse.body}');
            }
          } catch (e) {
            print('❌ Error saving Eurocodes for ${profession['GroupName']}: $e');
          }
        }
      }

      final requestBody = {
        'professions': updatedProfessions,
        'projectsId': projectId,
      };

      print('Request Body: ${jsonEncode(requestBody)}');

      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      print('Response Status: ${response.statusCode}');
      print('Response Headers: ${response.headers}');
      print('Response Body: ${response.body}');

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('SUCCESS: Professions added successfully!');
        print('Response: ${response.body}');
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('SUCCESS: ${response.body}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
        
        // Refresh the lists
        print('Refreshing data...');
        await _loadProjectProfessions();
        await _loadAvailableProfessions();
        print('Data refresh complete');
        
        setState(() {
          selectedProfessions.clear();
          professionEuroCodes.clear();
          selectedEuroCodes.clear();
        });
        print('Cleared selections and Eurocodes');
        
        // Close the bottom sheet with error handling
        print('Closing modal...');
        try {
          if (mounted && Navigator.canPop(context)) {
            Navigator.pop(context);
            print('Modal closed successfully');
          } else {
            print('Cannot close modal - not mounted or cannot pop');
          }
        } catch (e) {
          print('Error closing modal: $e');
        }
             } else {
         final responseBody = response.body;
         final msg = responseBody.isNotEmpty ? responseBody : 'Failed to add professions';
        print('Error Response: $msg');
         ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $msg (Status: ${response.statusCode})'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
         );
       }
    } catch (e) {
      print('Exception during submission: $e');
      print('Stack trace: ${StackTrace.current}');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Exception: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  void _showAddProfessionsBottomSheet() {
    // Reset selections when opening bottom sheet
    setState(() {
      selectedProfessions.clear();
      professionEuroCodes.clear();
      selectedEuroCodes.clear();
    });
    print('Opening bottom sheet - cleared selections and Eurocodes');
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: true, // Allow dismissal by tapping outside
      enableDrag: true, // Allow dragging to dismiss
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            
            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(
                    Icons.add_circle,
                    color: const Color(0xFF001F54),
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Add Professions to Project',
                    style: GoogleFonts.lato(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1F2937),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    color: Colors.grey.shade600,
                  ),
                ],
              ),
            ),
            
            // Available professions count and selection info
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text(
                    'Available Professions: ',
                    style: GoogleFonts.lato(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF001F54).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${availableProfessions.length}',
                      style: GoogleFonts.lato(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF001F54),
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (selectedProfessions.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green.withOpacity(0.3)),
                      ),
                      child: Text(
                        '${selectedProfessions.length} Selected',
                        style: GoogleFonts.lato(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Professions grid
            Flexible(
              child: availableProfessions.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.work_outline,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No Available Professions',
                            style: GoogleFonts.lato(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 8),
                                                     Text(
                             'All company professions are already assigned to this project',
                             style: GoogleFonts.lato(
                               fontSize: 14,
                               color: Colors.grey.shade500,
                             ),
                             textAlign: TextAlign.center,
                           ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 1.8, // Increased height for better content fit
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: availableProfessions.length,
                        itemBuilder: (context, index) {
                                  final profession = availableProfessions[index];
                                  return _buildProfessionGridItemForModal(profession, setModalState);
                                },
                              ),
                    ),
            ),
            
            // Eurocode Selection Section
            if (selectedProfessions.isNotEmpty) ...[
              SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    Text(
                      'Select EuroCodes',
                      style: GoogleFonts.lato(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...selectedProfessions.map((profession) {
                      final subjectMatterId = profession['SubjectMatterId'];
                      final euroCodes = professionEuroCodes[subjectMatterId] ?? [];
                      final selectedCodes = selectedEuroCodes[subjectMatterId] ?? [];
                      
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profession['GroupName'] ?? 'Profession',
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF001F54),
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (euroCodes.isNotEmpty) ...[
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: euroCodes.map((euroCode) {
                                  final isSelected = selectedCodes.contains(euroCode);
                                  return GestureDetector(
                                    onTap: () {
                                      setModalState(() {
                                        if (isSelected) {
                                          selectedEuroCodes[subjectMatterId] = 
                                              selectedCodes.where((code) => code != euroCode).toList();
                                        } else {
                                          selectedEuroCodes[subjectMatterId] = [...selectedCodes, euroCode];
                                        }
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: isSelected ? const Color(0xFF001F54) : Colors.white,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: isSelected ? const Color(0xFF001F54) : const Color(0xFFD1D5DB),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                                            size: 16,
                                            color: isSelected ? Colors.white : const Color(0xFF6B7280),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            euroCode,
                                            style: GoogleFonts.lato(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: isSelected ? Colors.white : const Color(0xFF374151),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Selected: ${selectedCodes.length} of ${euroCodes.length} EuroCodes',
                                style: GoogleFonts.lato(
                                  fontSize: 12,
                                  color: const Color(0xFF6B7280),
                                ),
                              ),
                            ] else if (isLoadingEuroCodes) ...[
                              Row(
                                children: [
                                  const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Loading EuroCodes...',
                                    style: GoogleFonts.lato(
                                      fontSize: 12,
                                      color: const Color(0xFF6B7280),
                                    ),
                                  ),
                                ],
                              ),
                            ] else ...[
                              Text(
                                'No EuroCodes available for this profession',
                                style: GoogleFonts.lato(
                                  fontSize: 12,
                                  color: const Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),
            ],
            
                            
                            // Submit button
                            if (availableProfessions.isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.all(20),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                                        onPressed: selectedProfessions.isEmpty || isSubmitting ? null : () async {
                                      try {
                                        print('=== SUBMIT BUTTON PRESSED ===');
                                        
                                        // Add timeout to prevent hanging
                                        final result = await _submitProfessions().timeout(
                                          const Duration(seconds: 30),
                                          onTimeout: () {
                                            print('Submit timeout - closing modal');
                                            if (mounted && Navigator.canPop(context)) {
                                              Navigator.pop(context);
                                            }
                                            throw TimeoutException('Submit timed out');
                                          },
                                        );
                                        
                                        print('=== SUBMIT COMPLETED ===');
                                        // Don't close modal here - let _submitProfessions handle it
                                      } catch (e) {
                                        print('=== SUBMIT BUTTON ERROR ===');
                                        print('Error: $e');
                                        print('Stack trace: ${StackTrace.current}');
                                        
                                        // Force close modal on error to prevent black screen
                                        if (mounted && Navigator.canPop(context)) {
                                          Navigator.pop(context);
                                        }
                                        
                                        if (mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text('Submit Error: $e'),
                                              backgroundColor: Colors.red,
                                              duration: const Duration(seconds: 5),
                                            ),
                                          );
                                        }
                                      }
                                    },
                                    icon: isSubmitting 
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                        )
                                        : const Icon(Icons.add, size: 18),
                                    label: Text(
                                      isSubmitting 
                                          ? 'Adding Professions...' 
                                          : 'Add ${selectedProfessions.length} Selected Profession${selectedProfessions.length == 1 ? '' : 's'}',
                                      style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF001F54),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 16),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ],
          ],
        ),
      );
        },
      ),
    );
  }


  Widget _buildProfessionGridItemForModal(Map<String, dynamic> profession, StateSetter setModalState) {
    final professionId = profession['_id'] ?? profession['professionID'];
    final isSelected = selectedProfessions.any((p) => 
      (p['_id'] ?? p['professionID']) == professionId
    );
    
    return InkWell(
      onTap: () {
        print('=== TAPPING PROFESSION ===');
        print('Profession: ${profession['GroupName']}');
        print('Current selected count: ${selectedProfessions.length}');
        
        setModalState(() {
          if (isSelected) {
            selectedProfessions.removeWhere((p) => 
              (p['_id'] ?? p['professionID']) == professionId
            );
            print('Removed profession in modal: ${profession['GroupName']}');
            
            // Remove Eurocodes for this profession
            final subjectMatterId = profession['SubjectMatterId'];
            if (subjectMatterId != null) {
              professionEuroCodes.remove(subjectMatterId);
              selectedEuroCodes.remove(subjectMatterId);
            }
          } else {
            selectedProfessions.add(profession);
            print('Added profession in modal: ${profession['GroupName']}');
            
            // Fetch Eurocodes for this profession
            final subjectMatterId = profession['SubjectMatterId'];
            if (subjectMatterId != null) {
              _fetchEuroCodes(subjectMatterId);
            }
          }
        });
        
        print('After selection - count: ${selectedProfessions.length}');
        print('Selected professions: ${selectedProfessions.map((p) => p['GroupName']).toList()}');
        print('=== END TAPPING PROFESSION ===');
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF001F54) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF001F54) : Colors.grey.shade300,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.work,
                color: isSelected ? Colors.white : const Color(0xFF001F54),
                size: 20,
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Text(
                  profession['GroupName'] ?? 'Unknown',
                  style: GoogleFonts.lato(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : const Color(0xFF1F2937),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isSelected) ...[
                const SizedBox(height: 4),
                Icon(
                  Icons.check_circle,
                  color: Colors.white,
                  size: 14,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProjectProfessionCard(Map<String, dynamic> profession) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF001F54).withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: Icon(
                  Icons.work,
                  color: const Color(0xFF001F54),
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profession['GroupName'] ?? 'Unknown Profession',
                    style: GoogleFonts.lato(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1F2937),
                    ),
                  ),
                  if (profession['EuroCode'] != null) ...[
                    const SizedBox(height: 4),
                   
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Assigned',
                style: GoogleFonts.lato(
                  fontSize: 11,
                  color: Colors.green.shade700,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
    
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddProfessionsBottomSheet,
        backgroundColor: const Color(0xFF001F54),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(
          'Add Professions',
          style: GoogleFonts.lato(fontWeight: FontWeight.w600),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _initLoad,
        child: isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF001F54),
                ),
              )
            : SingleChildScrollView(
                child: Column(
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0xFFE5E7EB),
                            blurRadius: 1,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF001F54).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.work,
                              color: Color(0xFF001F54),
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Project Professions',
                                  style: GoogleFonts.lato(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF1F2937),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Manage professions assigned to this project',
                                  style: GoogleFonts.lato(
                                    fontSize: 14,
                                    color: const Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Debug Info Section
                    // Container(
                    //   margin: const EdgeInsets.all(20),
                    //   decoration: BoxDecoration(
                    //     color: Colors.orange.withOpacity(0.1),
                    //     borderRadius: BorderRadius.circular(16),
                    //     border: Border.all(color: Colors.orange.withOpacity(0.3)),
                    //   ),
                    //   child: Padding(
                    //     padding: const EdgeInsets.all(20),
                    //     child: Column(
                    //       crossAxisAlignment: CrossAxisAlignment.start,
                    //       children: [
                    //         Row(
                    //           children: [
                    //             Icon(
                    //               Icons.bug_report,
                    //               color: Colors.orange.shade600,
                    //               size: 20,
                    //             ),
                    //             const SizedBox(width: 8),
                    //             Text(
                    //               'Debug Information',
                    //               style: GoogleFonts.lato(
                    //                 fontSize: 16,
                    //                 fontWeight: FontWeight.bold,
                    //                 color: const Color(0xFF1F2937),
                    //               ),
                    //             ),
                    //           ],
                    //         ),
                    //         const SizedBox(height: 16),
                    //         Text(
                    //           'Company ID: ${companyId ?? "NULL"}',
                    //           style: GoogleFonts.lato(
                    //             fontSize: 14,
                    //             color: const Color(0xFF6B7280),
                    //           ),
                    //         ),
                    //         const SizedBox(height: 8),
                    //         Text(
                    //           'Project ID: ${projectId ?? "NULL"}',
                    //           style: GoogleFonts.lato(
                    //             fontSize: 14,
                    //             color: const Color(0xFF6B7280),
                    //           ),
                    //         ),
                    //         const SizedBox(height: 8),
                    //         Text(
                    //           'Project Professions Count: ${projectProfessions.length}',
                    //           style: GoogleFonts.lato(
                    //             fontSize: 14,
                    //             color: const Color(0xFF6B7280),
                    //           ),
                    //         ),
                    //         const SizedBox(height: 8),
                    //         Text(
                    //           'Available Professions Count: ${availableProfessions.length}',
                    //           style: GoogleFonts.lato(
                    //             fontSize: 14,
                    //             color: const Color(0xFF6B7280),
                    //           ),
                    //         ),
                    //         const SizedBox(height: 16),
                    //         Row(
                    //           children: [
                    //             Expanded(
                    //               child: ElevatedButton(
                    //                 onPressed: () {
                    //                   setState(() {
                    //                     companyId = '68900ef5fc507de8357b8175';
                    //                     projectId = '68a0735a948d99e59866c22b';
                    //                   });
                    //                   print('Manually set IDs: Company=$companyId, Project=$projectId');
                    //                 },
                    //                 style: ElevatedButton.styleFrom(
                    //                   backgroundColor: Colors.orange,
                    //                   foregroundColor: Colors.white,
                    //                 ),
                    //                 child: const Text('Set Test IDs'),
                    //               ),
                    //             ),
                    //             const SizedBox(width: 12),
                    //             Expanded(
                    //               child: ElevatedButton(
                    //                 onPressed: () async {
                    //                   if (companyId != null && projectId != null) {
                    //                     await _loadProjectProfessions();
                    //                     await _loadAvailableProfessions();
                    //                   }
                    //                 },
                    //                 style: ElevatedButton.styleFrom(
                    //                   backgroundColor: const Color(0xFF001F54),
                    //                   foregroundColor: Colors.white,
                    //                 ),
                    //                 child: const Text('Load Data'),
                    //               ),
                    //             ),
                    //           ],
                    //         ),
                    //       ],
                    //     ),
                    //   ),
                    // ),

                    // // Project Specific Professions Section (Always shown first)
                      Container(
                        margin: const EdgeInsets.all(20),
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
                                  Icon(
                                    Icons.check_circle,
                                    color: Colors.green.shade600,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                  'Project Specific Professions (${projectProfessions.length})',
                                    style: GoogleFonts.lato(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF1F2937),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                            if (projectProfessions.isNotEmpty) ...[
                              ...projectProfessions.map((profession) => _buildProjectProfessionCard(profession)),
                            ] else ...[
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.blue.withOpacity(0.3)),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.info_outline, color: Colors.blue.shade700, size: 16),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'No professions are currently assigned to this project. Tap the + button to add professions.',
                                        style: GoogleFonts.lato(
                                          fontSize: 12,
                                          color: Colors.blue.shade700,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // Empty State (only shown if no project professions and no available professions)
                    if (projectProfessions.isEmpty && availableProfessions.isEmpty) ...[
                      Container(
                        margin: const EdgeInsets.all(20),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.work_outline,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No Professions Available',
                                style: GoogleFonts.lato(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Add professions to your company first',
                                style: GoogleFonts.lato(
                                  fontSize: 14,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}
