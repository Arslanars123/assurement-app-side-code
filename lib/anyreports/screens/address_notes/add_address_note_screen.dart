import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import '../../../utils/enhanced_file_picker.dart';
import 'package:assurement/config/api_config.dart';
import '../../../widgets/image_drawing_canvas.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:image_picker/image_picker.dart';



// Model for a marker relative to PDF widget
class PdfMarker {
  final double relX;
  final double relY;
  PdfMarker({required this.relX, required this.relY});

  Map<String, dynamic> toJson() => {'relX': relX, 'relY': relY};
  static PdfMarker fromJson(Map<String, dynamic> json) =>
      PdfMarker(relX: json['relX'], relY: json['relY']);
}

class PictureObject {
  final File? file;
  final String? existingFilename;
  String description;
  final String createdDate;
  final int markNumber;

  PictureObject({
    this.file,
    this.existingFilename,
    required this.description,
    required this.createdDate,
    this.markNumber = 0,
  });

  Map<String, dynamic> toJson() {
    return {
      'description': description,
      'createdDate': createdDate,
      'markNumber': markNumber,
      'filename': file?.path.split('/').last ?? existingFilename,
    };
  }
}

class AddNoteScreen extends StatefulWidget {
  const AddNoteScreen({super.key});

  @override
  State<AddNoteScreen> createState() => _AddNoteScreenState();
}

