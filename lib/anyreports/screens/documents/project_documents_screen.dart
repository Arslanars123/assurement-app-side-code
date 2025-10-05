import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:assurement/config/api_config.dart';
import 'add_document.dart';

class ProjectDocument {
  final String id;
  final String originalName;    // Original filename from user
  final String storedName;      // Stored filename on server
  final String? description;    // Optional description
  final String category;        // Document category
  final DateTime? uploadedAt;   // Upload timestamp
  final String companyId;       // Company ID
  final String projectId;       // Project ID

  ProjectDocument({
    required this.id,
    required this.originalName,
    required this.storedName,
    this.description,
    required this.category,
    this.uploadedAt,
    required this.companyId,
    required this.projectId,
  });

  factory ProjectDocument.fromJson(Map<String, dynamic> json) {
    return ProjectDocument(
      id: json['_id'] ?? '',
      originalName: json['originalName'] ?? '',
      storedName: json['storedName'] ?? '',
      description: json['description'],
      category: json['category'] ?? '',
      uploadedAt: json['uploadedAt'] != null ? DateTime.tryParse(json['uploadedAt']) : null,
      companyId: json['companyId'] ?? '',
      projectId: json['projectId'] ?? '',
    );
  }
}

class ProjectDocumentsScreen extends StatefulWidget {
  const ProjectDocumentsScreen({super.key});

  @override
  State<ProjectDocumentsScreen> createState() => _ProjectDocumentsScreenState();
}

class _ProjectDocumentsScreenState extends State<ProjectDocumentsScreen> {
  List<ProjectDocument> documents = [];
  List<ProjectDocument> filteredDocuments = [];
  bool isLoading = true;
  String? error;
  final TextEditingController _searchController = TextEditingController();
  
