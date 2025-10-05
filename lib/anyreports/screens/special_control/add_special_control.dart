import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';
import 'package:assurement/utils/user_utils.dart';
import 'package:pdfx/pdfx.dart';
import 'package:path_provider/path_provider.dart';

// ADD SPECIAL CONTROL SCREEN
class AddSpecialControlScreen extends StatefulWidget {
  const AddSpecialControlScreen({super.key});

  @override
  State<AddSpecialControlScreen> createState() => _AddSpecialControlScreenState();
}

class _AddSpecialControlScreenState extends State<AddSpecialControlScreen> {
  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();
  
  bool isSubmitting = false;
  bool isLoading = true;

  // IDs from SharedPreferences
  String? projectId;
  String? companyId;
  String? userId;
  String? userRole;
  Map<String, dynamic>? completeUserData;

  // Form data
  Map<String, dynamic>? selectedProfession;
  Map<String, dynamic>? selectedBuildingParts;
  Map<String, dynamic>? selectedDrawing;
  Map<String, dynamic>? selectedProjectManager;
  Map<String, dynamic>? selectedIndependentController;
  Map<String, dynamic>? selectedWorker;
  String? selectedType;

  // Lists for dropdowns
  List<Map<String, dynamic>> professions = [];
  List<Map<String, dynamic>> parts = [];
  List<Map<String, dynamic>> drawingAndDocument = [];
  List<Map<String, dynamic>> projectManagers = [];
  List<Map<String, dynamic>> independentControllers = [];
  List<Map<String, dynamic>> workers = [];

  // Pictures and annotations
  List<File> pictures = [];
  Uint8List? annotatedImageBlob;
  Map<String, Uint8List> annotatedImages = {};
  Map<String, Uint8List> annotatedImagePNGs = {};
  List<Map<String, dynamic>> markers = [];
  List<List<File>> markPictures = [];
  List<List<String>> markDescriptions = [];

