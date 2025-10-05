import 'dart:convert';
import 'package:assurement/config/api_config.dart';
import 'dart:io';
import 'package:assurement/config/api_config.dart';
import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';
import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';
import 'package:file_picker/file_picker.dart';
import 'package:assurement/config/api_config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:assurement/config/api_config.dart';
const String BASE_URL = "${ApiConfig.baseUrl}";
class DrawingFile {
  final File file;
  final String originalName;
  final String? description;
  final DateTime uploadedAt;

  DrawingFile({
    required this.file,
    required this.originalName,
    this.description,
    required this.uploadedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'originalName': originalName,
      'description': description,
      'uploadedAt': uploadedAt.toIso8601String(),
    };
  }
}

class DrawingGroup {
  final DrawingFile mainDrawing;
  final List<DrawingFile> childDrawings;

  DrawingGroup({
    required this.mainDrawing,
    required this.childDrawings,
  });

  Map<String, dynamic> toJson() {
    return {
      'mainDrawing': mainDrawing.toJson(),
      'childDrawings': childDrawings.map((child) => child.toJson()).toList(),
    };
  }
}

class AddDrawingScreen extends StatefulWidget {
  const AddDrawingScreen({super.key});

  @override
  State<AddDrawingScreen> createState() => _AddDrawingScreenState();
}

class _AddDrawingScreenState extends State<AddDrawingScreen> {
  final _formKey = GlobalKey<FormState>();
  
  bool isSubmitting = false;
  bool isLoading = true;

  // IDs from SharedPreferences
  String? projectId;
  String? companyId;
  String? userId;
  String? currentProjectName;

  // Form data - New structure for multiple main drawings with SUBLEMENTARY DRAWINGs
  List<DrawingGroup> drawingGroups = [];

  // Drawing type options
  final List<Map<String, String>> drawingTypeOptions = [
    {'value': 'main', 'label': 'Main Drawing', 'description': 'Primary project drawings'},
    {'value': 'child', 'label': 'SUBLEMENTARY DRAWING', 'description': 'Supporting or detail drawings'},
  ];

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
    setState(() {
      companyId = prefs.getString('companyId');
      projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
      userId = prefs.getString('userId');
      currentProjectName = prefs.getString('current_project_name');
    });
    
