import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:assurement/config/api_config.dart';import 'package:intl/intl.dart';
import 'package:assurement/config/api_config.dart';import 'add_certificate_scheme.dart';
import 'package:assurement/config/api_config.dart';

class ProjectCertificateScheme {
  final String id;
  final String itemId;
  final String levelId;
  final DateTime startDate;
  final String? description;
  final List<CertificateSchemeFile> files;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? itemName;
  final String? levelName;

  ProjectCertificateScheme({
    required this.id,
    required this.itemId,
    required this.levelId,
    required this.startDate,
    this.description,
    required this.files,
    this.createdAt,
    this.updatedAt,
    this.itemName,
    this.levelName,
  });

  factory ProjectCertificateScheme.fromJson(Map<String, dynamic> json) {
    // Handle different data structures
    String? itemName = json['itemName'];
    String? levelName = json['levelName'];
    String? itemId = json['itemId'];
    String? levelId = json['levelId'];
    
    // Check if item/level are nested objects or direct IDs
    if (json['item'] != null) {
      if (json['item'] is Map) {
        // Nested object structure
        itemName = json['item']['name'];
        itemId = json['item']['_id'];
      } else if (json['item'] is String) {
        // Direct ID structure
        itemId = json['item'];
        // We'll need to fetch item name separately or leave it null
      }
    }
    
    if (json['level'] != null) {
      if (json['level'] is Map) {
        // Nested object structure
        levelName = json['level']['name'];
        levelId = json['level']['_id'];
      } else if (json['level'] is String) {
        // Direct ID structure
        levelId = json['level'];
        // We'll need to fetch level name separately or leave it null
      }
    }
    
    return ProjectCertificateScheme(
      id: json['_id'] ?? '',
      itemId: itemId ?? '',
      levelId: levelId ?? '',
      startDate: DateTime.tryParse(json['startDate'] ?? '') ?? DateTime.now(),
      description: json['description'],
      files: (json['files'] as List? ?? [])
          .map((file) => CertificateSchemeFile.fromJson(file))
          .toList(),
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt']) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt']) : null,
      itemName: itemName,
      levelName: levelName,
    );
  }
}

class CertificateSchemeFile {
  final String original;
  final String stored;
  final String? description;
  final DateTime? uploadedAt;

  CertificateSchemeFile({
    required this.original,
    required this.stored,
    this.description,
    this.uploadedAt,
  });

  factory CertificateSchemeFile.fromJson(Map<String, dynamic> json) {
    return CertificateSchemeFile(
      original: json['original'] ?? '',
      stored: json['stored'] ?? '',
      description: json['description'],
      uploadedAt: json['uploadedAt'] != null ? DateTime.tryParse(json['uploadedAt']) : null,
    );
  }
}

class ProjectCertificateSchemesScreen extends StatefulWidget {
  const ProjectCertificateSchemesScreen({super.key});

  @override
  State<ProjectCertificateSchemesScreen> createState() => _ProjectCertificateSchemesScreenState();
}

class _ProjectCertificateSchemesScreenState extends State<ProjectCertificateSchemesScreen> {
  List<ProjectCertificateScheme> certificateSchemes = [];
  List<ProjectCertificateScheme> filteredCertificateSchemes = [];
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
    final loadedCompanyId = prefs.getString('companyId');
    final loadedProjectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
    final loadedProjectName = prefs.getString('current_project_name');
    
    print('=== Loading IDs from SharedPreferences ===');
    print('Company ID: $loadedCompanyId');
    print('Project ID: $loadedProjectId');
    print('Project Name: $loadedProjectName');
    print('=== End Loading IDs ===');
    
    setState(() {
      companyId = loadedCompanyId;
      projectId = loadedProjectId;
      currentProjectName = loadedProjectName;
    });
    
