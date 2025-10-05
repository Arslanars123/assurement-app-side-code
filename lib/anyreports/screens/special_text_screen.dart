import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';

class SpecialTextScreen extends StatefulWidget {
  const SpecialTextScreen({super.key});

  @override
  State<SpecialTextScreen> createState() => _SpecialTextScreenState();
}

class _SpecialTextScreenState extends State<SpecialTextScreen> {
  String? _existingText;
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _projectId;
  final TextEditingController _textController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _textController.addListener(_onTextChanged);
    _loadProjectAndCompanyIds();
  }

  void _onTextChanged() {
    setState(() {
      // This will trigger a rebuild to update the save button state
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _loadProjectAndCompanyIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Try multiple possible keys for project ID (same pattern as other screens)
      _projectId = prefs.getString('current_project_id') ?? 
                   prefs.getString('projectId') ?? 
                   prefs.getString('project_id');
      
      print('=== SPECIAL TEXT DEBUG ===');
      print('Available keys: ${prefs.getKeys()}');
      print('current_project_id: ${prefs.getString('current_project_id')}');
      print('projectId: ${prefs.getString('projectId')}');
      print('project_id: ${prefs.getString('project_id')}');
      print('Final Project ID: $_projectId');
      print('==========================');
      
      if (_projectId != null && _projectId!.isNotEmpty) {
        await _fetchSpecialText();
      } else {
        setState(() {
          _isLoading = false;
        });
        _showSnackBar('Project ID not found. Please select a project first.', isError: true);
      }
    } catch (e) {
      print('Error loading project ID: $e');
      setState(() {
        _isLoading = false;
      });
      _showSnackBar('Error loading project information', isError: true);
    }
  }

  Future<void> _fetchSpecialText() async {
    if (_projectId == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-project-special-text?projectId=$_projectId'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          setState(() {
            _existingText = data['data']['specialText'];
            _textController.text = _existingText ?? '';
          });
        } else {
          setState(() {
            _existingText = null;
            _textController.text = '';
          });
        }
      }
    } catch (error) {
      print('Error fetching special text: $error');
      _showSnackBar('Error loading special text', isError: true);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveSpecialText() async {
    print('=== SAVE SPECIAL TEXT DEBUG ===');
    print('Project ID: $_projectId');
    print('Text: ${_textController.text.trim()}');
    print('===============================');
    
    if (_projectId == null) {
      _showSnackBar('Project ID not found. Please select a project first.', isError: true);
      return;
    }

    final text = _textController.text.trim();
    if (text.isEmpty) {
      _showSnackBar('Please enter some text before saving', isError: true);
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final requestBody = {
        'projectId': _projectId,
        'specialText': text,
      };
      
      print('=== API REQUEST DEBUG ===');
      print('URL: ${ApiConfig.baseUrl}/save-project-special-text');
      print('Request Body: $requestBody');
      print('========================');
      
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/save-project-special-text'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(requestBody),
      );
      
      print('=== API RESPONSE DEBUG ===');
      print('Status Code: ${response.statusCode}');
      print('Response Body: ${response.body}');
      print('==========================');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        _showSnackBar(data['message'] ?? 'Special text saved successfully');
        setState(() {
          _existingText = text;
        });
        Navigator.pop(context); // Close the dialog
        await _fetchSpecialText(); // Refresh the data
      } else {
        final errorData = jsonDecode(response.body);
        _showSnackBar(errorData['error'] ?? 'Failed to save special text', isError: true);
      }
    } catch (error) {
      print('Error saving special text: $error');
      _showSnackBar('An error occurred while saving special text', isError: true);
    } finally {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  Future<void> _deleteSpecialText() async {
    if (_projectId == null || _existingText == null) return;

    final confirmed = await _showConfirmDialog(
      'Delete Special Text',
      'Are you sure you want to delete the special text? This action cannot be undone.',
    );

    if (!confirmed) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/delete-project-special-text?projectId=$_projectId'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        _showSnackBar('Special text deleted successfully');
        setState(() {
          _existingText = null;
          _textController.text = '';
        });
      } else {
        final errorData = jsonDecode(response.body);
        _showSnackBar(errorData['error'] ?? 'Failed to delete special text', isError: true);
      }
    } catch (error) {
      print('Error deleting special text: $error');
      _showSnackBar('An error occurred while deleting special text', isError: true);
    } finally {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  void _showEditDialog() {
    _textController.text = _existingText ?? '';
    _showTextDialog(isEdit: true);
  }

  void _showAddDialog() {
    _textController.text = '';
    _showTextDialog(isEdit: false);
  }

  void _showTextDialog({required bool isEdit}) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                isEdit ? 'Edit Special Text' : 'Add Special Text',
                style: GoogleFonts.lato(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF001F54),
                ),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Special Text *',
                      style: GoogleFonts.lato(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF374151),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _textController,
                      maxLines: 8,
                      onChanged: (value) {
                        setDialogState(() {
                          // This will update the dialog's state when text changes
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Enter special text for this project...',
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
                      enabled: !_isSubmitting,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Enter any special notes, instructions, or additional information for this project.',
                      style: GoogleFonts.lato(
                        fontSize: 12,
                        color: const Color(0xFF6B7280),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.lato(
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: _isSubmitting || _textController.text.trim().isEmpty
                      ? null
                      : _saveSpecialText,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF001F54),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isSubmitting
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          isEdit ? 'Update' : 'Save',
                          style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<bool> _showConfirmDialog(String title, String message) async {
    return await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            title,
            style: GoogleFonts.lato(
              fontWeight: FontWeight.bold,
              color: const Color(0xFF001F54),
            ),
          ),
          content: Text(
            message,
            style: GoogleFonts.lato(
              fontSize: 14,
              color: const Color(0xFF374151),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                'Cancel',
                style: GoogleFonts.lato(
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF6B7280),
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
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
    ) ?? false;
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.lato(
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
     body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF001F54)),
              ),
            )
          : RefreshIndicator(
              onRefresh: _fetchSpecialText,
              color: const Color(0xFF001F54),
              backgroundColor: Colors.white,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Card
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
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF001F54).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.text_fields,
                                  color: Color(0xFF001F54),
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Project Special Text',
                                  style: GoogleFonts.lato(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF1F2937),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Content Card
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
                      child: _existingText != null
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Current Special Text:',
                                  style: GoogleFonts.lato(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF374151),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFFE5E7EB)),
                                  ),
                                  child: Text(
                                    _existingText!,
                                    style: GoogleFonts.lato(
                                      fontSize: 14,
                                      color: const Color(0xFF374151),
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: _isSubmitting ? null : _showEditDialog,
                                        icon: const Icon(Icons.edit, size: 16),
                                        label: Text(
                                          'Edit',
                                          style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: const Color(0xFF001F54),
                                          side: const BorderSide(color: Color(0xFF001F54)),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: _isSubmitting ? null : _deleteSpecialText,
                                        icon: const Icon(Icons.delete, size: 16),
                                        label: Text(
                                          'Delete',
                                          style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Colors.red,
                                          side: const BorderSide(color: Colors.red),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            )
                          : Column(
                              children: [
                                Icon(
                                  Icons.text_fields_outlined,
                                  size: 64,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No Special Text Added',
                                  style: GoogleFonts.lato(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Click "Add Special Text" to add special text for this project.',
                                  style: GoogleFonts.lato(
                                    fontSize: 14,
                                    color: Colors.grey[500],
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
