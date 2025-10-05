import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:assurement/config/api_config.dart';import 'package:url_launcher/url_launcher.dart';
import 'package:assurement/config/api_config.dart';
String get BASE_URL => ApiConfig.baseUrl;

class KSReportPopup extends StatefulWidget {
  const KSReportPopup({super.key});

  @override
  State<KSReportPopup> createState() => _KSReportPopupState();
}

class _KSReportPopupState extends State<KSReportPopup> {
  List<Map<String, dynamic>> professions = [];
  Map<String, dynamic>? selectedProfession;
  bool isLoading = true;
  bool isGenerating = false;
  String? projectId;
  String? companyId;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
        companyId = prefs.getString('companyId');
      });

      if (projectId != null && companyId != null) {
        await _fetchProfessions();
      } else {
        setState(() {
          errorMessage = 'Project ID or Company ID not found';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to load data: $e';
        isLoading = false;
      });
    }
  }

  Future<void> _fetchProfessions() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-company-professions?companyId=$companyId&projectId=$projectId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          professions = data.cast<Map<String, dynamic>>();
          isLoading = false;
        });
      } else {
        throw Exception('Failed to fetch professions: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Failed to fetch professions: $e';
        isLoading = false;
      });
    }
  }

  Future<void> _generatePDFReport() async {
    if (selectedProfession == null) {
      _showSnackBar('Please select a profession first', Colors.red);
      return;
    }

    setState(() {
      isGenerating = true;
    });

    try {
      final professionId = selectedProfession!['_id'];
      final url = '${ApiConfig.baseUrl}/api/generate-pdf-report/$companyId/$projectId/$professionId';
      
      print('Generating PDF report from: $url');
      
      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        
        if (responseData['pdfUrl'] != null) {
          final pdfUrl = responseData['pdfUrl'];
          _showSnackBar('PDF generated successfully!', Colors.green);
          
          // Open PDF in browser or download
          if (await canLaunchUrl(Uri.parse(pdfUrl))) {
            await launchUrl(Uri.parse(pdfUrl), mode: LaunchMode.externalApplication);
          } else {
            _showSnackBar('PDF generated but could not open automatically', Colors.orange);
          }
          
          Navigator.pop(context);
        } else {
          throw Exception('No PDF URL in response');
        }
      } else {
        throw Exception('Failed to generate PDF: ${response.statusCode}');
      }
    } catch (e) {
      _showSnackBar('Failed to generate PDF: $e', Colors.red);
    } finally {
      setState(() {
        isGenerating = false;
      });
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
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
          mainAxisSize: MainAxisSize.min,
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
                      Icons.picture_as_pdf,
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
                          'KS Report Generator',
                          style: GoogleFonts.lato(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Generate PDF report for selected profession',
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

            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isLoading)
                      Center(
                        child: Column(
                          children: [
                            const CircularProgressIndicator(
                              color: Color(0xFF001F54),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Loading professions...',
                              style: GoogleFonts.lato(
                                color: const Color(0xFF6B7280),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (errorMessage != null)
                      Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 48,
                              color: Colors.red[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Error',
                              style: GoogleFonts.lato(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.red[700],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              errorMessage!,
                              style: GoogleFonts.lato(
                                color: const Color(0xFF6B7280),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _loadData,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF001F54),
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      Text(
                        'Select Profession',
                        style: GoogleFonts.lato(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF374151),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Choose a profession to generate the KS report',
                        style: GoogleFonts.lato(
                          color: const Color(0xFF6B7280),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Profession Dropdown
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: DropdownButtonFormField<Map<String, dynamic>>(
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Profession',
                            labelStyle: GoogleFonts.lato(
                              color: const Color(0xFF6B7280),
                              fontWeight: FontWeight.w500,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(16),
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                          ),
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF374151),
                          ),
                          value: selectedProfession,
                          items: professions.map((profession) {
                            return DropdownMenuItem<Map<String, dynamic>>(
                              value: profession,
                              child: Text(
                                profession['GroupName'] ?? 'Unknown Profession',
                                style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              selectedProfession = value;
                            });
                          },
                          validator: (value) {
                            if (value == null) return 'Please select a profession';
                            return null;
                          },
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Project Info
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F9FF),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Report Details',
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0EA5E9),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildInfoRow('Project ID', projectId ?? 'Not available'),
                            _buildInfoRow('Company ID', companyId ?? 'Not available'),
                            if (selectedProfession != null)
                              _buildInfoRow('Profession', selectedProfession!['GroupName'] ?? 'Unknown'),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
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
                  top: BorderSide(color: Colors.grey[200]!),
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
                        'Cancel',
                        style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: (selectedProfession != null && !isGenerating) ? _generatePDFReport : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF001F54),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: isGenerating
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Generating...',
                                  style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                                ),
                              ],
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.picture_as_pdf, size: 16),
                                const SizedBox(width: 8),
                                Text(
                                  'Generate PDF',
                                  style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                                ),
                              ],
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

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: GoogleFonts.lato(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF6B7280),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.lato(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF374151),
              ),
            ),
          ),
        ],
      ),
    );
  }
} 