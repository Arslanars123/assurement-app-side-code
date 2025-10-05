import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:assurement/config/api_config.dart';
import 'add_drawing.dart';

class ProjectDrawing {
  final String id;
  final String name;
  final String? description;
  final List<DrawingFile> mainDrawings;
  final List<DrawingFile> childDrawings;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  ProjectDrawing({
    required this.id,
    required this.name,
    this.description,
    required this.mainDrawings,
    required this.childDrawings,
    this.createdAt,
    this.updatedAt,
  });

  factory ProjectDrawing.fromJson(Map<String, dynamic> json) {
    // Use the first main drawing's original filename as the drawing name if name is not provided
    String drawingName = json['name'] ?? '';
    if (drawingName.isEmpty && json['mainDrawings'] != null && (json['mainDrawings'] as List).isNotEmpty) {
      drawingName = json['mainDrawings'][0]['original'] ?? '';
    }
    
    return ProjectDrawing(
      id: json['_id'] ?? '',
      name: drawingName,
      description: json['description'],
      mainDrawings: (json['mainDrawings'] as List? ?? [])
          .map((drawing) => DrawingFile.fromJson(drawing))
          .toList(),
      childDrawings: (json['childDrawings'] as List? ?? [])
          .map((drawing) => DrawingFile.fromJson(drawing))
          .toList(),
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt']) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt']) : null,
    );
  }
}

class DrawingFile {
  final String original;
  final String stored;
  final String? description;
  final DateTime? uploadedAt;

  DrawingFile({
    required this.original,
    required this.stored,
    this.description,
    this.uploadedAt,
  });

  factory DrawingFile.fromJson(Map<String, dynamic> json) {
    return DrawingFile(
      original: json['original'] ?? '',
      stored: json['stored'] ?? '',
      description: json['description'],
      uploadedAt: json['uploadedAt'] != null ? DateTime.tryParse(json['uploadedAt']) : null,
    );
  }
}

class ProjectDrawingsScreen extends StatefulWidget {
  const ProjectDrawingsScreen({super.key});

  @override
  State<ProjectDrawingsScreen> createState() => _ProjectDrawingsScreenState();
}

class _ProjectDrawingsScreenState extends State<ProjectDrawingsScreen> {
  List<ProjectDrawing> drawings = [];
  List<ProjectDrawing> filteredDrawings = [];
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
      _loadProjectDrawings();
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

