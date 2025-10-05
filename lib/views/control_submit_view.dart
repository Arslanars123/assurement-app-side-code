import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:assurement/config/api_config.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../widgets/image_drawing_canvas.dart';
import '../utils/user_utils.dart';

// Models
class PictureObject {
  final File? file;
  final String? existingFilename;
  String description;
  final String createdDate;
  final int? markNumber;

  PictureObject({
    this.file,
    this.existingFilename,
    required this.description,
    required this.createdDate,
    this.markNumber,
  });
}

class TaskEntry {
  final String id;
  final String comment;
  final Map<String, dynamic> buildingParts;
  final Map<String, dynamic> drawing;
  final List<String> pictures;
  final List<Map<String, dynamic>> pictureObjects;
  final List<String> markPictures;
  final List<Map<String, dynamic>> markPictureObjects;
  final Map<String, dynamic> user;
  final int entryNumber;
  final String submittedAt;
  final String submissionCreatedDate;

  TaskEntry({
    required this.id,
    required this.comment,
    required this.buildingParts,
    required this.drawing,
    required this.pictures,
    required this.pictureObjects,
    required this.markPictures,
    required this.markPictureObjects,
    required this.user,
    required this.entryNumber,
    required this.submittedAt,
    required this.submissionCreatedDate,
  });

  factory TaskEntry.fromJson(Map<String, dynamic> json) {
    return TaskEntry(
      id: json['_id'] ?? '',
      comment: json['comment'] ?? '',
      buildingParts: json['buildingParts'] ?? {},
      drawing: json['drawing'] ?? {},
      pictures: List<String>.from(json['pictures'] ?? []),
      pictureObjects: List<Map<String, dynamic>>.from(json['pictureObjects'] ?? []),
      markPictures: List<String>.from(json['markPictures'] ?? []),
      markPictureObjects: List<Map<String, dynamic>>.from(json['markPictureObjects'] ?? []),
      user: json['user'] ?? {},
      entryNumber: json['entryNumber'] ?? 0,
      submittedAt: json['submittedAt'] ?? '',
      submissionCreatedDate: json['submissionCreatedDate'] ?? '',
    );
  }
}

class BuildingPart {
  final String id;
  final String name;
  final String? description;

  BuildingPart({required this.id, required this.name, this.description});