  // IDs from SharedPreferences
  String? companyId;
  String? projectId;
  String? currentProjectName;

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
      currentProjectName = prefs.getString('current_project_name');
    });
    
    if (companyId != null && projectId != null) {
      _loadProjectDocuments();
    } else {
      setState(() {
        isLoading = false;
        error = 'Company ID or Project ID not found in preferences';
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProjectDocuments() async {
    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      if (companyId == null || projectId == null) {
        throw Exception('Company ID or Project ID not found');
      }
      
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-documents?companyId=$companyId&projectId=$projectId'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('=== DOCUMENTS LOADED ===');
        print('Number of documents: ${data.length}');
        for (int i = 0; i < data.length; i++) {
          print('Document $i: ${data[i]}');
        }
        print('========================');
        
        setState(() {
          documents = data.map((json) => ProjectDocument.fromJson(json)).toList();
          filteredDocuments = List.from(documents);
          isLoading = false;
        });
      } else {
        setState(() {
          error = 'Failed to load project documents: ${response.statusCode}';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'Error loading project documents: $e';
        isLoading = false;
      });
    }
  }

  void _filterDocuments(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredDocuments = List.from(documents);
      } else {
        filteredDocuments = documents.where((document) {
          return document.originalName.toLowerCase().contains(query.toLowerCase()) ||
                 (document.description?.toLowerCase().contains(query.toLowerCase()) ?? false);
        }).toList();
      }
    });
  }

  Future<void> _downloadDocument(ProjectDocument document) async {
    try {
      // Show loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Text('Downloading ${document.originalName}...'),
            ],
          ),
          backgroundColor: Colors.blue,
          duration: const Duration(seconds: 2),
        ),
      );

      // Get the downloads directory
      Directory? downloadsDir;
      if (Platform.isAndroid) {
        // For Android, use the external downloads directory
        downloadsDir = Directory('/storage/emulated/0/Download');
        if (!await downloadsDir.exists()) {
          // Fallback to app documents directory
          downloadsDir = await getApplicationDocumentsDirectory();
        }
      } else if (Platform.isIOS) {
        // For iOS, use the documents directory
        downloadsDir = await getApplicationDocumentsDirectory();
      } else {
        // For other platforms, use the documents directory
        downloadsDir = await getApplicationDocumentsDirectory();
      }

      // Create the file path
      final fileName = document.originalName;
      final filePath = '${downloadsDir.path}/$fileName';
      final file = File(filePath);

      // Check if file already exists and add number suffix if needed
      String finalFilePath = filePath;
      int counter = 1;
      while (await file.exists()) {
        final nameWithoutExtension = fileName.substring(0, fileName.lastIndexOf('.'));
        final extension = fileName.substring(fileName.lastIndexOf('.'));
        finalFilePath = '${downloadsDir.path}/${nameWithoutExtension}_$counter$extension';
        counter++;
      }

      // Download the file from the backend
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/download-document/${document.id}'),
      );

      if (response.statusCode == 200) {
        // Save the file to the device
        final finalFile = File(finalFilePath);
        await finalFile.writeAsBytes(response.bodyBytes);
        
        // Show success message with file path
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${document.originalName} downloaded successfully!',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Saved to: $finalFilePath',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Copy Path',
              textColor: Colors.white,
              onPressed: () {
                // Copy the path to clipboard (you can implement this if needed)
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Path copied to clipboard'),
                    backgroundColor: Colors.blue,
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
          ),
        );

        print('=== FILE DOWNLOADED SUCCESSFULLY ===');
        print('File: ${document.originalName}');
        print('Saved to: $finalFilePath');
        print('File size: ${response.bodyBytes.length} bytes');
        print('=====================================');
      } else {
        throw Exception('Download failed: ${response.statusCode}');
      }
    } catch (e) {
      print('=== DOWNLOAD ERROR ===');
      print('Error: $e');
      print('======================');
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Download failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _viewDocument(ProjectDocument document) {
    final fileUrl = '${ApiConfig.baseUrl}/uploads/${document.storedName}';
    final fileName = document.originalName;
    final fileExtension = fileName.split('.').last.toLowerCase();
    
    print('=== DOCUMENT VIEW DEBUG ===');
    print('Document ID: ${document.id}');
    print('Original Name: ${document.originalName}');
    print('Stored Name: ${document.storedName}');
    print('File URL: $fileUrl');
    print('File Extension: $fileExtension');
    print('==========================');
    
    if (fileExtension == 'pdf') {
      _showPdfViewer(fileName, fileUrl);
    } else if (['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp'].contains(fileExtension)) {
      _showImageViewer(fileName, fileUrl);
    } else {
      // For other file types, show a dialog with download option
      _showUnsupportedFileDialog(document);
    }
  }

  void _showPdfViewer(String fileName, String pdfUrl) {
    print('=== PDF VIEWER DEBUG ===');
    print('Opening PDF: $fileName');
    print('PDF URL: $pdfUrl');
    print('=======================');
    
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
            backgroundColor: const Color(0xFF1E40AF),
            foregroundColor: Colors.white,
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.open_in_browser),
                onPressed: () {
                  // Open PDF in external browser
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Opening PDF in browser: $pdfUrl'),
                      backgroundColor: Colors.blue,
                    ),
                  );
                },
              ),
            ],
          ),
          body: SfPdfViewer.network(
            pdfUrl,
            onDocumentLoaded: (details) {
              print('PDF loaded successfully: $fileName');
              print('PDF pages: ${details.document.pages.count}');
            },
            onDocumentLoadFailed: (details) {
              print('PDF load failed for: $fileName');
              print('Error: ${details.error}');
              print('Description: ${details.description}');
              
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Failed to load PDF: $fileName'),
                      const SizedBox(height: 4),
                      Text('Error: ${details.error}'),
                      const SizedBox(height: 4),
                      Text('URL: $pdfUrl'),
                    ],
                  ),
                  backgroundColor: Colors.red,
                  duration: const Duration(seconds: 10),
                  action: SnackBarAction(
                    label: 'Retry',
                    textColor: Colors.white,
                    onPressed: () {
                      // Retry loading the PDF
                      Navigator.of(context).pop();
                      _showPdfViewer(fileName, pdfUrl);
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _showImageViewer(String fileName, String imageUrl) {
    print('=== IMAGE VIEWER DEBUG ===');
    print('Opening Image: $fileName');
    print('Image URL: $imageUrl');
    print('=========================');
    
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            title: Text(
              fileName,
              style: GoogleFonts.lato(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.open_in_browser),
                onPressed: () {
                  // Open image in external browser
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Opening image in browser: $imageUrl'),
                      backgroundColor: Colors.blue,
                    ),
                  );
                },
              ),
            ],
          ),
          body: Center(
            child: InteractiveViewer(
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  print('Image load error: $error');
                  print('Image URL: $imageUrl');
                  
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error, size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        Text(
                          'Failed to load image',
                          style: GoogleFonts.lato(
                            fontSize: 18,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'URL: $imageUrl',
                          style: GoogleFonts.lato(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            _showImageViewer(fileName, imageUrl);
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                },
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Loading image...',
                          style: GoogleFonts.lato(
                            fontSize: 16,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showUnsupportedFileDialog(ProjectDocument document) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'View Document',
            style: GoogleFonts.lato(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.insert_drive_file, size: 64, color: Colors.grey[600]),
              const SizedBox(height: 16),
              Text(
                'This file type cannot be previewed in the app.',
                style: GoogleFonts.lato(fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'File: ${document.originalName}',
                style: GoogleFonts.lato(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[700],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: GoogleFonts.lato(fontWeight: FontWeight.w600),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _downloadDocument(document);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E40AF),
                foregroundColor: Colors.white,
              ),
              child: Text(
                'Download',
                style: GoogleFonts.lato(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteConfirmation(ProjectDocument document) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Delete Document',
            style: GoogleFonts.lato(
              fontWeight: FontWeight.bold,
              color: Colors.red[700],
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to delete this document?',
                style: GoogleFonts.lato(fontSize: 16),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Document: ${document.originalName}',
                      style: GoogleFonts.lato(
                        fontWeight: FontWeight.w600,
                        color: Colors.red[700],
                      ),
                    ),
                    Text(
                      'Category: ${document.category}',
                      style: GoogleFonts.lato(fontSize: 14, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'This action cannot be undone.',
                style: GoogleFonts.lato(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.red[600],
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
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _deleteDocument(document);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: Text(
                'Delete',
                style: GoogleFonts.lato(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteDocument(ProjectDocument document) async {
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        },
      );

      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/delete-document/${document.id}'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      // Hide loading indicator
      Navigator.of(context).pop();

      if (response.statusCode == 200) {
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Document "${document.originalName}" deleted successfully',
                    style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );

        // Refresh the documents list
        await _loadProjectDocuments();
      } else {
        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Failed to delete document. Please try again.',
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
    } catch (e) {
      // Hide loading indicator if still showing
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }

      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Error deleting document: ${e.toString()}',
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
  }



  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<String> _getDownloadDirectoryPath() async {
    Directory? downloadsDir;
    if (Platform.isAndroid) {
      // For Android, use the external downloads directory
      downloadsDir = Directory('/storage/emulated/0/Download');
      if (!await downloadsDir.exists()) {
        // Fallback to app documents directory
        downloadsDir = await getApplicationDocumentsDirectory();
      }
    } else if (Platform.isIOS) {
      // For iOS, use the documents directory
      downloadsDir = await getApplicationDocumentsDirectory();
    } else {
      // For other platforms, use the documents directory
      downloadsDir = await getApplicationDocumentsDirectory();
    }
    return downloadsDir.path;
  }

  Widget _buildDocumentCard(ProjectDocument document) {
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
            // Document name and icon
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E40AF).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.description,
                    size: 24,
                    color: Color(0xFF1E40AF),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        document.originalName,
                        style: GoogleFonts.lato(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF001F54),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (document.description?.isNotEmpty == true) ...[
                        const SizedBox(height: 4),
                        Text(
                          document.description!,
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (document.uploadedAt != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Uploaded: ${_formatDate(document.uploadedAt!)}',
                          style: GoogleFonts.lato(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Action menu
            Align(
              alignment: Alignment.centerRight,
              child: PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert,
                  color: const Color(0xFF001F54),
                  size: 24,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                offset: const Offset(0, 40),
                onSelected: (value) {
                  if (value == 'view') {
                    _viewDocument(document);
                  } else if (value == 'download') {
                    _downloadDocument(document);
                  } else if (value == 'delete') {
                    _showDeleteConfirmation(document);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'view',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.visibility,
                          color: Color(0xFF1E40AF),
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'View',
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'download',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.download,
                          color: Color(0xFF001F54),
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Download',
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.delete,
                          color: Colors.red,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Delete',
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.red,
                          ),
                        ),
                      ],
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

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const AddDocumentScreen(),
            ),
          );
        },
        backgroundColor: const Color(0xFF001F54),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(
          'Add Documents',
          style: GoogleFonts.lato(fontWeight: FontWeight.w600),
        ),
      ),
      body: Container(
        color: const Color(0xFFF5F6FA),
        child: Column(
          children: [
            // Search bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      style: GoogleFonts.lato(),
                      decoration: InputDecoration(
                        hintText: 'Search documents...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.grey),
                        ),
                      ),
                      onChanged: (value) {
                        _filterDocuments(value);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _filterDocuments(_searchController.text),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF001F54),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    child: Text("Search", style: GoogleFonts.lato(color: Colors.white)),
                  ),
                  const SizedBox(width: 8),
                  // Debug button to show download directory
                  // IconButton(
                  //   onPressed: () async {
                  //     final downloadPath = await _getDownloadDirectoryPath();
                  //     ScaffoldMessenger.of(context).showSnackBar(
                  //       SnackBar(
                  //         content: Column(
                  //           crossAxisAlignment: CrossAxisAlignment.start,
                  //           mainAxisSize: MainAxisSize.min,
                  //           children: [
                  //             const Text(
                  //               '📁 Download Directory:',
                  //               style: TextStyle(fontWeight: FontWeight.bold),
                  //             ),
                  //             const SizedBox(height: 4),
                  //             Text(
                  //               downloadPath,
                  //               style: const TextStyle(fontSize: 12),
                  //             ),
                  //           ],
          //         ),
                  //         backgroundColor: Colors.blue,
                  //         duration: const Duration(seconds: 5),
                  //         action: SnackBarAction(
                  //           label: 'Copy',
                  //           textColor: Colors.white,
                  //           onPressed: () {
                  //             // You can implement clipboard copy here
                  //             ScaffoldMessenger.of(context).showSnackBar(
                  //               const SnackBar(
                  //                 content: Text('Path copied to clipboard'),
                  //                 backgroundColor: Colors.green,
                  //                 duration: Duration(seconds: 2),
                  //               ),
                  //             );
                  //           },
                  //         ),
                  //       ),
                  //     );
                  //   },
                  //   icon: const Icon(Icons.folder_open, color: Colors.blue),
                  //   tooltip: 'Show Download Directory',
                  // ),
                  // Debug button to test API connection
                  // IconButton(
                  //   onPressed: () async {
                  //     try {
                  //       final response = await http.get(
                  //         Uri.parse('${ApiConfig.baseUrl}/health'),
                  //       );
                      
                  //       ScaffoldMessenger.of(context).showSnackBar(
                  //         SnackBar(
                  //           content: Column(
                  //             crossAxisAlignment: CrossAxisAlignment.start,
                  //             mainAxisSize: MainAxisSize.min,
                  //             children: [
                  //               const Text(
                  //                 '🔗 API Connection Test:',
                  //                 style: TextStyle(fontWeight: FontWeight.bold),
                  //               ),
                  //               const SizedBox(height: 4),
                  //               Text('Status: ${response.statusCode}'),
                  //               Text('Base URL: ${ApiConfig.baseUrl}'),
                  //               if (response.statusCode == 200)
                  //                 const Text('✅ Connection successful!')
                  //               else
                  //                 Text('❌ Connection failed: ${response.body}'),
                  //             ],
                  //           ),
                  //           backgroundColor: response.statusCode == 200 ? Colors.green : Colors.red,
                  //           duration: const Duration(seconds: 5),
                  //         ),
                  //       );
                  //     } catch (e) {
                  //       ScaffoldMessenger.of(context).showSnackBar(
                  //         SnackBar(
                  //           content: Column(
                  //             crossAxisAlignment: CrossAxisAlignment.start,
                  //             mainAxisSize: MainAxisSize.min,
                  //             children: [
                  //               const Text(
                  //                 '🔗 API Connection Test:',
                  //                 style: TextStyle(fontWeight: FontWeight.bold),
                  //               ),
                  //               const SizedBox(height: 4),
                  //               Text('❌ Connection failed: $e'),
                  //               Text('Base URL: ${ApiConfig.baseUrl}'),
                  //             ],
                  //           ),
                  //           backgroundColor: Colors.red,
                  //           duration: const Duration(seconds: 5),
                  //         ),
                  //       );
                  //     }
                  //   },
                  //   icon: const Icon(Icons.wifi, color: Colors.green),
                  //   tooltip: 'Test API Connection',
                  // ),
                  // Debug button to test document viewing
                  // IconButton(
                  //   onPressed: () {
                  //     if (documents.isNotEmpty) {
                  //       final firstDoc = documents.first;
                  //       print('=== TESTING DOCUMENT VIEW ===');
                  //       print('First document: ${firstDoc.originalName}');
                  //       print('Stored name: ${firstDoc.storedName}');
                  //       print('File URL: ${ApiConfig.baseUrl}/uploads/${firstDoc.storedName}');
                  //       print('============================');
                      
                  //       ScaffoldMessenger.of(context).showSnackBar(
                  //         SnackBar(
                  //           content: Column(
                  //             crossAxisAlignment: CrossAxisAlignment.start,
                  //             mainAxisSize: MainAxisSize.min,
                  //             children: [
                  //               const Text(
                  //                 '📄 Document View Test:',
                  //                 style: TextStyle(fontWeight: FontWeight.bold),
                  //               ),
                  //               const SizedBox(height: 4),
                  //               Text('Document: ${firstDoc.originalName}'),
                  //               Text('URL: ${ApiConfig.baseUrl}/uploads/${firstDoc.storedName}'),
                  //             ],
                  //           ),
                  //           backgroundColor: Colors.blue,
                  //           duration: const Duration(seconds: 5),
                  //           action: SnackBarAction(
                  //             label: 'View',
                  //             textColor: Colors.white,
                  //             onPressed: () {
                  //               _viewDocument(firstDoc);
                  //             },
                  //           ),
                  //         ),
                  //       );
                  //     } else {
                  //       ScaffoldMessenger.of(context).showSnackBar(
                  //         const SnackBar(
                  //           content: Text('No documents available to test'),
                  //           backgroundColor: Colors.orange,
                  //         ),
                  //       );
                  //     }
                  //   },
                  //   icon: const Icon(Icons.visibility, color: Colors.purple),
                  //   tooltip: 'Test Document View',
                  // ),
                ],
              ),
            ),

            // Project Info (if available)
            if (currentProjectName != null && currentProjectName!.isNotEmpty)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.business, size: 20, color: const Color(0xFF001F54)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Current Project',
                            style: GoogleFonts.lato(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Colors.grey[600],
                            ),
                          ),
                          Text(
                            currentProjectName!,
                            style: GoogleFonts.lato(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF001F54),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // Documents list
            Expanded(
              child: isLoading
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 16),
                          Text(
                            'Loading documents...',
                            style: GoogleFonts.lato(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadProjectDocuments,
                      child: error != null
                          ? ListView(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 100),
                                  child: Center(
                                    child: Column(
                                      children: [
                                        Icon(Icons.error_outline, size: 60, color: Colors.grey[600]),
                                        const SizedBox(height: 10),
                                        Text(
                                          'Failed to fetch documents',
                                          style: GoogleFonts.lato(
                                            fontSize: 18,
                                            color: Colors.grey[700],
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        ElevatedButton(
                                          onPressed: _loadProjectDocuments,
                                          child: Text('Retry', style: GoogleFonts.lato()),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              ],
                            )
                          : filteredDocuments.isEmpty
                              ? ListView(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(top: 100),
                                      child: Center(
                                        child: Column(
                                          children: [
                                            Icon(Icons.description_outlined, size: 60, color: Colors.grey[600]),
                                            const SizedBox(height: 10),
                                            Text(
                                              documents.isEmpty ? 'No documents found' : 'No documents match your search',
                                              style: GoogleFonts.lato(
                                                fontSize: 18,
                                                color: Colors.grey[700],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : ListView.separated(
                                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                                  itemCount: filteredDocuments.length,
                                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final document = filteredDocuments[index];
                                    return _buildDocumentCard(document);
                                  },
                                ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
} 