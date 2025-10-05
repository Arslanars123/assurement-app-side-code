import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';
class BasicDetailsScreen extends StatefulWidget {
  const BasicDetailsScreen({super.key});

  @override
  State<BasicDetailsScreen> createState() => _BasicDetailsScreenState();
}

class _BasicDetailsScreenState extends State<BasicDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _postCodeController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _caseNoController = TextEditingController();
  bool isSubmitting = false;
  String? companyId;
  Map<String, String> selectedDates = {};
  bool qualityAssuranceReport = false;
  bool staticReport = false;


  @override
  void initState() {
    super.initState();
    _loadCompanyId();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _postCodeController.dispose();
    _cityController.dispose();
    _caseNoController.dispose();
    super.dispose();
  }

  Future<void> _loadCompanyId() async {
    try {
      // Try to get company ID from shared preferences using the correct key
      final prefs = await SharedPreferences.getInstance();
      final savedCompanyId = prefs.getString('company_id');

      
            setState(() {
        companyId = savedCompanyId ?? '6818f8963183bce6ec70c141';
      });
      print('Loaded Company ID: $companyId'); // Debug print
    } catch (e) {
      setState(() {
        companyId = '6818f8963183bce6ec70c141'; // Fallback company ID
      });
      print('Error loading company ID, using fallback: $companyId'); // Debug print
    }
  }

  Future<void> _selectDate(BuildContext context, String fieldName) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        selectedDates[fieldName] = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  void _handleNext() {
    if (_formKey.currentState!.validate()) {
      // Just navigate back for now
      Navigator.of(context).pop();
    }
  }

  Future<void> _createProject() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Additional validation for required fields
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Project name is required'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (companyId == null || companyId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Company ID is required. Please log in again.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      // Create the project data according to API structure - making optional fields empty
      final projectData = {
        'basicDetails': {
          'name': _nameController.text,
          'address': _addressController.text,
          'postCode': _postCodeController.text,
          'city': _cityController.text,
          'case_no': _caseNoController.text,
          'startDate': selectedDates['startDate'] ?? '',
          'projectDeadLine': selectedDates['projectDeadLine'] ?? '',
          'govtDocDeadLine': selectedDates['govtDocDeadLine'] ?? '',
          'functionalTestDeadLine': selectedDates['functionalTestDeadLine'] ?? '',
          'qualityAssuranceReport': qualityAssuranceReport,
          'staticReport': staticReport,
        },
        'professions': [],
        'addUsers': [],
        // Optional fields - can be added later
        'addDrawing': {'name': '', 'description': '', 'pictures': []}, // Will be added later if needed
        'plan': {'name': '', 'description': '', 'pictures': []}, // Will be added later if needed  
        'certificateSchema': {'startDate': '', 'item': '', 'level': ''}, // Will be added later if needed
        'companyId': companyId,
      };
      
      print('Creating project with Company ID: ${projectData['companyId']}'); // Debug print

      print('Sending project data: ${jsonEncode(projectData)}'); // Debug print
      
      // Make HTTP request to create project
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/add-project'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(projectData),
      );

      print('Response status: ${response.statusCode}'); // Debug print
      print('Response body: ${response.body}'); // Debug print

      if (response.statusCode == 201 || response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Project created successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      } else {
        throw Exception('Failed to create project: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error creating project: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Create Project',
          style: GoogleFonts.lato(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF001F54),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          // Refresh functionality if needed
        },
        color: const Color(0xFF001F54),
        backgroundColor: Colors.white,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              // Header Section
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
                            Icons.add_business,
                            color: Color(0xFF001F54),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Basic Project Details',
                            style: GoogleFonts.lato(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1F2937),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Enter the basic information for your new project',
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
                          Icon(
                            Icons.info_outline,
                            color: Colors.blue.shade700,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Drawing, Plan, and Certificate sections can be added later',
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
                ),
              ),
              // Form Section
              Container(
                margin: const EdgeInsets.all(16),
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
                child: Form(
                  key: _formKey,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Project Name
                        _buildTextField(
                          controller: _nameController,
                          label: 'Project Name',
                          hint: 'Enter project name',
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Project name is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        
                        // Address
                        _buildTextField(
                          controller: _addressController,
                          label: 'Address',
                          hint: 'Enter project address',
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Address is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        
                        // Post Code and City Row
                        Row(
                          children: [
                            Expanded(
                              child: _buildTextField(
                                controller: _postCodeController,
                                label: 'Post Code',
                                hint: 'Enter post code',
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Post code is required';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: _buildTextField(
                                controller: _cityController,
                                label: 'City',
                                hint: 'Enter city',
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'City is required';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        
                        // Start Date
                        _buildDateField(
                          label: 'Start Date',
                          value: selectedDates['startDate'],
                          onTap: () => _selectDate(context, 'startDate'),
                        ),
                        const SizedBox(height: 20),
                        
                        // Project Deadline
                        _buildDateField(
                          label: 'Project Deadline',
                          value: selectedDates['projectDeadLine'],
                          onTap: () => _selectDate(context, 'projectDeadLine'),
                        ),
                        const SizedBox(height: 20),
                        
                        // Government Document Deadline
                        _buildDateField(
                          label: 'Government Document Deadline',
                          value: selectedDates['govtDocDeadLine'],
                          onTap: () => _selectDate(context, 'govtDocDeadLine'),
                        ),
                        const SizedBox(height: 20),
                        
                        // Functional Test Deadline
                        _buildDateField(
                          label: 'Functional Test Deadline',
                          value: selectedDates['functionalTestDeadLine'],
                          onTap: () => _selectDate(context, 'functionalTestDeadLine'),
                        ),
                        const SizedBox(height: 20),
                        
                        // Report Type Checkboxes
                        _buildCheckboxSection(),
                        const SizedBox(height: 20),
                        
                        // Case Number
                        _buildTextField(
                          controller: _caseNoController,
                          label: 'Case Number',
                          hint: 'Enter case number',
                        ),
                        const SizedBox(height: 40),
                        
                        // Action Buttons
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _handleNext,
                                icon: const Icon(Icons.cancel, size: 18),
                                label: Text(
                                  'Cancel',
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
                                onPressed: isSubmitting ? null : _createProject,
                                icon: isSubmitting 
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : const Icon(Icons.add_business, size: 18),
                                label: Text(
                                  isSubmitting ? 'Creating...' : 'Create Project',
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
                            ),
                          ],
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

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.lato(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF374151),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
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
          style: GoogleFonts.lato(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF374151),
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildDateField({
    required String label,
    required String? value,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.lato(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF374151),
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE5E7EB)),
              borderRadius: BorderRadius.circular(12),
              color: const Color(0xFFF8FAFC),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_today, color: const Color(0xFF6B7280)),
                const SizedBox(width: 12),
                Text(
                  value?.isNotEmpty == true ? value! : 'Select date',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: value?.isNotEmpty == true 
                        ? const Color(0xFF374151) 
                        : const Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCheckboxSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Report Types',
          style: GoogleFonts.lato(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF374151),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: CheckboxListTile(
                title: Text(
                  'Quality Assurance Report',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF374151),
                  ),
                ),
                value: qualityAssuranceReport,
                onChanged: (bool? value) {
                  setState(() {
                    qualityAssuranceReport = value ?? false;
                  });
                },
                activeColor: const Color(0xFF001F54),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ),
            Expanded(
              child: CheckboxListTile(
                title: Text(
                  'Static Report',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF374151),
                  ),
                ),
                value: staticReport,
                onChanged: (bool? value) {
                  setState(() {
                    staticReport = value ?? false;
                  });
                },
                activeColor: const Color(0xFF001F54),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ),
          ],
        ),
      ],
    );
  }
} 