import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';import 'package:intl/intl.dart';
import 'package:assurement/config/api_config.dart';





class AddCertificateSchemeScreen extends StatefulWidget {
  const AddCertificateSchemeScreen({super.key});

  @override
  State<AddCertificateSchemeScreen> createState() => _AddCertificateSchemeScreenState();
}

class _AddCertificateSchemeScreenState extends State<AddCertificateSchemeScreen> {
  final _formKey = GlobalKey<FormState>();
  
  bool isSubmitting = false;
  bool isLoading = true;

  // IDs from SharedPreferences
  String? projectId;
  String? companyId;
  String? userId;
  String? currentProjectName;

  // Form data
  String? selectedItemId;
  String? selectedLevelId;
  DateTime? selectedStartDate;

  // Available items and levels
  List<Map<String, dynamic>> availableItems = [];
  List<Map<String, dynamic>> availableLevels = [];

  @override
  void initState() {
    super.initState();
    _initializeIds();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _initializeIds() async {
    final prefs = await SharedPreferences.getInstance();
    final loadedCompanyId = prefs.getString('companyId');
    final loadedProjectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
    final loadedUserId = prefs.getString('userId');
    final loadedProjectName = prefs.getString('current_project_name');
    
    print('=== Add Certificate Scheme - Loading IDs ===');
    print('Company ID: $loadedCompanyId');
    print('Project ID: $loadedProjectId');
    print('User ID: $loadedUserId');
    print('Project Name: $loadedProjectName');
    print('=== End Loading IDs ===');
    
    setState(() {
      companyId = loadedCompanyId;
      projectId = loadedProjectId;
      userId = loadedUserId;
      currentProjectName = loadedProjectName;
    });
    
    if (companyId != null && projectId != null) {
      await _loadAvailableItemsAndLevels();
      setState(() {
        isLoading = false;
      });
    } else {
      setState(() {
        isLoading = false;
      });
      _showErrorSnackBar('Project ID or Company ID not found in preferences');
    }
  }

  Future<void> _loadAvailableItemsAndLevels() async {
    try {
      // Load available items
      final itemsResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-items?companyId=$companyId'),
      );

      if (itemsResponse.statusCode == 200) {
        final List<dynamic> itemsData = json.decode(itemsResponse.body);
        setState(() {
          availableItems = itemsData.map((item) => Map<String, dynamic>.from(item)).toList();
        });
      }

      // Load available levels
      final levelsResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-levels?companyId=$companyId'),
      );

      if (levelsResponse.statusCode == 200) {
        final List<dynamic> levelsData = json.decode(levelsResponse.body);
        setState(() {
          availableLevels = levelsData.map((level) => Map<String, dynamic>.from(level)).toList();
        });
      }
    } catch (e) {
      print('Error loading items and levels: $e');
      _showErrorSnackBar('Failed to load available items and levels');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedStartDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        selectedStartDate = picked;
      });
    }
  }





    Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    
    // Validate required fields
    if (selectedItemId == null || selectedLevelId == null || selectedStartDate == null) {
      _showErrorSnackBar('Please fill in all required fields');
      return;
    }

    if (companyId == null || projectId == null) {
      _showErrorSnackBar('Company ID or Project ID not found');
      return;
    }

    setState(() => isSubmitting = true);

    try {
      final requestBody = {
        'item': selectedItemId,
        'level': selectedLevelId,
        'startDate': selectedStartDate!.toIso8601String(),
        'companyId': companyId,
        'projectsId': [projectId],
      };
      
      print('=== Submitting Certificate Scheme ===');
      print('Request URL: ${ApiConfig.baseUrl}/store-scheme');
      print('Request Body: ${json.encode(requestBody)}');
      print('Selected Item ID: $selectedItemId');
      print('Selected Level ID: $selectedLevelId');
      print('Start Date: ${selectedStartDate!.toIso8601String()}');
      print('Company ID: $companyId');
      print('Project ID: $projectId');
      print('=== End Request Details ===');
      
      // Use the same endpoint as dashboard
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/store-scheme'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode(requestBody),
      );
      
      print('Response Status: ${response.statusCode}');
      print('Response Body: ${response.body}');
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        print('Certificate scheme added successfully!');
        print('Response data: ${response.body}');
        _showSuccessSnackBar('Certificate scheme added successfully!');
        Navigator.of(context).pop(true); // Return true to indicate success
      } else {
        print('Error response: ${response.body}');
        _showErrorSnackBar('Failed to add certificate scheme (${response.statusCode})');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to add certificate scheme: $e');
      print('Error submitting form: $e');
    } finally {
      setState(() => isSubmitting = false);
    }
  }

  Widget _buildDropdownField({
    required String label,
    required String? value,
    required List<Map<String, dynamic>> items,
    required Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.lato(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF001F54),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE5E7EB)),
            borderRadius: BorderRadius.circular(12),
            color: Colors.white,
          ),
          child: DropdownButton<String>(
            value: value?.isNotEmpty == true ? value : null,
            isExpanded: true,
            underline: Container(),
            hint: Text(
              'Select ${label.toLowerCase().replaceAll('select ', '')}',
              style: GoogleFonts.lato(color: Colors.grey.shade600),
            ),
            items: [
              DropdownMenuItem<String>(
                value: null,
                child: Text(
                  'Select ${label.toLowerCase().replaceAll('select ', '')}',
                  style: GoogleFonts.lato(color: Colors.grey.shade600),
                ),
              ),
              ...items.map((item) {
                final itemId = item['_id'] ?? item['id'] ?? '';
                final itemName = item['name'] ?? item['title'] ?? 'Unknown';
                return DropdownMenuItem<String>(
                  value: itemId,
                  child: Text(
                    itemName,
                    style: GoogleFonts.lato(),
                  ),
                );
              }),
            ],
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Start Date',
          style: GoogleFonts.lato(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF001F54),
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _selectDate,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE5E7EB)),
              borderRadius: BorderRadius.circular(12),
              color: Colors.white,
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_today, color: const Color(0xFF1E40AF)),
                const SizedBox(width: 12),
                Text(
                  selectedStartDate != null 
                    ? DateFormat('dd/MM/yyyy').format(selectedStartDate!)
                    : 'Select start date',
                  style: GoogleFonts.lato(
                    color: selectedStartDate != null ? const Color(0xFF374151) : Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Add Certificate Scheme',
          style: GoogleFonts.lato(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF1E40AF),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: [
          if (isLoading)
            Container(
              color: Colors.white,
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
                        color: Color(0xFF1E40AF),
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
          else
            SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Section
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E40AF),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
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
                                Icons.verified,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Add Certificate Scheme',
                                    style: GoogleFonts.lato(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Configure certificate scheme for your project',
                                    style: GoogleFonts.lato(
                                      fontSize: 14,
                                      color: Colors.white.withOpacity(0.8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Form Fields Section
                      Container(
                        width: double.infinity,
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
                            // Start Date
                            _buildDateField(),
                            const SizedBox(height: 20),

                            // Item Dropdown
                            _buildDropdownField(
                              label: 'Select Item',
                              value: selectedItemId,
                              items: availableItems,
                              onChanged: (String? value) {
                                setState(() {
                                  selectedItemId = value;
                                });
                              },
                            ),
                            const SizedBox(height: 20),

                            // Level Dropdown
                            _buildDropdownField(
                              label: 'Select Level',
                              value: selectedLevelId,
                              items: availableLevels,
                              onChanged: (String? value) {
                                setState(() {
                                  selectedLevelId = value;
                                });
                              },
                            ),
                            const SizedBox(height: 20),


                          ],
                        ),
                      ),
                      const SizedBox(height: 24),



                      // Submit Button
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        child: Center(
                          child: SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: (isSubmitting || selectedItemId == null || selectedLevelId == null || selectedStartDate == null) ? null : _submitForm,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1E40AF),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 2,
                              ),
                              child: isSubmitting
                                  ? Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          'Submitting...',
                                          style: GoogleFonts.lato(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Text(
                                      'Add Certificate Scheme',
                                      style: GoogleFonts.lato(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
} 