    if (companyId != null && projectId != null) {
      print('IDs loaded successfully, loading certificate schemes...');
      _loadProjectCertificateSchemes();
    } else {
      print('Missing IDs - Company ID: $companyId, Project ID: $projectId');
      setState(() {
        isLoading = false;
        error = 'Company ID or Project ID not found in preferences. Company ID: $companyId, Project ID: $projectId';
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProjectCertificateSchemes() async {
    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      if (companyId == null || projectId == null) {
        throw Exception('Company ID or Project ID not found');
      }
      
      final url = '${ApiConfig.baseUrl}/get-schemes?companyId=$companyId&projectId=$projectId';
      print('Loading certificate schemes from: $url');
      print('Company ID: $companyId');
      print('Project ID: $projectId');
      
      final response = await http.get(Uri.parse(url));
      
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('Parsed data count: ${data.length}');
        print('Sample data: ${data.isNotEmpty ? data.first : 'No data'}');
        
        try {
          print('Starting to parse ${data.length} certificate schemes...');
          final parsedSchemes = <ProjectCertificateScheme>[];
          
          // Load items and levels for name resolution
          final items = await _loadItems();
          final levels = await _loadLevels();
          
          for (int i = 0; i < data.length; i++) {
            try {
              var scheme = ProjectCertificateScheme.fromJson(data[i]);
              
              // Resolve item and level names if they're missing
              if (scheme.itemName == null && scheme.itemId.isNotEmpty) {
                final item = items.firstWhere(
                  (item) => item['_id'] == scheme.itemId,
                  orElse: () => {'name': 'Unknown Item'},
                );
                scheme = ProjectCertificateScheme(
                  id: scheme.id,
                  itemId: scheme.itemId,
                  levelId: scheme.levelId,
                  startDate: scheme.startDate,
                  description: scheme.description,
                  files: scheme.files,
                  createdAt: scheme.createdAt,
                  updatedAt: scheme.updatedAt,
                  itemName: item['name'],
                  levelName: scheme.levelName,
                );
              }
              
              if (scheme.levelName == null && scheme.levelId.isNotEmpty) {
                final level = levels.firstWhere(
                  (level) => level['_id'] == scheme.levelId,
                  orElse: () => {'name': 'Unknown Level'},
                );
                scheme = ProjectCertificateScheme(
                  id: scheme.id,
                  itemId: scheme.itemId,
                  levelId: scheme.levelId,
                  startDate: scheme.startDate,
                  description: scheme.description,
                  files: scheme.files,
                  createdAt: scheme.createdAt,
                  updatedAt: scheme.updatedAt,
                  itemName: scheme.itemName,
                  levelName: level['name'],
                );
              }
              
              parsedSchemes.add(scheme);
              print('Successfully parsed scheme $i: ${scheme.itemName} - ${scheme.levelName}');
            } catch (e) {
              print('Error parsing scheme $i: $e');
              print('Scheme data: ${data[i]}');
            }
          }
          
          setState(() {
            certificateSchemes = parsedSchemes;
            filteredCertificateSchemes = List.from(certificateSchemes);
            isLoading = false;
          });
          print('Successfully loaded ${certificateSchemes.length} certificate schemes');
        } catch (parseError) {
          print('Error parsing certificate schemes: $parseError');
          setState(() {
            error = 'Error parsing certificate schemes: $parseError';
            isLoading = false;
          });
        }
      } else {
        print('Error response: ${response.statusCode} - ${response.body}');
        setState(() {
          error = 'Failed to load certificate schemes: ${response.statusCode} - ${response.body}';
          isLoading = false;
        });
      }
    } catch (e) {
      print('Exception loading certificate schemes: $e');
      setState(() {
        error = 'Error loading certificate schemes: $e';
        isLoading = false;
      });
    }
  }

  Future<List<Map<String, dynamic>>> _loadItems() async {
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-items'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((item) => Map<String, dynamic>.from(item)).toList();
      }
    } catch (e) {
      print('Error loading items: $e');
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> _loadLevels() async {
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-levels'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((level) => Map<String, dynamic>.from(level)).toList();
      }
    } catch (e) {
      print('Error loading levels: $e');
    }
    return [];
  }

  void _filterCertificateSchemes(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredCertificateSchemes = List.from(certificateSchemes);
      } else {
        filteredCertificateSchemes = certificateSchemes.where((scheme) {
          return (scheme.itemName?.toLowerCase().contains(query.toLowerCase()) ?? false) ||
                 (scheme.levelName?.toLowerCase().contains(query.toLowerCase()) ?? false) ||
                 (scheme.description?.toLowerCase().contains(query.toLowerCase()) ?? false) ||
                 scheme.files.any((file) => 
                   file.original.toLowerCase().contains(query.toLowerCase()) ||
                   (file.description?.toLowerCase().contains(query.toLowerCase()) ?? false)
                 );
        }).toList();
      }
    });
  }

  void _showCertificateSchemeDetails(ProjectCertificateScheme scheme) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Certificate Scheme Details',
          style: GoogleFonts.lato(fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Item:', scheme.itemName ?? 'Unknown'),
              _buildDetailRow('Level:', scheme.levelName ?? 'Unknown'),
              _buildDetailRow('Start Date:', _formatDate(scheme.startDate)),
              if (scheme.description != null)
                _buildDetailRow('Description:', scheme.description!),
              _buildDetailRow('Files:', '${scheme.files.length} files'),
              if (scheme.createdAt != null)
                _buildDetailRow('Created:', _formatDate(scheme.createdAt!)),
              if (scheme.updatedAt != null)
                _buildDetailRow('Updated:', _formatDate(scheme.updatedAt!)),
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

  void _showPdfViewer(String fileName, String pdfUrl) {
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
          ),
          body: SfPdfViewer.network(
            pdfUrl,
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
    return DateFormat('dd/MM/yyyy').format(date);
  }

  Widget _buildCertificateSchemeCard(ProjectCertificateScheme scheme) {
    final totalFiles = scheme.files.length;
    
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
            // Header with Item and File Count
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
                      scheme.itemName ?? 'Unknown Item',
                      style: GoogleFonts.lato(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF001F54),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E40AF).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF1E40AF).withOpacity(0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.verified,
                        color: Color(0xFF1E40AF),
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$totalFiles files',
                        style: GoogleFonts.lato(
                          color: const Color(0xFF1E40AF),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Level and Start Date
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Level',
                          style: GoogleFonts.lato(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          scheme.levelName ?? 'Unknown Level',
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF374151),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Start Date',
                          style: GoogleFonts.lato(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatDate(scheme.startDate),
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF374151),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Description if available
            if (scheme.description != null && scheme.description!.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Description',
                      style: GoogleFonts.lato(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      scheme.description!,
                      style: GoogleFonts.lato(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF374151),
                      ),
                    ),
                  ],
                ),
              ),
            
            // Certificate Files Section
            if (scheme.files.isNotEmpty) ...[
              Text(
                'Certificate Files (${scheme.files.length})',
                style: GoogleFonts.lato(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF001F54),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: scheme.files.map((file) {
                  final isPdf = file.original.toLowerCase().endsWith('.pdf');
                  return GestureDetector(
                    onTap: isPdf ? () => _showPdfViewer(
                      file.original,
                      '${ApiConfig.baseUrl}/certificate-schemes/$companyId/$projectId/${file.stored}',
                    ) : null,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E40AF).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              isPdf ? Icons.picture_as_pdf : Icons.description,
                              size: 24,
                              color: const Color(0xFF1E40AF),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            file.original,
                            style: GoogleFonts.lato(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF374151),
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (isPdf) ...[
                            const SizedBox(height: 4),
                            Icon(
                              Icons.visibility,
                              color: Colors.grey.shade600,
                              size: 16,
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],
            
            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showCertificateSchemeDetails(scheme),
                    icon: const Icon(Icons.visibility, size: 18),
                    label: Text(
                      'View Details',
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
                  child: OutlinedButton.icon(
                    onPressed: () {
                      // TODO: Implement edit functionality
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              const Icon(Icons.info, color: Colors.white),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Edit functionality coming soon',
                                  style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                          backgroundColor: Colors.orange,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      );
                    },
                    icon: const Icon(Icons.edit, size: 18),
                    label: Text(
                      'Edit',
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
                    onPressed: () {
                      // TODO: Implement delete functionality
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              const Icon(Icons.delete, color: Colors.white),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Delete functionality coming soon',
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
                    },
                    icon: const Icon(Icons.delete, size: 18),
                    label: Text(
                      'Delete',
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

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const AddCertificateSchemeScreen(),
            ),
          );
          
          // Refresh the list when returning from add screen
          if (result == true) {
            print('Add screen returned success, refreshing certificate schemes...');
            _loadProjectCertificateSchemes();
          } else {
            print('Add screen returned: $result');
          }
        },
        backgroundColor: const Color(0xFF001F54),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(
          'Add Certificate Scheme',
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
                        hintText: 'Search certificate schemes...',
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
                        _filterCertificateSchemes(value);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _filterCertificateSchemes(_searchController.text),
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

            // Certificate Schemes list
            Expanded(
              child: isLoading
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 16),
                          Text(
                            'Loading certificate schemes...',
                            style: GoogleFonts.lato(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadProjectCertificateSchemes,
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
                                          'Failed to fetch certificate schemes',
                                          style: GoogleFonts.lato(
                                            fontSize: 18,
                                            color: Colors.grey[700],
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        ElevatedButton(
                                          onPressed: _loadProjectCertificateSchemes,
                                          child: Text('Retry', style: GoogleFonts.lato()),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              ],
                            )
                          : filteredCertificateSchemes.isEmpty
                              ? ListView(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(top: 100),
                                      child: Center(
                                        child: Column(
                                          children: [
                                            Icon(Icons.verified_outlined, size: 60, color: Colors.grey[600]),
                                            const SizedBox(height: 10),
                                            Text(
                                              certificateSchemes.isEmpty ? 'No certificate schemes found' : 'No certificate schemes match your search',
                                              style: GoogleFonts.lato(
                                                fontSize: 18,
                                                color: Colors.grey[700],
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                              )],
                                  )
                                
                              : ListView.separated(
                                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                                  itemCount: filteredCertificateSchemes.length,
                                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final scheme = filteredCertificateSchemes[index];
                                    return Material(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(16),
                                        onTap: () {
                                          _showCertificateSchemeDetails(scheme);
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
                                                    Icons.verified_outlined,
                                                    size: isTablet ? 32 : 28,
                                                    color: const Color(0xFF1E40AF),
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Text(
                                                          scheme.itemName ?? 'Unknown Item',
                                                          style: GoogleFonts.lato(
                                                            fontSize: isTablet ? 18 : 16,
                                                            fontWeight: FontWeight.w600,
                                                            color: const Color(0xFF001F54),
                                                          ),
                                                        ),
                                                        Text(
                                                          scheme.levelName ?? 'Unknown Level',
                                                          style: GoogleFonts.lato(
                                                            fontSize: isTablet ? 14 : 12,
                                                            color: Colors.grey[600],
                                                          ),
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
                                                        if (scheme.files.isNotEmpty) {
                                                          final firstFile = scheme.files.first;
                                                          final isPdf = firstFile.original.toLowerCase().endsWith('.pdf');
                                                          if (isPdf) {
                                                            _showPdfViewer(
                                                              firstFile.original,
                                                              '${ApiConfig.baseUrl}/certificate-schemes/$companyId/$projectId/${firstFile.stored}',
                                                            );
                                                          }
                                                        }
                                                      } else if (value == 'details') {
                                                        _showCertificateSchemeDetails(scheme);
                                                      }
                                                    },
                                                    itemBuilder: (context) => [
                                                      if (scheme.files.isNotEmpty)
                                                        PopupMenuItem<String>(
                                                          value: 'view',
                                                          child: Row(
                                                            children: [
                                                              Icon(Icons.visibility, color: Colors.blue[600]),
                                                              const SizedBox(width: 8),
                                                              Text(
                                                                'View',
                                                                style: GoogleFonts.lato(
                                                                  color: Colors.blue[600],
                                                                  fontWeight: FontWeight.w500,
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      PopupMenuItem<String>(
                                                        value: 'details',
                                                        child: Row(
                                                          children: [
                                                            Icon(Icons.info, color: Colors.green[600]),
                                                            const SizedBox(width: 8),
                                                            Text(
                                                              'Details',
                                                              style: GoogleFonts.lato(
                                                                color: Colors.green[600],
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
                                                  Icon(Icons.calendar_today, size: 16, color: Colors.grey[500]),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'Start: ${_formatDate(scheme.startDate)}',
                                                    style: GoogleFonts.lato(
                                                      fontSize: 12,
                                                      color: Colors.grey[600],
                                                    ),
                                                  ),
                                                  const SizedBox(width: 16),
                                                  Icon(Icons.folder, size: 16, color: Colors.grey[500]),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'Files: ${scheme.files.length}',
                                                    style: GoogleFonts.lato(
                                                      fontSize: 12,
                                                      color: Colors.grey[600],
                                                    ),
                                                  ),
                                                  const Spacer(),
                                                  Text(
                                                    scheme.createdAt != null ? _formatDate(scheme.createdAt!) : 'Unknown date',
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
            
          ],
        ),
      ),
    );
  }
} 