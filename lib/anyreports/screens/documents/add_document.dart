import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:assurement/config/api_config.dart';

/*
 * BACKEND FIELD REQUIREMENTS (from consback-main 3/index.js):
 * 
 * Required fields:
 * - companyId: string (required)
 * - projectsId: string (required) - NOT projectId
 * - category: string (required)
 * 
 * Optional fields:
 * - description: string (optional)
 * 
 * File field:
 * - documents: File[] (required) - NOT file, files, or upload
 * 
 * Backend expects exactly these field names to avoid MulterError: Unexpected field
 */
class DocumentFile {
  final File file;
  final String originalName;
  final String? description;
  final String category;
  final DateTime uploadedAt;

  DocumentFile({
    required this.file,
    required this.originalName,
    this.description,
    required this.category,
    required this.uploadedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'originalName': originalName,
      'description': description,
      'category': category,
      'uploadedAt': uploadedAt.toIso8601String(),
    };
  }
}



class AddDocumentScreen extends StatefulWidget {
  const AddDocumentScreen({super.key});

  @override
  State<AddDocumentScreen> createState() => _AddDocumentScreenState();
}

class _AddDocumentScreenState extends State<AddDocumentScreen> {
  final _formKey = GlobalKey<FormState>();
  
  bool isSubmitting = false;
  bool isLoading = true;

  // IDs from SharedPreferences
  String? projectId;
  String? companyId;
  String? userId;
  String? currentProjectName;

