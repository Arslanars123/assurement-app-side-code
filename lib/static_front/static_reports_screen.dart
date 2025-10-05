import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'models.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';
import 'static_report_submit_screen.dart'; // Import for StaticReportTestScreen

class StaticReportsScreen extends StatefulWidget {
  const StaticReportsScreen({super.key});

  @override
  State<StaticReportsScreen> createState() => _StaticReportsScreenState();
}

class _StaticReportsScreenState extends State<StaticReportsScreen> {
  bool isLoading = true;
  String? selectedProfessionKey;
  String selectedLanguage = 'EN'; // Always EN
  List<Map<String, dynamic>> professionsData = [];
  List<Map<String, dynamic>> staticReportData = [];
  List<Map<String, dynamic>> filteredEntries = [];
  String? projectId;
  String? companyId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      isLoading = true;
    });

    try {
      // Get required IDs
      final prefs = await SharedPreferences.getInstance();
      final companyIdValue = prefs.getString('companyId') ?? prefs.getString('user_companyId');
      final projectIdValue = prefs.getString('current_project_id') ?? prefs.getString('projectId');
      
      if (companyIdValue == null || companyIdValue.isEmpty) {
        setState(() {
          isLoading = false;
        });
        _showErrorSnackBar('Company ID not found. Please login again.');
        return;
      }
      
      if (projectIdValue == null || projectIdValue.isEmpty) {
        setState(() {
          isLoading = false;
        });
        _showErrorSnackBar('Project ID not found. Please select a project first.');
        return;
      }

      // Set the class variables
      setState(() {
        companyId = companyIdValue;
        projectId = projectIdValue;
      });
      
      print('=== IDS LOADED ===');
      print('Company ID: $companyId');
      print('Project ID: $projectId');
      print('=== END IDS LOADED ===');

      // Load professions from project-detail (same as React version)
      await _loadProfessionsFromProject(projectIdValue);
      
      // If no professions loaded, try fallback method
      if (professionsData.isEmpty) {
        print('No professions loaded, trying fallback method...');
        await _loadProfessionsFallback();
      }
      
      setState(() {
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      _showErrorSnackBar('Failed to load data: $e');
    }
  }

  // Load professions from project-detail (same as React version)
  Future<void> _loadProfessionsFromProject(String projectId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final companyId = prefs.getString('companyId') ?? prefs.getString('user_companyId');
      
      print('=== LOADING PROFESSIONS ===');
      print('Company ID: $companyId');
      print('Project ID: $projectId');
      print('Base URL: ${ApiConfig.baseUrl}');
      
      final uri = Uri.parse('${ApiConfig.baseUrl}/get-project-detail');
      
      print('Full URI: $uri');
      
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({
          'projectId': projectId,
        }),
      );
      
      print('Response Status: ${response.statusCode}');
      print('Response Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Parsed Data: $data');
        
        if (data['professionAssociatedData'] != null) {
          // Extract professions from professionAssociatedData
          final professionData = data['professionAssociatedData'] as Map<String, dynamic>;
          final professionKeys = professionData.keys.toList();
          
          print('Found ${professionKeys.length} profession keys: $professionKeys');
          
          // Convert professionAssociatedData to list format
          final professions = professionKeys.map<Map<String, dynamic>>((key) {
            final profData = professionData[key] as Map<String, dynamic>;
            return {
              'SubjectMatterId': key,
              'subjectMatterId': key,
              'GroupName': profData['GroupName'] ?? profData['groupName'] ?? 'Unknown Profession',
              'groupName': profData['GroupName'] ?? profData['groupName'] ?? 'Unknown Profession',
              ...profData, // Include all other data
            };
    }).toList();
          
          print('Converted ${professions.length} professions');
          
          setState(() {
            professionsData = professions;
            // Set first profession as default if available
            if (professionsData.isNotEmpty) {
              selectedProfessionKey = professionsData.first['SubjectMatterId'] ?? 
                                    professionsData.first['subjectMatterId'] ?? 
                                    'KP07';
              print('Selected profession key: $selectedProfessionKey');
            }
          });
          
          // Load static report data after professions are loaded
          if (selectedProfessionKey != null) {
            await _loadStaticReportData();
          }
        } else {
          print('No professionAssociatedData found in response');
          setState(() {
            professionsData = [];
          });
        }
      } else {
        print('Failed to load professions: ${response.statusCode}');
        setState(() {
          professionsData = [];
        });
      }
    } catch (e) {
      print('Error loading professions: $e');
      setState(() {
        professionsData = [];
      });
    }
  }

  // Fallback method to load professions if project-detail fails
  Future<void> _loadProfessionsFallback() async {
    try {
      print('=== LOADING PROFESSIONS FALLBACK ===');
      
      // Try to get professions from the global professions endpoint
      final uri = Uri.parse('${ApiConfig.baseUrl}/get-global-professions');
      print('Fallback URI: $uri');
      
      final response = await http.get(uri);
      
      print('Fallback Response Status: ${response.statusCode}');
      print('Fallback Response Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List) {
          final professions = data.map<Map<String, dynamic>>((item) => 
            Map<String, dynamic>.from(item)
          ).toList();
          
          print('Fallback: Found ${professions.length} professions');
          
          setState(() {
            professionsData = professions;
            // Set first profession as default if available
            if (professionsData.isNotEmpty) {
              selectedProfessionKey = professionsData.first['SubjectMatterId'] ?? 
                                    professionsData.first['subjectMatterId'] ?? 
                                    'KP07';
              print('Fallback: Selected profession key: $selectedProfessionKey');
            }
          });
          
          // Load static report data after professions are loaded
          if (selectedProfessionKey != null) {
            await _loadStaticReportData();
          }
        }
      } else {
        print('Fallback: Failed to load professions: ${response.statusCode}');
      }
    } catch (e) {
      print('Fallback: Error loading professions: $e');
    }
  }

  // Load static report data using the same API as React version
  Future<void> _loadStaticReportData() async {
    if (selectedProfessionKey == null) return;
    
    try {
      setState(() {
        isLoading = true;
      });

      final prefs = await SharedPreferences.getInstance();
      final companyId = prefs.getString('companyId') ?? prefs.getString('user_companyId');
      final projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');

      if (projectId == null || projectId.isEmpty) {
        print('❌ Project ID not found');
        setState(() {
          staticReportData = [];
          filteredEntries = [];
          isLoading = false;
        });
        _showErrorSnackBar('Project ID not found. Please select a project first.');
        return;
      }

      // Use POST method with same parameters as React version
      final uri = Uri.parse('${ApiConfig.baseUrl}/get-controls-of-static-report');
      
      print('🔍 API Call Details:');
      print('  URL: $uri');
      print('  Project ID: $projectId');
      print('  Subject Matter ID: $selectedProfessionKey');
      print('  Language: $selectedLanguage');
      
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({
          'subjectMatterId': selectedProfessionKey,
          'language': selectedLanguage,
          'projectId': projectId,
        }),
      );

      print("API Response Status: ${response.statusCode}");
      print("API Response Body: ${response.body}");

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        print('📊 API Response Data:');
        print('  Data type: ${data.runtimeType}');
        print('  Keys: ${data.keys.toList()}');
        print('  Entries type: ${data['entries']?.runtimeType}');
        print('  Entries length: ${data['entries']?.length}');
        
        if (data['entries'] != null && data['entries'] is List) {
          // Transform data exactly like React version - simplified approach
          final entries = data['entries'] as List;
          final transformedData = entries.asMap().entries.map<Map<String, dynamic>>((entry) {
            final index = entry.key;
            final item = entry.value as Map<String, dynamic>;
            
            return {
              '_id': item['_id'] ?? 'entry_$index',
              'pos': item['pos'] ?? 'N/A',
              'checkingThe': item['checkingThe'] ?? 'N/A',
              'subject': item['subject'] ?? 'N/A',
              'constructionPart': item['constructionPart'] ?? 'N/A',
              'basis': item['basis'] ?? 'N/A',
              'controlMethod': item['controlMethod'] ?? 'N/A',
              'circumference': item['circumference'] ?? 'N/A',
              'acceptanceCriteria': item['acceptanceCriteria'] ?? 'N/A',
              'time': item['time'] ?? 'N/A',
              'rowIndex': item['rowIndex'] ?? 'N/A',
              'language': selectedLanguage,
              'subjectMatterId': selectedProfessionKey,
              'entries': [item] // Wrap entry in array for compatibility
            };
          }).toList();

          setState(() {
            staticReportData = transformedData;
            filteredEntries = transformedData;
          });
          
          print('✅ Loaded ${transformedData.length} static report entries');
          
          // Log meta information if available
          if (data['meta'] != null) {
            final meta = data['meta'] as Map<String, dynamic>;
            print('📈 Meta Info:');
            print('  EuroCodes: ${meta['euroCodes']}');
            print('  EuroCode Source: ${meta['euroCodeSource']}');
            print('  Docs Matched: ${meta['docsMatched']}');
            print('  Entries Count: ${meta['entriesCount']}');
          }
        } else {
          print('❌ No entries found in response or invalid format');
          
          // Check if it's a "no EuroCodes" response
          if (data['meta'] != null) {
            final meta = data['meta'] as Map<String, dynamic>;
            final message = meta['message'] ?? '';
            if (message.contains('No project-specific EuroCodes')) {
              _showErrorSnackBar('No project-specific EuroCodes configured for this project and profession. Please configure EuroCodes first.');
            } else {
              _showErrorSnackBar('No static report entries found for the selected profession and language.');
            }
          } else {
            _showErrorSnackBar('No static report entries found for the selected profession and language.');
          }
          
          setState(() {
            staticReportData = [];
            filteredEntries = [];
          });
        }
      } else {
        print('❌ Failed to load static report data: ${response.statusCode}');
        print('❌ Response body: ${response.body}');
        setState(() {
          staticReportData = [];
          filteredEntries = [];
        });
      }
    } catch (e) {
      print('Error loading static report data: $e');
      setState(() {
        staticReportData = [];
        filteredEntries = [];
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  // Handle profession selection change
  void _onProfessionChanged(String? value) {
    setState(() {
      selectedProfessionKey = value;
    });
    if (value != null) {
      _loadStaticReportData();
    }
  }


  // Clear filters (same as React version)
  void _clearFilters() {
    setState(() {
      selectedProfessionKey = null;
      selectedLanguage = 'EN';
      filteredEntries = [];
    });
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
        children: [
            const Icon(Icons.error, color: Colors.white),
            const SizedBox(width: 8),
          Expanded(
            child: Text(
                message,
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
Widget _buildEntryCard(Map<String, dynamic> entry) {
  // Determine control type based on position
  String controlType = 'Unknown Control';
  if (entry['pos'] != null) {
    String position = entry['pos'].toString();
    if (position.startsWith('7.4')) {
      controlType = 'Receive Control';
    } else if (position.startsWith('7.5')) {
      controlType = 'Process Control';
    } else if (position.startsWith('7.6')) {
      controlType = 'Final Control';
    }
  }

    return Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFE5E7EB)),
    ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        // Header with control type and language
            Row(
              children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                  color: Colors.green.shade300,
                      ),
                    ),
                    child: Text(
                'English',
                      style: GoogleFonts.lato(
                  fontSize: 11,
                        fontWeight: FontWeight.bold,
                  color: Colors.green.shade700,
                      ),
                    ),
                  ),
            const SizedBox(width: 8),
            // Control Type Badge instead of Position
                Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                color: controlType == 'Receive Control' 
                    ? const Color(0xFF10B981).withOpacity(0.1)
                    : controlType == 'Process Control'
                    ? const Color(0xFF3B82F6).withOpacity(0.1)
                    : controlType == 'Final Control'
                    ? const Color(0xFFEF4444).withOpacity(0.1)
                    : const Color(0xFF6B7280).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: controlType == 'Receive Control' 
                      ? const Color(0xFF10B981)
                      : controlType == 'Process Control'
                      ? const Color(0xFF3B82F6)
                      : controlType == 'Final Control'
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF6B7280),
                ),
              ),
              child: Text(
                controlType,
                        style: GoogleFonts.lato(
                  fontSize: 11,
                          fontWeight: FontWeight.bold,
                  color: controlType == 'Receive Control' 
                      ? const Color(0xFF10B981)
                      : controlType == 'Process Control'
                      ? const Color(0xFF3B82F6)
                      : controlType == 'Final Control'
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF6B7280),
                ),
              ),
            ),
            const Spacer(),
          ],
        ),
        const SizedBox(height: 12),
        // Entry details - same columns as React version
        if (entry['checkingThe'] != null && entry['checkingThe'].toString().isNotEmpty)
          _buildInfoRow('Checking The', entry['checkingThe'].toString()),
        if (entry['subject'] != null && entry['subject'].toString().isNotEmpty)
          _buildInfoRow('Subject', entry['subject'].toString()),
        if (entry['constructionPart'] != null && entry['constructionPart'].toString().isNotEmpty)
          _buildInfoRow('Construction Part', entry['constructionPart'].toString()),
        if (entry['basis'] != null && entry['basis'].toString().isNotEmpty)
          _buildInfoRow('Basis', entry['basis'].toString()),
        if (entry['controlMethod'] != null && entry['controlMethod'].toString().isNotEmpty)
          _buildInfoRow('Control Method', entry['controlMethod'].toString()),
        if (entry['circumference'] != null)
          _buildInfoRow('Circumference', entry['circumference'].toString()),
        if (entry['acceptanceCriteria'] != null && entry['acceptanceCriteria'].toString().isNotEmpty)
          _buildInfoRow('Acceptance Criteria', entry['acceptanceCriteria'].toString()),
        if (entry['time'] != null && entry['time'].toString().isNotEmpty)
          _buildInfoRow('Time', entry['time'].toString()),
        if (entry['rowIndex'] != null)
          _buildInfoRow('Row Index', entry['rowIndex'].toString()),
        
            const SizedBox(height: 16),
            
        // Action Buttons Row - Same as React Dashboard
            Row(
              children: [
            // Entries Button
                Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _showEntriesModal(entry),
                icon: const Icon(Icons.list_alt, size: 16),
                    label: Text(
                      'Entries',
                  style: GoogleFonts.lato(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
            // Submit Task Button
                Expanded(
                  child: ElevatedButton.icon(
                onPressed: () => _navigateToSubmitScreen(entry),
                icon: const Icon(Icons.task_alt, size: 16),
                    label: Text(
                      'Submit Task',
                  style: GoogleFonts.lato(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                    ),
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
              ],
            ),
          ],
    ),
  );
} // Show Entries Modal - Same as React Dashboard
  void _showEntriesModal(Map<String, dynamic> entry) {
    if (projectId == null || companyId == null) {
      _showErrorSnackBar('Project ID or Company ID not available. Please try again.');
      return;
    }
    
    print('=== OPENING ENTRIES MODAL ===');
    print('Entry Position: ${entry['pos']}');
    print('Project ID: $projectId');
    print('Company ID: $companyId');
    print('Profession Key: ${entry['subjectMatterId']}');
    print('=== END OPENING ENTRIES MODAL ===');
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return _EntriesModal(
          entry: entry,
          projectId: projectId,
          companyId: companyId,
        );
      },
    );
  }

  // Navigate to Submit Screen - Same as React Dashboard
  void _navigateToSubmitScreen(Map<String, dynamic> entry) {
    if (projectId == null || companyId == null) {
      _showErrorSnackBar('Project ID or Company ID not available. Please try again.');
      return;
    }
    
    print('=== NAVIGATING TO SUBMIT SCREEN ===');
    print('Entry: $entry');
    print('Project ID: $projectId');
    print('Company ID: $companyId');
    print('=== END NAVIGATING TO SUBMIT SCREEN ===');
    
    // Create a StaticReport object from the entry data
    final staticReport = StaticReport(
      id: entry['_id'] ?? 'entry_${entry['rowIndex'] ?? 0}',
      dsGroupId: entry['subjectMatterId'] ?? 'KP07',
      subjectMatterId: entry['subjectMatterId'] ?? 'KP07',
      itemId: entry['pos'] ?? 'N/A',
      controlOf: entry['checkingThe'] ?? 'N/A',
      subject: entry['subject'] ?? 'Static Report Entry',
      constructionPart: entry['constructionPart'] ?? 'N/A',
      basis: entry['basis'] ?? 'N/A',
      controlMethod: entry['controlMethod'] ?? 'N/A',
      extent: (entry['circumference'] ?? 0).toDouble(),
      acceptanceCriteria: entry['acceptanceCriteria'] ?? 'N/A',
      time: entry['time'] ?? 'N/A',
      selfControl: 'N/A',
      independentInspection: 'N/A',
      thirdPartyInspection: 'N/A',
      isSubmitted: false,
    );

    // Navigate to the submit screen with selectedProfessionKey (same as React dashboard)
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StaticReportTestScreen(
          report: staticReport,
          selectedProfessionKey: selectedProfessionKey, // Pass the selected profession key
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: const Color(0xFF001F54),
        backgroundColor: Colors.white,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              // Filters Section - Same as React version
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
                    // Profession Filter
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Filter by Profession',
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
                      value: selectedProfessionKey,
                      items: [
                        DropdownMenuItem<String>(
                          value: null,
                          child: Text(
                            'Select Profession',
                            style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                          ),
                        ),
                        ...professionsData.map((profession) => DropdownMenuItem<String>(
                          value: profession['SubjectMatterId'] ?? profession['subjectMatterId'],
                          child: Text(
                            profession['GroupName'] ?? profession['groupName'] ?? 'Unknown Profession',
                            style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                          ),
                        )),
                      ],
                      onChanged: _onProfessionChanged,
                    ),
                    const SizedBox(height: 16),
                    // Clear Filters Button - Same as React version
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _clearFilters,
                        icon: const Icon(Icons.clear),
                        label: Text(
                          'Clear Filters',
                          style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey.shade200,
                          foregroundColor: Colors.grey.shade700,
                          padding: const EdgeInsets.all(16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Static Report Data Table - Same as React version
              if (staticReportData.isNotEmpty)
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(20),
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
                              Icons.table_chart,
                              color: Color(0xFF001F54),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Static Report Data',
                              style: GoogleFonts.lato(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1F2937),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFF10B981).withOpacity(0.3),
                              ),
                            ),
                            child: Text(
                              '${staticReportData.length} entries',
                              style: GoogleFonts.lato(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF10B981),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Display all entries
                      ...staticReportData.map((entry) => _buildEntryCard(entry)).toList(),
                    ],
                  ),
                ),
              // Loading State
              if (isLoading)
                SizedBox(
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
                          'Loading data...',
                              style: GoogleFonts.lato(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                ),
              // No Data State
              if (!isLoading && staticReportData.isEmpty && selectedProfessionKey != null)
                SizedBox(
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
                              color: const Color(0xFFE5E7EB),
                                      borderRadius: BorderRadius.circular(50),
                                    ),
                                    child: const Icon(
                              Icons.table_chart,
                                      size: 48,
                              color: Color(0xFF6B7280),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                            'No Data Found',
                                    style: GoogleFonts.lato(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                              color: const Color(0xFF374151),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                            'No static report entries found for the selected profession and language',
                                    style: GoogleFonts.lato(
                                      fontSize: 14,
                                      color: const Color(0xFF6B7280),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                ),
              // Select Profession State
              if (!isLoading && selectedProfessionKey == null)
                SizedBox(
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
                              color: const Color(0xFFE5E7EB),
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: const Icon(
                              Icons.filter_list,
                              size: 48,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Select a Profession',
                            style: GoogleFonts.lato(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF374151),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Choose a profession and language to view filtered entries',
                            style: GoogleFonts.lato(
                              fontSize: 14,
                              color: const Color(0xFF6B7280),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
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

// Entries Modal Widget - Same as React Dashboard
class _EntriesModal extends StatefulWidget {
  final Map<String, dynamic> entry;
  final String? projectId;
  final String? companyId;

  const _EntriesModal({
    required this.entry,
    required this.projectId,
    required this.companyId,
  });

  @override
  State<_EntriesModal> createState() => _EntriesModalState();
}

class _EntriesModalState extends State<_EntriesModal> {
  List<Map<String, dynamic>> entries = [];
  bool isLoading = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _fetchEntries();
  }

  Future<void> _fetchEntries() async {
    if (widget.projectId == null || widget.companyId == null) {
      setState(() {
        error = 'Missing project or company ID';
      });
      return;
    }

    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      final requestBody = {
        'entryDataPos': widget.entry['pos'],
        'projectId': widget.projectId,
        'companyId': widget.companyId,
        'subjectMatterId': widget.entry['subjectMatterId'],
      };
      
      print('=== API REQUEST DEBUG ===');
      print('Request body: $requestBody');
      print('URL: ${ApiConfig.baseUrl}/get-static-report-entries-by-position');
      print('========================');
      
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-static-report-entries-by-position'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('=== API RESPONSE ===');
        print('Response data: $data');
        print('Entries type: ${data['entries']?.runtimeType}');
        print('Entries length: ${data['entries']?.length}');
        print('=== END API RESPONSE ===');
        
        if (data['success'] == true) {
          try {
            final entriesList = data['entries'] as List?;
            if (entriesList != null) {
              final parsedEntries = entriesList.map((item) {
                if (item is Map<String, dynamic>) {
                  return item;
                } else {
                  print('=== INVALID ENTRY ITEM ===');
                  print('Item type: ${item.runtimeType}');
                  print('Item: $item');
                  print('=== END INVALID ENTRY ITEM ===');
                  return <String, dynamic>{'error': 'Invalid entry format'};
                }
              }).toList();
              
              setState(() {
                entries = parsedEntries;
              });
            } else {
              setState(() {
                entries = [];
              });
            }
          } catch (e) {
            print('=== PARSE ERROR ===');
            print('Error parsing entries: $e');
            print('=== END PARSE ERROR ===');
            setState(() {
              error = 'Error parsing entries: $e';
            });
          }
        } else {
          setState(() {
            error = data['message'] ?? 'Failed to fetch entries';
          });
        }
      } else {
        print('=== API ERROR h ye===');
        print('Status Code: ${response.statusCode}');
        print('Response Body: ${response.body}');
        print('================');
        
        setState(() {
          error = 'Failed to fetch entries: ${response.statusCode} - ${response.body}';
        });
      }
    } catch (e) {
      setState(() {
        error = 'Error fetching entries: $e';
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF001F54),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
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
                      Icons.list_alt,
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
                          'Static Report Entries',
                          style: GoogleFonts.lato(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Position: ${widget.entry['pos'] ?? 'N/A'} | Subject: ${widget.entry['subject'] ?? 'N/A'}',
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withOpacity(0.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // Search Criteria Info
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Searching for entries with:',
                    style: GoogleFonts.lato(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Position: ${widget.entry['pos'] ?? 'N/A'}',
                    style: GoogleFonts.lato(fontSize: 12, color: Colors.blue.shade700),
                  ),
                  Text(
                    'Subject: ${widget.entry['subject'] ?? 'N/A'}',
                    style: GoogleFonts.lato(fontSize: 12, color: Colors.blue.shade700),
                  ),
                  Text(
                    'Profession: ${widget.entry['subjectMatterId'] ?? 'N/A'}',
                    style: GoogleFonts.lato(fontSize: 12, color: Colors.blue.shade700),
                  ),
                ],
              ),
            ),
            
            // Entries List
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: _buildEntriesContent(),
              ),
            ),
            
            // Footer
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
                border: Border(
                  top: BorderSide(color: Colors.grey.shade200),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF6B7280),
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'Close',
                        style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEntriesContent() {
    if (isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              color: Color(0xFF001F54),
            ),
            const SizedBox(height: 16),
            Text(
              'Loading entries...',
              style: GoogleFonts.lato(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      );
    }

    if (error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: Colors.red.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'Error Loading Entries',
              style: GoogleFonts.lato(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.red.shade700,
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
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchEntries,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF001F54),
                foregroundColor: Colors.white,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (entries.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.info_outline,
              size: 48,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'No Entries Found',
              style: GoogleFonts.lato(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600),
            ),
            const SizedBox(height: 8),
            Text(
              'No submissions found for this position and profession',
              style: GoogleFonts.lato(
                fontSize: 14,
                color: Colors.grey.shade500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Entries Count Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF10B981).withOpacity(0.1),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(12),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.check_circle,
                color: const Color(0xFF10B981),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Found ${entries.length} entries',
                style: GoogleFonts.lato(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF10B981),
                ),
              ),
            ],
          ),
        ),
        
        // Entries List
     Expanded(
  child: ListView.builder(
    padding: const EdgeInsets.all(16),
    itemCount: entries.length,
    itemBuilder: (context, index) {
      // Additional safety check for index
      if (index < 0 || index >= entries.length) {
        print('=== INVALID INDEX ===');
        print('Index: $index, Entries length: ${entries.length}');
        print('=== END INVALID INDEX ===');
        return Container(); // Return empty container for invalid index
      }
      
      final entry = entries[index];
      
      // Debug print to see the entry structure
      print('=== ENTRY $index ===');
      print('Entry type: ${entry.runtimeType}');
      print('Entry keys: ${entry.keys.toList()}');
      print('Entry data: $entry');
      print('=== END ENTRY $index ===');
      
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Entry Header - Just show submitted date
            if (entry['submissionCreatedDate'] != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Submitted: ${_formatDate(entry['submissionCreatedDate'])}',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF001F54),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            
            // Entry Details
            if (entry['profession'] != null && entry['profession'] is Map) ...[
              _buildEntryDetailRow('Profession Group', (entry['profession'] as Map<String, dynamic>)['GroupName'] ?? 'N/A'),
            ],
            
            // Selected Worker or Independent Controller (only one will be present)
            if (entry['selectedWorkers'] != null && entry['selectedWorkers'] is List && (entry['selectedWorkers'] as List).isNotEmpty) ...[
              _buildEntryDetailRow('Selected Worker', (entry['selectedWorkers'] as List)[0]['name'] ?? 'Unknown'),
            ],
            if (entry['independentController'] != null && entry['independentController'] is Map) ...[
              _buildEntryDetailRow('Independent Controller', (entry['independentController'] as Map<String, dynamic>)['name'] ?? 'N/A'),
            ],
            
            if (entry['controlPlan'] != null) ...[
              _buildEntryDetailRow('Control Plan', entry['controlPlan'].toString()),
            ],
            if (entry['comment'] != null && entry['comment'].toString().isNotEmpty) ...[
              _buildEntryDetailRow('Comment', entry['comment'].toString()),
            ],
            if (entry['date'] != null) ...[
              _buildEntryDetailRow('Date', entry['date'].toString()),
            ],
            if (entry['drawing'] != null && entry['drawing'] is Map) ...[
              _buildEntryDetailRow('Drawing', (entry['drawing'] as Map<String, dynamic>)['name'] ?? 'N/A'),
            ],
            
            // Annotated PDF Images (0 index) - Large preview
            if (entry['annotatedPdfs'] != null && (entry['annotatedPdfs'] as List).isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Annotated PDF Image',
                style: GoogleFonts.lato(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF001F54),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                height: 300, // Large size as requested
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    ApiConfig.getUploadUrl(entry['annotatedPdfs'][0]['filename']),
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey.shade100,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.broken_image,
                              color: Colors.grey.shade400,
                              size: 40,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Failed to load image',
                              style: GoogleFonts.lato(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
            
            // Main Pictures
            if (entry['mainPictures'] != null && (entry['mainPictures'] as List).isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Main Pictures',
                style: GoogleFonts.lato(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF001F54),
                ),
              ),
              const SizedBox(height: 8),
              ...(entry['mainPictures'] as List).asMap().entries.map((entry) {
                final index = entry.key;
                final picture = entry.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Picture ${index + 1}:',
                        style: GoogleFonts.lato(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Filename: ${picture['filename'] ?? 'N/A'}',
                        style: GoogleFonts.lato(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Image preview
                      Container(
                        height: 150,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            ApiConfig.getUploadUrl(picture['filename']),
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Center(
                                child: CircularProgressIndicator(
                                  value: loadingProgress.expectedTotalBytes != null
                                      ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                      : null,
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: Colors.grey.shade100,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.broken_image,
                                      color: Colors.grey.shade400,
                                      size: 40,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Failed to load image',
                                      style: GoogleFonts.lato(
                                        fontSize: 10,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Description: ${picture['description'] ?? 'No description'}',
                        style: GoogleFonts.lato(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ],
            
            // Mark Pictures
            if (entry['markPictures'] != null && (entry['markPictures'] as List).isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Mark Pictures',
                style: GoogleFonts.lato(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF001F54),
                ),
              ),
              const SizedBox(height: 8),
              ...(entry['markPictures'] as List).asMap().entries.map((entry) {
                final index = entry.key;
                final picture = entry.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mark ${index + 1} (Mark #${picture['markNumber'] ?? 'N/A'}):',
                        style: GoogleFonts.lato(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Filename: ${picture['filename'] ?? 'N/A'}',
                        style: GoogleFonts.lato(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Image preview
                      Container(
                        height: 150,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            ApiConfig.getUploadUrl(picture['filename']),
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Center(
                                child: CircularProgressIndicator(
                                  value: loadingProgress.expectedTotalBytes != null
                                      ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                      : null,
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: Colors.grey.shade100,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.broken_image,
                                      color: Colors.grey.shade400,
                                      size: 40,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Failed to load image',
                                      style: GoogleFonts.lato(
                                        fontSize: 10,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Description: ${picture['description'] ?? 'No description'}',
                        style: GoogleFonts.lato(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ],
          ],
        ),
      );
    },
  ),
), ],
    );
  }

  Widget _buildEntryDetailRow(String label, String value) {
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
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: GoogleFonts.lato(
                fontSize: 12,
                color: Colors.grey.shade800),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'N/A';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }
} 