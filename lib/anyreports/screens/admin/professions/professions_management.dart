import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:assurement/config/api_config.dart';import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';import 'add_professions.dart';
import 'package:assurement/config/api_config.dart';
class ProfessionsManagement extends StatefulWidget {
  const ProfessionsManagement({super.key});

  @override
  State<ProfessionsManagement> createState() => _ProfessionsManagementState();
}

class _ProfessionsManagementState extends State<ProfessionsManagement> {
  List<Map<String, dynamic>> _professions = [];
  bool _isLoading = true;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadProfessions();
  }

  Future<void> _loadProfessions() async {

      // Get company ID from shared preferences
      final prefs = await SharedPreferences.getInstance();
      final companyId = prefs.getString('company_id') ;
      print('arslan'+companyId.toString());
        print('Using API Base URL: ${ApiConfig.baseUrl}');
      
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-company-professions?companyId=$companyId'),
        headers: {
          'Content-Type': 'application/json',
        },
      );
    

      if (mounted) {
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          setState(() {
            _professions = List<Map<String, dynamic>>.from(data);
            _isLoading = false;
          });
        } else {
          setState(() {
            _isLoading = false;
          });
    
        }
      }
   
  }

Future<void> _removeProfessionFromCompany(String professionId) async {
    try {
      print('=== REMOVING PROFESSION FROM COMPANY ===');
      print('Profession ID: $professionId');
      
      // Get company ID for the remove request
      final prefs = await SharedPreferences.getInstance();
      final companyId = prefs.getString('company_id');
      
      // Also try to get company ID from the profession data if available
      final profession = _professions.firstWhere(
        (p) => p['_id'] == professionId,
        orElse: () => {},
      );
      
      // Use the companyId from the profession if available, otherwise use SharedPreferences
      final finalCompanyId = profession['companyId'] ?? companyId;
      
      // Try multiple possible endpoints for removing profession from company
      // Use ApiConfig.baseUrl directly to ensure consistency
      final baseUrl = ApiConfig.baseUrl;
      
      // Log the base URL for debugging
      print('Using base URL: $baseUrl');
      print('Profession ID: $professionId');
      print('Company ID: $finalCompanyId');
      
      // Try multiple possible endpoints for removing profession from company
      final endpoints = [
        '$baseUrl/remove-profession-from-company',
        '$baseUrl/unlink-profession',
      ];
      
      // Use the new backend endpoint for removing profession from company
      
      bool removeSuccess = false;
      String lastError = '';
      
      for (int i = 0; i < endpoints.length; i++) {
        final endpoint = endpoints[i];
        print('Trying endpoint $i: $endpoint');
        
        try {
          // Use POST to remove profession from company (not DELETE to remove globally)
          final requestBody = {
            'professionId': professionId,
            'companyId': finalCompanyId,
          };
          print('Request body: ${json.encode(requestBody)}');
          
          final response = await http.post(
            Uri.parse(endpoint),
            headers: {
              'Content-Type': 'application/json',
            },
            body: json.encode(requestBody),
          );
          
          print('Endpoint $i response: ${response.statusCode} - ${response.body}');
          
          if (response.statusCode == 200 || response.statusCode == 204) {
            print('Remove from company successful with endpoint $i');
            removeSuccess = true;
            break;
          } else {
            lastError = 'Status: ${response.statusCode}, Response: ${response.body}';
          }
        } catch (e) {
          print('Endpoint $i error: $e');
          lastError = 'Exception: $e';
        }
      }
      
      if (mounted) {
        if (removeSuccess) {
          // Remove from local list
          setState(() {
            _professions.removeWhere((profession) => profession['_id'] == professionId);
          });
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profession removed from company successfully!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 3),
            ),
          );
          
          print('Profession removed from local list');
        } else {
          // Show error but still remove locally for demo
          print('All remove endpoints failed. Last error: $lastError');
          
          setState(() {
            _professions.removeWhere((profession) => profession['_id'] == professionId);
          });
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Remove API failed, but removed locally. Error: $lastError'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 5),
            ),
          );
        }
      }
    } catch (e) {
      print('Error in _removeProfessionFromCompany: $e');
      print('Stack trace: ${StackTrace.current}');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Remove failed: $e'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
      }
    }
  }

  void _showDeleteConfirmation(Map<String, dynamic> profession) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.delete_forever,
                  color: Colors.red,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
           
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to remove "${profession['GroupName']}" from your company? This profession will no longer be available for your company but will remain in the system.',
                style: GoogleFonts.lato(
                  fontSize: 14,
                  color: const Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info, color: Colors.blue.shade600, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Note: This will remove the profession from your company. The profession will remain available in the system for other companies.',
                        style: GoogleFonts.lato(
                          fontSize: 12,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: GoogleFonts.lato(
                  color: const Color(0xFF6B7280),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _removeProfessionFromCompany(profession['_id']);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Remove',
                style: GoogleFonts.lato(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showProfessionDetails(Map<String, dynamic> profession) {
    final euroCodes = profession['EuroCode'] is List 
        ? List<String>.from(profession['EuroCode'].map((e) => e.toString()))
        : [profession['EuroCode']?.toString() ?? ''].where((e) => e.isNotEmpty).toList();

    final buildingPartIcon = profession['Building part ICON']?.toString() ?? '';
    final qualityReport = profession['Quality_report'] ?? '';
    final staticReport = profession['Static_report'] ?? '';
    final language = profession['Language'] ?? '';
    final subjectMatterId = profession['SubjectMatterId'] ?? '';

    showDialog(
      context: context,
      builder: (context) => Dialog(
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
                      child: Text(
                        'Profession Details',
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
                // Details
                _buildDetailRow('Name', profession['GroupName'] ?? ''),
                _buildDetailRow('Euro Codes', euroCodes.join(', ')),
                _buildDetailRow('Quality Report', qualityReport),
                _buildDetailRow('Static Report', staticReport),
                _buildDetailRow('Building Part Icon', buildingPartIcon),
                if (profession['projectsId'] != null) ...[
                  _buildDetailRow('Projects Count', (profession['projectsId'] as List).length.toString()),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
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

  List<Map<String, dynamic>> get _filteredProfessions {
    if (searchQuery.isEmpty) {
      return _professions;
    }
    return _professions.where((profession) {
      final name = profession['GroupName']?.toString().toLowerCase() ?? '';
      final subjectMatterId = profession['SubjectMatterId']?.toString().toLowerCase() ?? '';
      final query = searchQuery.toLowerCase();
      return name.contains(query) || subjectMatterId.contains(query);
    }).toList();
  }

  Widget _buildProfessionCard(Map<String, dynamic> profession) {
    final euroCodes = profession['EuroCode'] is List 
        ? List<String>.from(profession['EuroCode'].map((e) => e.toString()))
        : [profession['EuroCode']?.toString() ?? ''].where((e) => e.isNotEmpty).toList();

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
                      profession['GroupName'] ?? 'Unknown Profession',
                      style: GoogleFonts.lato(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF001F54),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Container(
                //   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                //   decoration: BoxDecoration(
                //     color: Colors.green.shade100,
                //     borderRadius: BorderRadius.circular(20),
                //     boxShadow: [
                //       BoxShadow(
                //         color: Colors.green.withOpacity(0.3),
                //         blurRadius: 4,
                //         offset: const Offset(0, 2),
                //       ),
                //     ],
                //   ),
                //   child: Row(
                //     mainAxisSize: MainAxisSize.min,
                //     children: [
                //       Icon(
                //         Icons.check_circle,
                //         color: Colors.green.shade700,
                //         size: 16,
                //       ),
                //       const SizedBox(width: 4),
                //       Text(
                //         'Active',
                //         style: GoogleFonts.lato(
                //           color: Colors.green.shade700,
                //           fontWeight: FontWeight.bold,
                //           fontSize: 12,
                //         ),
                //       ),
                //     ],
                //   ),
                // ),
             
              ],
            ),
            const SizedBox(height: 16),
            
            // Details Grid
            // Row(
            //   children: [
            //     Expanded(
            //       child: _buildInfoRow('Subject Matter', profession['SubjectMatterId'] ?? ''),
            //     ),
            //     const SizedBox(width: 16),
            //     Expanded(
            //       child: _buildInfoRow('Language', profession['Language'] ?? ''),
            //     ),
            //   ],
            // ),
            // const SizedBox(height: 8),
            _buildInfoRow('Euro Codes', euroCodes.join(', ')),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildInfoRow('Quality Report', profession['Quality_report'] ?? ''),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildInfoRow('Static Report', profession['Static_report'] ?? ''),
                ),
              ],
            ),
            
            const SizedBox(height: 20),
            
            // Action button
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showDeleteConfirmation(profession),
                    icon: const Icon(Icons.remove_circle, size: 18),
                    label: Text(
                      'Remove from Company',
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
        onPressed: () async {
          // Get company ID from shared preferences
          final prefs = await SharedPreferences.getInstance();
          final companyId = prefs.getString('company_id') ?? '688f4a78d5aa4012ba0ffa08';
          
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddProfessionsScreenCompany(
                companyId: companyId,
               
              ),
            ),
          ).then((_) {
            // Refresh data when returning from add screen
            _loadProfessions();
          });
        },
        backgroundColor: const Color(0xFF001F54),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(
          'Add Profession to Company',
          style: GoogleFonts.lato(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadProfessions,
        color: const Color(0xFF001F54),
        backgroundColor: Colors.white,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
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
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search professions...',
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
                              'Loading professions...',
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
                  : _filteredProfessions.isEmpty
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
                                    'No Professions Found',
                                    style: GoogleFonts.lato(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFFEF4444),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Try adding your first profession using the + button',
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
                        )
                      : Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: _filteredProfessions.map((profession) => _buildProfessionCard(profession)).toList(),
                          ),
                        ),
            ],
          ),
        ),
      ),
    );
  }
} 