  // Form data - Documents
  List<DocumentFile> directDocuments = [];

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
    try {
      final prefs = await SharedPreferences.getInstance();
      
      print('=== INITIALIZING DOCUMENT SCREEN ===');
      print('Available keys in SharedPreferences: ${prefs.getKeys()}');
      
      final companyIdFromPrefs = prefs.getString('companyId');
      final projectIdFromPrefs = prefs.getString('current_project_id') ?? prefs.getString('projectId');
      final userIdFromPrefs = prefs.getString('userId');
      final currentProjectNameFromPrefs = prefs.getString('current_project_name');
      
      print('Company ID from prefs: $companyIdFromPrefs');
      print('Project ID from prefs: $projectIdFromPrefs');
      print('User ID from prefs: $userIdFromPrefs');
      print('Project Name from prefs: $currentProjectNameFromPrefs');
      
      setState(() {
        companyId = companyIdFromPrefs;
        projectId = projectIdFromPrefs;
        userId = userIdFromPrefs;
        currentProjectName = currentProjectNameFromPrefs;
      });
      
      if (companyId != null && projectId != null) {
        print('✅ All required IDs found');
        setState(() {
          isLoading = false;
        });
      } else {
        print('❌ Missing required IDs');
        print('Company ID is null: ${companyId == null}');
        print('Project ID is null: ${projectId == null}');
        
        setState(() {
          isLoading = false;
        });
        
        // Show more specific error message
        if (companyId == null && projectId == null) {
          _showErrorSnackBar('Company ID and Project ID not found. Please select a project first.');
        } else if (companyId == null) {
          _showErrorSnackBar('Company ID not found. Please log in again.');
        } else {
          _showErrorSnackBar('Project ID not found. Please select a project first.');
        }
      }
    } catch (e) {
      print('Error initializing IDs: $e');
      setState(() {
        isLoading = false;
      });
      _showErrorSnackBar('Failed to initialize: $e');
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

  void _showDebugInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Debug Information', style: GoogleFonts.lato(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Company ID: ${companyId ?? "NULL"}'),
            Text('Project ID: ${projectId ?? "NULL"}'),
            Text('User ID: ${userId ?? "NULL"}'),
            Text('Project Name: ${currentProjectName ?? "NULL"}'),
            Text('Documents Count: ${directDocuments.length}'),
            const SizedBox(height: 16),
            Text('Available SharedPreferences keys:'),
            FutureBuilder<SharedPreferences>(
              future: SharedPreferences.getInstance(),
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  final keys = snapshot.data!.getKeys().toList();
                  return Text(keys.join(', '));
                }
                return const Text('Loading...');
              },
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _testApiEndpoint,
              child: Text('Test API Endpoint'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _testMinimalUpload,
              child: Text('Test Minimal Upload'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _testCommonMulterFields,
              child: Text('Test Common Multer Fields'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _testApiEndpoint() async {
    try {
      print('=== TESTING API ENDPOINT ===');
      final url = ApiConfig.getStoreDocumentsEndpoint();
      print('Testing URL: $url');
      
      // Test with a simple GET request to see if endpoint exists
      final response = await http.get(
        Uri.parse(url),
        headers: {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 10));
      
      print('Test response status: ${response.statusCode}');
      print('Test response body: ${response.body}');
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('API Test: ${response.statusCode} - ${response.body}'),
          backgroundColor: response.statusCode == 200 ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      print('API test error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('API Test Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _testMinimalUpload() async {
    try {
      print('=== TESTING MINIMAL UPLOAD ===');
      
      // Test with absolute minimal fields to see what's required
      final request = http.MultipartRequest('POST', Uri.parse(ApiConfig.getStoreDocumentsEndpoint()));
      
      // Only essential fields - EXACTLY as backend expects
      request.fields['companyId'] = companyId!;
      request.fields['projectsId'] = projectId!; // Backend expects 'projectsId'
      request.fields['category'] = 'drawings'; // Required field
      
      print('Minimal fields: ${request.fields}');
      
      // Add just one file with 'documents' field name (as backend expects)
      if (directDocuments.isNotEmpty) {
        final document = directDocuments.first;
        if (document.file.existsSync()) {
          final multipartFile = await http.MultipartFile.fromPath(
            'documents', // Backend expects 'documents'
            document.file.path,
          );
          request.files.add(multipartFile);
          print('Added minimal file: ${document.file.path}');
        }
      }
      
      final response = await request.send().timeout(const Duration(seconds: 30));
      final responseString = await response.stream.bytesToString();
      
      print('Minimal upload response status: ${response.statusCode}');
      print('Minimal upload response body: $responseString');
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Minimal Test: ${response.statusCode} - ${responseString}'),
          backgroundColor: response.statusCode == 200 ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      print('Minimal upload test error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Minimal Test Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _testCommonMulterFields() async {
    try {
      print('=== TESTING COMMON MULTER FIELDS ===');
      
      // Test with the most common Multer field names - but prioritize 'documents'
      final commonFieldNames = ['documents', 'file', 'files', 'upload', 'document'];
      
      for (String fieldName in commonFieldNames) {
        print('Testing field name: $fieldName');
        
        final request = http.MultipartRequest('POST', Uri.parse(ApiConfig.getStoreDocumentsEndpoint()));
        
        // Minimal fields - EXACTLY as backend expects
        request.fields['companyId'] = companyId!;
        request.fields['projectsId'] = projectId!; // Backend expects 'projectsId'
        request.fields['category'] = 'drawings'; // Required field
        
        // Add one file with current field name
        if (directDocuments.isNotEmpty) {
          final document = directDocuments.first;
          if (document.file.existsSync()) {
            final multipartFile = await http.MultipartFile.fromPath(
              fieldName,
              document.file.path,
            );
            request.files.add(multipartFile);
            print('Added file with field name: $fieldName');
          }
        }
        
        try {
          final response = await request.send().timeout(const Duration(seconds: 15));
          final responseString = await response.stream.bytesToString();
          
          print('Field "$fieldName" response: ${response.statusCode}');
          
          if (response.statusCode == 200 || response.statusCode == 201) {
            print('SUCCESS with field name: $fieldName');
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('SUCCESS with field: $fieldName'),
                backgroundColor: Colors.green,
              ),
            );
            return; // Found working field name
          } else if (response.statusCode == 400) {
            print('Field "$fieldName" - Bad Request: $responseString');
          } else {
            print('Field "$fieldName" - Status: ${response.statusCode}');
          }
        } catch (e) {
          print('Field "$fieldName" error: $e');
        }
        
        // Small delay between tests
        await Future.delayed(Duration(milliseconds: 500));
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('All common field names tested - check console for results'),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (e) {
      print('Common field test error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Field test error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _tryAlternativeUpload() async {
    try {
      print('=== ALTERNATIVE UPLOAD APPROACH ===');
      
      // Try with different field names and structure
      final request = http.MultipartRequest('POST', Uri.parse(ApiConfig.getStoreDocumentsEndpoint()));
      
      // Alternative field names - try common Multer field names
      request.fields['companyId'] = companyId!;
      request.fields['projectsId'] = projectId!; // Backend expects 'projectsId'
      request.fields['userId'] = userId ?? '';
      request.fields['category'] = 'drawings';
      request.fields['description'] = 'Document upload';
      
      print('Alternative fields: ${request.fields}');
      
      // Add files with 'documents' field name (as backend expects)
      for (int i = 0; i < directDocuments.length; i++) {
        final document = directDocuments[i];
        if (document.file.existsSync()) {
          final multipartFile = await http.MultipartFile.fromPath(
            'documents', // Backend expects 'documents'
            document.file.path,
          );
          request.files.add(multipartFile);
          print('Added alternative file $i: ${document.file.path}');
        }
      }
      
      final response = await request.send().timeout(const Duration(seconds: 30));
      final responseString = await response.stream.bytesToString();
      
      print('Alternative response status: ${response.statusCode}');
      print('Alternative response body: $responseString');
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        _showSuccessSnackBar('Documents added successfully with alternative method!');
        Navigator.of(context).pop();
      } else {
        _showErrorSnackBar('Alternative method also failed: ${response.statusCode} - $responseString');
      }
    } catch (e) {
      print('Alternative upload error: $e');
      _showErrorSnackBar('Alternative upload failed: $e');
    }
  }



  Future<void> _addDocumentsDirectly() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'PDF', 'doc', 'DOC', 'docx', 'DOCX', 'txt', 'TXT', 'dwg', 'DWG', 'dxf', 'DXF'],
        allowMultiple: true,
      );
      
      if (result != null) {
        final newDocuments = result.files.map((file) => DocumentFile(
          file: File(file.path!),
          originalName: file.name,
          category: 'drawings',
          uploadedAt: DateTime.now(),
        )).toList();
        
        setState(() {
          directDocuments.addAll(newDocuments);
        });
        
        _showSuccessSnackBar('${newDocuments.length} document(s) added successfully!');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to pick documents: $e');
    }
  }



  void _removeDirectDocument(int index) {
    setState(() {
      directDocuments.removeAt(index);
    });
  }

  void _showPdfViewer(String fileName, File pdfFile) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            title: Text(
              fileName,
              style: GoogleFonts.lato(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            backgroundColor: const Color(0xff1d285f),
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          body: SfPdfViewer.file(
            pdfFile,
            onDocumentLoaded: (details) {
              print('PDF loaded successfully: $fileName');
            },
            onDocumentLoadFailed: (details) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Failed to load PDF: ${details.error}'),
                  backgroundColor: Colors.red,
                ),
              );
            },
          ),
        ),
      ),
    );
  }



  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    
    // Validate required fields
    if (directDocuments.isEmpty) {
      _showErrorSnackBar('Please add at least one document');
      return;
    }

    if (companyId == null || projectId == null) {
      _showErrorSnackBar('Company ID or Project ID not found');
      return;
    }

    setState(() => isSubmitting = true);

    try {
      print('=== DOCUMENT UPLOAD DEBUG ===');
      print('Company ID: $companyId');
      print('Project ID: $projectId');
      print('User ID: $userId');
      print('Number of documents: ${directDocuments.length}');
      
      // Use the proper API endpoint from config
      final url = ApiConfig.getStoreDocumentsEndpoint();
      print('API URL: $url');
      
      final request = http.MultipartRequest('POST', Uri.parse(url));
      
      // Add basic fields with correct names - EXACTLY as backend expects
      request.fields['companyId'] = companyId!;
      request.fields['projectsId'] = projectId!; // Backend expects 'projectsId' not 'projectId'
      
      // Add user ID if available for authentication
      if (userId != null) {
        request.fields['userId'] = userId!;
        print('Added User ID: $userId');
      }
      
      // Create the documents structure
      final allFiles = <File>[];
      final allCategories = <String>[];
      final allDescriptions = <String>[];
      
      // Add direct documents
      for (int i = 0; i < directDocuments.length; i++) {
        final document = directDocuments[i];
        allFiles.add(document.file);
        allCategories.add(document.category);
        allDescriptions.add(document.description ?? '');
        
        print('Document $i: ${document.originalName} (${document.category})');
        print('File path: ${document.file.path}');
        print('File exists: ${document.file.existsSync()}');
      }

      // Add essential fields that the API expects - EXACTLY as backend expects
      request.fields['category'] = allCategories.first; // Backend expects 'category'
      request.fields['description'] = allDescriptions.first.isNotEmpty ? allDescriptions.first : 'Document upload';
      
      print('Category: ${allCategories.first}');
      print('Description: ${allDescriptions.first.isNotEmpty ? allDescriptions.first : 'Document upload'}');
      print('Total documents: ${allFiles.length}');

      // Add files with EXACT field name that backend expects
      for (int i = 0; i < allFiles.length; i++) {
        final file = allFiles[i];
        if (file.existsSync()) {
          // Backend expects 'documents' field name
          final multipartFile = await http.MultipartFile.fromPath(
            'documents', // EXACT field name backend expects
            file.path,
          );
          request.files.add(multipartFile);
          print('Added file $i: ${file.path} (${multipartFile.length} bytes)');
        } else {
          print('ERROR: File does not exist: ${file.path}');
          throw Exception('File does not exist: ${file.path}');
        }
      }
      
      print('Total files in request: ${request.files.length}');
      print('Request fields: ${request.fields}');
      
      // Debug: Show all field names and values
      print('=== REQUEST FIELDS DEBUG ===');
      request.fields.forEach((key, value) {
        print('Field: $key = $value');
      });
      print('=== END REQUEST FIELDS ===');
      
      final response = await request.send().timeout(const Duration(seconds: 30));
      final responseString = await response.stream.bytesToString();
      
      print('Response status: ${response.statusCode}');
      print('Response body: $responseString');
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        _showSuccessSnackBar('Documents added successfully!');
        print('=== DOCUMENT UPLOAD SUCCESS ===');
        Navigator.of(context).pop();
      } else if (response.statusCode == 400 && responseString.contains('Missing required fields')) {
        // Try alternative approach with different field structure
        print('=== TRYING ALTERNATIVE APPROACH ===');
        await _tryAlternativeUpload();
      } else {
        print('=== DOCUMENT UPLOAD FAILED ===');
        print('Status code: ${response.statusCode}');
        print('Error response: $responseString');
        _showErrorSnackBar('Failed to Choose Documents (${response.statusCode}): $responseString');
      }
    } catch (e) {
      print('=== DOCUMENT UPLOAD ERROR ===');
      print('Error: $e');
      print('Stack trace: ${StackTrace.current}');
      _showErrorSnackBar('Failed to Choose Documents: $e');
    } finally {
      setState(() => isSubmitting = false);
    }
  }

  Widget _buildDirectDocuments() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xff1d285f).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.upload_file,
                color: Color(0xff1d285f),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Upload Documents',
                    style: GoogleFonts.lato(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF001F54),
                    ),
                  ),
                  
                ],
              ),
            ),
          ],
        ),
           ElevatedButton.icon(
              onPressed: _addDocumentsDirectly,
              icon: const Icon(Icons.add),
              label: Text(
                'Choose Documents',
                style: GoogleFonts.lato(fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff1d285f),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
         
        const SizedBox(height: 16),
        
        if (directDocuments.isNotEmpty)
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xff1d285f).withOpacity(0.1),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      topRight: Radius.circular(12),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.folder,
                        color: const Color(0xff1d285f),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Uploaded Documents (${directDocuments.length})',
                        style: GoogleFonts.lato(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xff1d285f),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: directDocuments.asMap().entries.map((entry) {
                      final docIndex = entry.key;
                      final document = entry.value;
                      final isPdf = document.originalName.toLowerCase().endsWith('.pdf');
                      
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isPdf ? Icons.picture_as_pdf : Icons.description,
                              color: isPdf ? Colors.red : const Color(0xff1d285f),
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    document.originalName,
                                    style: GoogleFonts.lato(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFF374151),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (isPdf)
                                    GestureDetector(
                                      onTap: () => _showPdfViewer(document.originalName, document.file),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.visibility,
                                            color: Colors.grey.shade600,
                                            size: 14,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            'View PDF',
                                            style: GoogleFonts.lato(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            SizedBox(
                              height: 36,
                              child: ElevatedButton.icon(
                                onPressed: () => _removeDirectDocument(docIndex),
                                icon: const Icon(Icons.delete, size: 14),
                                label: const Text('Remove'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            height: 120,
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE5E7EB)),
              borderRadius: BorderRadius.circular(12),
              color: const Color(0xFFF8FAFC),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.upload_file_outlined,
                    color: Colors.grey.shade400,
                    size: 32,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No documents uploaded',
                    style: GoogleFonts.lato(
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Click "Choose Documents" to upload drawings and files',
                    style: GoogleFonts.lato(
                      color: Colors.grey.shade500,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Choose Documents',
          style: GoogleFonts.lato(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xff1d285f),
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
                        color: Color(0xff1d285f),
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
                          color: const Color(0xff1d285f),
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
                                Icons.description,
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
                                    'Choose Documents',
                                    style: GoogleFonts.lato(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Upload drawings and documents for your project',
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

                      // Document Upload Section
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
                        child: _buildDirectDocuments(),
                      ),
                      const SizedBox(height: 24),

                      // Submit Button
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        child: Center(
                          child: Column(
                            children: [
                              // Show current status
                              if (companyId == null || projectId == null)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  margin: const EdgeInsets.only(bottom: 16),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.orange),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.warning, color: Colors.orange, size: 20),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          companyId == null && projectId == null
                                              ? 'Company ID and Project ID are required'
                                              : companyId == null
                                                  ? 'Company ID is missing'
                                                  : 'Project ID is missing',
                                          style: GoogleFonts.lato(
                                            color: Colors.orange.shade800,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: (isSubmitting || directDocuments.isEmpty || companyId == null || projectId == null) 
                                      ? null 
                                      : _submitForm,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xff1d285f),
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
                                          'Choose Documents',
                                          style: GoogleFonts.lato(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                ),
                              ),
                            ],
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