    if (companyId != null && projectId != null) {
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

  Future<void> _addMainDrawing() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'PDF'],
        allowMultiple: false,
      );
      
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        final mainDrawing = DrawingFile(
          file: File(file.path!),
          originalName: file.name,
          uploadedAt: DateTime.now(),
        );
        
        setState(() {
          drawingGroups.add(DrawingGroup(
            mainDrawing: mainDrawing,
            childDrawings: [],
          ));
        });
        
        _showSuccessSnackBar('Main drawing added successfully!');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to pick main drawing: $e');
    }
  }

  Future<void> _addChildDrawings(int groupIndex) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'PDF'],
        allowMultiple: true,
      );
      
      if (result != null) {
        final newChildDrawings = result.files.map((file) => DrawingFile(
          file: File(file.path!),
          originalName: file.name,
          uploadedAt: DateTime.now(),
        )).toList();
        
        setState(() {
          drawingGroups[groupIndex] = DrawingGroup(
            mainDrawing: drawingGroups[groupIndex].mainDrawing,
            childDrawings: [...drawingGroups[groupIndex].childDrawings, ...newChildDrawings],
          );
        });
        
        _showSuccessSnackBar('${newChildDrawings.length} SUBLEMENTARY DRAWING(s) added successfully!');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to pick SUBLEMENTARY DRAWINGs: $e');
    }
  }

  void _removeDrawingGroup(int index) {
    setState(() {
      drawingGroups.removeAt(index);
    });
  }

  void _removeChildDrawing(int groupIndex, int childIndex) {
    setState(() {
      final group = drawingGroups[groupIndex];
      final updatedChildDrawings = List<DrawingFile>.from(group.childDrawings);
      updatedChildDrawings.removeAt(childIndex);
      
      drawingGroups[groupIndex] = DrawingGroup(
        mainDrawing: group.mainDrawing,
        childDrawings: updatedChildDrawings,
      );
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
    if (drawingGroups.isEmpty) {
      _showErrorSnackBar('Please add at least one drawing group');
      return;
    }

    if (companyId == null || projectId == null) {
      _showErrorSnackBar('Company ID or Project ID not found');
      return;
    }

    setState(() => isSubmitting = true);

    try {
      final request = http.MultipartRequest('POST', Uri.parse('${ApiConfig.baseUrl}/store-draw'));
      
      // Add basic fields
      request.fields['companyId'] = companyId!;
      request.fields['projectsId'] = projectId!;

      // Create the mainDrawingGroups structure
      final allMainFiles = <File>[];
      final allChildFiles = <File>[];
      
      for (final group in drawingGroups) {
        allMainFiles.add(group.mainDrawing.file);
        allChildFiles.addAll(group.childDrawings.map((child) => child.file));
      }

      final mainDrawingGroups = drawingGroups.asMap().entries.map((entry) {
        final groupIndex = entry.key;
        final group = entry.value;
        final mainIndex = allMainFiles.indexOf(group.mainDrawing.file);
        final childIndices = group.childDrawings.map((child) => 
          allChildFiles.indexOf(child.file)
        ).toList();
        
        return {
          'mainIndex': mainIndex,
          'childIndices': childIndices,
        };
      }).toList();

      request.fields['mainDrawingGroups'] = jsonEncode(mainDrawingGroups);

      // Add all main files
      for (final file in allMainFiles) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'mainDrawings',
            file.path,
          ),
        );
      }

      // Add all child files
      for (final file in allChildFiles) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'childDrawings',
            file.path,
          ),
        );
      }

      final response = await request.send();
      final responseString = await response.stream.bytesToString();
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        _showSuccessSnackBar('Drawings added successfully!');
        Navigator.of(context).pop();
      } else {
        print('Error response: $responseString');
        _showErrorSnackBar('Failed to add drawings (${response.statusCode})');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to add drawings: $e');
      print('Error submitting form: $e');
    } finally {
      setState(() => isSubmitting = false);
    }
  }

  Widget _buildDrawingGroups() {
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
                Icons.picture_as_pdf,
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
                    'Drawing Groups',
                    style: GoogleFonts.lato(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF001F54),
                    ),
                  ),
                  Text(
                    '${drawingGroups.length} group(s) created',
                    style: GoogleFonts.lato(
                      fontSize: 14,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
          ElevatedButton.icon(
              onPressed: _addMainDrawing,
              icon: const Icon(Icons.add),
              label: Text(
                'Choose Drawing',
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
        
        if (drawingGroups.isNotEmpty)
          ...drawingGroups.asMap().entries.map((entry) {
            final groupIndex = entry.key;
            final group = entry.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                children: [
                  // Group header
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
                        Expanded(
                          child: Text(
                            'Drawing Group ${groupIndex + 1}',
                            style: GoogleFonts.lato(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xff1d285f),
                            ),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _addChildDrawings(groupIndex),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Add Child'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: () => _removeDrawingGroup(groupIndex),
                          icon: const Icon(Icons.delete, size: 16),
                          label: const Text('Remove'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Main drawing
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Main Drawing:',
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF374151),
                          ),
                        ),
                        const SizedBox(height: 8),
                                                 GestureDetector(
                           onTap: () => _showPdfViewer(
                             group.mainDrawing.originalName,
                             group.mainDrawing.file,
                           ),
                           child: Container(
                             padding: const EdgeInsets.all(12),
                             decoration: BoxDecoration(
                               color: Colors.white,
                               borderRadius: BorderRadius.circular(8),
                               border: Border.all(color: Colors.red.withOpacity(0.3)),
                             ),
                             child: Row(
                               children: [
                                 Icon(
                                   Icons.picture_as_pdf,
                                   color: Colors.red,
                                   size: 24,
                                 ),
                                 const SizedBox(width: 12),
                                 Expanded(
                                   child: Text(
                                     group.mainDrawing.originalName,
                                     style: GoogleFonts.lato(
                                       fontSize: 14,
                                       fontWeight: FontWeight.w500,
                                       color: const Color(0xFF374151),
                                     ),
                                   ),
                                 ),
                                 Icon(
                                   Icons.visibility,
                                   color: Colors.grey.shade600,
                                   size: 20,
                                 ),
                               ],
                             ),
                           ),
                         ),
                      ],
                    ),
                  ),
                  
                  // SUBLEMENTARY DRAWINGs
                  if (group.childDrawings.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SUBLEMENTARY DRAWINGs (${group.childDrawings.length}):',
                            style: GoogleFonts.lato(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF374151),
                            ),
                          ),
                          const SizedBox(height: 8),
                                                     ...group.childDrawings.asMap().entries.map((childEntry) {
                             final childIndex = childEntry.key;
                             final childDrawing = childEntry.value;
                             return Container(
                               margin: const EdgeInsets.only(bottom: 8),
                               padding: const EdgeInsets.all(12),
                               decoration: BoxDecoration(
                                 color: Colors.white,
                                 borderRadius: BorderRadius.circular(8),
                                 border: Border.all(color: Colors.blue.withOpacity(0.3)),
                               ),
                               child: Row(
                                 children: [
                                   GestureDetector(
                                     onTap: () => _showPdfViewer(
                                       childDrawing.originalName,
                                       childDrawing.file,
                                     ),
                                     child: Row(
                                       children: [
                                         Icon(
                                           Icons.picture_as_pdf,
                                           color: Colors.blue,
                                           size: 20,
                                         ),
                                         const SizedBox(width: 12),
                                         Expanded(
                                           child: Text(
                                             childDrawing.originalName,
                                             style: GoogleFonts.lato(
                                               fontSize: 14,
                                               fontWeight: FontWeight.w500,
                                               color: const Color(0xFF374151),
                                             ),
                                           ),
                                         ),
                                         Icon(
                                           Icons.visibility,
                                           color: Colors.grey.shade600,
                                           size: 16,
                                         ),
                                       ],
                                     ),
                                   ),
                                   const SizedBox(width: 8),
                                   ElevatedButton(
                                     onPressed: () => _removeChildDrawing(groupIndex, childIndex),
                                     style: ElevatedButton.styleFrom(
                                       backgroundColor: Colors.red,
                                       foregroundColor: Colors.white,
                                       padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                       shape: RoundedRectangleBorder(
                                         borderRadius: BorderRadius.circular(4),
                                       ),
                                     ),
                                     child: const Text('Remove'),
                                   ),
                                 ],
                               ),
                             );
                           }).toList(),
                        ],
                      ),
                    ),
                ],
              ),
            );
          }).toList()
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
                    Icons.picture_as_pdf_outlined,
                    color: const Color(0xFF9CA3AF),
                    size: 32,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No drawing groups added',
                    style: GoogleFonts.lato(
                      color: const Color(0xFF9CA3AF),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Add a main drawing to get started',
                    style: GoogleFonts.lato(
                      color: const Color(0xFF9CA3AF),
                      fontSize: 12,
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
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Add Drawing',
          style: GoogleFonts.lato(
            fontSize: screenWidth * 0.045,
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
                      padding: EdgeInsets.all(screenWidth * 0.05),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(screenWidth * 0.04),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: screenWidth * 0.05,
                            offset: Offset(0, screenHeight * 0.005),
                          ),
                        ],
                      ),
                      child: CircularProgressIndicator(
                        color: const Color(0xff1d285f),
                        strokeWidth: screenWidth * 0.01,
                      ),
                    ),
                    SizedBox(height: screenHeight * 0.025),
                    Text(
                      'Loading form data...',
                      style: GoogleFonts.lato(
                        fontSize: screenWidth * 0.04,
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
                padding: EdgeInsets.all(screenWidth * 0.04),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Section
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(screenWidth * 0.05),
                        decoration: BoxDecoration(
                          color: const Color(0xff1d285f),
                          borderRadius: BorderRadius.circular(screenWidth * 0.04),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: screenWidth * 0.025,
                              offset: Offset(0, screenHeight * 0.005),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(screenWidth * 0.02),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(screenWidth * 0.02),
                              ),
                              child: Icon(
                                Icons.picture_as_pdf,
                                color: Colors.white,
                                size: screenWidth * 0.06,
                              ),
                            ),
                            SizedBox(width: screenWidth * 0.03),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Add Project Drawing',
                                    style: GoogleFonts.lato(
                                      fontSize: screenWidth * 0.05,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(height: screenHeight * 0.005),
                                  Text(
                                    'Upload main and SUBLEMENTARY DRAWINGs for your project',
                                    style: GoogleFonts.lato(
                                      fontSize: screenWidth * 0.035,
                                      color: Colors.white.withOpacity(0.8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: screenHeight * 0.03),

                      // Drawing Groups Section
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(screenWidth * 0.05),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(screenWidth * 0.04),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: screenWidth * 0.025,
                              offset: Offset(0, screenHeight * 0.005),
                            ),
                          ],
                        ),
                        child: _buildDrawingGroups(),
                      ),
                      SizedBox(height: screenHeight * 0.03),

                      // Submit Button
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(screenWidth * 0.05),
                        child: Center(
                          child: SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: (isSubmitting || drawingGroups.isEmpty) ? null : _submitForm,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xff1d285f),
                                foregroundColor: Colors.white,
                                padding: EdgeInsets.symmetric(vertical: screenHeight * 0.02),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(screenWidth * 0.03),
                                ),
                                elevation: 2,
                              ),
                              child: isSubmitting
                                  ? Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: screenWidth * 0.05,
                                          height: screenWidth * 0.05,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: screenWidth * 0.005,
                                          ),
                                        ),
                                        SizedBox(width: screenWidth * 0.03),
                                        Text(
                                          'Submitting...',
                                          style: GoogleFonts.lato(
                                            fontSize: screenWidth * 0.04,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Text(
                                      'Add Drawing',
                                      style: GoogleFonts.lato(
                                        fontSize: screenWidth * 0.04,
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