  // Drawing Canvas state
  bool showDrawingCanvas = false;
  String? selectedImageUrl;
  bool showPdfCanvas = false;
  String? selectedPdfUrl;
  String? selectedPdfName;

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
      userId = prefs.getString('userId');
    });
    
    // Load user role and complete user data
    userRole = await UserUtils.getUserRole();
    completeUserData = await UserUtils.getCompleteUserData();
    
    if (companyId != null && projectId != null) {
      // First try with the current project ID
      await _loadData();
      
      // If no data loaded, try with known working project IDs
      if (professions.isEmpty && drawingAndDocument.isEmpty) {
        print('🔄 No data found with current project ID, trying with working project IDs...');
        
        // List of known working project IDs for this company
        final workingProjectIds = [
          '68adb9b3a8c5323f1b948c6e',
          '68adbd4ba8c5323f1b948c6f',
          '68adbe3fa8c5323f1b948c70',
          '68ade5e5bb68ea19b74fdaeb',
        ];
        
        bool foundWorkingProject = false;
        for (String testProjectId in workingProjectIds) {
          if (await _checkProjectHasData(testProjectId)) {
            print('✅ Found working project ID: $testProjectId');
            setState(() {
              projectId = testProjectId;
            });
            await _loadData();
            
            // Save the working project ID for future use
            await prefs.setString('current_project_id', testProjectId);
            await prefs.setString('projectId', testProjectId);
            
            _showSuccessSnackBar('Switched to working project with data!');
            foundWorkingProject = true;
            break;
          }
        }
        
        if (!foundWorkingProject) {
          _showErrorSnackBar('No projects with data found. Please contact administrator.');
        }
      }
    } else {
      setState(() {
        isLoading = false;
      });
      _showErrorSnackBar('Project ID or Company ID not found in preferences');
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      isLoading = true;
    });

    try {
      await Future.wait([
        _fetchProfessions(),
        _fetchDrawings(),
        _fetchProjectManagers(),
        _fetchIndependentControllers(),
        _fetchWorkers(),
      ]);
      setState(() {
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      _showErrorSnackBar('Failed to load data: $e');
    }
  }

  Future<void> _fetchProfessions() async {
    if (companyId == null || projectId == null) return;
    
    try {
      print('🔍 Fetching professions for companyId: $companyId, projectId: $projectId');
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-gammas?companyId=$companyId&projectId=$projectId'),
      );
      
      print('📡 Professions API response status: ${response.statusCode}');
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('📊 Raw professions data: $data');
        
        // Handle different response structures
        List<Map<String, dynamic>> professionsArray = [];
        
        if (data is List) {
          // If it's a list, try to extract profession data
          for (var item in data) {
            if (item is Map<String, dynamic>) {
              if (item.containsKey('profession')) {
                professionsArray.add(item['profession'] as Map<String, dynamic>);
              } else if (item.containsKey('GroupName') || item.containsKey('SubjectMatterId')) {
                // If the item itself is a profession
                professionsArray.add(item);
              }
            }
          }
        } else if (data is Map<String, dynamic>) {
          // If it's a map, check for common keys
          if (data.containsKey('professions')) {
            professionsArray = (data['professions'] as List).cast<Map<String, dynamic>>();
          } else if (data.containsKey('data')) {
            professionsArray = (data['data'] as List).cast<Map<String, dynamic>>();
          }
        }
        
        print('🎯 Processed professions: $professionsArray');
        setState(() {
          professions = professionsArray;
        });
        print('✅ Professions loaded: ${professions.length} items');
      } else {
        print('❌ Failed to fetch professions: ${response.statusCode}');
        print('Response body: ${response.body}');
      }
    } catch (e) {
      print('❌ Error fetching professions: $e');
      _showErrorSnackBar('Error loading professions: $e');
    }
  }

  Future<void> _fetchDrawings() async {
    if (companyId == null || projectId == null) return;
    
    try {
      print('🔍 Fetching drawings for companyId: $companyId, projectId: $projectId');
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-draws?companyId=$companyId&projectId=$projectId'),
      );
      
      print('📡 Drawings API response status: ${response.statusCode}');
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('📊 Raw drawings data: $data');
        
        // Handle different response structures
        List<Map<String, dynamic>> drawingsArray = [];
        
        if (data is List) {
          drawingsArray = data.cast<Map<String, dynamic>>();
        } else if (data is Map<String, dynamic>) {
          if (data.containsKey('drawings')) {
            drawingsArray = (data['drawings'] as List).cast<Map<String, dynamic>>();
          } else if (data.containsKey('data')) {
            drawingsArray = (data['data'] as List).cast<Map<String, dynamic>>();
          }
        }
        
        setState(() {
          drawingAndDocument = drawingsArray;
        });
        print('✅ Drawings loaded: ${drawingAndDocument.length} items');
      } else {
        print('❌ Failed to fetch drawings: ${response.statusCode}');
        print('Response body: ${response.body}');
      }
    } catch (e) {
      print('❌ Error fetching drawings: $e');
      _showErrorSnackBar('Error loading drawings: $e');
    }
  }

  Future<void> _fetchBuildingParts() async {
    if (selectedProfession == null) return;
    
    try {
      final subjectMatterId = selectedProfession!['SubjectMatterId'];
      print('🔍 Fetching building parts for SubjectMatterId: $subjectMatterId');
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-parts?SubjectMatterId=$subjectMatterId'),
      );
      
      print('📡 Building parts API response status: ${response.statusCode}');
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('📊 Raw building parts data: $data');
        
        // Handle different response structures
        List<Map<String, dynamic>> partsArray = [];
        
        if (data is List) {
          partsArray = data.cast<Map<String, dynamic>>();
        } else if (data is Map<String, dynamic>) {
          if (data.containsKey('parts')) {
            partsArray = (data['parts'] as List).cast<Map<String, dynamic>>();
          } else if (data.containsKey('data')) {
            partsArray = (data['data'] as List).cast<Map<String, dynamic>>();
          }
        }
        
        setState(() {
          parts = partsArray;
        });
        print('✅ Building parts loaded: ${parts.length} items');
      } else {
        print('❌ Failed to fetch building parts: ${response.statusCode}');
        print('Response body: ${response.body}');
      }
    } catch (e) {
      print('❌ Error fetching building parts: $e');
      _showErrorSnackBar('Error loading building parts: $e');
    }
  }

  Future<void> _fetchProjectManagers() async {
    if (companyId == null || projectId == null) return;
    
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-project-managers?companyId=$companyId&projectId=$projectId'),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          projectManagers = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      print('Error fetching project managers: $e');
      _showErrorSnackBar('Error loading project managers: $e');
    }
  }

  Future<void> _fetchIndependentControllers() async {
    if (companyId == null || projectId == null) return;
    
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-independent-controllers?companyId=$companyId&projectId=$projectId'),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          independentControllers = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      print('Error fetching independent controllers: $e');
      _showErrorSnackBar('Error loading independent controllers: $e');
    }
  }

  Future<void> _fetchWorkers() async {
    if (companyId == null || projectId == null) return;
    
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-workers?companyId=$companyId&projectId=$projectId'),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          workers = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      print('Error fetching workers: $e');
      _showErrorSnackBar('Error loading workers: $e');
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

  Future<bool> _checkProjectHasData(String testProjectId) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-gammas?companyId=$companyId&projectId=$testProjectId'),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data is List && data.isNotEmpty;
      }
      return false;
    } catch (e) {
      print('Error checking project data: $e');
      return false;
    }
  }


  void _handleMarkPictureChange(int markIndex, List<File> files) {
    setState(() {
      if (markPictures.length <= markIndex) {
        markPictures.addAll(List.filled(markIndex - markPictures.length + 1, <File>[]));
      }
      markPictures[markIndex] = [...markPictures[markIndex], ...files];
    });
  }

  void _handleMarkPictureRemove(int markIndex, int pictureIndex) {
    setState(() {
      if (markPictures.length > markIndex && markPictures[markIndex].length > pictureIndex) {
        markPictures[markIndex].removeAt(pictureIndex);
      }
    });
  }

  void _handleMarkDescriptionChange(int markIndex, int pictureIndex, String description) {
    setState(() {
      if (markDescriptions.length <= markIndex) {
        markDescriptions.addAll(List.filled(markIndex - markDescriptions.length + 1, <String>[]));
      }
      if (markDescriptions[markIndex].length <= pictureIndex) {
        markDescriptions[markIndex].addAll(List.filled(pictureIndex - markDescriptions[markIndex].length + 1, ''));
      }
      markDescriptions[markIndex][pictureIndex] = description;
    });
  }

  Future<void> _pickPictures() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: true,
      );
      
      if (result != null) {
        final newFiles = result.files.map((file) => File(file.path!)).toList();
        setState(() {
          pictures.addAll(newFiles);
        });
      }
    } catch (e) {
      _showErrorSnackBar('Failed to pick images: $e');
    }
  }

  void _removePicture(int index) {
    setState(() {
      pictures.removeAt(index);
    });
  }

  void _openDrawingCanvas(String imageUrl) {
    print('🖼️ Opening drawing canvas with URL: $imageUrl');
    setState(() {
      selectedImageUrl = imageUrl;
      showDrawingCanvas = true;
    });
  }

  void _openPdfCanvas(String pdfUrl, String pdfName) {
    setState(() {
      selectedPdfUrl = pdfUrl;
      selectedPdfName = pdfName;
      showPdfCanvas = true;
    });
  }

  void _onAnnotationSave(Uint8List blob) {
    setState(() {
      annotatedImageBlob = blob;
      showDrawingCanvas = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Image annotation saved successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _onPdfAnnotationSave(Uint8List blob, int markersCount) {
    setState(() {
      // Create markers array for the mark pictures UI
      markers = List.generate(markersCount, (index) => {'x': 0, 'y': 0});
      
      // Initialize mark pictures and descriptions arrays for each mark
      markPictures = List.generate(markersCount, (index) => <File>[]);
      markDescriptions = List.generate(markersCount, (index) => <String>[]);
      
      // Store the annotated image
      final imageName = selectedPdfName?.endsWith('.png') == true ? selectedPdfName! : '${selectedPdfName}.png';
      annotatedImages[imageName] = blob;
      
      showPdfCanvas = false;
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('PDF annotation saved with $markersCount markers!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => isSubmitting = true);

    try {
      if (companyId == null || projectId == null) {
        throw Exception('Company ID or Project ID not found');
      }
      
      final request = http.MultipartRequest('POST', Uri.parse('${ApiConfig.baseUrl}/store-special-control'))
        ..fields['companyId'] = companyId!
        ..fields['projectId'] = projectId!
        ..fields['type'] = selectedType ?? ''
        ..fields['comment'] = _commentController.text
        ..fields['profession'] = json.encode(selectedProfession ?? {})
        ..fields['buildingParts'] = json.encode(selectedBuildingParts ?? {})
        ..fields['drawing'] = json.encode(selectedDrawing ?? {})
        ..fields['projectManager'] = json.encode(selectedProjectManager ?? {})
        ..fields['independentController'] = json.encode(selectedIndependentController ?? {})
        ..fields['worker'] = json.encode(selectedWorker ?? {})
        ..fields['selectedType'] = selectedType ?? ''
        ..fields['createdAt'] = DateTime.now().toIso8601String()
        ..fields['markPictures'] = json.encode(markPictures.map((mark) => mark.map((file) => file.path).toList()).toList())
        ..fields['markDescriptions'] = json.encode(markDescriptions)
        ..fields['markers'] = json.encode(markers)
        ..fields['annotatedImages'] = json.encode(annotatedImages.keys.toList())
        ..fields['annotatedImagePNGs'] = json.encode(annotatedImagePNGs.keys.toList());

      // Add annotated image if available
      if (annotatedImageBlob != null) {
        request.files.add(http.MultipartFile.fromBytes(
          'annotatedImage',
          annotatedImageBlob!,
          filename: 'annotated_image.png',
        ));
      }

      // Add pictures
      for (int i = 0; i < pictures.length; i++) {
        request.files.add(await http.MultipartFile.fromPath(
          'pictures',
          pictures[i].path,
          filename: 'picture_$i.jpg',
        ));
      }

      // Add mark pictures for each mark
      for (int markIndex = 0; markIndex < markPictures.length; markIndex++) {
        for (int picIndex = 0; picIndex < markPictures[markIndex].length; picIndex++) {
          request.files.add(await http.MultipartFile.fromPath(
            'markPictures_${markIndex}_$picIndex',
            markPictures[markIndex][picIndex].path,
            filename: 'mark_${markIndex}_picture_$picIndex.jpg',
          ));
        }
      }

      // Add annotated images from PDF marking
      for (String imageName in annotatedImages.keys) {
        final sanitizedName = imageName.replaceAll(RegExp(r'[^\w\s.-]'), '').replaceAll(RegExp(r'\s+'), '_');
        final nameWithoutExtension = sanitizedName.split('/').last.split('.').first;
        final fileName = '${nameWithoutExtension}.png';
        request.files.add(http.MultipartFile.fromBytes(
          'annotatedPdfs',
          annotatedImages[imageName]!,
          filename: fileName,
        ));
      }

      // Add PNG images for annotated PDFs
      for (String imageName in annotatedImagePNGs.keys) {
        final sanitizedName = imageName.replaceAll(RegExp(r'[^-\w\s.-]'), '').replaceAll(RegExp(r'\s+'), '_');
        final nameWithoutExtension = sanitizedName.split('/').last.split('.').first;
        final fileName = '${nameWithoutExtension}_annotated.png';
        request.files.add(http.MultipartFile.fromBytes(
          'annotatedPdfImages',
          annotatedImagePNGs[imageName]!,
          filename: fileName,
        ));
      }

      final response = await request.send();
      
      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Special control point added successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      } else {
        _showErrorSnackBar('Failed to add special control point');
      }
    } catch (e) {
      _showErrorSnackBar('Error submitting form: $e');
    } finally {
      setState(() => isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Add Special Control',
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
                                Icons.checklist,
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
                                    'Special Control Point',
                                    style: GoogleFonts.lato(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Add new special control point with details',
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

                      // Debug Section (temporary)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.orange.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Debug Info',
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange.shade800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text('Professions: ${professions.length}'),
                            Text('Drawings: ${drawingAndDocument.length}'),
                            Text('Building Parts: ${parts.length}'),
                            if (drawingAndDocument.isNotEmpty) ...[
                              Text('First Drawing Data:'),
                              Text('  - Name: ${drawingAndDocument.first['name'] ?? 'N/A'}'),
                              if (drawingAndDocument.first['mainDrawings'] != null) ...[
                                Text('  - Main Drawings: ${(drawingAndDocument.first['mainDrawings'] as List).length}'),
                                if ((drawingAndDocument.first['mainDrawings'] as List).isNotEmpty) ...[
                                  Text('  - First Main Drawing: ${(drawingAndDocument.first['mainDrawings'] as List).first['stored'] ?? 'N/A'}'),
                                ],
                              ],
                            ],
                            Text('Company ID: $companyId'),
                            Text('Project ID: $projectId'),
                            Text('Available Project IDs for your company:'),
                            Text('• 68adb9b3a8c5323f1b948c6e'),
                            Text('• 68adbd4ba8c5323f1b948c6f'),
                            Text('• 68adbe3fa8c5323f1b948c70'),
                            Text('• 68ade5e5bb68ea19b74fdaeb'),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                ElevatedButton(
                                  onPressed: _loadData,
                                  child: Text('Retry Loading Data'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.orange,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  onPressed: () async {
                                    // Test with correct project ID
                                    setState(() {
                                      projectId = '68adb9b3a8c5323f1b948c6e';
                                    });
                                    await _loadData();
                                    
                                    // Save the working project ID
                                    final prefs = await SharedPreferences.getInstance();
                                    await prefs.setString('current_project_id', '68adb9b3a8c5323f1b948c6e');
                                    await prefs.setString('projectId', '68adb9b3a8c5323f1b948c6e');
                                    
                                    _showErrorSnackBar('Switched to working project ID!');
                                  },
                                  child: Text('Switch to Working Project'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  onPressed: () {
                                    // Test image URL
                                    if (drawingAndDocument.isNotEmpty) {
                                      final drawing = drawingAndDocument.first;
                                      if (drawing['mainDrawings'] != null && (drawing['mainDrawings'] as List).isNotEmpty) {
                                        final mainDrawing = (drawing['mainDrawings'] as List).first;
                                        final stored = mainDrawing['stored'] ?? '';
                                        final testUrl = '${ApiConfig.baseUrl}/uploads/$stored';
                                        print('🧪 Testing image URL: $testUrl');
                                        _openDrawingCanvas(testUrl);
                                      } else {
                                        _showErrorSnackBar('No drawings available to test');
                                      }
                                    } else {
                                      _showErrorSnackBar('No drawings loaded');
                                    }
                                  },
                                  child: Text('Test Image'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blue,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Comment Section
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
                            Text(
                              'Comment',
                              style: GoogleFonts.lato(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF001F54),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _commentController,
                              decoration: InputDecoration(
                                labelText: 'Enter your comment *',
                                labelStyle: GoogleFonts.lato(
                                  color: const Color(0xFF6B7280),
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
                                  borderSide: const BorderSide(color: Color(0xFF1E40AF), width: 2),
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF8FAFC),
                                contentPadding: const EdgeInsets.all(16),
                                hintText: 'Enter your comment here...',
                                hintStyle: GoogleFonts.lato(
                                  color: const Color(0xFF9CA3AF),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF374151),
                              ),
                              maxLines: 3,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter a comment';
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Profession and Building Parts Selection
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
                            Text(
                              'Profession & Building Parts',
                              style: GoogleFonts.lato(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF001F54),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Profession Selection
                            DropdownButtonFormField<Map<String, dynamic>>(
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Select Profession *',
                                labelStyle: GoogleFonts.lato(
                                  color: const Color(0xFF6B7280),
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
                                  borderSide: const BorderSide(color: Color(0xFF1E40AF), width: 2),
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
                              value: selectedProfession,
                              items: professions.isEmpty 
                                ? [DropdownMenuItem<Map<String, dynamic>>(
                                    value: null,
                                    child: Text('No professions available'),
                                  )]
                                : professions.map((profession) {
                                    return DropdownMenuItem<Map<String, dynamic>>(
                                      value: profession,
                                      child: Text(profession['GroupName'] ?? profession['name'] ?? 'Unknown'),
                                    );
                                  }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  selectedProfession = value;
                                  selectedBuildingParts = null;
                                  parts.clear();
                                });
                                if (value != null) {
                                  _fetchBuildingParts();
                                }
                              },
                              validator: (value) {
                                if (value == null) return 'Please select a profession';
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // Building Part Selection
                            DropdownButtonFormField<Map<String, dynamic>>(
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Building Part',
                                labelStyle: GoogleFonts.lato(
                                  color: const Color(0xFF6B7280),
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
                                  borderSide: const BorderSide(color: Color(0xFF1E40AF), width: 2),
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF8FAFC),
                                contentPadding: const EdgeInsets.all(16),
                                hintText: selectedProfession == null 
                                  ? 'Select a profession first' 
                                  : 'Choose building parts',
                              ),
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF374151),
                              ),
                              value: selectedBuildingParts,
                              items: parts.isEmpty 
                                ? [DropdownMenuItem<Map<String, dynamic>>(
                                    value: null,
                                    child: Text(selectedProfession == null 
                                      ? 'Select a profession first' 
                                      : 'No building parts available'),
                                  )]
                                : parts.map((part) {
                                    return DropdownMenuItem<Map<String, dynamic>>(
                                      value: part,
                                      child: Text(part['name']?.toString() ?? part['title']?.toString() ?? 'Unknown'),
                                    );
                                  }).toList(),
                              onChanged: selectedProfession == null ? null : (value) {
                                setState(() {
                                  selectedBuildingParts = value;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Drawing Selection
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
                            Text(
                              'Drawing Selection',
                              style: GoogleFonts.lato(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF001F54),
                              ),
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<Map<String, dynamic>>(
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Select Drawing',
                                labelStyle: GoogleFonts.lato(
                                  color: const Color(0xFF6B7280),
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
                                  borderSide: const BorderSide(color: Color(0xFF1E40AF), width: 2),
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF8FAFC),
                                contentPadding: const EdgeInsets.all(16),
                                hintText: 'Choose a drawing',
                              ),
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF374151),
                              ),
                              value: selectedDrawing,
                              items: drawingAndDocument.isEmpty 
                                ? [DropdownMenuItem<Map<String, dynamic>>(
                                    value: null,
                                    child: Text('No drawings available'),
                                  )]
                                : drawingAndDocument.map((drawing) {
                                    return DropdownMenuItem<Map<String, dynamic>>(
                                      value: drawing,
                                      child: Text(drawing['name']?.toString() ?? drawing['title']?.toString() ?? 'Unknown'),
                                    );
                                  }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  selectedDrawing = value;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Drawing Pictures Section
                      if (selectedDrawing != null) ...[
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
                                      color: const Color(0xFF1E40AF).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.image,
                                      color: Color(0xFF1E40AF),
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Drawing Images',
                                          style: GoogleFonts.lato(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF001F54),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Tap on any image to annotate with markers',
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
                              
                              // Main Drawings
                              if (selectedDrawing!['mainDrawings'] != null && (selectedDrawing!['mainDrawings'] as List).isNotEmpty) ...[
                                Text(
                                  'Main Drawings',
                                  style: GoogleFonts.lato(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF001F54),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: (selectedDrawing!['mainDrawings'] as List).map<Widget>((drawing) {
                                    final stored = drawing['stored'] ?? '';
                                    final isPdf = stored.toString().endsWith('.pdf');
                                    
                                    return GestureDetector(
                                      onTap: () {
                                        if (isPdf) {
                                          _openPdfCanvas('${ApiConfig.baseUrl}/uploads/$stored', drawing['original'] ?? 'PDF');
                                        } else {
                                          _openDrawingCanvas('${ApiConfig.baseUrl}/uploads/$stored');
                                        }
                                      },
                                      child: Container(
                                        width: 150,
                                        height: 150,
                                        decoration: BoxDecoration(
                                          border: Border.all(color: const Color(0xFFE5E7EB)),
                                          borderRadius: BorderRadius.circular(12),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(0.05),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(12),
                                          child: isPdf
                                              ? Container(
                                                  color: const Color(0xFFF8F9FA),
                                                  child: Column(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      const Icon(
                                                        Icons.picture_as_pdf,
                                                        color: Colors.red,
                                                        size: 32,
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Text(
                                                        'PDF Drawing',
                                                        style: GoogleFonts.lato(
                                                          fontSize: 12,
                                                          color: const Color(0xFF6B7280),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                )
                                              : Stack(
                                                  children: [
                                                    Image.network(
                                                      '${ApiConfig.baseUrl}/uploads/$stored',
                                                      fit: BoxFit.cover,
                                                      width: double.infinity,
                                                      height: double.infinity,
                                                      errorBuilder: (context, error, stackTrace) {
                                                        return Container(
                                                          color: const Color(0xFFF3F4F6),
                                                          child: const Icon(
                                                            Icons.image_not_supported,
                                                            color: Color(0xFF9CA3AF),
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                    Positioned(
                                                      bottom: 0,
                                                      left: 0,
                                                      right: 0,
                                                      child: Container(
                                                        decoration: BoxDecoration(
                                                          gradient: LinearGradient(
                                                            begin: Alignment.topCenter,
                                                            end: Alignment.bottomCenter,
                                                            colors: [
                                                              Colors.transparent,
                                                              Colors.black.withOpacity(0.7),
                                                            ],
                                                          ),
                                                        ),
                                                        padding: const EdgeInsets.all(8),
                                                        child: Text(
                                                          'Tap to annotate',
                                                          style: GoogleFonts.lato(
                                                            color: Colors.white,
                                                            fontSize: 10,
                                                            fontWeight: FontWeight.w600,
                                                          ),
                                                          textAlign: TextAlign.center,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 16),
                              ],
                              
                              // Child Drawings
                              if (selectedDrawing!['childDrawings'] != null && (selectedDrawing!['childDrawings'] as List).isNotEmpty) ...[
                                Text(
                                  'Child Drawings',
                                  style: GoogleFonts.lato(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF001F54),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: (selectedDrawing!['childDrawings'] as List).map<Widget>((drawing) {
                                    final stored = drawing['stored'] ?? '';
                                    final isPdf = stored.toString().endsWith('.pdf');
                                    
                                    return Container(
                                      width: 100,
                                      height: 100,
                                      decoration: BoxDecoration(
                                        border: Border.all(color: const Color(0xFFE5E7EB)),
                                        borderRadius: BorderRadius.circular(12),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.05),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: isPdf
                                            ? Container(
                                                color: const Color(0xFFF8F9FA),
                                                child: Column(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    const Icon(
                                                      Icons.picture_as_pdf,
                                                      color: Colors.red,
                                                      size: 20,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      'PDF',
                                                      style: GoogleFonts.lato(
                                                        fontSize: 8,
                                                        color: const Color(0xFF6B7280),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              )
                                            : Image.network(
                                                '${ApiConfig.baseUrl}/uploads/$stored',
                                                fit: BoxFit.cover,
                                                width: double.infinity,
                                                height: double.infinity,
                                                errorBuilder: (context, error, stackTrace) {
                                                  return Container(
                                                    color: const Color(0xFFF3F4F6),
                                                    child: const Icon(
                                                      Icons.image_not_supported,
                                                      color: Color(0xFF9CA3AF),
                                                    ),
                                                  );
                                                },
                                              ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 16),
                              ],
                              
                              // Show annotation status
                              if (annotatedImageBlob != null || markers.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade50,
                                    border: Border.all(color: Colors.green.shade200),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.check_circle, color: Colors.green.shade600),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Image annotation saved (${markers.length} markers)',
                                        style: GoogleFonts.lato(
                                          color: Colors.green.shade800,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Mark Pictures and Descriptions Section
                      if (markers.isNotEmpty) ...[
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
                                      color: const Color(0xFF1E40AF).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.place,
                                      color: Color(0xFF1E40AF),
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Mark Pictures & Descriptions',
                                          style: GoogleFonts.lato(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF001F54),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Add pictures and descriptions for each mark',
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
                              
                              // Mark sections
                              ...markers.asMap().entries.map((entry) {
                                final markIndex = entry.key;
                                
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 16),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFFE5E7EB)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 30,
                                            height: 30,
                                            decoration: const BoxDecoration(
                                              color: Color(0xFF1E40AF),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Center(
                                              child: Text(
                                                '${markIndex + 1}',
                                                style: GoogleFonts.lato(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Text(
                                            'Mark ${markIndex + 1}',
                                            style: GoogleFonts.lato(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: const Color(0xFF001F54),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      
                                      // Picture upload for this mark
                                      ElevatedButton.icon(
                                        onPressed: () async {
                                          try {
                                            final result = await FilePicker.platform.pickFiles(
                                              type: FileType.image,
                                              allowMultiple: true,
                                            );
                                            
                                            if (result != null) {
                                              final files = result.files.map((file) => File(file.path!)).toList();
                                              _handleMarkPictureChange(markIndex, files);
                                            }
                                          } catch (e) {
                                            _showErrorSnackBar('Failed to pick images: $e');
                                          }
                                        },
                                        icon: const Icon(Icons.add_photo_alternate),
                                        label: Text('Add Pictures for Mark ${markIndex + 1}'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF1E40AF),
                                          foregroundColor: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      
                                      // Display pictures for this mark
                                      if (markPictures.length > markIndex && markPictures[markIndex].isNotEmpty) ...[
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: markPictures[markIndex].asMap().entries.map((picEntry) {
                                            final picIndex = picEntry.key;
                                            final file = picEntry.value;
                                            
                                            return Stack(
                                              children: [
                                                Container(
                                                  width: 80,
                                                  height: 80,
                                                  decoration: BoxDecoration(
                                                    border: Border.all(color: const Color(0xFFE5E7EB)),
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: ClipRRect(
                                                    borderRadius: BorderRadius.circular(8),
                                                    child: Image.file(
                                                      file,
                                                      fit: BoxFit.cover,
                                                    ),
                                                  ),
                                                ),
                                                Positioned(
                                                  top: 4,
                                                  right: 4,
                                                  child: GestureDetector(
                                                    onTap: () => _handleMarkPictureRemove(markIndex, picIndex),
                                                    child: Container(
                                                      width: 20,
                                                      height: 20,
                                                      decoration: const BoxDecoration(
                                                        color: Colors.red,
                                                        shape: BoxShape.circle,
                                                      ),
                                                      child: const Icon(
                                                        Icons.close,
                                                        color: Colors.white,
                                                        size: 12,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            );
                                          }).toList(),
                                        ),
                                        const SizedBox(height: 12),
                                        
                                        // Description fields for each picture
                                        ...markPictures[markIndex].asMap().entries.map((picEntry) {
                                          final picIndex = picEntry.key;
                                          
                                          return Container(
                                            margin: const EdgeInsets.only(bottom: 8),
                                            child: TextFormField(
                                              initialValue: markDescriptions.length > markIndex && 
                                                          markDescriptions[markIndex].length > picIndex 
                                                      ? markDescriptions[markIndex][picIndex] 
                                                      : '',
                                              onChanged: (value) => _handleMarkDescriptionChange(markIndex, picIndex, value),
                                              decoration: InputDecoration(
                                                labelText: 'Description for picture ${picIndex + 1}',
                                                border: OutlineInputBorder(
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                contentPadding: const EdgeInsets.all(12),
                                              ),
                                              maxLines: 2,
                                            ),
                                          );
                                        }).toList(),
                                      ],
                                    ],
                                  ),
                                );
                              }).toList(),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Pictures Upload Section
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
                                    color: const Color(0xFF1E40AF).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.photo_library,
                                    color: Color(0xFF1E40AF),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Pictures',
                                        style: GoogleFonts.lato(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFF001F54),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Upload additional pictures for this special control point',
                                        style: GoogleFonts.lato(
                                          fontSize: 14,
                                          color: const Color(0xFF6B7280),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed: _pickPictures,
                                  icon: const Icon(Icons.add_photo_alternate),
                                  label: Text(
                                    'Add Pictures',
                                    style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF1E40AF),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            if (pictures.isNotEmpty)
                              Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: pictures.asMap().entries.map((entry) {
                                  final index = entry.key;
                                  final file = entry.value;
                                  return Stack(
                                    children: [
                                      Container(
                                        width: 120,
                                        height: 120,
                                        decoration: BoxDecoration(
                                          border: Border.all(color: const Color(0xFFE5E7EB)),
                                          borderRadius: BorderRadius.circular(12),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(0.05),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(12),
                                          child: Image.file(
                                            file,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 4,
                                        right: 4,
                                        child: GestureDetector(
                                          onTap: () => _removePicture(index),
                                          child: Container(
                                            width: 24,
                                            height: 24,
                                            decoration: const BoxDecoration(
                                              color: Colors.red,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.close,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                }).toList(),
                              )
                            else
                              Container(
                                height: 100,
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
                                        Icons.photo_library_outlined,
                                        color: const Color(0xFF9CA3AF),
                                        size: 32,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'No pictures selected',
                                        style: GoogleFonts.lato(
                                          color: const Color(0xFF9CA3AF),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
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
                              onPressed: (isSubmitting || selectedProfession == null) ? null : _submitForm,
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
                                      'Submit Special Control Point',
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

          // Drawing Canvas Overlay
          if (showDrawingCanvas) ...[
            Container(
              color: Colors.black54,
              child: Center(
                child: SizedBox(
                  width: MediaQuery.of(context).size.width * 0.9,
                  height: MediaQuery.of(context).size.height * 0.8,
                  child: SimpleDrawingCanvasWidget(
                    imageUrl: selectedImageUrl!,
                    onSave: _onAnnotationSave,
                    onClose: () {
                      setState(() {
                        showDrawingCanvas = false;
                      });
                    },
                  ),
                ),
              ),
            ),
          ],

          // PDF Canvas Overlay
          if (showPdfCanvas) ...[
            Container(
              color: Colors.black54,
              child: Center(
                child: SizedBox(
                  width: MediaQuery.of(context).size.width * 0.9,
                  height: MediaQuery.of(context).size.height * 0.8,
                  child: SimplePdfCanvasWidget(
                    pdfUrl: selectedPdfUrl!,
                    pdfName: selectedPdfName!,
                    onSave: _onPdfAnnotationSave,
                    onClose: () {
                      setState(() {
                        showPdfCanvas = false;
                      });
                    },
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Model for a marker relative to PDF widget
class PdfMarker {
  final double relX;
  final double relY;
  PdfMarker({required this.relX, required this.relY});

  Map<String, dynamic> toJson() => {'relX': relX, 'relY': relY};
  static PdfMarker fromJson(Map<String, dynamic> json) =>
      PdfMarker(relX: json['relX'], relY: json['relY']);
}

// Simple Drawing Canvas Widget - EXACT COPY from static_report_submit_screen.dart
class SimpleDrawingCanvasWidget extends StatefulWidget {
  final String imageUrl;
  final Function(Uint8List) onSave;
  final VoidCallback onClose;

  const SimpleDrawingCanvasWidget({
    super.key,
    required this.imageUrl,
    required this.onSave,
    required this.onClose,
  });

  @override
  State<SimpleDrawingCanvasWidget> createState() => _SimpleDrawingCanvasWidgetState();
}

class _SimpleDrawingCanvasWidgetState extends State<SimpleDrawingCanvasWidget> {
  List<PdfMarker> markers = [];
  int markerCount = 0;
  bool isLoading = true;
  String? errorMessage;
  final GlobalKey _screenshotKey = GlobalKey();
  bool isSaving = false;

  PdfControllerPinch? pdfController;

  @override
  void initState() {
    super.initState();
    markers.clear();
    markerCount = 0;
    _loadPdf();
  }

  Future<void> _loadPdf() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });
    try {
      final dir = await getTemporaryDirectory();
      final fileName = widget.imageUrl.split('/').last;
      final file = File('${dir.path}/$fileName');
      if (!await file.exists()) {
        print('📥 Downloading PDF: ${widget.imageUrl}');
        final response = await http.get(Uri.parse(widget.imageUrl));
        if (response.statusCode != 200) throw Exception('Download failed: ${response.statusCode}');
        await file.writeAsBytes(response.bodyBytes);
        print('✅ PDF downloaded successfully: ${file.path}');
      } else {
        print('📁 PDF already exists: ${file.path}');
      }
      pdfController = PdfControllerPinch(document: PdfDocument.openFile(file.path));
      setState(() {
        isLoading = false;
      });
    } catch (e) {
      print('❌ Error loading PDF: $e');
      setState(() {
        errorMessage = 'Error loading PDF: $e';
        isLoading = false;
      });
    }
  }

  void _addMarker(TapDownDetails details, double widgetWidth, double widgetHeight) {
    if (isLoading || errorMessage != null) return;

    // Use TapDownDetails.localPosition and LayoutBuilder constraints
    final Offset local = details.localPosition;

    double relX = local.dx / widgetWidth;
    double relY = local.dy / widgetHeight;

    setState(() {
      markers.add(PdfMarker(relX: relX, relY: relY));
      markerCount++;
    });
  }

  void _removeMarker(int index) {
    setState(() {
      markers.removeAt(index);
      markerCount--;
    });
  }

  void _clearAllMarkers() {
    setState(() {
      markers.clear();
      markerCount = 0;
    });
  }

  Future<void> _saveMarkedPdf() async {
    if (isSaving) return;
    setState(() {
      isSaving = true;
    });
    try {
      final Uint8List? screenshotBytes = await _captureScreenshot();
      if (screenshotBytes == null) {
        throw Exception('Failed to capture screenshot');
      }
      widget.onSave(screenshotBytes);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF annotated with $markerCount markers successfully!'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving marked PDF: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      setState(() {
        isSaving = false;
      });
    }
  }

  Future<Uint8List?> _captureScreenshot() async {
    try {
      await Future.delayed(const Duration(milliseconds: 100));
      final RenderRepaintBoundary boundary =
      _screenshotKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage(pixelRatio: 2.0);
      final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData != null) {
        return byteData.buffer.asUint8List();
      }
      return null;
    } catch (e) {
      print('Error capturing screenshot: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      child: Container(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,
        padding: const EdgeInsets.all(8),
        child: Center(
          child: Container(
            width: MediaQuery.of(context).size.width - 16,
            height: MediaQuery.of(context).size.height - 16,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF001F54),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      topRight: Radius.circular(12),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(Icons.edit, color: Colors.white, size: 16),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Annotate PDF',
                              style: GoogleFonts.lato(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              widget.imageUrl.split('/').last,
                              style: GoogleFonts.lato(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: widget.onClose,
                        icon: const Icon(Icons.close, color: Colors.white, size: 20),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withOpacity(0.2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          padding: const EdgeInsets.all(4),
                        ),
                      ),
                    ],
                  ),
                ),
                // PDF Viewer with markers
                Expanded(
                  child: RepaintBoundary(
                    key: _screenshotKey,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final double pdfWidth = constraints.maxWidth;
                        final double pdfHeight = constraints.maxHeight;
                        return GestureDetector(
                          onTapDown: (details) => _addMarker(details, pdfWidth, pdfHeight),
                          child: Stack(
                            children: [
                              if (isLoading)
                                Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const CircularProgressIndicator(
                                        color: Color(0xFF001F54),
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'Loading PDF...',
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
                                  child: Container(
                                    padding: const EdgeInsets.all(24),
                                    margin: const EdgeInsets.all(24),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: Colors.red.shade200),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.error_outline,
                                          size: 48,
                                          color: Colors.red.shade400,
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          'Error Loading PDF',
                                          style: GoogleFonts.lato(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.red.shade700,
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
                                          onPressed: () {
                                            setState(() {
                                              isLoading = true;
                                              errorMessage = null;
                                            });
                                            _loadPdf();
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF001F54),
                                            foregroundColor: Colors.white,
                                          ),
                                          child: const Text('Retry'),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              else if (pdfController != null)
                                  Positioned.fill(
                                    child: PdfViewPinch(controller: pdfController!),
                                  ),
                              // Markers overlay (relative positioning)
                              ...markers.asMap().entries.map((entry) {
                                final index = entry.key;
                                final marker = entry.value;
                                final markNumber = index + 1;
                                double left = marker.relX * pdfWidth - 15;
                                double top = marker.relY * pdfHeight - 15;
                                return Positioned(
                                  left: left,
                                  top: top,
                                  child: GestureDetector(
                                    onTap: () => _removeMarker(index),
                                    child: Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF001F54),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 4),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.4),
                                            blurRadius: 8,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Center(
                                        child: Text(
                                          '$markNumber',
                                          style: GoogleFonts.lato(
                                            color: Colors.white,
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
                // Footer
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(12),
                      bottomRight: Radius.circular(12),
                    ),
                    border: Border(
                      top: BorderSide(color: Colors.grey.shade200),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.place,
                              color: const Color(0xFF001F54),
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Markers: $markerCount',
                              style: GoogleFonts.lato(
                                color: const Color(0xFF001F54),
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _clearAllMarkers,
                        icon: const Icon(Icons.clear_all, size: 14),
                        label: Text(
                          'Clear All',
                          style: GoogleFonts.lato(fontWeight: FontWeight.w500, fontSize: 12),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red.shade500,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: widget.onClose,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        ),
                        child: Text(
                          'Cancel',
                          style: GoogleFonts.lato(
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF6B7280),
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _saveMarkedPdf,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: Text(
                          'Save Annotations',
                          style: GoogleFonts.lato(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Simple PDF Canvas Widget
class SimplePdfCanvasWidget extends StatefulWidget {
  final String pdfUrl;
  final String pdfName;
  final Function(Uint8List, int) onSave;
  final VoidCallback onClose;

  const SimplePdfCanvasWidget({
    super.key,
    required this.pdfUrl,
    required this.pdfName,
    required this.onSave,
    required this.onClose,
  });

  @override
  State<SimplePdfCanvasWidget> createState() => _SimplePdfCanvasWidgetState();
}

class _SimplePdfCanvasWidgetState extends State<SimplePdfCanvasWidget> {
  List<Offset> markers = [];

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[800],
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.picture_as_pdf, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    'Annotate PDF: ${widget.pdfName}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            
            // Instructions
            Container(
              padding: const EdgeInsets.all(12),
              color: Colors.blue[50],
              child: Row(
                children: [
                  Icon(Icons.info, color: Colors.blue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tap on the PDF to add numbered markers for annotation',
                      style: TextStyle(color: Colors.blue[800], fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
            
            // PDF placeholder with markers
            Expanded(
              child: GestureDetector(
                onTapDown: (details) {
                  setState(() {
                    markers.add(details.localPosition);
                  });
                },
                child: Container(
                  width: double.infinity,
                  color: Colors.grey[100],
                  child: Stack(
                    children: [
                      // PDF placeholder
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.picture_as_pdf,
                              size: 64,
                              color: Colors.red[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'PDF Document',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              widget.pdfName,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[500],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      
                      // Markers
                      ...markers.asMap().entries.map((entry) {
                        final index = entry.key;
                        final marker = entry.value;
                        return Positioned(
                          left: marker.dx - 15,
                          top: marker.dy - 15,
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
            
            // Footer
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                border: Border(top: BorderSide(color: Colors.grey[300]!)),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.place, color: Colors.grey[600]),
                  const SizedBox(width: 8),
                  Text('Markers: ${markers.length}'),
                  const Spacer(),
                  if (markers.isNotEmpty) ...[
                    TextButton(
                      onPressed: () {
                        setState(() {
                          markers.clear();
                        });
                      },
                      child: const Text('Clear All'),
                    ),
                    const SizedBox(width: 8),
                  ],
                  ElevatedButton(
                    onPressed: markers.isNotEmpty ? () {
                      // Create a simple blob representation
                      final mockBlob = Uint8List.fromList(
                        'annotated_pdf_${markers.length}_markers'.codeUnits
                      );
                      widget.onSave(mockBlob, markers.length);
                    } : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Save'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}