  factory BuildingPart.fromJson(Map<String, dynamic> json) {
    return BuildingPart(
      id: json['_id'] ?? json['id'] ?? '',
      name: (json['name'] ?? '').toString(),
      description: json['description'],
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BuildingPart && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class Drawing {
  final String id;
  final String name;
  final String? stored;
  final String? original;
  final List<Map<String, dynamic>>? childDrawings;
  final List<Map<String, dynamic>>? mainDrawings;

  Drawing({
    required this.id,
    required this.name,
    this.stored,
    this.original,
    this.childDrawings,
    this.mainDrawings,
  });

  factory Drawing.fromJson(Map<String, dynamic> json) {
    return Drawing(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      stored: json['stored'],
      original: json['original'],
      childDrawings: json['childDrawings']?.cast<Map<String, dynamic>>(),
      mainDrawings: json['mainDrawings']?.cast<Map<String, dynamic>>(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Drawing && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class User {
  final String id;
  final String name;
  final String username;
  final String role;
  final String? email;

  User({
    required this.id,
    required this.name,
    required this.username,
    required this.role,
    this.email,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      username: json['username'] ?? '',
      role: json['role'] ?? '',
      email: json['email'],
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is User && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

// Main Widget
class SubmitTaskScreen extends StatefulWidget {
  final String taskId;
  final String taskName;

  const SubmitTaskScreen({
    super.key,
    required this.taskId,
    required this.taskName,
  });

  @override
  State<SubmitTaskScreen> createState() => _SubmitTaskScreenState();
}
class _SubmitTaskScreenState extends State<SubmitTaskScreen> {
  // Controllers
  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();
  
  // State variables
  bool isSubmitting = false;
  bool isLoading = true;
  
  // Form data
  BuildingPart? selectedBuildingPart;
  Drawing? selectedDrawing;
  User? selectedUser;
  User? selectedIndependentController;
  
  // Lists for dropdowns
  List<BuildingPart> buildingParts = [];
  List<Drawing> drawings = [];
  List<User> users = [];
  List<User> independentControllers = [];
  
  // User role
  String? userRole;
  
  // Pictures
  List<PictureObject> mainPictures = [];
  Map<int, List<PictureObject>> markPictures = {};
  Map<String, Uint8List> annotatedImages = {};
  Map<String, Uint8List> annotatedImagePNGs = {};
  
  // PDF state
  String? pdfMarkingFileName;
  String? pdfMarkingUrl;
  int markerCount = 0;
  bool showPdfMarking = false;
  
  // Current user information for workers
  String? currentUserId;
  String? currentUserName;
  String? currentUserRole;
  
  // Complete user data for role-based logic
  Map<String, dynamic>? completeUserData;

  @override
  void initState() {
    super.initState();
    _loadUserRole();
    _loadCurrentUserInfo();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  // Utility Methods
  void _showSnackBar(String message, bool isError) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : const Color(0xFF001F54),
      ),
    );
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

  /// Opens PDF for viewing only (no annotations)
  void _viewPdfOnly(String fileName, String pdfUrl) {
    // For now, just show a snackbar indicating this is view-only
    // You can implement a PDF viewer without annotation capabilities here
    _showSnackBar('Viewing: $fileName (View only - no annotations)', false);
  }

  // API Methods
  Future<void> _loadData() async {
    try {
      setState(() => isLoading = true);
      
      final prefs = await SharedPreferences.getInstance();
      final projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
      final companyId = prefs.getString('companyId');

      if (projectId == null || companyId == null) {
        setState(() => isLoading = false);
        _showSnackBar('Project ID or Company ID not found', true);
        return;
      }

      // Load user role
      await _loadUserRole();

      await Future.wait([
        _fetchBuildingParts(companyId, projectId),
        _fetchDrawings(companyId, projectId),
        _fetchUsers(companyId, projectId),
        _fetchIndependentControllers(companyId, projectId),
      ]);

      setState(() => isLoading = false);
    } catch (e) {
      setState(() => isLoading = false);
      _showSnackBar('Error loading data: $e', true);
    }
  }

  Future<void> _loadUserRole() async {
    userRole = await UserUtils.getUserRole();
    setState(() {
      // userRole is already set above
    });
  }

  Future<void> _fetchBuildingParts(String companyId, String projectId) async {
    try {
      print('Fetching building parts with taskName: ${widget.taskName}');
      
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-parts?SubjectMatterId=${widget.taskName}'),
        headers: {'Content-Type': 'application/json'},
      );
      print('Building parts response status: ${response.statusCode}');
      print('Building parts response body: ${response.body}');
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('Building parts data length: ${data.length}');
        setState(() {
          buildingParts = data.map((json) => BuildingPart.fromJson(json)).toList();
        });
      }
    } catch (e) {
      print('Error fetching building parts: $e');
    }
  }

  Future<void> _fetchDrawings(String companyId, String projectId) async {
    try {
      print('Fetching drawings with companyId: $companyId, projectId: $projectId');
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-draws?companyId=$companyId&projectId=$projectId'),
        headers: {'Content-Type': 'application/json'},
      );
      print('Drawings response status: ${response.statusCode}');
      print('Drawings response body: ${response.body}');
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('Drawings data length: ${data.length}');
        setState(() {
          drawings = data.map((json) => Drawing.fromJson(json)).toList();
        });
        print('Drawings loaded: ${drawings.length}');
        for (var drawing in drawings) {
          print('Drawing: ${drawing.name}');
        }
      }
    } catch (e) {
      print('Error fetching drawings: $e');
    }
  }

  /// Fetches building part name if it's empty
  Future<String> _fetchBuildingPartName(String buildingPartId) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-building-part/$buildingPartId'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['name'] ?? '';
      }
    } catch (e) {
      print('Error fetching building part name: $e');
    }
    return '';
  }

  /// Fetches drawing name and main drawing filename if it's empty
  Future<Map<String, String>> _fetchDrawingDetails(String drawingId) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-drawing/$drawingId'),
        headers: {'Content-Type': 'application/json'},
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        String name = data['name'] ?? '';
        String mainDrawingFilename = '';
        
        // If name is empty, try to get main drawing filename
        if (name.isEmpty && data['mainDrawings'] != null && data['mainDrawings'].isNotEmpty) {
          if (data['mainDrawings'][0]['entries'] != null && data['mainDrawings'][0]['entries'].isNotEmpty) {
            mainDrawingFilename = data['mainDrawings'][0]['entries'][0] ?? '';
          }
        }
        
        return {
          'name': name,
          'mainDrawingFilename': mainDrawingFilename,
        };
      }
    } catch (e) {
      print('Error fetching drawing details: $e');
    }
    return {'name': '', 'mainDrawingFilename': ''};
  }

  /// Enhanced form validation
  bool _validateForm() {
    // Check if form is valid
    if (!_formKey.currentState!.validate()) {
      return false;
    }
    
    // Validate required fields
    if (_commentController.text.trim().isEmpty) {
      _showSnackBar('Please enter a comment.', true);
      return false;
    }
    
    if (selectedDrawing == null) {
      _showSnackBar('Please select a drawing.', true);
      return false;
    }
    
    if (selectedBuildingPart == null) {
      _showSnackBar('Please select a building part.', true);
      return false;
    }
    
    // Validate pictures and descriptions
    if (mainPictures.isEmpty) {
      _showSnackBar('Please add at least one picture.', true);
      return false;
    }
    
    bool hasValidPictures = false;
    for (final picture in mainPictures) {
      if (picture.description.trim().isNotEmpty) {
        hasValidPictures = true;
        break;
      }
    }
    
    if (!hasValidPictures) {
      _showSnackBar('Please add at least one picture with a description.', true);
      return false;
    }
    
    // Validate user selection based on role
    if (userRole?.toLowerCase() == 'worker') {
      if (currentUserId == null || currentUserName == null || currentUserRole == null) {
        _showSnackBar('Worker information not available. Please try again.', true);
        return false;
      }
    } else if (userRole?.toLowerCase() == 'independent controller' || userRole == 'Independent Controller') {
      if (selectedIndependentController == null) {
        _showSnackBar('Independent Controller information not available. Please try again.', true);
        return false;
      }
    } else if (selectedUser == null) {
      _showSnackBar('Please select a user for this task.', true);
      return false;
    }
    
    return true;
  }

  Future<void> _fetchUsers(String companyId, String projectId) async {
    // Don't fetch users if current user is a worker
    if (userRole?.toLowerCase() == 'worker') {
      print('Current user is a worker, skipping user fetch');
      return;
    }
    
    try {
      print('Fetching users with companyId: $companyId, projectId: $projectId');
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-filter-users'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'companyId': companyId,
          'projectId': projectId,
          'roles': ['Worker'],
        }),
      );
      print('Users response status: ${response.statusCode}');
      print('Users response body: ${response.body}');
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('Users data length: ${data.length}');
        setState(() {
          users = data.map((json) => User.fromJson(json)).toList();
        });
      }
    } catch (e) {
      print('Error fetching users: $e');
    }
  }

  Future<void> _fetchIndependentControllers(String companyId, String projectId) async {
    // Don't fetch independent controllers if current user is a worker
    if (userRole?.toLowerCase() == 'worker') {
      print('Current user is a worker, skipping independent controller fetch');
      return;
    }
    
    try {
      print('Fetching independent controllers with companyId: $companyId, projectId: $projectId');
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-independent-controller?companyId=$companyId&projectId=$projectId'),
        headers: {'Content-Type': 'application/json'},
      );
      print('Independent controllers response status: ${response.statusCode}');
      print('Independent controllers response body: ${response.body}');
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('Independent controllers data length: ${data.length}');
        setState(() {
          independentControllers = data.map((json) => User.fromJson(json)).toList();
        });
        
        // Auto-select Independent Controller if user is Independent Controller
        if ((userRole?.toLowerCase() == 'independent controller' || userRole == 'Independent Controller') && completeUserData != null) {
          final userEmail = completeUserData!['username'] ?? completeUserData!['email'];
          print('=== AUTO-SELECTING INDEPENDENT CONTROLLER ===');
          print('User role: $userRole');
          print('User email: $userEmail');
          print('Available controllers count: ${independentControllers.length}');
          print('Looking for matching Independent Controller...');
          
          // Print all controller details for debugging
          for (int i = 0; i < independentControllers.length; i++) {
            final controller = independentControllers[i];
            final controllerEmail = controller.username;
            print('Controller $i: email="$controllerEmail", name="${controller.name}", role="${controller.role}"');
          }
          
          // Find the first Independent Controller that matches the user's email
          User? matchingController;
          try {
            matchingController = independentControllers.firstWhere(
              (controller) {
                final controllerEmail = controller.username;
                print('Comparing: "$controllerEmail" == "$userEmail" ? ${controllerEmail == userEmail}');
                return controllerEmail == userEmail;
              },
            );
          } catch (e) {
            print('No matching controller found: $e');
          }
          
          if (matchingController != null) {
            setState(() {
              selectedIndependentController = matchingController;
            });
            print('✅ Auto-selected Independent Controller: ${matchingController.name} (${matchingController.username})');
            print('=== END AUTO-SELECTION ===');
          } else {
            print('❌ No matching Independent Controller found for email: $userEmail');
            print('Available controller emails: ${independentControllers.map((c) => c.username).toList()}');
          }
        } else {
          print('=== AUTO-SELECTION SKIPPED ===');
          print('User role: $userRole');
          print('Complete user data available: ${completeUserData != null}');
          print('=== END AUTO-SELECTION SKIPPED ===');
        }
      }
    } catch (e) {
      print('Error fetching independent controllers: $e');
    }
  }



  // Picture handling methods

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


  /// Debug method to show current mark pictures state
  void _debugMarkPictures() {
    print('=== MARK PICTURES DEBUG ===');
    if (markPictures.isEmpty) {
      print('No mark pictures available');
    } else {
      for (final entry in markPictures.entries) {
        final markNumber = entry.key;
        final pictures = entry.value;
        print('Mark $markNumber: ${pictures.length} pictures');
        for (int i = 0; i < pictures.length; i++) {
          final picture = pictures[i];
          print('  [$i] File: ${picture.file?.path}, Description: "${picture.description}", Created: ${picture.createdDate}');
        }
      }
    }
    print('=== END MARK PICTURES DEBUG ===');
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
      print('Camera error: $e');
      print('Error stack trace: ${StackTrace.current}');
      _showSnackBar('Camera error: $e', true);
      return [];
    }
  }

  /// Pick images from gallery
  Future<List<File>> _pickFromGallery() async {
    try {
      print('=== Gallery Permission Check ===');
      
      // Check current storage permission status
      PermissionStatus storageStatus = await Permission.storage.status;
      print('Current storage permission status: $storageStatus');
      
      if (storageStatus == PermissionStatus.denied) {
        print('Storage permission denied, requesting...');
        storageStatus = await Permission.storage.request();
        print('Storage permission request result: $storageStatus');
      }
      
      if (storageStatus != PermissionStatus.granted) {
        print('Storage permission not granted: $storageStatus');
        if (storageStatus == PermissionStatus.permanentlyDenied) {
          _showSnackBar('Storage permission permanently denied. Please enable in app settings.', true);
        } else {
          _showSnackBar('Storage permission denied. Cannot access gallery.', true);
        }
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
            print('Gallery image: ${file.path}, size: ${await file.length()} bytes');
          } else {
            print('Gallery image file not found: ${image.path}');
          }
        }
        print('Valid gallery files found: ${files.length}');
        return files;
      } else {
        print('No images selected from gallery');
        return [];
      }
    } catch (e) {
      print('Gallery error: $e');
      print('Error stack trace: ${StackTrace.current}');
      _showSnackBar('Gallery error: $e', true);
      return [];
    }
  }

  /// Pick images from file browser
  Future<List<File>> _pickFromFiles() async {
    try {
      print('=== File Browser Permission Check ===');
      
      // Check current storage permission status
      PermissionStatus storageStatus = await Permission.storage.status;
      print('Current storage permission status: $storageStatus');
      
      if (storageStatus == PermissionStatus.denied) {
        print('Storage permission denied, requesting...');
        storageStatus = await Permission.storage.request();
        print('Storage permission request result: $storageStatus');
      }
      
      if (storageStatus != PermissionStatus.granted) {
        print('Storage permission not granted: $storageStatus');
        if (storageStatus == PermissionStatus.permanentlyDenied) {
          _showSnackBar('Storage permission permanently denied. Please enable in app settings.', true);
        } else {
          _showSnackBar('Storage permission denied. Cannot access files.', true);
        }
        return [];
      }

      print('Storage permission granted: $storageStatus');
      print('Opening file browser...');
      
      // Use FilePicker for file browsing
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: true,
      );

      if (result != null && result.files.isNotEmpty) {
        print('Files selected: ${result.files.length}');
        List<File> files = [];
        for (final platformFile in result.files) {
          if (platformFile.path != null) {
            final file = File(platformFile.path!);
            if (await file.exists()) {
              files.add(file);
              print('File selected: ${file.path}, size: ${await file.length()} bytes');
            } else {
              print('Selected file not found: ${platformFile.path}');
            }
          } else {
            print('Platform file has no path');
          }
        }
        print('Valid files found: ${files.length}');
        return files;
      } else {
        print('No files selected');
        return [];
      }
    } catch (e) {
      print('File browser error: $e');
      print('Error stack trace: ${StackTrace.current}');
      _showSnackBar('File browser error: $e', true);
      return [];
    }
  }

  void _removeMainPicture(int index) {
    setState(() {
      if (index < mainPictures.length) {
        mainPictures.removeAt(index);
        print('Removed picture at index $index. Remaining pictures: ${mainPictures.length}');
      } else {
        print('Error: Index $index out of bounds for mainPictures (length: ${mainPictures.length})');
      }
    });
  }

  void _updateMainPictureDescription(int index, String description) {
    setState(() {
      if (index < mainPictures.length) {
        mainPictures[index].description = description;
        print('Updated description for picture $index: $description');
      } else {
        print('Error: Index $index out of bounds for mainPictures (length: ${mainPictures.length})');
      }
    });
  }

  Future<void> _pickMarkImages(int markNumber) async {
    print('=== _pickMarkImages method called for Mark $markNumber! ===');
    print('Current markPictures for mark $markNumber: ${markPictures[markNumber]?.length ?? 0}');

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
            print('Added mark picture for mark $markNumber: ${file.path}');
          }
        });
        _showSnackBar('Added ${selectedFiles.length} picture(s) to Mark $markNumber successfully', false);
      } else {
        print('No files selected for mark $markNumber');
        _showSnackBar('No files selected for Mark $markNumber', true);
      }
    } catch (e) {
      print('Error picking mark images for mark $markNumber: $e');
      _showSnackBar('Error selecting images for Mark $markNumber: $e', true);
    }
    
    print('_pickMarkImages method finished for mark $markNumber. Final count: ${markPictures[markNumber]?.length ?? 0}');
  }

  void _removeMarkPicture(int markNumber, int index) {
    setState(() {
      markPictures[markNumber]?.removeAt(index);
    });
  }

  void _updateMarkPictureDescription(int markNumber, int index, String description) {
    setState(() {
      if (markPictures[markNumber] != null && index < markPictures[markNumber]!.length) {
        markPictures[markNumber]![index].description = description;
      }
    });
  }

  /// Open drawing canvas for main picture
  void _openDrawingCanvas(int index) {
    final picture = mainPictures[index];
    if (picture.file != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ImageDrawingCanvas(
            imageFile: picture.file!,
            onSave: (drawnFile) {
              setState(() {
                // Replace the original file with the drawn version
                mainPictures[index] = PictureObject(
                  file: drawnFile,
                  description: picture.description,
                  createdDate: picture.createdDate,
                );
              });
              Navigator.pop(context);
            },
            onCancel: () {
              Navigator.pop(context);
            },
          ),
        ),
      );
    }
  }

  /// Open drawing canvas for mark picture
  void _openMarkDrawingCanvas(int markNumber, int index) {
    final pictures = markPictures[markNumber];
    if (pictures != null && index < pictures.length) {
      final picture = pictures[index];
      if (picture.file != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ImageDrawingCanvas(
              imageFile: picture.file!,
              onSave: (drawnFile) {
                setState(() {
                  // Replace the original file with the drawn version
                  markPictures[markNumber]![index] = PictureObject(
                    file: drawnFile,
                    description: picture.description,
                    createdDate: picture.createdDate,
                    markNumber: markNumber,
                  );
                });
                Navigator.pop(context);
              },
              onCancel: () {
                Navigator.pop(context);
              },
            ),
          ),
        );
      }
    }
  }

  // PDF marking methods
  void _openPdfMarking(String fileName, String pdfUrl) {
    setState(() {
      pdfMarkingFileName = fileName;
      pdfMarkingUrl = pdfUrl;
      showPdfMarking = true;
      // Reset marker count when opening new PDF
      markerCount = 0;
    });
  }

  void _onPdfMarkingSave(Uint8List annotatedBlob, int markersCount, Uint8List? pngBlob) {
    setState(() {
      markerCount = markersCount;
      if (pdfMarkingFileName != null) {
        final fileName = pdfMarkingFileName!.endsWith('.png') 
            ? pdfMarkingFileName! 
            : '$pdfMarkingFileName.png';
        annotatedImages[fileName] = annotatedBlob;
        if (pngBlob != null) {
          // Store PNG preview for display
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
                    color: const Color(0xFF001F54),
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
                            _showSnackBar('Annotations saved successfully!', false);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF6B35),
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

  // Drawing selection bottom sheet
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
                child: drawings.isEmpty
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
                        itemCount: drawings.length,
                        itemBuilder: (context, index) {
                          final drawing = drawings[index];
                          final isSelected = selectedDrawing?.id == drawing.id;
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
                              title: Text(
                                _extractFilename(drawing.mainDrawings!.first.entries.first),
                                style: GoogleFonts.lato(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF374151),
                                ),
                              ),
                              subtitle: drawing.stored != null
                                  ? Text(
                                      'PDF Available',
                                      style: GoogleFonts.lato(
                                        fontSize: 14,
                                        color: const Color(0xFF10B981),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    )
                                  : null,
                              trailing: isSelected
                                  ? const Icon(
                                      Icons.check_circle,
                                      color: Color(0xFF10B981),
                                      size: 24,
                                    )
                                  : null,
                              onTap: () {
                                setState(() {
                                  selectedDrawing = drawing;
                                });
                                Navigator.pop(context);
                                _showSnackBar('Drawing selected: ${drawing.name}', false);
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

  // Form field widgets
  Widget _buildCommentField() {
    return Column(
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
            labelText: 'Enter your comment',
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
              borderSide: const BorderSide(color: Color(0xFFFF6B35), width: 2),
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
          maxLines: 3,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter a comment';
            }
            return null;
          },
        ),
      ],
    );
  }



  Widget _buildBuildingPartsField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select Building Parts',
          style: GoogleFonts.lato(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF001F54),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<BuildingPart>(
          isExpanded: true,
          dropdownColor: Colors.white,
          style: GoogleFonts.lato(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF374151),
          ),
          decoration: InputDecoration(
            labelText: 'Search and select building parts...',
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
              borderSide: const BorderSide(color: Color(0xFF001F54), width: 2),
            ),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.all(16),
          ),
          value: selectedBuildingPart,
          items: buildingParts.map((part) {
            return DropdownMenuItem<BuildingPart>(
              value: part,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  part.name,
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF374151),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            );
          }).toList(),
          onChanged: (BuildingPart? value) {
            setState(() {
              selectedBuildingPart = value;
            });
          },
          validator: (value) {
            if (value == null) {
              return 'Please select building parts';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildUserSelectionField() {
    // If user is a worker, auto-select and show worker info (opposite of Independent Controller)
    if (userRole?.toLowerCase() == 'worker') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Worker Information',
            style: GoogleFonts.lato(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF001F54),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F9FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF0EA5E9)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.person,
                      color: const Color(0xFF0EA5E9),
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                            'Current Worker (Auto-selected)',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0EA5E9),
                  ),
                ),
                          const SizedBox(height: 4),
                Text(
                  '${currentUserName ?? 'Unknown User'} (${currentUserRole ?? 'Worker'})',
                  style: GoogleFonts.lato(
                    fontSize: 16,
                    color: const Color(0xFF0C4A6E),
                    fontWeight: FontWeight.bold,
                  ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.check_circle,
                      color: const Color(0xFF0EA5E9),
                      size: 20,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }
    
    // If user is Independent Controller, hide the worker selection field
    if (userRole?.toLowerCase() == 'independent controller' || userRole == 'Independent Controller') {
      return const SizedBox.shrink(); // Hide the field completely
    }
    
    // For other roles, show the user selection field
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select User',
          style: GoogleFonts.lato(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF001F54),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<User>(
          isExpanded: true,
          dropdownColor: Colors.white,
          style: GoogleFonts.lato(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF374151),
          ),
          decoration: InputDecoration(
            labelText: 'Search and select user for this task...',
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
              borderSide: const BorderSide(color: Color(0xFF001F54), width: 2),
            ),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.all(16),
          ),
          value: selectedUser,
          items: users.map((user) {
            return DropdownMenuItem<User>(
              value: user,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  user.name,
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF374151),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            );
          }).toList(),
          onChanged: (User? value) {
            setState(() {
              selectedUser = value;
            });
          },
        ),
      ],
    );
  }

  Widget _buildIndependentControllerField() {
    // If user is Worker, hide the Independent Controller field completely
    if (userRole?.toLowerCase() == 'worker') {
      return const SizedBox.shrink();
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Independent Controller',
          style: GoogleFonts.lato(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF001F54),
          ),
        ),
        const SizedBox(height: 12),
        
        // If user is Independent Controller, show auto-selected information and hide dropdown
        if (userRole?.toLowerCase() == 'independent controller' || userRole == 'Independent Controller') ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F9FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF0EA5E9)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'You will submit this task as:',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    color: const Color(0xFF0C4A6E),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${selectedIndependentController?.name ?? currentUserName ?? 'Unknown User'} (Independent Controller)',
                  style: GoogleFonts.lato(
                    fontSize: 16,
                    color: const Color(0xFF0C4A6E),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (selectedIndependentController != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Email: ${selectedIndependentController!.username}',
                    style: GoogleFonts.lato(
                      fontSize: 12,
                      color: const Color(0xFF0C4A6E).withOpacity(0.8),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ]
        // For other roles (not Independent Controller, not Worker), show the dropdown selection
        else if (userRole != 'Project Manager' && userRole != 'Worker' && userRole?.toLowerCase() != 'worker') ...[
          DropdownButtonFormField<User>(
            isExpanded: true,
            dropdownColor: Colors.white,
            style: GoogleFonts.lato(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF374151),
            ),
            decoration: InputDecoration(
              labelText: 'Search and select independent controller...',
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
                borderSide: const BorderSide(color: Color(0xFF001F54), width: 2),
              ),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.all(16),
            ),
            value: selectedIndependentController,
            items: independentControllers.map((controller) {
              return DropdownMenuItem<User>(
                value: controller,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    controller.name,
                    style: GoogleFonts.lato(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF374151),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              );
            }).toList(),
            onChanged: (User? value) {
              setState(() {
                selectedIndependentController = value;
              });
            },
          ),
        ],
      ],
    );
  }Widget _buildDrawingField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select Drawing',
          style: GoogleFonts.lato(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF001F54),
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () => _showDrawingSelectionBottomSheet(),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(
                color: selectedDrawing == null 
                    ? const Color(0xFFFF6B35) 
                    : const Color(0xFFE5E7EB),
                width: selectedDrawing == null ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(12),
              color: const Color(0xFFF8FAFC),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedDrawing != null ? 'Selected Drawing' : 'Search and select drawing...',
                        style: GoogleFonts.lato(
                          fontSize: 14,
                          color: selectedDrawing != null 
                              ? const Color(0xFF001F54) 
                              : const Color(0xFF6B7280),
                          fontWeight: selectedDrawing != null 
                              ? FontWeight.w600 
                              : FontWeight.w500,
                        ),
                      ),
                      if (selectedDrawing != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          selectedDrawing!.name,
                          style: GoogleFonts.lato(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF001F54),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down,
                  color: const Color(0xFF6B7280),
                ),
              ],
            ),
          ),
        ),
        // Validation helper text
        if (selectedDrawing == null) ...[
          const SizedBox(height: 8),
          Text(
            'Please select a drawing to continue',
            style: GoogleFonts.lato(
              fontSize: 12,
              color: const Color(0xFFFF6B35),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        if (selectedDrawing?.stored != null) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _openPdfMarking(
                selectedDrawing!.name,
                '${ApiConfig.baseUrl}/uploads/${selectedDrawing!.stored}',
              ),
              icon: const Icon(Icons.edit, size: 16),
              label: const Text('Annotate PDF'),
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
      ],
    );
  }

  Widget _buildPicturesField() {
    return Column(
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
                        child: TextField(
                          controller: TextEditingController(text: picture.description),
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
    );
  }

  Future<void> _submitTask() async {
    // Use enhanced validation
    if (!_validateForm()) {
      return;
    }

    setState(() {
      isSubmitting = true;
    });

   
      final prefs = await SharedPreferences.getInstance();
      final projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId') ?? '';

      // ===== CONSOLE LOGGING - FORM DATA BEFORE SUBMISSION =====
      print('=== FORM SUBMISSION DATA ===');
      print('Task ID: ${widget.taskId}');
      print('Task Name: ${widget.taskName}');
      print('Project ID: $projectId');
      print('Comment: ${_commentController.text}');
      print('Building Part: ${selectedBuildingPart?.name} (ID: ${selectedBuildingPart?.id})');
      print('Drawing: ${selectedDrawing?.name} (ID: ${selectedDrawing?.id})');
      print('Selected User: ${selectedUser?.name} (ID: ${selectedUser?.id}, Role: ${selectedUser?.role})');
      print('Independent Controller: ${selectedIndependentController?.name} (ID: ${selectedIndependentController?.id}, Role: ${selectedIndependentController?.role})');
      print('User Role: $userRole');
      print('Current User ID: $currentUserId');
      print('Current User Name: $currentUserName');
      print('Current User Role: $currentUserRole');
      print('Main Pictures Count: ${mainPictures.length}');
      print('Mark Pictures Count: ${markPictures.length}');
      print('Annotated Images Count: ${annotatedImages.length}');
      print('Annotated PNG Images Count: ${annotatedImagePNGs.length}');
      
      // Log main pictures details
      if (mainPictures.isNotEmpty) {
        print('Main Pictures:');
        for (int i = 0; i < mainPictures.length; i++) {
          final picture = mainPictures[i];
          print('  [$i] File: ${picture.file?.path}, Description: "${picture.description}", Created: ${picture.createdDate}');
        }
      }
      
      // Log mark pictures details
      if (markPictures.isNotEmpty) {
        print('Mark Pictures:');
        for (final entry in markPictures.entries) {
          final markNumber = entry.key;
          final pictures = entry.value;
          print('  Mark $markNumber:');
          for (int i = 0; i < pictures.length; i++) {
            final picture = pictures[i];
            print('    [$i] File: ${picture.file?.path}, Description: "${picture.description}", Created: ${picture.createdDate}');
          }
        }
      }
      
      // Log annotated images
      if (annotatedImages.isNotEmpty) {
        print('Annotated Images:');
        for (final entry in annotatedImages.entries) {
          print('  ${entry.key}: ${entry.value.length} bytes');
        }
      }
      
      if (annotatedImagePNGs.isNotEmpty) {
        print('Annotated PNG Images:');
        for (final entry in annotatedImagePNGs.entries) {
          print('  ${entry.key}: ${entry.value.length} bytes');
        }
      }
      print('=== END FORM SUBMISSION DATA ===');

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/submit-task'),
      );

      // Debug: Log all fields and files being sent
      print('=== REQUEST DEBUG ===');
      print('URL: ${request.url}');
      print('Method: ${request.method}');
      print('Headers: ${request.headers}');
      
      // Log all form fields being sent
      print('=== FORM FIELDS ===');
      request.fields.forEach((key, value) {
        print('Field: $key = $value');
      });
      
      // Log all files being sent
      print('=== FILES ===');
      for (int i = 0; i < request.files.length; i++) {
        final file = request.files[i];
        print('File $i: field=${file.field}, filename=${file.filename}, length=${file.length}');
      }
      print('=== END REQUEST DEBUG ===');

      // Fetch building part and drawing names if they're empty
      String buildingPartName = selectedBuildingPart!.name;
      if (buildingPartName.isEmpty) {
        buildingPartName = await _fetchBuildingPartName(selectedBuildingPart!.id);
      }
      
      Map<String, String> drawingDetails = await _fetchDrawingDetails(selectedDrawing!.id);
      String drawingName = drawingDetails['name'] ?? selectedDrawing!.name;
      String mainDrawingFilename = drawingDetails['mainDrawingFilename'] ?? '';
      
      // Add form fields
      request.fields['comment'] = _commentController.text;
      request.fields['projectId'] = projectId;
      request.fields['taskId'] = widget.taskId;
      request.fields['buildingParts'] = json.encode({
        '_id': selectedBuildingPart!.id,
        'name': buildingPartName.isNotEmpty ? buildingPartName : selectedBuildingPart!.name,
      });
      request.fields['drawing'] = json.encode({
        '_id': selectedDrawing!.id,
        'name': drawingName.isNotEmpty ? drawingName : selectedDrawing!.name,
        'stored': selectedDrawing!.stored,
        'original': selectedDrawing!.original,
        'mainDrawingFilename': mainDrawingFilename,
      });
      // Handle user field based on role
      if (userRole?.toLowerCase() == 'worker') {
        // For workers, automatically use their own user data
        if (currentUserId != null && currentUserName != null && currentUserRole != null) {
          request.fields['user'] = json.encode({
            '_id': currentUserId!,
            'name': currentUserName!,
            'role': currentUserRole!,
          });
          print('=== WORKER SUBMISSION DEBUG ===');
          print('Auto-populating user field for worker:');
          print('  ID: $currentUserId');
          print('  Name: $currentUserName');
          print('  Role: $currentUserRole');
          print('=== END WORKER SUBMISSION DEBUG ===');
        } else {
          throw Exception('Worker user information not available');
        }
      } else if (userRole?.toLowerCase() == 'independent controller' || userRole == 'Independent Controller') {
        // For Independent Controllers, use the auto-selected controller data
        if (selectedIndependentController != null) {
          request.fields['user'] = json.encode({
            '_id': selectedIndependentController!.id,
            'name': selectedIndependentController!.name,
            'role': selectedIndependentController!.role,
          });
          print('=== INDEPENDENT CONTROLLER SUBMISSION DEBUG ===');
          print('Auto-populating user field for Independent Controller:');
          print('  ID: ${selectedIndependentController!.id}');
          print('  Name: ${selectedIndependentController!.name}');
          print('  Role: ${selectedIndependentController!.role}');
          print('=== END INDEPENDENT CONTROLLER SUBMISSION DEBUG ===');
        } else {
          throw Exception('Independent Controller information not available');
        }
      } else if (selectedUser != null) {
        // For other roles, use the selected user
        request.fields['user'] = json.encode({
          '_id': selectedUser!.id,
          'name': selectedUser!.name,
          'role': selectedUser!.role,
        });
      }
      if (selectedIndependentController != null) {
        request.fields['independentController'] = json.encode({
          '_id': selectedIndependentController!.id,
          'name': selectedIndependentController!.name,
          'role': selectedIndependentController!.role,
        });
      }
      request.fields['submissionCreatedDate'] = DateTime.now().toIso8601String();

      // Add main pictures with proper field names and metadata
      List<String> mainPictureDescriptions = [];
      List<String> mainPictureCreatedDates = [];
      
      for (int i = 0; i < mainPictures.length; i++) {
        final picture = mainPictures[i];
        if (picture.file != null) {
          request.files.add(await http.MultipartFile.fromPath(
            'mainPictures',
            picture.file!.path,
          ));
          mainPictureDescriptions.add(picture.description);
          mainPictureCreatedDates.add(picture.createdDate);
        }
      }
      
      // Add main picture metadata as separate fields (backend expects arrays)
      if (mainPictureDescriptions.isNotEmpty) {
        request.fields['mainPictureDescriptions'] = json.encode(mainPictureDescriptions);
        request.fields['mainPictureCreatedDates'] = json.encode(mainPictureCreatedDates);
      }

      // Add mark pictures with proper field names and metadata
      List<String> markPictureDescriptions = [];
      List<String> markPictureCreatedDates = [];
      List<int> markNumbers = [];
      
      for (final entry in markPictures.entries) {
        final markNumber = entry.key;
        final pictures = entry.value;
        for (final picture in pictures) {
          if (picture.file != null) {
            request.files.add(await http.MultipartFile.fromPath(
              'markPictures',
              picture.file!.path,
            ));
            markPictureDescriptions.add(picture.description);
            markPictureCreatedDates.add(picture.createdDate);
            markNumbers.add(markNumber);
          }
        }
      }
      
      // Add mark picture metadata as separate fields (backend expects arrays)
      if (markPictureDescriptions.isNotEmpty) {
        request.fields['markPictureDescriptions'] = json.encode(markPictureDescriptions);
        request.fields['markPictureCreatedDates'] = json.encode(markPictureCreatedDates);
        request.fields['markNumbers'] = json.encode(markNumbers);
      }

      // Add annotated PDFs with correct field name
      for (final entry in annotatedImages.entries) {
        final name = entry.key;
        final bytes = entry.value;
        
        request.files.add(
          http.MultipartFile.fromBytes(
            'annotatedPdfs', // Backend expects 'annotatedPdfs'
            bytes,
            filename: name,
          ),
        );
      }

      // Add PNG images for annotated PDFs with correct field name
      for (final entry in annotatedImagePNGs.entries) {
        final name = entry.key;
        final pngBlob = entry.value;
        
        request.files.add(
          http.MultipartFile.fromBytes(
            'annotatedPdfImages', // Backend expects 'annotatedPdfImages'
            pngBlob,
            filename: name,
          ),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        _showSnackBar('Task submitted successfully!', false);
      
      } else {
        throw Exception('Failed to submit task: ${response.body}');
      }

  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Submit Task',
          style: GoogleFonts.lato(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF001F54),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Stack(
        children: [
          if (isLoading)
            const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF001F54),
              ),
            )
          else
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Task Header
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
                                  Icons.edit_note,
                                  color: Color(0xFF001F54),
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Task Details',
                                style: GoogleFonts.lato(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF001F54),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFE5E7EB)),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  'Task Name: ',
                                  style: GoogleFonts.lato(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF6B7280),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    widget.taskName,
                                    style: GoogleFonts.lato(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFF374151),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                                         // Form Fields - One per line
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
                         children: [
                           _buildCommentField(),
                           const SizedBox(height: 20),
                           _buildBuildingPartsField(),
                           const SizedBox(height: 20),
                           _buildUserSelectionField(),
                           const SizedBox(height: 20),
                           _buildIndependentControllerField(),
                           const SizedBox(height: 20),
                           _buildPicturesField(),
                           const SizedBox(height: 20),
                           _buildDrawingField(),
                         ],
                       ),
                     ),
                    const SizedBox(height: 20),

                    // Drawing Display Section
                    if (selectedDrawing != null) 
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
                            // Main Drawings Section
                            if (selectedDrawing!.mainDrawings != null && selectedDrawing!.mainDrawings!.isNotEmpty) ...[
                              Text(
                                'Main Drawing',
                                style: GoogleFonts.lato(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF001F54),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Click to annotate PDF',
                                style: GoogleFonts.lato(
                                  fontSize: 12,
                                  color: const Color(0xFF6B7280),
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: selectedDrawing!.mainDrawings!.map((main) => GestureDetector(
                                  onTap: () => _openPdfMarking(
                                    main['original'] ?? main['filename'] ?? 'Unknown',
                                    '${ApiConfig.baseUrl}/uploads/${main['stored'] ?? main['filename']}',
                                  ),
                                  child: Container(
                                    width: 120,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE0F2FE),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: const Color(0xFF0EA5E9), width: 2),
                                    ),
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF0EA5E9).withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Icon(
                                            Icons.picture_as_pdf,
                                            size: 24,
                                            color: Color(0xFF0EA5E9),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          main['original'] ?? main['filename'] ?? 'Unknown',
                                          style: GoogleFonts.lato(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: const Color(0xFF374151),
                                          ),
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF0EA5E9),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            'Annotatable',
                                            style: GoogleFonts.lato(
                                              fontSize: 8,
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )).toList(),
                              ),
                            ],
                            
                            // SUBLEMENTARY DRAWINGs Section
                            if (selectedDrawing!.childDrawings != null && selectedDrawing!.childDrawings!.isNotEmpty) ...[
                              if (selectedDrawing!.mainDrawings != null && selectedDrawing!.mainDrawings!.isNotEmpty)
                                const SizedBox(height: 24),
                              Text(
                                'SUBLEMENTARY DRAWINGs',
                                style: GoogleFonts.lato(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF6B7280),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'View only - no annotations',
                                style: GoogleFonts.lato(
                                  fontSize: 12,
                                  color: const Color(0xFF6B7280),
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: selectedDrawing!.childDrawings!.map((child) => GestureDetector(
                                  onTap: () {
                                     _viewPdfOnly(
                                    child['original'] ?? 'Unknown',
                                    '${ApiConfig.baseUrl}/uploads/${child['stored']}',
                                  
                                 
                                  );
                                   
                                  },
                                  child: Container(
                                    width: 120,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: const Color(0xFFE5E7EB)),
                                    ),
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDC3545).withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Icon(
                                            Icons.picture_as_pdf,
                                            size: 24,
                                            color: Color(0xFFDC3545),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          child['stored'] ?? 'Unknown',
                                          style: GoogleFonts.lato(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: const Color(0xFF374151),
                                          ),
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF6B7280),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            'View Only',
                                            style: GoogleFonts.lato(
                                              fontSize: 8,
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )).toList(),
                              ),
                            ],
                            
                            // Single Drawing (when no main/SUBLEMENTARY DRAWINGs exist)
                            if (selectedDrawing!.stored != null && 
                                (selectedDrawing!.childDrawings == null || selectedDrawing!.childDrawings!.isEmpty) &&
                                (selectedDrawing!.mainDrawings == null || selectedDrawing!.mainDrawings!.isEmpty)) ...[
                              Text(
                                'Main Drawing',
                                style: GoogleFonts.lato(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF001F54),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Click to annotate PDF',
                                style: GoogleFonts.lato(
                                  fontSize: 12,
                                  color: const Color(0xFF6B7280),
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              const SizedBox(height: 16),
                              GestureDetector(
                                onTap: () => _openPdfMarking(
                                  selectedDrawing!.original ?? selectedDrawing!.name,
                                  '${ApiConfig.baseUrl}/uploads/${selectedDrawing!.stored}',
                                ),
                                child: Container(
                                  width: 120,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE0F2FE),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFF0EA5E9), width: 2),
                                  ),
                                  child: Column(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0EA5E9).withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: const Icon(
                                          Icons.picture_as_pdf,
                                          size: 24,
                                          color: Color(0xFF0EA5E9),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        selectedDrawing!.original ?? selectedDrawing!.name,
                                        style: GoogleFonts.lato(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: const Color(0xFF374151),
                                        ),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0EA5E9),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          'Annotatable',
                                          style: GoogleFonts.lato(
                                            fontSize: 8,
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                    // Mark Pictures Section
                    if (markPictures.isNotEmpty) ...[
                      const SizedBox(height: 20),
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
                                  'Mark Pictures',
                                  style: GoogleFonts.lato(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF001F54),
                                  ),
                                ),
                                const Spacer(),
                                // Debug button
                                Container(
                                  child: ElevatedButton.icon(
                                    onPressed: _debugMarkPictures,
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
                            const SizedBox(height: 8),
                            Text(
                              'Choose from Camera, Gallery, or Files for each mark',
                              style: GoogleFonts.lato(
                                fontSize: 12,
                                color: Colors.grey[600],
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                            const SizedBox(height: 8),
                            // Summary of mark pictures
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
                                    'Total: ${markPictures.values.fold(0, (sum, pictures) => sum + pictures.length)} pictures across ${markPictures.length} marks',
                                    style: GoogleFonts.lato(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF0C4A6E),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            ...markPictures.entries.map((entry) {
                              final markNumber = entry.key;
                              final pictures = entry.value;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 20),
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
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF001F54).withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'Mark $markNumber',
                                            style: GoogleFonts.lato(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 12,
                                              color: const Color(0xFF001F54),
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        ElevatedButton.icon(
                                          onPressed: () => _pickMarkImages(markNumber),
                                          icon: const Icon(Icons.add_photo_alternate, size: 16),
                                          label: const Text('Add Images'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF001F54),
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (pictures.isNotEmpty) ...[
                                      const SizedBox(height: 16),
                                      Wrap(
                                        spacing: 12,
                                        runSpacing: 12,
                                        children: pictures.asMap().entries.map((pictureEntry) {
                                          final index = pictureEntry.key;
                                          final picture = pictureEntry.value;
                                          return Container(
                                            width: 150,
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: BorderRadius.circular(12),
                                              border: Border.all(color: const Color(0xFFE5E7EB)),
                                            ),
                                            child: Column(
                                              children: [
                                                Stack(
                                                  children: [
                                                    if (picture.file != null)
                                                      ClipRRect(
                                                        borderRadius: const BorderRadius.only(
                                                          topLeft: Radius.circular(12),
                                                          topRight: Radius.circular(12),
                                                        ),
                                                        child: Image.file(
                                                          picture.file!,
                                                          height: 100,
                                                          width: 150,
                                                          fit: BoxFit.cover,
                                                        ),
                                                      ),
                                                    Positioned(
                                                      top: 4,
                                                      right: 4,
                                                      child: GestureDetector(
                                                        onTap: () => _removeMarkPicture(markNumber, index),
                                                        child: Container(
                                                          padding: const EdgeInsets.all(4),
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
                                                ),
                                                Container(
                                                  height: 60,
                                                  padding: const EdgeInsets.all(8),
                                                  child: TextField(
                                                    controller: TextEditingController(text: picture.description),
                                                    decoration: InputDecoration(
                                                      labelText: 'Description',
                                                      labelStyle: GoogleFonts.lato(fontSize: 12),
                                                      border: OutlineInputBorder(
                                                        borderRadius: BorderRadius.circular(8),
                                                      ),
                                                      contentPadding: const EdgeInsets.all(8),
                                                    ),
                                                    style: GoogleFonts.lato(fontSize: 12),
                                                    maxLines: 3,
                                                    onChanged: (value) => _updateMarkPictureDescription(markNumber, index, value),
                                                  ),
                                                ),
                                                // Draw button for mark pictures
                                                Container(
                                                  width: double.infinity,
                                                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                  child: ElevatedButton.icon(
                                                    onPressed: () => _openMarkDrawingCanvas(markNumber, index),
                                                    icon: const Icon(Icons.edit, size: 14),
                                                    label: const Text('Draw', style: TextStyle(fontSize: 12)),
                                                    style: ElevatedButton.styleFrom(
                                                      backgroundColor: Colors.blue,
                                                      foregroundColor: Colors.white,
                                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius: BorderRadius.circular(6),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            }).toList(),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),

                    // Submit Button
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isSubmitting ? null : _submitTask,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF001F54),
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
                                  'Submit Task',
                                  style: GoogleFonts.lato(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // PDF Marking Dialog
          if (showPdfMarking && pdfMarkingUrl != null && pdfMarkingFileName != null)
            PDFMarkingWidget(
              onSave: _onPdfMarkingSave,
              pdfUrl: pdfMarkingUrl!,
              fileName: pdfMarkingFileName!,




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

  Future<void> _loadCurrentUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      currentUserId = prefs.getString('user_id');
      currentUserName = prefs.getString('user_name') ?? prefs.getString('userName');
      currentUserRole = prefs.getString('user_role') ?? prefs.getString('selected_login_role');
    });
    
    // Load complete user data for role-based logic using UserUtils
    try {
      completeUserData = await UserUtils.getCompleteUserData();
    } catch (e) {
      print('Error loading complete user data: $e');
    }
    
    print('=== CURRENT USER INFO DEBUG ===');
    print('Current User ID: $currentUserId');
    print('Current User Name: $currentUserName');
    print('Current User Role: $currentUserRole');
    print('Complete user data available: ${completeUserData != null}');
    if (completeUserData != null) {
      print('User email: ${completeUserData!['username'] ?? completeUserData!['email']}');
      print('User name: ${completeUserData!['name']}');
      print('User ID: ${completeUserData!['_id']}');
      print('User role from data: ${completeUserData!['role']}');
    }
    print('=== END CURRENT USER INFO DEBUG ===');
    
    // Additional debugging for SharedPreferences keys
    print('=== SHARED PREFERENCES DEBUG ===');
    final keys = prefs.getKeys();
    for (final key in keys) {
      final value = prefs.get(key);
      print('Key: $key = $value');
    }
    print('=== END SHARED PREFERENCES DEBUG ===');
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
                              Icons.touch_app,
                              color: Colors.grey.shade600,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Tap PDF to add markers',
                              style: GoogleFonts.lato(
                                color: Colors.grey.shade600,
                                fontSize: 10,
                              ),
                            ),
                          ],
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




// class ImageMarkingWidget extends StatefulWidget {
//   final String imageUrl; // Can be local path or network URL (PNG/JPG)
//   final String fileName;
//   final Function(List<Offset> markers) onSave;
//   final VoidCallback onClose;
//
//   const ImageMarkingWidget({
//     super.key,
//     required this.imageUrl,
//     required this.fileName,
//     required this.onSave,
//     required this.onClose,
//   });
//
//   @override
//   State<ImageMarkingWidget> createState() => _ImageMarkingWidgetState();
// }
//
// class _ImageMarkingWidgetState extends State<ImageMarkingWidget> {
//   List<Offset> markers = [];
//   bool isSaving = false;
//
//   void _addMarker(TapUpDetails details, BoxConstraints constraints) {
//     final RenderBox box = context.findRenderObject() as RenderBox;
//     final local = box.globalToLocal(details.globalPosition);
//
//     final relX = (local.dx / constraints.maxWidth).clamp(0.0, 1.0);
//     final relY = (local.dy / constraints.maxHeight).clamp(0.0, 1.0);
//
//     setState(() {
//       markers.add(Offset(relX, relY));
//     });
//   }
//
//   void _removeMarker(int index) {
//     setState(() {
//       markers.removeAt(index);
//     });
//   }
//
//   void _clearAllMarkers() {
//     setState(() {
//       markers.clear();
//     });
//   }
//
//   Future<void> _saveMarkers() async {
//     setState(() => isSaving = true);
//     try {
//       widget.onSave(markers);
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Image annotated with ${markers.length} markers!'),
//             backgroundColor: Colors.green,
//             duration: const Duration(seconds: 2),
//           ),
//         );
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Error saving: $e'),
//             backgroundColor: Colors.red,
//             duration: const Duration(seconds: 3),
//           ),
//         );
//       }
//     } finally {
//       setState(() => isSaving = false);
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Material(
//       color: Colors.black54,
//       child: Container(
//         width: MediaQuery.of(context).size.width,
//         height: MediaQuery.of(context).size.height,
//         padding: const EdgeInsets.all(8),
//         child: Center(
//           child: Container(
//             width: MediaQuery.of(context).size.width - 16,
//             height: MediaQuery.of(context).size.height - 16,
//             decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(12),
//               boxShadow: [
//                 BoxShadow(
//                   color: Colors.black.withOpacity(0.2),
//                   blurRadius: 20,
//                   offset: const Offset(0, 10),
//                 ),
//               ],
//             ),
//             child: Column(
//               children: [
//                 // Header
//                 Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: const Color(0xFF001F54),
//                     borderRadius: const BorderRadius.only(
//                       topLeft: Radius.circular(12),
//                       topRight: Radius.circular(12),
//                     ),
//                   ),
//                   child: Row(
//                     children: [
//                       Container(
//                         padding: const EdgeInsets.all(6),
//                         decoration: BoxDecoration(
//                           color: Colors.white.withOpacity(0.2),
//                           borderRadius: BorderRadius.circular(6),
//                         ),
//                         child: const Icon(Icons.edit, color: Colors.white, size: 16),
//                       ),
//                       const SizedBox(width: 8),
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               'Mark Image',
//                               style: GoogleFonts.lato(
//                                 color: Colors.white,
//                                 fontSize: 16,
//                                 fontWeight: FontWeight.bold,
//                               ),
//                             ),
//                             Text(
//                               widget.fileName,
//                               style: GoogleFonts.lato(
//                                 color: Colors.white.withOpacity(0.8),
//                                 fontSize: 12,
//                               ),
//                               maxLines: 1,
//                               overflow: TextOverflow.ellipsis,
//                             ),
//                           ],
//                         ),
//                       ),
//                       IconButton(
//                         onPressed: widget.onClose,
//                         icon: const Icon(Icons.close, color: Colors.white, size: 20),
//                         style: IconButton.styleFrom(
//                           backgroundColor: Colors.white.withOpacity(0.2),
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(6),
//                           ),
//                           padding: const EdgeInsets.all(4),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 // Toolbar
//                 Container(
//                   padding: const EdgeInsets.all(10),
//                   decoration: BoxDecoration(
//                     color: const Color(0xFFF8FAFC),
//                     border: Border(
//                       bottom: BorderSide(color: Colors.grey.shade200),
//                     ),
//                   ),
//                   child: Row(
//                     children: [
//                       Container(
//                         padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                         decoration: BoxDecoration(
//                           color: const Color(0xFF001F54).withOpacity(0.1),
//                           borderRadius: BorderRadius.circular(6),
//                         ),
//                         child: Row(
//                           mainAxisSize: MainAxisSize.min,
//                           children: [
//                             Icon(Icons.place, color: const Color(0xFF001F54), size: 14),
//                             const SizedBox(width: 4),
//                             Text(
//                               'Markers: ${markers.length}',
//                               style: GoogleFonts.lato(
//                                 color: const Color(0xFF001F54),
//                                 fontWeight: FontWeight.w600,
//                                 fontSize: 12,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                       const SizedBox(width: 8),
//                       ElevatedButton.icon(
//                         onPressed: _clearAllMarkers,
//                         icon: const Icon(Icons.clear_all, size: 14),
//                         label: Text(
//                           'Clear All',
//                           style: GoogleFonts.lato(fontWeight: FontWeight.w500, fontSize: 12),
//                         ),
//                         style: ElevatedButton.styleFrom(
//                           backgroundColor: Colors.red.shade500,
//                           foregroundColor: Colors.white,
//                           padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(6),
//                           ),
//                         ),
//                       ),
//                       const Spacer(),
//                       Container(
//                         padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                         decoration: BoxDecoration(
//                           color: Colors.grey.shade100,
//                           borderRadius: BorderRadius.circular(6),
//                         ),
//                         child: Row(
//                           mainAxisSize: MainAxisSize.min,
//                           children: [
//                             Icon(Icons.touch_app, color: Colors.grey.shade600, size: 14),
//                             const SizedBox(width: 4),
//                             Text(
//                               'Tap image to add markers',
//                               style: GoogleFonts.lato(
//                                 color: Colors.grey.shade600,
//                                 fontSize: 10,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 // Image viewer with markers
//                 Expanded(
//                   child: LayoutBuilder(
//                     builder: (context, constraints) {
//                       return Center(
//                         child: InteractiveViewer(
//                           minScale: 0.5,
//                           maxScale: 5,
//                           child: GestureDetector(
//                             onTapUp: (details) => _addMarker(details, constraints),
//                             child: Stack(
//                               children: [
//                                 widget.imageUrl.startsWith('http')
//                                     ? Image.network(
//                                   'https://static01.nyt.com/images/2018/10/11/us/map-of-every-building-in-the-united-states-promo-1539298868206/map-of-every-building-in-the-united-states-promo-1539298868206-videoSixteenByNineJumbo1600.jpg?year=2018&h=901&w=1600&s=14a9bda1c006620e213354bde1aab69e1984d0ae38ca3cad5f29d837049cc9e3&k=ZQJBKqZ0VN&tw=1',
//                                   width: constraints.maxWidth,
//                                   height: constraints.maxHeight,
//                                   fit: BoxFit.contain,
//                                 )
//                                     : Image.file(
//                                   File(widget.imageUrl),
//                                   width: constraints.maxWidth,
//                                   height: constraints.maxHeight,
//                                   fit: BoxFit.contain,
//                                 ),
//                                 ...markers.asMap().entries.map((entry) {
//                                   final idx = entry.key;
//                                   final marker = entry.value;
//                                   final markerX = marker.dx * constraints.maxWidth;
//                                   final markerY = marker.dy * constraints.maxHeight;
//                                   return Positioned(
//                                     left: markerX - 15,
//                                     top: markerY - 15,
//                                     child: GestureDetector(
//                                       onTap: () => _removeMarker(idx),
//                                       child: Container(
//                                         width: 30,
//                                         height: 30,
//                                         decoration: BoxDecoration(
//                                           color: const Color(0xFF001F54),
//                                           shape: BoxShape.circle,
//                                           border: Border.all(color: Colors.white, width: 4),
//                                           boxShadow: [
//                                             BoxShadow(
//                                               color: Colors.black.withOpacity(0.4),
//                                               blurRadius: 8,
//                                               offset: const Offset(0, 4),
//                                             ),
//                                           ],
//                                         ),
//                                         alignment: Alignment.center,
//                                         child: Text(
//                                           '${idx + 1}',
//                                           style: GoogleFonts.lato(
//                                             color: Colors.white,
//                                             fontWeight: FontWeight.bold,
//                                             fontSize: 13,
//                                           ),
//                                         ),
//                                       ),
//                                     ),
//                                   );
//                                 }),
//                               ],
//                             ),
//                           ),
//                         ),
//                       );
//                     },
//                   ),
//                 ),
//                 // Footer
//                 Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: const Color(0xFFF8FAFC),
//                     borderRadius: const BorderRadius.only(
//                       bottomLeft: Radius.circular(12),
//                       bottomRight: Radius.circular(12),
//                     ),
//                     border: Border(
//                       top: BorderSide(color: Colors.grey.shade200),
//                     ),
//                   ),
//                   child: Row(
//                     children: [
//                       Container(
//                         padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                         decoration: BoxDecoration(
//                           color: Colors.grey.shade100,
//                           borderRadius: BorderRadius.circular(6),
//                         ),
//                         child: Row(
//                           mainAxisSize: MainAxisSize.min,
//                           children: [
//                             Icon(Icons.info_outline, color: Colors.grey.shade600, size: 14),
//                             const SizedBox(width: 4),
//                             Text(
//                               'Tap markers to remove them',
//                               style: GoogleFonts.lato(
//                                 color: Colors.grey.shade600,
//                                 fontSize: 10,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                       const Spacer(),
//                       TextButton(
//                         onPressed: widget.onClose,
//                         style: TextButton.styleFrom(
//                           padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                         ),
//                         child: Text(
//                           'Cancel',
//                           style: GoogleFonts.lato(
//                             fontWeight: FontWeight.w500,
//                             color: const Color(0xFF6B7280),
//                             fontSize: 12,
//                           ),
//                         ),
//                       ),
//                       const SizedBox(width: 8),
//                       ElevatedButton(
//                         onPressed: isSaving ? null : _saveMarkers,
//                         style: ElevatedButton.styleFrom(
//                           backgroundColor: Colors.blue,
//                           foregroundColor: Colors.white,
//                           padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(6),
//                           ),
//                         ),
//                         child: Text(
//                           isSaving ? 'Saving...' : 'Save Annotations',
//                           style: GoogleFonts.lato(
//                             fontWeight: FontWeight.w600,
//                             fontSize: 12,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }

}