class _AddNoteScreenState extends State<AddNoteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();
  bool isSubmitting = false;
  bool isLoading = true;

  // IDs from SharedPreferences
  String? projectId;
  String? companyId;
  String? userId;
  String? currentUserRole;
  String? userEmail;

  // Form data
  String? selectedItem;
  Map<String, dynamic>? selectedProfession;
  Map<String, dynamic>? selectedBuildingPart;
  List<Map<String, dynamic>> selectedWorkers = [];
  Map<String, dynamic>? selectedProjectManager;
  Map<String, dynamic>? selectedRecipient;
  Map<String, dynamic>? selectedDrawing;

  // Lists for dropdowns
  List<Map<String, dynamic>> professions = [];
  List<Map<String, dynamic>> buildingParts = [];
  List<Map<String, dynamic>> workers = [];
  List<Map<String, dynamic>> projectManagers = [];
  List<Map<String, dynamic>> projectUsers = [];
  List<Map<String, dynamic>> drawingAndDocument = [];

  // PM auto-selection logic
  bool hasOnlyOneManager = false;

  // Pictures
  List<PictureObject> mainPictures = [];
  Map<int, List<PictureObject>> markPictures = {};
  Map<String, Uint8List> annotatedImages = {};
  Map<String, Uint8List> annotatedImagePNGs = {};
  
  // Persistent controllers for descriptions
  List<TextEditingController> _mainPictureControllers = [];
  Map<int, List<TextEditingController>> _markPictureControllers = {};

  // PDF Marking state
  int markerCount = 0;
  String? pdfMarkingFileName;
  String? pdfMarkingUrl;
  
  // Image picker for camera
  final ImagePicker _imagePicker = ImagePicker();
  bool showPdfMarking = false;

  List<String> itemOptions = [
    "The work does not follow the schedule.",
    "The work is not completed.",
    "The relationship causes delays",
    "The interfaces cannot receive in that state.",
    "Manpower must be provided here if the schedule is to be adhered to.",
    "Someone has destroyed my work after final inspection.",
    "Conditions that are taken up at the next building meeting",
    "The work is notified to be stopped in 3 days, due to non-payment. cf. AB18",
  ];

  @override
  void initState() {
    super.initState();
    _initializeIds();
  }

  @override
  void dispose() {
    _commentController.dispose();
    // Dispose main picture controllers
    for (var controller in _mainPictureControllers) {
      controller.dispose();
    }
    // Dispose mark picture controllers
    for (var controllers in _markPictureControllers.values) {
      for (var controller in controllers) {
        controller.dispose();
      }
    }
    super.dispose();
  }

  Future<void> _initializeIds() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Extract email from user_data - using same pattern as static_document_checklist_submit_screen.dart
    String? email;
    final userDataString = prefs.getString('user_data');
    if (userDataString != null) {
      try {
        final userData = json.decode(userDataString);
        email = userData['username']; // Use 'username' field like in static_document_checklist_submit_screen.dart
      } catch (e) {
        print('Error parsing user_data: $e');
      }
    }
    
    setState(() {
      projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
      companyId = prefs.getString('companyId');
      userId = prefs.getString('userId');
      currentUserRole = prefs.getString('current_user_role');
      userEmail = email;
    });
    
    print('Initialized - Role: $currentUserRole, Email: $userEmail');
    
    if (projectId != null && companyId != null) {
      _loadData();
    } else {
      setState(() {
        isLoading = false;
      });
      _showErrorSnackBar('Project ID or Company ID not found in preferences');
    }
  }

  Future<void> _loadData() async {
    setState(() {
      isLoading = true;
    });

    try {
    await Future.wait([
      _fetchProfessions(),
      _fetchProjectManagers(),
      _fetchProjectUsers(),
      _fetchDrawings(),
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
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-company-professions?companyId=$companyId&projectId=$projectId'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List;
        setState(() {
          professions = data.cast<Map<String, dynamic>>();
        });
      } else {
        throw Exception('Failed to fetch professions: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching professions: $e');
      _showErrorSnackBar('Failed to fetch professions: $e');
    }
  }

  Future<void> _fetchProjectManagers() async {
    if (companyId == null || projectId == null) return;
    
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-project-managers?companyId=$companyId&projectId=$projectId'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List;
        List<Map<String, dynamic>> allManagers = data.cast<Map<String, dynamic>>();
        
        // Filter PMs based on user role and email - using same pattern as static_document_checklist_submit_screen.dart
        List<Map<String, dynamic>> filteredManagers = allManagers;
        if ((currentUserRole == 'Project Manager' || currentUserRole == 'project_manager') && userEmail != null && userEmail!.isNotEmpty) {
          filteredManagers = allManagers.where((manager) {
            final managerEmail = manager['username'] ?? manager['email'];
            return managerEmail == userEmail;
          }).toList();
        }
        
        setState(() {
          projectManagers = filteredManagers;
          hasOnlyOneManager = filteredManagers.length == 1;
          
          // Auto-select if only one PM found (themselves)
          if (hasOnlyOneManager) {
            selectedProjectManager = filteredManagers.first;
          }
        });
        
        print('PM filtering - Role: $currentUserRole, Email: $userEmail');
        print('Total PMs: ${allManagers.length}, Filtered PMs: ${filteredManagers.length}');
        print('Auto-selected PM: ${selectedProjectManager?['name']}');
      } else {
        throw Exception('Failed to fetch project managers: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching project managers: $e');
      _showErrorSnackBar('Failed to fetch project managers: $e');
    }
  }

  Future<void> _fetchProjectUsers() async {
    if (companyId == null || projectId == null) return;
    
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-filter-users'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'companyId': companyId,
          'projectId': projectId,
        }),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List;
        final validUsers = data.cast<Map<String, dynamic>>().where((user) {
          return user['_id'] != null && user['name'] != null;
        }).toList();
        
        setState(() {
          projectUsers = validUsers;
        });
        
        print('Fetched ${validUsers.length} valid project users');
        if (validUsers.isNotEmpty) {
          print('First user example: ${validUsers.first}');
        }
      } else {
        print('Failed to fetch project users: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching project users: $e');
    }
  }

  Future<void> _fetchDrawings() async {
    if (companyId == null || projectId == null) return;
    
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-draws?companyId=$companyId&projectId=$projectId'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List;
        print('Drawings response: ${response.body}');
        print('Drawings data length: ${data.length}');
        
        setState(() {
          drawingAndDocument = data.cast<Map<String, dynamic>>();
        });
        
        // Debug: Print drawing properties
        if (drawingAndDocument.isNotEmpty) {
          print('First drawing properties: ${drawingAndDocument.first.keys.toList()}');
          print('First drawing data: ${drawingAndDocument.first}');
        }
      } else {
        throw Exception('Failed to fetch drawings: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching drawings: $e');
      _showErrorSnackBar('Failed to fetch drawings: $e');
    }
  }

  Future<void> _fetchBuildingPartsAndWorkers() async {
    if (selectedProfession == null) return;
    
    try {
      // Fetch building parts
      final bpResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-parts?SubjectMatterId=${selectedProfession!['SubjectMatterId']}')
      );
      if (bpResponse.statusCode == 200) {
        final data = json.decode(bpResponse.body) as List;
        // Remove duplicates based on _id to prevent dropdown issues
        final uniqueBuildingParts = <Map<String, dynamic>>[];
        final seenIds = <String>{};
        
        for (final part in data) {
          final id = part['_id']?.toString();
          if (id != null && !seenIds.contains(id)) {
            seenIds.add(id);
            uniqueBuildingParts.add(part);
          }
        }
        
        setState(() {
          buildingParts = uniqueBuildingParts;
        });
      }

      // Fetch workers
      final wResponse = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-filter-users'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'companyId': companyId,
          'projectId': projectId,
          'professionsIds': [selectedProfession!['_id']],
          'roles': ['Worker'],
        }),
      );
      if (wResponse.statusCode == 200) {
        final data = json.decode(wResponse.body) as List;
        setState(() {
          workers = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      _showErrorSnackBar('Failed to load building parts and workers: $e');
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

  /// Build Project Manager field with conditional visibility
  Widget _buildProjectManagerField() {
    // Hide field if user is PM and only one manager (themselves) is found
    if ((currentUserRole == 'Project Manager' || currentUserRole == 'project_manager') && hasOnlyOneManager) {
      return const SizedBox.shrink();
    }
    
    return DropdownButtonFormField<Map<String, dynamic>>(
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Project Manager *',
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
      value: selectedProjectManager,
      items: projectManagers.map((manager) {
        return DropdownMenuItem<Map<String, dynamic>>(
          value: manager,
          child: Text(manager['name'] ?? 'Unknown Manager'),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          selectedProjectManager = value;
        });
      },
      validator: (value) {
        if (value == null && !hasOnlyOneManager) return 'Please select a project manager';
        return null;
      },
    );
  }

  void _showWorkersBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.7,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              
              // Header
              Container(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E40AF).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.people,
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
                            'Select Worker',
                            style: GoogleFonts.lato(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF001F54),
                            ),
                          ),
                          Text(
                            'Choose one worker for this address note',
                            style: GoogleFonts.lato(
                              fontSize: 14,
                              color: const Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.grey[100],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              // Search bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search workers...',
                    prefixIcon: const Icon(Icons.search),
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
                  onChanged: (value) {
                    // TODO: Implement search functionality
                  },
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Selected worker indicator
              if (selectedWorkers.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E40AF).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF1E40AF).withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: const Color(0xFF1E40AF),
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Selected: ${selectedWorkers.first['name'] ?? 'Unknown'}',
                          style: GoogleFonts.lato(
                            color: const Color(0xFF1E40AF),
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              
              const SizedBox(height: 16),
              
              // Workers list
              Expanded(
                child: workers.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.people_outline,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No workers available',
                              style: GoogleFonts.lato(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Workers will appear here once you select a profession',
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                color: Colors.grey[500],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: workers.length,
                        itemBuilder: (context, index) {
                          final worker = workers[index];
                          final isSelected = selectedWorkers.isNotEmpty && selectedWorkers.first['_id'] == worker['_id'];
                          
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF1E40AF).withOpacity(0.1) : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF1E40AF) : const Color(0xFFE5E7EB),
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              leading: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: isSelected ? const Color(0xFF1E40AF) : Colors.grey[200],
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Icon(
                                    Icons.person,
                                    color: isSelected ? Colors.white : Colors.grey[600],
                                    size: 20,
                                  ),
                                ),
                              ),
                              title: Text(
                                worker['name'] ?? 'Unknown Worker',
                                style: GoogleFonts.lato(
                                  fontWeight: FontWeight.w600,
                                  color: isSelected ? const Color(0xFF1E40AF) : const Color(0xFF374151),
                                ),
                              ),
                              subtitle: Text(
                                worker['role'] ?? 'Worker',
                                style: GoogleFonts.lato(
                                  color: isSelected ? const Color(0xFF1E40AF).withOpacity(0.8) : const Color(0xFF6B7280),
                                ),
                              ),
                              trailing: isSelected
                                  ? Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF1E40AF),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.check,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    )
                                  : null,
                              onTap: () {
                                setState(() {
                                  if (isSelected) {
                                    // If tapping the selected worker, deselect it
                                    selectedWorkers.clear();
                                  } else {
                                    // Select this worker (single selection)
                                    selectedWorkers.clear();
                                    selectedWorkers.add(worker);
                                  }
                                });
                              },
                            ),
                          );
                        },
                      ),
              ),
              
              // Bottom actions
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: Colors.grey[200]!),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() {
                            selectedWorkers.clear();
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red[600],
                          side: BorderSide(color: Colors.red[600]!),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          'Clear Selection',
                          style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E40AF),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          'Done',
                          style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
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

  /// Validate drawing selection
  String? _validateDrawingSelection() {
    if (selectedDrawing == null) {
      return 'Please select a drawing';
    }
    return null;
  }

  /// Extracts just the filename from a MapEntry object
  String _extractFilename(MapEntry entry) {
    try {
      // The entry value contains the stored filename
      String storedValue = entry.value.toString();
      
      // Extract filename from the stored value
      // Format: "1754282272616-133026743-20231106_afs_skafter_plot(1).pdf"
      // We want the part after the last dash
      if (storedValue.contains('-')) {
        List<String> parts = storedValue.split('-');
        if (parts.length >= 3) {
          // Join the parts after the first two (timestamp and ID)
          return parts.skip(2).join('-');
        }
      }
      
      // Fallback: return the original value if parsing fails
      return storedValue;
    } catch (e) {
      // If any error occurs, return a safe fallback
      return 'Unknown File';
    }
  }

  /// Pick images from camera, gallery, or files
  Future<void> _pickImages() async {
    print('=== _pickImages method called! ===');
    print('Current mainPictures length: ${mainPictures.length}');
    print('mainPictures list: $mainPictures');
    print('mainPictures type: ${mainPictures.runtimeType}');

    // Show options dialog for camera, gallery, or files
    final String? source = await _showImageSourceDialog();
    if (source == null) return;

    try {
      List<File> selectedFiles = [];
      
      switch (source) {
        case 'camera':
          selectedFiles = await _pickFromCamera();
          break;
        case 'gallery':
          selectedFiles = await _pickFromGallery();
          break;
        case 'files':
          selectedFiles = await _pickFromFiles();
          break;
      }
      
      if (selectedFiles.isNotEmpty) {
        print('Files selected: ${selectedFiles.length}');
        setState(() {
          for (final file in selectedFiles) {
            final pictureObject = PictureObject(
              file: file,
              description: '',
              createdDate: DateTime.now().toIso8601String(),
            );
            mainPictures.add(pictureObject);
            print('Added picture: ${file.path}');
          }
        });
        _showSnackBar('Added ${selectedFiles.length} picture(s) successfully', false);
      } else {
        print('No files selected');
        _showSnackBar('No files selected', true);
      }
    } catch (e) {
      print('Error picking images: $e');
      _showSnackBar('Error selecting images: $e', true);
    }
    
    print('_pickImages method finished. Final mainPictures length: ${mainPictures.length}');
  }

  /// Shows dialog to choose image source
  Future<String?> _showImageSourceDialog() async {
    return showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Select Image Source', style: GoogleFonts.lato(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.blue),
                title: Text('Camera', style: GoogleFonts.lato()),
                onTap: () => Navigator.of(context).pop('camera'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.green),
                title: Text('Photo Gallery', style: GoogleFonts.lato()),
                onTap: () => Navigator.of(context).pop('gallery'),
              ),
              ListTile(
                leading: const Icon(Icons.folder, color: Colors.orange),
                title: Text('Browse Files', style: GoogleFonts.lato()),
                onTap: () => Navigator.of(context).pop('files'),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Pick images from camera
  Future<List<File>> _pickFromCamera() async {
    try {
      print('=== Camera Permission Check ===');
      
      // Check current camera permission status
      PermissionStatus cameraStatus = await Permission.camera.status;
      print('Current camera permission status: $cameraStatus');
      
      if (cameraStatus == PermissionStatus.denied) {
        print('Camera permission denied, requesting...');
        cameraStatus = await Permission.camera.request();
        print('Camera permission request result: $cameraStatus');
      }
      
      if (cameraStatus != PermissionStatus.granted) {
        print('Camera permission not granted: $cameraStatus');
        if (cameraStatus == PermissionStatus.permanentlyDenied) {
          _showSnackBar('Camera permission permanently denied. Please enable in app settings.', true);
        } else {
          _showSnackBar('Camera permission denied. Cannot take photos.', true);
        }
        return [];
      }

      print('Camera permission granted: $cameraStatus');
      
      // For newer Android versions, we might not need storage permission for camera
      // But let's check and request if needed
      PermissionStatus storageStatus = await Permission.storage.status;
      print('Current storage permission status: $storageStatus');
      
      if (storageStatus == PermissionStatus.denied) {
        print('Storage permission denied, requesting...');
        storageStatus = await Permission.storage.request();
        print('Storage permission request result: $storageStatus');
      }
      
      if (storageStatus != PermissionStatus.granted) {
        print('Storage permission not granted: $storageStatus');
        // Don't block camera usage for storage permission, just warn
        _showSnackBar('Storage permission not granted. Photos may not be saved properly.', false);
      } else {
        print('Storage permission granted: $storageStatus');
      }

      print('All permissions checked, opening camera...');
      
      // Use image_picker for camera
      final ImagePicker picker = ImagePicker();
      final XFile? photo = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );

      if (photo != null) {
        print('Photo taken: ${photo.path}');
        final file = File(photo.path);
        if (await file.exists()) {
          print('Photo file exists, size: ${await file.length()} bytes');
          return [file];
        } else {
          print('Photo file does not exist after capture');
          _showSnackBar('Photo captured but file not found. Please try again.', true);
          return [];
        }
      } else {
        print('No photo captured');
        return [];
      }
    } catch (e) {
      print('Error taking photo: $e');
      _showSnackBar('Error taking photo: $e', true);
      return [];
    }
  }

  /// Pick images from gallery
  Future<List<File>> _pickFromGallery() async {
    try {
      print('=== Gallery Permission Check ===');
      
      // Check storage permission for gallery access
      PermissionStatus storageStatus = await Permission.storage.status;
      print('Current storage permission status: $storageStatus');
      
      if (storageStatus == PermissionStatus.denied) {
        print('Storage permission denied, requesting...');
        storageStatus = await Permission.storage.request();
        print('Storage permission request result: $storageStatus');
      }
      
      if (storageStatus != PermissionStatus.granted) {
        print('Storage permission not granted: $storageStatus');
        _showSnackBar('Storage permission required to access gallery', true);
        return [];
      }

      print('Storage permission granted: $storageStatus');
      print('Opening gallery...');
      
      // Use image_picker for gallery
      final ImagePicker picker = ImagePicker();
      final List<XFile> images = await picker.pickMultiImage(
        imageQuality: 80,
      );

      if (images.isNotEmpty) {
        print('Images selected from gallery: ${images.length}');
        List<File> files = [];
        for (final image in images) {
          final file = File(image.path);
          if (await file.exists()) {
            files.add(file);
            print('Gallery image file exists: ${file.path}, size: ${await file.length()} bytes');
          } else {
            print('Gallery image file does not exist: ${image.path}');
          }
        }
        return files;
      } else {
        print('No images selected from gallery');
        return [];
      }
    } catch (e) {
      print('Error picking from gallery: $e');
      _showSnackBar('Error accessing gallery: $e', true);
      return [];
    }
  }

  /// Pick images from files
  Future<List<File>> _pickFromFiles() async {
    try {
      print('=== File Picker ===');
      print('Opening file picker...');
      
      // Use file_picker for browsing files
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: true,
        allowCompression: true,
      );

      if (result != null && result.files.isNotEmpty) {
        print('Files selected: ${result.files.length}');
        List<File> files = [];
        for (final platformFile in result.files) {
          if (platformFile.path != null) {
            final file = File(platformFile.path!);
            if (await file.exists()) {
              files.add(file);
              print('File exists: ${file.path}, size: ${await file.length()} bytes');
            } else {
              print('File does not exist: ${platformFile.path}');
            }
          }
        }
        return files;
      } else {
        print('No files selected');
        return [];
      }
    } catch (e) {
      print('Error picking files: $e');
      _showSnackBar('Error browsing files: $e', true);
      return [];
    }
  }

  /// Show snackbar with message
  void _showSnackBar(String message, bool isError) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.lato(
            color: isError ? Colors.white : Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: isError ? Colors.red : const Color(0xFF059669),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }



  void _removeMainPicture(int index) {
    setState(() {
      mainPictures.removeAt(index);
    });
  }

  void _updateMainPictureDescription(int index, String description) {
    setState(() {
      mainPictures[index].description = description;
    });
  }

  // Drawing functionality methods
  Future<void> _openDrawingCanvas(int index) async {
    final picture = mainPictures[index];
    if (picture.file != null) {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ImageDrawingCanvas(
            imageFile: picture.file!,
            onSave: (File drawnImageFile) {
              setState(() {
                // Replace the original picture with the drawn one
                mainPictures[index] = PictureObject(
                  file: drawnImageFile,
                  description: picture.description,
                  createdDate: picture.createdDate,
                  markNumber: picture.markNumber,
                );
              });
              // Navigate back to the previous screen after saving
              Navigator.of(context).pop();
            },
          ),
        ),
      );
    }
  }





  void _openPdfMarking(String fileName, String pdfUrl) {
    setState(() {
      pdfMarkingFileName = fileName;
      pdfMarkingUrl = pdfUrl;
      showPdfMarking = true;
    });
  }

  void _onPdfMarkingSave(Uint8List annotatedBlob, int markersCount, Uint8List? pngBlob) {
    setState(() {
      markerCount = markersCount;
      if (pdfMarkingFileName != null) {
        final fileName = pdfMarkingFileName!.endsWith('.png') 
            ? pdfMarkingFileName! 
            : '$pdfMarkingFileName!.png';
        annotatedImages[fileName] = annotatedBlob;
        if (pngBlob != null) {
          annotatedImagePNGs[fileName] = pngBlob;
        }
      }
      showPdfMarking = false;
      
      // Initialize mark pictures for each marker
      for (int i = 1; i <= markersCount; i++) {
        if (!markPictures.containsKey(i)) {
          markPictures[i] = [];
        }
      }
    });
    
    // Show preview of annotated PDF
    _showAnnotatedPdfPreview(annotatedBlob);
  }

  void _showAnnotatedPdfPreview(Uint8List screenshotBytes) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: MediaQuery.of(context).size.width * 0.9,
            height: MediaQuery.of(context).size.height * 0.8,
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
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF059669),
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
                          Icons.preview,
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
                              'Annotated PDF Preview',
                              style: GoogleFonts.lato(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Verify your markers are placed correctly',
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
                
                // Screenshot Preview
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        screenshotBytes,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  size: 48,
                                  color: Colors.red[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Failed to load screenshot',
                                  style: GoogleFonts.lato(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.red[700],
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
                            'Close',
                            style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _showSuccessSnackBar('Annotations saved successfully!');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF059669),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text(
                            'Confirm & Save',
                            style: GoogleFonts.lato(fontWeight: FontWeight.w600),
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
      },
    );
  }



  void _removeMarkPicture(int markNumber, int pictureIndex) {
    setState(() {
      markPictures[markNumber]?.removeAt(pictureIndex);
    });
  }

  void _updateMarkPictureDescription(int markNumber, int pictureIndex, String description) {
    setState(() {
      if (markPictures[markNumber] != null && pictureIndex < markPictures[markNumber]!.length) {
        markPictures[markNumber]![pictureIndex].description = description;
      }
    });
  }

  // Drawing functionality for mark pictures
  Future<void> _openMarkDrawingCanvas(int markNumber, int index) async {
    final pictures = markPictures[markNumber];
    if (pictures != null && index < pictures.length) {
      final picture = pictures[index];
      if (picture.file != null) {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ImageDrawingCanvas(
              imageFile: picture.file!,
              onSave: (File drawnImageFile) {
                setState(() {
                  // Replace the original picture with the drawn one
                  markPictures[markNumber]![index] = PictureObject(
                    file: drawnImageFile,
                    description: picture.description,
                    createdDate: picture.createdDate,
                    markNumber: picture.markNumber,
                  );
                });
                // Navigate back to the previous screen after saving
                Navigator.of(context).pop();
              },
            ),
          ),
        );
      }
    }
  }



  /// Pick images for a specific mark
  Future<void> _pickMarkImages(int markNumber) async {
    print('=== _pickMarkImages method called for mark $markNumber ===');
    
    // Show options dialog for camera, gallery, or files
    final String? source = await _showImageSourceDialog();
    if (source == null) return;

    try {
      List<File> selectedFiles = [];
      
      switch (source) {
        case 'camera':
          selectedFiles = await _pickFromCamera();
          break;
        case 'gallery':
          selectedFiles = await _pickFromGallery();
          break;
        case 'files':
          selectedFiles = await _pickFromFiles();
          break;
      }
      
      if (selectedFiles.isNotEmpty) {
        print('Files selected for mark $markNumber: ${selectedFiles.length}');
        setState(() {
          if (!markPictures.containsKey(markNumber)) {
            markPictures[markNumber] = [];
          }
          for (final file in selectedFiles) {
            final pictureObject = PictureObject(
              file: file,
              description: '',
              createdDate: DateTime.now().toIso8601String(),
              markNumber: markNumber,
            );
            markPictures[markNumber]!.add(pictureObject);
            print('Added picture for mark $markNumber: ${file.path}');
          }
        });
        _showSnackBar('Added ${selectedFiles.length} picture(s) for mark $markNumber successfully', false);
      } else {
        print('No files selected for mark $markNumber');
        _showSnackBar('No files selected', true);
      }
    } catch (e) {
      print('Error picking images for mark $markNumber: $e');
      _showSnackBar('Error selecting images: $e', true);
    }
  }

  /// Show drawing selection bottom sheet
  void _showDrawingSelectionBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.7,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header
              Container(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Text(
                      'Select Drawing',
                      style: GoogleFonts.lato(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF001F54),
                      ),
                    ),
                    const Spacer(),
                    if (selectedDrawing != null)
                      TextButton(
                        onPressed: () {
                          setState(() {
                            selectedDrawing = null;
                          });
                        },
                        child: Text(
                          'Clear',
                          style: GoogleFonts.lato(
                            color: Colors.red,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Color(0xFF6B7280)),
                    ),
                  ],
                ),
              ),
              // Instructions
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Select one drawing from the list below',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Search field
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search drawings...',
                    prefixIcon: const Icon(Icons.search, color: Color(0xFF6B7280)),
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
                  onChanged: (value) {
                    // TODO: Implement search functionality
                  },
                ),
              ),
              const SizedBox(height: 20),
              // Drawings list
              Expanded(
                child: drawingAndDocument.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.description_outlined,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No drawings available',
                              style: GoogleFonts.lato(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Please check if drawings are loaded',
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: drawingAndDocument.length,
                        itemBuilder: (context, index) {
                          final drawing = drawingAndDocument[index];
                          final isSelected = selectedDrawing?['_id'] == drawing['_id'];
                          
                          // Extract drawing name using the correct structure from the drawing document
                          String drawingName = 'Unknown Drawing';
                          try {
                            // First try to get the name from the drawing object directly
                            if (drawing['name'] != null && drawing['name'].toString().isNotEmpty) {
                              drawingName = drawing['name'].toString();
                            } else {
                              // Try to extract from mainDrawings structure - use the stored field from index 0
                              if (drawing['mainDrawings'] != null && 
                                  drawing['mainDrawings'] is List && 
                                  (drawing['mainDrawings'] as List).isNotEmpty) {
                                final mainDrawing = (drawing['mainDrawings'] as List).first;
                                
                                // Use the stored field from the main drawing (index 0)
                                if (mainDrawing['stored'] != null && mainDrawing['stored'].toString().isNotEmpty) {
                                  String storedValue = mainDrawing['stored'].toString();
                                  
                                  // Extract the filename part from the stored value
                                  // The stored value format is: "timestamp-id-filename"
                                  if (storedValue.contains('-')) {
                                    List<String> parts = storedValue.split('-');
                                    if (parts.length >= 3) {
                                      // Skip the first two parts (timestamp and id) and join the rest as filename
                                      drawingName = parts.skip(2).join('-');
                                    } else {
                                      drawingName = storedValue;
                                    }
                                  } else {
                                    drawingName = storedValue;
                                  }
                                } else if (mainDrawing['original'] != null && mainDrawing['original'].toString().isNotEmpty) {
                                  // Fallback to original field if stored is not available
                                  drawingName = mainDrawing['original'].toString();
                                }
                              }
                            }
                            
                            // Clean up the drawing name
                            if (drawingName.startsWith('{') && drawingName.endsWith('}')) {
                              // Remove JSON formatting if present
                              drawingName = drawingName.replaceAll('{', '').replaceAll('}', '');
                            }
                            
                            // If still unknown, use a more descriptive fallback
                            if (drawingName == 'Unknown Drawing' || drawingName.isEmpty) {
                              drawingName = 'Drawing ${drawing['_id'] ?? 'Unknown'}';
                            }
                          } catch (e) {
                            print('Error extracting drawing name: $e');
                            drawingName = 'Drawing ${drawing['_id'] ?? 'Unknown'}';
                          }
                          
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: isSelected 
                                  ? const Color(0xFFE0F2FE) 
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected 
                                    ? const Color(0xFF0EA5E9) 
                                    : const Color(0xFFE5E7EB),
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              leading: Icon(
                                Icons.description_outlined,
                                color: isSelected 
                                    ? const Color(0xFF0EA5E9) 
                                    : const Color(0xFF001F54),
                                size: 24,
                              ),
                              title: Text(
                                drawingName,
                                style: GoogleFonts.lato(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF374151),
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'ID: ${drawing['_id'] ?? 'N/A'}',
                                    style: GoogleFonts.lato(
                                      fontSize: 14,
                                      color: const Color(0xFF6B7280),
                                    ),
                                  ),
                                  if (drawing['stored'] != null)
                                    Text(
                                      'PDF Available',
                                      style: GoogleFonts.lato(
                                        fontSize: 12,
                                        color: const Color(0xFF10B981),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                ],
                              ),
                              trailing: isSelected
                                  ? const Icon(
                                      Icons.check_circle,
                                      color: Color(0xFF10B981),
                                      size: 24,
                                    )
                                  : null,
                              onTap: () {
                                print('Selected drawing data: $drawing');
                                print('Drawing name: $drawingName');
                                setState(() {
                                  selectedDrawing = drawing;
                                });
                                Navigator.pop(context);
                                _showSuccessSnackBar('Drawing selected: $drawingName');
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    
    // Validate required fields
    if (selectedItem == null) {
      _showErrorSnackBar('Please select an item');
      return;
    }
    if (selectedProfession == null) {
      _showErrorSnackBar('Please select a profession');
      return;
    }
    if (selectedBuildingPart == null) {
      _showErrorSnackBar('Please select a building part');
      return;
    }
    if (selectedProjectManager == null && !hasOnlyOneManager) {
      _showErrorSnackBar('Please select a project manager');
      return;
    }
    if (selectedDrawing == null) {
      _showErrorSnackBar('Please select a drawing');
      return;
    }

    if (companyId == null || projectId == null) {
      _showErrorSnackBar('Company ID or Project ID not found');
      return;
    }

    setState(() => isSubmitting = true);

    try {
      final request = http.MultipartRequest('POST', Uri.parse('${ApiConfig.baseUrl}/store-note'));
      
      // Add basic fields
      request.fields['companyId'] = companyId!;
      request.fields['projectsId'] = projectId!;
      request.fields['comment'] = _commentController.text;
      request.fields['item'] = selectedItem!;
      
      // Add optional recipient if selected
      if (selectedRecipient != null) {
        if (selectedRecipient!['_id'] == null || selectedRecipient!['name'] == null) {
          throw Exception('Invalid recipient data - missing _id or name');
        }
        request.fields['projectUsers'] = json.encode(selectedRecipient!);
      }
      
      if (selectedProjectManager!['_id'] == null || selectedProjectManager!['name'] == null) {
        throw Exception('Invalid project manager data - missing _id or name');
      }
      request.fields['projectManager'] = json.encode(selectedProjectManager!);
      
      request.fields['drawing'] = json.encode(selectedDrawing!);
      request.fields['profession'] = json.encode(selectedProfession!);
      request.fields['buildingPart'] = json.encode(selectedBuildingPart!);
      request.fields['selectedWorkers'] = json.encode(selectedWorkers);

      // Add main pictures with descriptions and dates
      for (int i = 0; i < mainPictures.length; i++) {
        final picture = mainPictures[i];
        if (picture.file != null) {
          request.files.add(
            await http.MultipartFile.fromPath(
              'pictures',
              picture.file!.path,
              filename: picture.file!.path.split('/').last,
            ),
          );
          request.fields['pictureDescriptions[$i]'] = picture.description;
          request.fields['pictureCreatedDates[$i]'] = picture.createdDate;
        }
      }

      // Add mark pictures with descriptions and dates
      for (int markNumber = 1; markNumber <= markerCount; markNumber++) {
        final pictures = markPictures[markNumber] ?? [];
        for (final picture in pictures) {
          if (picture.file != null) {
            request.files.add(
              await http.MultipartFile.fromPath(
                'markPictures',
                picture.file!.path,
                filename: picture.file!.path.split('/').last,
              ),
            );
            request.fields['markPictureDescriptions'] = picture.description;
            request.fields['markPictureCreatedDates'] = picture.createdDate;
            request.fields['markNumbers'] = markNumber.toString();
          }
        }
      }

      // Add annotated PDF files
      annotatedImages.forEach((imageName, blob) {
        final sanitizedName = imageName
            .replaceAll(RegExp(r'[^\w\s.-]'), '')
            .replaceAll(RegExp(r'\s+'), '_');
        final nameWithoutExtension = sanitizedName.split('/').last.split('.')[0];
        final fileName = '$nameWithoutExtension.png';
        
        request.files.add(
          http.MultipartFile.fromBytes(
            'annotatedPdfs',
            blob,
            filename: fileName,
          ),
        );
      });

      // Add PNG images for annotated PDFs
      annotatedImagePNGs.forEach((imageName, pngBlob) {
        final sanitizedName = imageName
            .replaceAll(RegExp(r'[^\w\s.-]'), '')
            .replaceAll(RegExp(r'\s+'), '_');
        final nameWithoutExtension = sanitizedName.split('/').last.split('.')[0];
        final fileName = '${nameWithoutExtension}_annotated.png';
        
        request.files.add(
          http.MultipartFile.fromBytes(
            'annotatedPdfImages',
            pngBlob,
            filename: fileName,
          ),
        );
      });

      final response = await request.send();
      final responseString = await response.stream.bytesToString();
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        _showSuccessSnackBar('Address note submitted successfully!');
        Navigator.of(context).pop();
      } else {
        print('Error response: $responseString');
        _showErrorSnackBar('Failed to submit address note (${response.statusCode})');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to submit address note: $e');
      print('Error submitting form: $e');
    } finally {
    setState(() => isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Add Address Note',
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
                                Icons.note_add,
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
                                    'Address Note',
                                    style: GoogleFonts.lato(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Submit address notes and observations',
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

                      // Item Selection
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
                              'Address Item',
                              style: GoogleFonts.lato(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF001F54),
                              ),
              ),
              const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Select Item *',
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
                                prefixIcon: const Icon(Icons.assignment, color: Color(0xFF1E40AF)),
                              ),
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF374151),
                              ),
                              value: selectedItem,
                              items: itemOptions.map((item) {
                                return DropdownMenuItem<String>(
                                  value: item,
                                  child: Container(
                                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width - 150),
                                    child: Text(
                                      item,
                                      style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 2,
                                    ),
                                  ),
                                );
                              }).toList(),
                              selectedItemBuilder: (BuildContext context) {
                                return itemOptions.map<Widget>((item) {
                                  return Container(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      item,
                                      style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  );
                                }).toList();
                              },
                              onChanged: (value) {
                  setState(() {
                                  selectedItem = value;
                                });
                              },
                              validator: (value) {
                                if (value == null) return 'Please select an item';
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
                              items: professions.map((profession) {
                                return DropdownMenuItem<Map<String, dynamic>>(
                                  value: profession,
                                  child: Container(
                                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width - 150),
                                    child: Text(
                                      profession['GroupName'] ?? 'Unknown',
                                      style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                );
                              }).toList(),
                              selectedItemBuilder: (BuildContext context) {
                                return professions.map<Widget>((profession) {
                                  return Container(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      profession['GroupName'] ?? 'Unknown',
                                      style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  );
                                }).toList();
                              },
                              onChanged: (value) {
                                setState(() {
                                  selectedProfession = value;
                    selectedBuildingPart = null;
                    selectedWorkers = [];
                                  buildingParts = [];
                                  workers = [];
                  });
                                if (value != null) {
                  _fetchBuildingPartsAndWorkers();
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
                                labelText: 'Building Part *',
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
                                  : buildingParts.isEmpty 
                                    ? 'No building parts available' 
                                    : 'Select building part',
                              ),
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF374151),
                              ),
                              value: selectedBuildingPart != null && buildingParts.any((part) => part['_id'] == selectedBuildingPart!['_id']) 
                                  ? selectedBuildingPart 
                                  : null,
                              items: buildingParts.map((part) {
                                return DropdownMenuItem<Map<String, dynamic>>(
                                  value: part,
                                  child: Container(
                                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width - 150),
                                    child: Text(
                                      part['name']?.toString() ?? 'Unknown',
                                      style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                );
                              }).toList(),
                              selectedItemBuilder: (BuildContext context) {
                                return buildingParts.map<Widget>((part) {
                                  return Container(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      part['name']?.toString() ?? 'Unknown',
                                      style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  );
                                }).toList();
                              },
                              onChanged: (value) {
                                setState(() {
                                  selectedBuildingPart = value;
                                  selectedWorkers = [];
                                });
                              },
                              validator: (value) {
                                if (value == null) return 'Please select a building part';
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Workers Selection
                      if (workers.isNotEmpty) ...[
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
                                  Text(
                                    'Worker Selection',
                                    style: GoogleFonts.lato(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF001F54),
                                    ),
                                  ),
                                  const Spacer(),
                                  if (selectedWorkers.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF1E40AF).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        'Selected',
                                        style: GoogleFonts.lato(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFF1E40AF),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              
                              // Worker selection button
                              ElevatedButton.icon(
                                onPressed: _showWorkersBottomSheet,
                                icon: const Icon(Icons.person),
                                label: Text(
                                  selectedWorkers.isEmpty 
                                      ? 'Select Worker' 
                                      : 'Change Worker',
                                  style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF1E40AF),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              
                              const SizedBox(height: 12),
                              
                              // Selected Worker Display
                              if (selectedWorkers.isNotEmpty) ...[
                                Text(
                                  'Selected Worker',
                                  style: GoogleFonts.lato(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF6B7280),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFFE5E7EB)),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF1E40AF),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Center(
                                          child: Icon(
                                            Icons.person,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              selectedWorkers.first['name'] ?? 'Unknown',
                                              style: GoogleFonts.lato(
                                                fontWeight: FontWeight.w600,
                                                color: const Color(0xFF374151),
                                              ),
                                            ),
                                            Text(
                                              selectedWorkers.first['role'] ?? 'Worker',
                                              style: GoogleFonts.lato(
                                                fontSize: 12,
                                                color: const Color(0xFF6B7280),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () {
                                          setState(() {
                                            selectedWorkers.clear();
                                          });
                                        },
                                        icon: const Icon(Icons.close, size: 20),
                                        style: IconButton.styleFrom(
                                          backgroundColor: Colors.red[50],
                                          foregroundColor: Colors.red[600],
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                          ),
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

                      // Project Manager and Recipients Selection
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
                              'Project Management',
                              style: GoogleFonts.lato(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF001F54),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Project Manager Selection
                            _buildProjectManagerField(),
                            const SizedBox(height: 16),

                            // Recipients Selection (Optional)
                            DropdownButtonFormField<Map<String, dynamic>>(
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'Recipients (Optional)',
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
                                helperText: 'Select the person who will receive this note',
                              ),
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF374151),
                              ),
                              value: selectedRecipient,
                              items: projectUsers.map((user) {
                                return DropdownMenuItem<Map<String, dynamic>>(
                                  value: user,
                                  child: Text(user['name'] ?? 'Unknown User'),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  selectedRecipient = value;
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
                            // Drawing Selection Button
                            InkWell(
                              onTap: () => _showDrawingSelectionBottomSheet(),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: selectedDrawing != null 
                                      ? const Color(0xFFE0F2FE) 
                                      : const Color(0xFFF8FAFC),
                                  border: Border.all(
                                    color: selectedDrawing != null 
                                        ? const Color(0xFF0EA5E9) 
                                        : const Color(0xFFE5E7EB),
                                    width: selectedDrawing != null ? 2 : 1,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.description_outlined,
                                      color: selectedDrawing != null 
                                          ? const Color(0xFF0EA5E9) 
                                          : const Color(0xFF6B7280),
                                      size: 24,
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            selectedDrawing != null 
                                                ? 'Drawing Selected' 
                                                : 'Select Drawing *',
                                            style: GoogleFonts.lato(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              color: selectedDrawing != null 
                                                  ? const Color(0xFF0EA5E9) 
                                                  : const Color(0xFF6B7280),
                                            ),
                                          ),
                                          if (selectedDrawing != null) ...[
                                            const SizedBox(height: 4),
                                            Builder(
                                              builder: (context) {
                                                // Extract drawing name using the correct structure from the drawing document
                                                String drawingName = 'Unknown Drawing';
                                                try {
                                                  // First try to get the name from the drawing object directly
                                                  if (selectedDrawing!['name'] != null && selectedDrawing!['name'].toString().isNotEmpty) {
                                                    drawingName = selectedDrawing!['name'].toString();
                                                  } else {
                                                    // Try to extract from mainDrawings structure - use the stored field from index 0
                                                    if (selectedDrawing!['mainDrawings'] != null && 
                                                        selectedDrawing!['mainDrawings'] is List && 
                                                        (selectedDrawing!['mainDrawings'] as List).isNotEmpty) {
                                                      final mainDrawing = (selectedDrawing!['mainDrawings'] as List).first;
                                                      
                                                      // Use the stored field from the main drawing (index 0)
                                                      if (mainDrawing['stored'] != null && mainDrawing['stored'].toString().isNotEmpty) {
                                                        String storedValue = mainDrawing['stored'].toString();
                                                        
                                                        // Extract the filename part from the stored value
                                                        // The stored value format is: "timestamp-id-filename"
                                                        if (storedValue.contains('-')) {
                                                          List<String> parts = storedValue.split('-');
                                                          if (parts.length >= 3) {
                                                            // Skip the first two parts (timestamp and id) and join the rest as filename
                                                            drawingName = parts.skip(2).join('-');
                                                          } else {
                                                            drawingName = storedValue;
                                                          }
                                                        } else {
                                                          drawingName = storedValue;
                                                        }
                                                      } else if (mainDrawing['original'] != null && mainDrawing['original'].toString().isNotEmpty) {
                                                        // Fallback to original field if stored is not available
                                                        drawingName = mainDrawing['original'].toString();
                                                      }
                                                    }
                                                  }
                                                  
                                                  // Clean up the drawing name
                                                  if (drawingName.startsWith('{') && drawingName.endsWith('}')) {
                                                    // Remove JSON formatting if present
                                                    drawingName = drawingName.replaceAll('{', '').replaceAll('}', '');
                                                  }
                                                  
                                                  // If still unknown, use a more descriptive fallback
                                                  if (drawingName == 'Unknown Drawing' || drawingName.isEmpty) {
                                                    drawingName = 'Drawing ${selectedDrawing!['_id'] ?? 'Unknown'}';
                                                  }
                                                } catch (e) {
                                                  print('Error extracting drawing name in UI: $e');
                                                  drawingName = 'Drawing ${selectedDrawing!['mainDrawings']?[0]?['stored'] ?? 'Unknown'}';
                                                }
                                                
                                                print('Rendering drawing name: $drawingName');
                                                print('Selected drawing keys: ${selectedDrawing!.keys.toList()}');
                                                return Text(
                                                  drawingName,
                                                  style: GoogleFonts.lato(
                                                    fontSize: 14,
                                                    color: const Color(0xFF374151),
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                );
                                              },
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.arrow_drop_down,
                                      color: selectedDrawing != null 
                                          ? const Color(0xFF0EA5E9) 
                                          : const Color(0xFF6B7280),
                                      size: 24,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (selectedDrawing == null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8, left: 16),
                                child: Text(
                                  'Please select a drawing',
                                  style: GoogleFonts.lato(
                                    fontSize: 12,
                                    color: Colors.red[600],
                                  ),
                                ),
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
                                labelText: 'Comment *',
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
                                hintText: 'Enter your comment about this address note...',
                              ),
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF374151),
                              ),
                              maxLines: 4,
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

                      // PDF Annotation Section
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
                              Text(
                                'PDF Annotation',
                                style: GoogleFonts.lato(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF001F54),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Main Drawings Section
                              if (selectedDrawing!['mainDrawings'] != null) ...[
                                Text(
                                  'Main Drawings',
                                  style: GoogleFonts.lato(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF6B7280),
                                  ),
              ),
              const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                                                  children: (selectedDrawing!['mainDrawings'] as List).map<Widget>((drawing) {
                                  // Debug: Print each main drawing
                                  print('Main drawing: $drawing');
                                  print('Main drawing keys: ${drawing.keys.toList()}');
                                  
                                  // Check if main drawing has required fields for annotation
                                  final hasStored = drawing['stored'] != null && drawing['stored'].toString().isNotEmpty;
                                  final hasOriginal = drawing['original'] != null && drawing['original'].toString().isNotEmpty;
                                  
                                  print('Main drawing has stored: $hasStored, has original: $hasOriginal');
                                  
                                  return GestureDetector(
                                    onTap: hasStored && hasOriginal ? () => _openPdfMarking(
                                      drawing['original'] ?? 'Unknown',
                                      '${ApiConfig.baseUrl}/uploads/${drawing['stored']}',
                                    ) : () {
                                      // Show error if main drawing can't be annotated
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('This drawing cannot be annotated. Missing required data.'),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    },
                                                                              child: Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: hasStored && hasOriginal 
                                                ? const Color(0xFFF8FAFC) 
                                                : const Color(0xFFFEF2F2),
                                            border: Border.all(
                                              color: hasStored && hasOriginal 
                                                  ? const Color(0xFFE5E7EB) 
                                                  : Colors.red.withOpacity(0.5),
                                            ),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Column(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                  color: hasStored && hasOriginal 
                                                      ? Colors.red.withOpacity(0.1)
                                                      : Colors.red.withOpacity(0.1),
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: Icon(
                                                  hasStored && hasOriginal 
                                                      ? Icons.picture_as_pdf 
                                                      : Icons.error_outline,
                                                  size: 24, 
                                                  color: hasStored && hasOriginal ? Colors.red : Colors.red,
                                                ),
                                              ),
                                            const SizedBox(height: 8),
                                                                                          Text(
                                                drawing['original'] ?? 'Unknown',
                                                style: GoogleFonts.lato(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                  color: hasStored && hasOriginal 
                                                      ? const Color(0xFF374151)
                                                      : Colors.red.withOpacity(0.7),
                                                ),
                                                textAlign: TextAlign.center,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              if (!hasStored || !hasOriginal) ...[
                                                const SizedBox(height: 4),
                                                Text(
                                                  'Cannot annotate',
                                                  style: GoogleFonts.lato(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w500,
                                                    color: Colors.red.withOpacity(0.7),
                                                  ),
                                                  textAlign: TextAlign.center,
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

                                                            // SUBLEMENTARY DRAWINGs Section
                              if (selectedDrawing!['childDrawings'] != null) ...[
                                Text(
                                  'SUBLEMENTARY DRAWINGs',
                                  style: GoogleFonts.lato(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF6B7280),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                // Debug: Print SUBLEMENTARY DRAWINGs info
                                Builder(
                                  builder: (context) {
                                    print('SUBLEMENTARY DRAWINGs: ${selectedDrawing!['childDrawings']}');
                                    print('SUBLEMENTARY DRAWINGs count: ${(selectedDrawing!['childDrawings'] as List).length}');
                                    return const SizedBox.shrink();
                                  },
                                ),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                                                  children: (selectedDrawing!['childDrawings'] as List).map<Widget>((child) {
                                  // Debug: Print each SUBLEMENTARY DRAWING
                                  print('SUBLEMENTARY DRAWING: $child');
                                  print('SUBLEMENTARY DRAWING keys: ${child.keys.toList()}');
                                  
                                  // Check if SUBLEMENTARY DRAWING has required fields for annotation
                                  final hasStored = child['stored'] != null && child['stored'].toString().isNotEmpty;
                                  final hasOriginal = child['original'] != null && child['original'].toString().isNotEmpty;
                                  
                                  print('Child has stored: $hasStored, has original: $hasOriginal');
                                  
                                  return GestureDetector(
                                    onTap: hasStored && hasOriginal ? () => _openPdfMarking(
                                      child['original'] ?? 'Unknown',
                                      '${ApiConfig.baseUrl}/uploads/${child['stored']}',
                                    ) : () {
                                      // Show error if SUBLEMENTARY DRAWING can't be annotated
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('This drawing cannot be annotated. Missing required data.'),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    },
                                                                              child: Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: hasStored && hasOriginal 
                                                ? const Color(0xFFF8FAFC) 
                                                : const Color(0xFFFEF2F2),
                                            border: Border.all(
                                              color: hasStored && hasOriginal 
                                                  ? const Color(0xFFE5E7EB) 
                                                  : Colors.red.withOpacity(0.5),
                                            ),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Column(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                  color: hasStored && hasOriginal 
                                                      ? Colors.blue.withOpacity(0.1)
                                                      : Colors.red.withOpacity(0.1),
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: Icon(
                                                  hasStored && hasOriginal 
                                                      ? Icons.picture_as_pdf 
                                                      : Icons.error_outline,
                                                  size: 24, 
                                                  color: hasStored && hasOriginal ? Colors.blue : Colors.red,
                                                ),
                                              ),
                                            const SizedBox(height: 8),
                                                                                          Text(
                                                child['original'] ?? 'Unknown',
                                                style: GoogleFonts.lato(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                  color: hasStored && hasOriginal 
                                                      ? const Color(0xFF374151)
                                                      : Colors.red.withOpacity(0.7),
                                                ),
                                                textAlign: TextAlign.center,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              if (!hasStored || !hasOriginal) ...[
                                                const SizedBox(height: 4),
                                                Text(
                                                  'Cannot annotate',
                                                  style: GoogleFonts.lato(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w500,
                                                    color: Colors.red.withOpacity(0.7),
                                                  ),
                                                  textAlign: TextAlign.center,
                                                ),
                                              ],
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Main Pictures Section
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
                                Text(
                                  'Pictures',
                                  style: GoogleFonts.lato(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF001F54),
                                  ),
                                ),
                                const Spacer(),
                                // Debug button for main pictures
                                Container(
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      print('=== MAIN PICTURES DEBUG ===');
                                      print('Total main pictures: ${mainPictures.length}');
                                      for (int i = 0; i < mainPictures.length; i++) {
                                        final picture = mainPictures[i];
                                        print('  [$i] File: ${picture.file?.path}, Description: "${picture.description}", Created: ${picture.createdDate}');
                                      }
                                      print('=== END MAIN PICTURES DEBUG ===');
                                    },
                                    icon: const Icon(Icons.bug_report, size: 14),
                                    label: const Text('Debug'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFDC3545),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Choose from Camera, Gallery, or Files',
                              style: GoogleFonts.lato(
                                fontSize: 12,
                                color: Colors.grey[600],
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                            const SizedBox(height: 8),
                            // Summary of main pictures
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE0F2FE),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFF0EA5E9)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.photo_library,
                                    size: 16,
                                    color: const Color(0xFF0EA5E9),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Total: ${mainPictures.length} pictures',
                                    style: GoogleFonts.lato(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF0C4A6E),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: _pickImages,
                                    icon: const Icon(Icons.add_photo_alternate, size: 16),
                                    label: const Text('Add Pictures'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF001F54),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (mainPictures.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              const SizedBox(height: 4),
                              Container(
                                height: 180,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: mainPictures.length,
                                  itemBuilder: (context, index) {
                                    final picture = mainPictures[index];
                                    return Container(
                                      width: 120,
                                      margin: const EdgeInsets.only(right: 8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF8FAFC),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: const Color(0xFFE5E7EB)),
                                      ),
                                      child: Column(
                                        children: [
                                          Stack(
                                            children: [
                                              if (picture.file != null)
                                                ClipRRect(
                                                  borderRadius: const BorderRadius.only(
                                                    topLeft: Radius.circular(8),
                                                    topRight: Radius.circular(8),
                                                  ),
                                                  child: Image.file(
                                                    picture.file!,
                                                    height: 70,
                                                    width: 120,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (context, error, stackTrace) {
                                                      print('Error loading image: $error');
                                                      print('File path: ${picture.file?.path}');
                                                      return Container(
                                                        height: 60,
                                                        width: 100,
                                                        color: Colors.grey[300],
                                                        child: const Icon(
                                                          Icons.broken_image,
                                                          color: Colors.grey,
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                )
                                              else
                                                Container(
                                                  height: 70,
                                                  width: 120,
                                                  color: Colors.grey[300],
                                                  child: const Icon(
                                                    Icons.image,
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                              Positioned(
                                                top: 2,
                                                right: 2,
                                                child: GestureDetector(
                                                  onTap: () => _removeMainPicture(index),
                                                  child: Container(
                                                    padding: const EdgeInsets.all(2),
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
                                          ),
                                          Container(
                                            height: 45,
                                            padding: const EdgeInsets.all(4),
                                            child: Builder(
                                              builder: (context) {
                                                // Ensure we have enough controllers
                                                while (_mainPictureControllers.length < mainPictures.length) {
                                                  final idx = _mainPictureControllers.length;
                                                  _mainPictureControllers.add(
                                                    TextEditingController(text: mainPictures[idx].description)
                                                  );
                                                }
                                                return TextField(
                                                  controller: _mainPictureControllers[index],
                                                  textDirection: TextDirection.ltr,
                                                  textAlign: TextAlign.left,
                                                  decoration: InputDecoration(
                                                    hintText: 'Description',
                                                    border: OutlineInputBorder(
                                                      borderRadius: BorderRadius.circular(4),
                                                      borderSide: BorderSide(color: Colors.grey, width: 1),
                                                    ),
                                                    contentPadding: const EdgeInsets.all(8),
                                                    filled: true,
                                                    fillColor: Colors.white,
                                                  ),
                                                  style: GoogleFonts.lato(fontSize: 11),
                                                  maxLines: 3,
                                                  onChanged: (value) => _updateMainPictureDescription(index, value),
                                                );
                                              },
                                            ),
                                          ),
                                          // Draw button
                                          Container(
                                            width: double.infinity,
                                            margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                            child: ElevatedButton.icon(
                                              onPressed: () => _openDrawingCanvas(index),
                                              icon: const Icon(Icons.edit, size: 12),
                                              label: const Text('Draw', style: TextStyle(fontSize: 10)),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.blue,
                                                foregroundColor: Colors.white,
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Mark Pictures Section
                      if (markerCount > 0) ...[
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
                                'PDF Marked Pictures ($markerCount)',
                                style: GoogleFonts.lato(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF001F54),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Upload pictures for each mark you placed on the PDF. Each picture can have its own description.',
                                style: GoogleFonts.lato(
                                  fontSize: 14,
                                  color: const Color(0xFF6B7280),
                                ),
                              ),
                              const SizedBox(height: 16),
                              ...List.generate(markerCount, (index) {
                                final markNumber = index + 1;
                                final pictures = markPictures[markNumber] ?? [];
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 16),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    border: Border.all(color: const Color(0xFFE5E7EB)),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                       ElevatedButton.icon(
                                            onPressed: () => _pickMarkImages(markNumber),
                                            icon: const Icon(Icons.add_photo_alternate, size: 16),
                                            label: Text(
                                              'Add Pictures',
                                              style: GoogleFonts.lato(fontSize: 12),
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: const Color(0xFF1E40AF),
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                      
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF1E40AF).withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Icon(
                                              Icons.place,
                                              color: const Color(0xFF1E40AF),
                                              size: 20,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Text(
                                            'Mark #$markNumber Pictures',
                                            style: GoogleFonts.lato(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: const Color(0xFF374151),
                                            ),
                                          ),
                                          const Spacer(),
                                         ],
                                      ),
                                      const SizedBox(height: 12),
                                      if (pictures.isNotEmpty)
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: pictures.asMap().entries.map((entry) {
                                            final pictureIndex = entry.key;
                                            final picture = entry.value;
                                            return Container(
                                              width: 140,
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius: BorderRadius.circular(8),
                                                border: Border.all(color: const Color(0xFFE5E7EB)),
                                              ),
                                              child: Column(
                                                children: [
                                                  Stack(
                                                    children: [
                                                      if (picture.file != null)
                                                        ClipRRect(
                                                          borderRadius: const BorderRadius.only(
                                                            topLeft: Radius.circular(8),
                                                            topRight: Radius.circular(8),
                                                          ),
                                                          child: Image.file(
                                                            picture.file!,
                                                            height: 80,
                                                            width: 140,
                                                            fit: BoxFit.cover,
                                                          ),
                                                        ),
                                                      Positioned(
                                                        top: 4,
                                                        right: 4,
                                                        child: GestureDetector(
                                                          onTap: () => _removeMarkPicture(markNumber, pictureIndex),
                                                          child: Container(
                                                            padding: const EdgeInsets.all(2),
                                                            decoration: const BoxDecoration(
                                                              color: Colors.red,
                                                              shape: BoxShape.circle,
                                                            ),
                                                            child: const Icon(
                                                              Icons.close,
                                                              color: Colors.white,
                                                              size: 14,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  Padding(
                                                    padding: const EdgeInsets.all(6),
                                                    child: Builder(
                                                      builder: (context) {
                                                        // Ensure we have enough controllers for mark pictures
                                                        if (!_markPictureControllers.containsKey(markNumber)) {
                                                          _markPictureControllers[markNumber] = [];
                                                        }
                                                        final pictures = markPictures[markNumber] ?? [];
                                                        while (_markPictureControllers[markNumber]!.length < pictures.length) {
                                                          final idx = _markPictureControllers[markNumber]!.length;
                                                          _markPictureControllers[markNumber]!.add(
                                                            TextEditingController(text: pictures[idx].description)
                                                          );
                                                        }
                                                        return TextField(
                                                          controller: _markPictureControllers[markNumber]![pictureIndex],
                                                          textDirection: TextDirection.ltr,
                                                          textAlign: TextAlign.left,
                                                          decoration: InputDecoration(
                                                            labelText: 'Description',
                                                            labelStyle: GoogleFonts.lato(fontSize: 10),
                                                            border: OutlineInputBorder(
                                                              borderRadius: BorderRadius.circular(6),
                                                            ),
                                                            contentPadding: const EdgeInsets.all(6),
                                                          ),
                                                          style: GoogleFonts.lato(fontSize: 10),
                                                          maxLines: 2,
                                                          onChanged: (value) => _updateMarkPictureDescription(markNumber, pictureIndex, value),
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                  Padding(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                    child: ElevatedButton.icon(
                                                      onPressed: () => _openMarkDrawingCanvas(markNumber, pictureIndex),
                                                      icon: const Icon(Icons.edit, size: 14),
                                                      label: const Text('Draw'),
                                                      style: ElevatedButton.styleFrom(
                                                        backgroundColor: const Color(0xFF059669),
                                                        foregroundColor: Colors.white,
                                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                        minimumSize: const Size(double.infinity, 28),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          }).toList(),
                                        )
                                      else
                                        Container(
                                          padding: const EdgeInsets.all(16),
                                          decoration: BoxDecoration(
                                            color: Colors.grey.shade50,
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: Colors.grey.shade200, style: BorderStyle.solid),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(Icons.info_outline, color: Colors.grey.shade500, size: 16),
                                              const SizedBox(width: 8),
                                              Text(
                                                'No pictures added for this mark yet',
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
                                );
                              }),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Submit Button
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        child: Center(
                          child: SizedBox(
                            width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSubmitting ? null : _submitForm,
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
                                      'Submit Address Note',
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

          // PDF Marking Dialog
          if (showPdfMarking && pdfMarkingUrl != null && pdfMarkingFileName != null)
                PDFMarkingWidget(
              pdfUrl: pdfMarkingUrl!,
              fileName: pdfMarkingFileName!,
              onSave: _onPdfMarkingSave,
              onClose: () {
                    setState(() {
                    showPdfMarking = false;
                });
                  },
                ),
            ],
      ),
    );
  }
}

// PDFMarkingWidget implementation
class PDFMarkingWidget extends StatefulWidget {
  final String pdfUrl;
  final String fileName;
  final Function(Uint8List annotatedBlob, int markersCount, Uint8List? pngBlob) onSave;
  final VoidCallback onClose;

  const PDFMarkingWidget({
    super.key,
    required this.pdfUrl,
    required this.fileName,
    required this.onSave,
    required this.onClose,
  });

  @override
  State<PDFMarkingWidget> createState() => _PDFMarkingWidgetState();
}

class _PDFMarkingWidgetState extends State<PDFMarkingWidget> {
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
      final file = File('${dir.path}/${widget.fileName}');
      if (!await file.exists()) {
        final response = await http.get(Uri.parse(widget.pdfUrl));
        if (response.statusCode != 200) throw Exception('Download failed');
        await file.writeAsBytes(response.bodyBytes);
      }
      pdfController = PdfControllerPinch(document: PdfDocument.openFile(file.path));
      setState(() {
        isLoading = false;
      });
    } catch (e) {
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
      final annotationData = {
        'fileName': widget.fileName,
        'markerCount': markerCount,
        'markers': markers.map((m) => m.toJson()).toList(),
        'timestamp': DateTime.now().toIso8601String(),
        'pdfUrl': widget.pdfUrl,
      };
      final annotationJson = json.encode(annotationData);
      final annotationBlob = Uint8List.fromList(utf8.encode(annotationJson));
      widget.onSave(screenshotBytes, markerCount, annotationBlob);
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
                              'Mark PDF',
                              style: GoogleFonts.lato(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              widget.fileName,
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
                // Toolbar
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    border: Border(
                      bottom: BorderSide(color: Colors.grey.shade200),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF001F54).withOpacity(0.1),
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
                      // Container(
                      //   padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      //   decoration: BoxDecoration(
                      //     color: Colors.grey.shade100,
                      //     borderRadius: BorderRadius.circular(6),
                      //   ),
                      //   child: Row(
                      //     mainAxisSize: MainAxisSize.min,
                      //     children: [
                      //       Icon(
                      //         Icons.touch_app,
                      //         color: Colors.grey.shade600,
                      //         size: 14,
                      //       ),
                      //       const SizedBox(width: 4),
                      //       Text(
                      //         'Tap PDF to add markers',
                      //         style: GoogleFonts.lato(
                      //           color: Colors.grey.shade600,
                      //           fontSize: 10,
                      //         ),
                      //       ),
                      //     ],
                      //   ),
                      // ),
                  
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
                              Icons.info_outline,
                              color: Colors.grey.shade600,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Tap markers to remove them',
                              style: GoogleFonts.lato(
                                color: Colors.grey.shade600,
                                fontSize: 10,
                              ),
                            ),
                          ],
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
                    ],
                  ),
                ),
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
        ),
      ),
    );
  }
} 