  Future<void> _loadProjectDrawings() async {
    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      if (companyId == null || projectId == null) {
        throw Exception('Company ID or Project ID not found');
      }
      
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-draws?companyId=$companyId&projectId=$projectId'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          drawings = data.map((json) => ProjectDrawing.fromJson(json)).toList();
          filteredDrawings = List.from(drawings);
          isLoading = false;
        });
      } else {
        setState(() {
          error = 'Failed to load project drawings: ${response.statusCode}';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'Error loading project drawings: $e';
        isLoading = false;
      });
    }
  }

  void _filterDrawings(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredDrawings = List.from(drawings);
      } else {
        filteredDrawings = drawings.where((drawing) {
          return drawing.name.toLowerCase().contains(query.toLowerCase()) ||
                 (drawing.description?.toLowerCase().contains(query.toLowerCase()) ?? false) ||
                 drawing.mainDrawings.any((file) => 
                   file.original.toLowerCase().contains(query.toLowerCase()) ||
                   (file.description?.toLowerCase().contains(query.toLowerCase()) ?? false)
                 ) ||
                 drawing.childDrawings.any((file) => 
                   file.original.toLowerCase().contains(query.toLowerCase()) ||
                   (file.description?.toLowerCase().contains(query.toLowerCase()) ?? false)
                 );
        }).toList();
      }
    });
  }


  void _showDrawingSelectionDialog(ProjectDrawing drawing) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Select Drawing to View',
          style: GoogleFonts.lato(fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Main Drawings Section
              if (drawing.mainDrawings.isNotEmpty) ...[
                Text(
                  'Main Drawings',
                  style: GoogleFonts.lato(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF001F54),
                  ),
                ),
                const SizedBox(height: 8),
                ...drawing.mainDrawings.asMap().entries.map((entry) {
                  final index = entry.key;
                  final mainDrawing = entry.value;
                  return ListTile(
                    leading: const Icon(Icons.description, color: Color(0xff1d285f)),
                    title: Text(
                      mainDrawing.original,
                      style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                    ),
                    subtitle: Text(
                      'Main Drawing ${index + 1}',
                      style: GoogleFonts.lato(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      _showPdfViewer(
                        mainDrawing.original,
                        '${ApiConfig.baseUrl}/uploads/${mainDrawing.stored}',
                      );
                    },
                  );
                }).toList(),
                const Divider(),
              ],
              
              // Child Drawings Section
              if (drawing.childDrawings.isNotEmpty) ...[
                Text(
                  'Child Drawings',
                  style: GoogleFonts.lato(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF001F54),
                  ),
                ),
                const SizedBox(height: 8),
                ...drawing.childDrawings.asMap().entries.map((entry) {
                  final index = entry.key;
                  final childDrawing = entry.value;
                  return ListTile(
                    leading: const Icon(Icons.folder, color: Color(0xff1d285f)),
                    title: Text(
                      childDrawing.original,
                      style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                    ),
                    subtitle: Text(
                      'Child Drawing ${index + 1}',
                      style: GoogleFonts.lato(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      _showPdfViewer(
                        childDrawing.original,
                        '${ApiConfig.baseUrl}/uploads/${childDrawing.stored}',
                      );
                    },
                  );
                }).toList(),
              ],
              
              // No drawings message
              if (drawing.mainDrawings.isEmpty && drawing.childDrawings.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      'No drawings available',
                      style: GoogleFonts.lato(
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Cancel',
              style: GoogleFonts.lato(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _showPdfViewer(String fileName, String pdfUrl) {
    print('Opening PDF viewer for: $fileName');
    print('PDF URL: $pdfUrl');
    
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
          body: SfPdfViewer.network(
            pdfUrl,
            onDocumentLoaded: (details) {
              print('PDF loaded successfully: $fileName');
              print('PDF details: $details');
            },
            onDocumentLoadFailed: (details) {
              print('PDF load failed for: $fileName');
              print('Error details: $details');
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

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.lato(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.lato(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  void _showDeleteConfirmation(ProjectDrawing drawing) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Delete Drawing',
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
                'Are you sure you want to delete this drawing?',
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
                      'Drawing: ${drawing.name}',
                      style: GoogleFonts.lato(
                        fontWeight: FontWeight.w600,
                        color: Colors.red[700],
                      ),
                    ),
                    if (drawing.mainDrawings.isNotEmpty)
                      Text(
                        'Main files: ${drawing.mainDrawings.length}',
                        style: GoogleFonts.lato(fontSize: 14, color: Colors.grey[600]),
                      ),
                    if (drawing.childDrawings.isNotEmpty)
                      Text(
                        'Child files: ${drawing.childDrawings.length}',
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
                _deleteDrawing(drawing);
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

  Future<void> _deleteDrawing(ProjectDrawing drawing) async {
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

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/delete-draw/${drawing.id}'),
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
                    'Drawing "${drawing.name}" deleted successfully',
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

        // Refresh the drawings list
        await _loadProjectDrawings();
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
                    'Failed to delete drawing. Please try again.',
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
                  'Error deleting drawing: ${e.toString()}',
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

  void _showAllChildDrawings(ProjectDrawing drawing) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'SUBLEMENTARY DRAWINGs - ${drawing.name}',
          style: GoogleFonts.lato(fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'SUBLEMENTARY DRAWINGs are derived from the main drawing and can be viewed individually:',
                style: GoogleFonts.lato(fontSize: 14, color: Colors.grey[600]),
              ),
              const SizedBox(height: 16),
              ...drawing.childDrawings.map((file) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.picture_as_pdf, color: Colors.blue[700], size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              file.original,
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.blue[700],
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (file.description != null && file.description!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Description: ${file.description}',
                          style: GoogleFonts.lato(fontSize: 12, color: Colors.grey[600]),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            'Uploaded: ${file.uploadedAt != null ? _formatDate(file.uploadedAt!) : 'Unknown'}',
                            style: GoogleFonts.lato(fontSize: 11, color: Colors.grey[500]),
                          ),
                          const Spacer(),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(context).pop();
                              _showPdfViewer(file.original, '${ApiConfig.baseUrl}/uploads/${file.stored}');
                            },
                            icon: const Icon(Icons.visibility, size: 16),
                            label: Text('View PDF', style: GoogleFonts.lato(fontSize: 12)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue[700],
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              minimumSize: const Size(0, 32),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Close',
              style: GoogleFonts.lato(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const AddDrawingScreen(),
            ),
          );
        },
        backgroundColor: const Color(0xFF001F54),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(
          'Add Project Drawings',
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
                      hintText: 'Search drawings...',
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
                      _filterDrawings(value);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _filterDrawings(_searchController.text),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF001F54),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                  child: Text("Search", style: GoogleFonts.lato(color: Colors.white)),
                ),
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

          // Drawings list
          Expanded(
            child: isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          'Loading drawings...',
                          style: GoogleFonts.lato(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadProjectDrawings,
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
                                        'Failed to fetch drawings',
                                        style: GoogleFonts.lato(
                                          fontSize: 18,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      ElevatedButton(
                                        onPressed: _loadProjectDrawings,
                                        child: Text('Retry', style: GoogleFonts.lato()),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            ],
                          )
                        : filteredDrawings.isEmpty
                            ? ListView(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 100),
                                    child: Center(
                                      child: Column(
                                        children: [
                                          Icon(Icons.insert_drive_file_outlined, size: 60, color: Colors.grey[600]),
                                          const SizedBox(height: 10),
                                          Text(
                                            drawings.isEmpty ? 'No drawings found' : 'No drawings match your search',
                                            style: GoogleFonts.lato(
                                              fontSize: 18,
                                              color: Colors.grey[700],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                ],
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                                itemCount: filteredDrawings.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final drawing = filteredDrawings[index];
                                  return Material(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () {
                                        // Removed drawing details dialog
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(
                                            color: Colors.grey[200]!,
                                            width: 1,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Icon(
                                                  Icons.insert_drive_file_outlined,
                                                  size: isTablet ? 32 : 28,
                                                  color: const Color(0xFF001F54),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        drawing.name,
                                                        style: GoogleFonts.lato(
                                                          fontSize: isTablet ? 18 : 16,
                                                          fontWeight: FontWeight.w600,
                                                          color: const Color(0xFF001F54),
                                                        ),
                                                      ),
                                                      if (drawing.description != null && 
                                                          drawing.description!.isNotEmpty)
                                                        Text(
                                                          drawing.description!,
                                                          style: GoogleFonts.lato(
                                                            fontSize: isTablet ? 14 : 12,
                                                            color: Colors.grey[600],
                                                          ),
                                                          maxLines: 2,
                                                          overflow: TextOverflow.ellipsis,
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                                PopupMenuButton<String>(
                                                  icon: Icon(
                                                    Icons.more_vert,
                                                    color: Colors.grey,
                                                    size: isTablet ? 30 : 20,
                                                  ),
                                                  onSelected: (value) async {
                                                    if (value == 'view') {
                                                      _showDrawingSelectionDialog(drawing);
                                                    } else if (value == 'viewChild') {
                                                      _showAllChildDrawings(drawing);
                                                    } else if (value == 'delete') {
                                                      _showDeleteConfirmation(drawing);
                                                    }
                                                  },
                                                  itemBuilder: (context) => [
                                                    if (drawing.mainDrawings.isNotEmpty)
                                                      PopupMenuItem<String>(
                                                        value: 'view',
                                                        child: Row(
                                                          children: [
                                                            Icon(Icons.visibility, color: Colors.blue[600]),
                                                            const SizedBox(width: 8),
                                                            Text(
                                                              'View Main',
                                                              style: GoogleFonts.lato(
                                                                color: Colors.blue[600],
                                                                fontWeight: FontWeight.w500,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    if (drawing.childDrawings.isNotEmpty)
                                                      PopupMenuItem<String>(
                                                        value: 'viewChild',
                                                        child: Row(
                                                          children: [
                                                            Icon(Icons.subdirectory_arrow_right, color: Colors.orange[600]),
                                                            const SizedBox(width: 8),
                                                            Text(
                                                              'View SUBLEMENTARY DRAWINGs',
                                                              style: GoogleFonts.lato(
                                                                color: Colors.orange[600],
                                                                fontWeight: FontWeight.w500,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    PopupMenuItem<String>(
                                                      value: 'delete',
                                                      child: Row(
                                                        children: [
                                                          Icon(Icons.delete, color: Colors.red[600]),
                                                          const SizedBox(width: 8),
                                                          Text(
                                                            'Delete',
                                                            style: GoogleFonts.lato(
                                                              color: Colors.red[600],
                                                              fontWeight: FontWeight.w500,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            Row(
                                              children: [
                                                Icon(Icons.folder, size: 16, color: Colors.grey[500]),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Main: ${drawing.mainDrawings.length}',
                                                  style: GoogleFonts.lato(
                                                    fontSize: 12,
                                                    color: Colors.grey[600],
                                                  ),
                                                ),
                                                const SizedBox(width: 16),
                                                Icon(Icons.subdirectory_arrow_right, size: 16, color: Colors.grey[500]),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Child: ${drawing.childDrawings.length}',
                                                  style: GoogleFonts.lato(
                                                    fontSize: 12,
                                                    color: Colors.grey[600],
                                                  ),
                                                ),
                                                const Spacer(),
                                                Text(
                                                  drawing.createdAt != null ? _formatDate(drawing.createdAt!) : 'Unknown date',
                                                  style: GoogleFonts.lato(
                                                    fontSize: 12,
                                                    color: Colors.grey[500],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                    ),
                  ),
          
        
      
    ])));
  }
} 