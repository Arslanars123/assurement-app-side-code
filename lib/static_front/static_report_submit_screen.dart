import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:async';
import 'package:assurement/static_front/models.dart';
import 'package:assurement/utils/user_utils.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as syncfusion_pdf;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../utils/enhanced_file_picker.dart';
import 'package:assurement/config/api_config.dart';
import '../widgets/image_drawing_canvas.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:image_picker/image_picker.dart';
String get BASE_URL => '${ApiConfig.baseUrl}';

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
  final String description;
  final String createdDate;
  final int markNumber;

  PictureObject({
    this.file,
    this.existingFilename,
    required this.description,
    required this.createdDate,
    this.markNumber = 0,
  });
}

class StaticReportTestScreen extends StatefulWidget {
  final StaticReport report;
  final String? selectedProfessionKey;
  const StaticReportTestScreen({
    super.key, 
    required this.report,
    this.selectedProfessionKey,
  });

  @override
  State<StaticReportTestScreen> createState() => _StaticReportTestScreenState();
}

class _StaticReportTestScreenState extends State<StaticReportTestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _commentController = TextEditingController();
  bool isSubmitting = false;
  bool isLoading = true;
  bool submitDisable = true;

  // IDs from SharedPreferences
  String? projectId;
  String? companyId;
  String? userRole;

  // Form data
  Map<String, dynamic>? selectedProfession;
  List<Map<String, dynamic>> selectedWorkers = [];
  Map<String, dynamic>? selectedIndependentController;
  String? selectedControlPlan;
  String? selectedDate;
  Map<String, dynamic>? selectedDrawing;
  Map<String, dynamic>? staticReportItem;
  Map<String, dynamic>? completeUserData;
  bool isProfessionLoading = false;

  // Lists for dropdowns
  List<Map<String, dynamic>> professions = [];
  List<Map<String, dynamic>> workerOptions = [];
  List<Map<String, dynamic>> independentControllers = [];
  List<Map<String, dynamic>> drawingAndDocument = [];

  // Pictures
  List<PictureObject> mainPictures = [];
  List<PictureObject> markPictures = [];
  Map<String, File> annotatedImages = {};
  Map<String, Uint8List> annotatedImagePNGs = {};
  
  // Image picker for camera
  final ImagePicker _imagePicker = ImagePicker();
  
  // Selected images for camera/gallery
  List<XFile> selectedImages = [];

  // State
  int markerCount = 0;
  String? pdfMarkingFileName;
  String? pdfMarkingUrl;
  bool showPdfMarking = false;

  final List<String> controlPlanOptions = [
    'understood and is buildable',
    'Approved',
    'is not clearly described',
    'Accepted',
    'Follows the project material'
  ];

  @override
  void initState() {
    super.initState();
    _initializeIds();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _initializeIds() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
      companyId = prefs.getString('companyId');
    });
    
    // Get user role and complete user data
    userRole = await UserUtils.getUserRole();
    completeUserData = await UserUtils.getCompleteUserData();
    
    // Debug prints for user role and data
    print('=== USER ROLE DEBUG ===');
    print('Current user role: $userRole');
    print('Complete user data available: ${completeUserData != null}');
    if (completeUserData != null) {
      print('User email: ${completeUserData!['username'] ?? completeUserData!['email']}');
      print('User name: ${completeUserData!['name']}');
      print('User ID: ${completeUserData!['_id']}');
      print('User role from data: ${completeUserData!['role']}');
      print('Complete user data keys: ${completeUserData!.keys.toList()}');
    }
    print('=== END USER ROLE DEBUG ===');
    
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
    if (projectId == null || companyId == null) return;
    
    setState(() {
      isLoading = true;
    });

    try {
      // First, automatically fetch profession from inputs collection using subjectMatterId
      await _fetchProfessionFromInputs();
      
      // Then load other data
      await Future.wait([
        _fetchProfessions(),
        _fetchIndependentControllers(),
        _fetchDrawings(),
        _fetchStaticReportItem(),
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

  // Fetch profession from inputs collection using subjectMatterId - Same as React Dashboard
  Future<void> _fetchProfessionFromInputs() async {
    // Use selectedProfessionKey from widget if available, otherwise fallback to report.subjectMatterId
    final subjectMatterId = widget.selectedProfessionKey ?? widget.report.subjectMatterId;
    
    if (subjectMatterId == null || subjectMatterId.isEmpty) {
      print('No subjectMatterId available to fetch profession');
      print('Widget selectedProfessionKey: ${widget.selectedProfessionKey}');
      print('Report subjectMatterId: ${widget.report.subjectMatterId}');
      return;
    }

    setState(() {
      isProfessionLoading = true;
    });

    try {
      print('=== FETCHING PROFESSION FROM INPUTS ===');
      print('Subject Matter ID: $subjectMatterId');
      print('Widget selectedProfessionKey: ${widget.selectedProfessionKey}');
      print('Report subjectMatterId: ${widget.report.subjectMatterId}');
      print('Base URL: ${ApiConfig.baseUrl}');
      
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-inputs-by-subject-matter-id'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({
          'subjectMatterId': subjectMatterId,
        }),
      );

      print('Profession Response Status: ${response.statusCode}');
      print('Profession Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('=== PROFESSION RESPONSE PARSED ===');
        print('Response data: $data');
        print('Data type: ${data.runtimeType}');
        print('Data keys: ${data is Map ? data.keys.toList() : 'Not a map'}');
        print('=== END PROFESSION RESPONSE PARSED ===');
        
        // Backend returns the document directly (same as React)
        if (data is Map<String, dynamic> && data['SubjectMatterId'] != null) {
          final professionData = data;
          
          setState(() {
            selectedProfession = professionData;
            isProfessionLoading = false;
          });
          
          print('=== PROFESSION LOADED ===');
          print('Profession: $professionData');
          print('Group Name: ${professionData['GroupName'] ?? professionData['groupName']}');
          print('Subject Matter ID: ${professionData['SubjectMatterId']}');
          print('=== END PROFESSION LOADED ===');
          
          // After profession is loaded, fetch workers for this profession
          await _fetchWorkersForProfession(professionData);
        } else {
          print('No valid profession data found in response');
          print('Expected Map with SubjectMatterId, got: ${data.runtimeType}');
          setState(() {
            isProfessionLoading = false;
          });
        }
      } else {
        print('Failed to fetch profession: ${response.statusCode}');
        print('Response body: ${response.body}');
        setState(() {
          isProfessionLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching profession from inputs: $e');
      setState(() {
        isProfessionLoading = false;
      });
    }
  }

  // Fetch workers for the selected profession - Same as React Dashboard
  Future<void> _fetchWorkersForProfession(Map<String, dynamic> professionData) async {
    // Skip fetching workers if user is Independent Controller
    if (userRole?.toLowerCase() == 'independent controller' || userRole == 'Independent Controller') {
      print('=== SKIPPING WORKERS FETCH FOR INDEPENDENT CONTROLLER ===');
      return;
    }

    try {
      print('=== FETCHING WORKERS FOR PROFESSION ===');
      print('Profession Data: $professionData');
      print('Company ID: $companyId');
      print('Project ID: $projectId');
      
      // Use the same API and logic as React Dashboard
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-filter-users'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode({
          'companyId': companyId,
          'projectId': projectId,
          'professionsIds': [professionData['_id'] ?? professionData['SubjectMatterId'] ?? professionData['subjectMatterId']],
          'roles': ['Worker'],
        }),
      );

      print('Workers Response Status: ${response.statusCode}');
      print('Workers Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final workers = json.decode(response.body) as List;
        
        setState(() {
          workerOptions = workers.cast<Map<String, dynamic>>();
        });
        
        print('=== WORKERS LOADED ===');
        print('Workers count: ${workers.length}');
        print('Workers data: $workers');
        print('=== END WORKERS LOADED ===');
      } else {
        print('Failed to fetch workers: ${response.statusCode}');
        print('Response body: ${response.body}');
      }
    } catch (e) {
      print('Error fetching workers for profession: $e');
    }
  }

  Future<void> _fetchProfessions() async {
    try {
      final resp = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-company-professions?companyId=$companyId&projectId=$projectId'),
        headers: {'Content-Type': 'application/json'},
      );
      
      print('Professions Response Status: ${resp.statusCode}');
      print('Professions Response Body: ${resp.body}');
      
      if (resp.statusCode == 200) {
        final data = json.decode(resp.body);
        setState(() => professions = data.cast<Map<String, dynamic>>());
      } else {
        throw Exception('Failed to fetch professions: ${resp.statusCode}');
      }
    } catch (e) {
      print('Error fetching professions: $e');
      _showErrorSnackBar('Failed to fetch professions: $e');
    }
  }

  Future<void> _fetchIndependentControllers() async {
    try {
      final resp = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-independent-controller?companyId=$companyId&projectId=$projectId'),
        headers: {'Content-Type': 'application/json'},
      );
      
      print('Independent Controllers Response Status: ${resp.statusCode}');
      print('Independent Controllers Response Body: ${resp.body}');
      
      if (resp.statusCode == 200) {
        final data = json.decode(resp.body);
        if (data is List) {
          final controllers = data.cast<Map<String, dynamic>>();
          print('Parsed Independent Controllers: $controllers');
          setState(() => independentControllers = controllers);
          
          for (int i = 0; i < controllers.length; i++) {
            final controller = controllers[i];
            print('Controller $i: name="${controller['name']}", role="${controller['role']}", id="${controller['_id']}"');
          }

          // Auto-select Independent Controller if user is Independent Controller
          if ((userRole?.toLowerCase() == 'independent controller' || userRole == 'Independent Controller') && completeUserData != null) {
            final userEmail = completeUserData!['username'] ?? completeUserData!['email'];
            print('=== AUTO-SELECTING INDEPENDENT CONTROLLER ===');
            print('User role: $userRole');
            print('User email: $userEmail');
            print('Complete user data: $completeUserData');
            print('Available controllers count: ${controllers.length}');
            print('Looking for matching Independent Controller...');
            
            // Print all controller details for debugging
            for (int i = 0; i < controllers.length; i++) {
              final controller = controllers[i];
              final controllerEmail = controller['username'] ?? controller['email'];
              print('Controller $i: email="$controllerEmail", name="${controller['name']}", role="${controller['role']}"');
            }
            
            // Find the first Independent Controller that matches the user's email
            Map<String, dynamic>? matchingController;
            try {
              matchingController = controllers.firstWhere(
                (controller) {
                  final controllerEmail = controller['username'] ?? controller['email'];
                  print('Comparing: "$controllerEmail" == "$userEmail" ? ${controllerEmail == userEmail}');
                  return controllerEmail == userEmail;
                },
              );
            } catch (e) {
              print('No matching controller found: $e');
              matchingController = null;
            }
            
            if (matchingController != null) {
              setState(() {
                selectedIndependentController = matchingController;
              });
              print('✅ Auto-selected Independent Controller: ${matchingController['name']} (${matchingController['username']})');
              print('=== END AUTO-SELECTION ===');
            } else {
              print('❌ No matching Independent Controller found for email: $userEmail');
              print('Available controller emails: ${controllers.map((c) => c['username'] ?? c['email']).toList()}');
            }
          } else {
            print('=== AUTO-SELECTION SKIPPED ===');
            print('User role: $userRole');
            print('Complete user data available: ${completeUserData != null}');
            print('=== END AUTO-SELECTION SKIPPED ===');
          }
        } else {
          print('Expected List but got: ${data.runtimeType}');
          throw Exception('Invalid data format for independent controllers');
        }
      } else {
        throw Exception('Failed to fetch independent controllers: ${resp.statusCode}');
      }
    } catch (e) {
      print('Error fetching independent controllers: $e');
      _showErrorSnackBar('Failed to fetch independent controllers: $e');
    }
  }

  Future<void> _fetchDrawings() async {
    try {
      final resp = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-draws?companyId=$companyId&projectId=$projectId'),
        headers: {'Content-Type': 'application/json'},
      );
      
      print('Drawings Response Status: ${resp.statusCode}');
      print('Drawings Response Body: ${resp.body}');
      
      if (resp.statusCode == 200) {
        final data = json.decode(resp.body);
        final drawings = data.cast<Map<String, dynamic>>();
        
        // Debug: Print the structure of first drawing to see available fields
        if (drawings.isNotEmpty) {
          print('=== DRAWING DATA STRUCTURE ===');
          print('First drawing keys: ${drawings.first.keys.toList()}');
          print('First drawing data: ${drawings.first}');
          print('=== END DRAWING DATA ===');
        }
        
        setState(() => drawingAndDocument = drawings);
      } else {
        throw Exception('Failed to fetch drawings: ${resp.statusCode}');
      }
    } catch (e) {
      print('Error fetching drawings: $e');
      _showErrorSnackBar('Failed to fetch drawings: $e');
    }
  }

  Future<void> _fetchStaticReportItem() async {
    try {
      final resp = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-project-detail'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'projectId': projectId}),
      );
      
      print('Project Detail Response Status: ${resp.statusCode}');
      print('Project Detail Response Body: ${resp.body}');
      
      if (resp.statusCode == 200) {
        final projectDetail = json.decode(resp.body);
        
        if (projectDetail['professionAssociatedData'] != null) {
          final professionData = projectDetail['professionAssociatedData'] as Map<String, dynamic>;
          for (final professionKey in professionData.keys) {
            final profession = professionData[professionKey];
            if (profession['staticReportRegistration'] != null) {
              final reports = profession['staticReportRegistration'] as List;
              final item = reports.firstWhere(
                (report) => report['_id'] == widget.report.id,
                orElse: () => null,
              );
              if (item != null) {
                setState(() {
                  staticReportItem = item;
                });
                print('Found static report item: $item');
                break;
              }
            }
          }
        }
        
        if (staticReportItem == null) {
          print('Static report item not found with ID: ${widget.report.id}');
        }
      } else {
        throw Exception('Failed to fetch project detail: ${resp.statusCode}');
      }
    } catch (e) {
      print('Error fetching static report item: $e');
      _showErrorSnackBar('Failed to fetch static report item: $e');
    }
  }

  Future<void> _fetchWorkers() async {
    if (selectedProfession == null) return;
    
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-filter-users'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'companyId': companyId,
          'projectId': projectId,
          'professionsIds': [selectedProfession!['_id']],
          'roles': ['Worker'],
        }),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List;
        setState(() {
          workerOptions = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      _showErrorSnackBar('Failed to load workers: $e');
    }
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
                            'Choose one worker for this static report',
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
                child: workerOptions.isEmpty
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
                        itemCount: workerOptions.length,
                        itemBuilder: (context, index) {
                          final worker = workerOptions[index];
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

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.lato(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 5),
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.lato(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _validateForm() {
    // Check user roles
    final isIndependentController = userRole?.toLowerCase() == 'independent controller';
    final isWorker = userRole?.toLowerCase() == 'worker';
    final workersRequired = !isIndependentController && !isWorker;
    
    // Auto-set Independent Controller if user is Independent Controller
    if (isIndependentController && completeUserData != null && selectedIndependentController == null) {
      selectedIndependentController = completeUserData;
    }
    
    // Auto-set Worker if user is Worker
    if (isWorker && completeUserData != null && selectedWorkers.isEmpty) {
      selectedWorkers = [completeUserData!];
    }
    
    // For Independent Controller and Worker users, some fields can be null
    final requiredFieldsValid = selectedProfession != null &&
        selectedControlPlan != null &&
        _commentController.text.isNotEmpty &&
        selectedDate != null &&
        selectedDrawing != null;
    
    // Workers/Independent Controller validation - more flexible for Independent Controller and Worker users
    final workersOrControllerValid = (isIndependentController || isWorker)
        ? true // Independent Controller and Worker users don't need manual selection
        : (selectedWorkers.isNotEmpty || selectedIndependentController != null);
    
    final isValid = requiredFieldsValid && workersOrControllerValid;
    
    print('Form validation:');
    print('  - User Role: $userRole');
    print('  - Is Independent Controller: $isIndependentController');
    print('  - Is Worker: $isWorker');
    print('  - Workers Required: $workersRequired');
    print('  - Profession: ${selectedProfession != null}');
    print('  - Control Plan: ${selectedControlPlan != null}');
    print('  - Comment: ${_commentController.text.isNotEmpty}');
    print('  - Date: ${selectedDate != null}');
    print('  - Drawing: ${selectedDrawing != null}');
    print('  - Workers: ${selectedWorkers.length}');
    print('  - Independent Controller: ${selectedIndependentController != null}');
    print('  - Overall Valid: $isValid');
    
    setState(() {
      submitDisable = !isValid;
    });
  }

  Widget _buildStatusRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            child: Text(
              '$label:',
              style: GoogleFonts.lato(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF6B7280),
              ),
            ),
          ),
          Text(
            value.toString(),
            style: GoogleFonts.lato(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF374151),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              '$label:',
              style: GoogleFonts.lato(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.blue.shade700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: GoogleFonts.lato(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.blue.shade800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        selectedDate = DateFormat('yyyy-MM-dd').format(picked);
      });
      _validateForm();
    }
  }

  Future<void> _pickMainPictures() async {
    try {
      final files = await EnhancedFilePicker.pickImages(context, allowMultiple: true);
      if (files != null) {
        final newPictures = files.map((file) => PictureObject(
          file: file,
          description: '',
          createdDate: DateTime.now().toIso8601String(),
        )).toList();
        setState(() {
          mainPictures.addAll(newPictures);
        });
      }
    } catch (e) {
      _showErrorSnackBar('Failed to pick images: $e');
    }
  }

  void _removeMainPicture(int index) {
    setState(() {
      mainPictures.removeAt(index);
    });
  }

  void _updateMainPictureDescription(int index, String description) {
    setState(() {
      mainPictures[index] = PictureObject(
        file: mainPictures[index].file,
        existingFilename: mainPictures[index].existingFilename,
        description: description,
        createdDate: mainPictures[index].createdDate,
        markNumber: mainPictures[index].markNumber,
      );
    });
  }

  void _openPdfMarking(String fileName, String pdfUrl) {
    setState(() {
      pdfMarkingFileName = fileName;
      pdfMarkingUrl = pdfUrl;
      showPdfMarking = true;
    });
  }

  void _onPdfMarkingSave(Uint8List annotatedBlob, int markersCount, Uint8List? pngBlob) async {
    setState(() {
      markerCount = markersCount;
    });
    
    if (pdfMarkingFileName != null) {
      final fileName = pdfMarkingFileName!.endsWith('.png') 
          ? pdfMarkingFileName! 
          : '$pdfMarkingFileName!.png';
      
      try {
        // Get temporary directory
        final tempDir = await getTemporaryDirectory();
        final tempFile = File('${tempDir.path}/temp_$fileName');
        
        // Write the annotated blob to the temporary file
        await tempFile.writeAsBytes(annotatedBlob);
        
        setState(() {
          annotatedImages[fileName] = tempFile;
          if (pngBlob != null) {
            annotatedImagePNGs[fileName] = pngBlob;
          }
        });
        
        print('Saved annotated PDF to: ${tempFile.path}');
      } catch (e) {
        print('Error saving annotated PDF: $e');
        _showErrorSnackBar('Failed to save annotated PDF: $e');
      }
    }
    
    setState(() {
      showPdfMarking = false;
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
                    color: const Color(0xFF1E40AF),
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
                            backgroundColor: const Color(0xFF1E40AF),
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

  Future<void> _pickMarkPictures(int markNumber) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: true,
      );
      if (result != null) {
        final newPictures = result.files.map((file) => PictureObject(
          file: File(file.path!),
          description: '',
          createdDate: DateTime.now().toIso8601String(),
          markNumber: markNumber,
        )).toList();
        setState(() {
          markPictures.addAll(newPictures);
        });
      }
    } catch (e) {
      _showErrorSnackBar('Failed to pick images: $e');
    }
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
                  existingFilename: picture.existingFilename,
                  description: picture.description,
                  createdDate: picture.createdDate,
                  markNumber: picture.markNumber,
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
    final pictures = markPictures.where((p) => p.markNumber == markNumber).toList();
    if (index < pictures.length) {
      final picture = pictures[index];
      if (picture.file != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ImageDrawingCanvas(
              imageFile: picture.file!,
              onSave: (drawnFile) {
                setState(() {
                  // Find and update the picture in markPictures
                  final pictureIndex = markPictures.indexWhere((p) => 
                    p.file == picture.file && p.markNumber == markNumber);
                  if (pictureIndex != -1) {
                    markPictures[pictureIndex] = PictureObject(
                      file: drawnFile,
                      existingFilename: picture.existingFilename,
                      description: picture.description,
                      createdDate: picture.createdDate,
                      markNumber: markNumber,
                    );
                  }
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
        backgroundColor: isError ? Colors.red : const Color(0xFF001F54),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  /// Pick images for mark photos from camera, gallery, or files
  Future<void> _pickMarkImages(int markNumber) async {
    print('=== _pickMarkImages method called for mark $markNumber! ===');
    print('Current markPictures length: ${markPictures.length}');
    print('markPictures list: $markPictures');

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
          for (final file in selectedFiles) {
            final pictureObject = PictureObject(
              file: file,
              description: '',
              createdDate: DateTime.now().toIso8601String(),
              markNumber: markNumber,
            );
            markPictures.add(pictureObject);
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
    
    print('_pickMarkImages method finished for mark $markNumber. Final markPictures length: ${markPictures.length}');
  }

  /// Show drawing selection bottom sheet
  void _showDrawingSelectionBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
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
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Color(0xFF001F54),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    'Select Drawing',
                    style: GoogleFonts.lato(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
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
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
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
                              print('=== DRAWING SELECTION DEBUG ===');
                              print('Selected drawing data: $drawing');
                              print('Drawing name: $drawingName');
                              print('Drawing keys: ${drawing.keys.toList()}');
                              if (drawing['mainDrawings'] != null) {
                                print('Main drawings: ${drawing['mainDrawings']}');
                              }
                              print('=== END DRAWING SELECTION DEBUG ===');
                              
                            setState(() {
                              selectedDrawing = drawing;
                            });
                            Navigator.pop(context);
                            _validateForm();
                              _showSuccessSnackBar('Drawing selected: $drawingName');
                          },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _removeMarkPicture(int index) {
    setState(() {
      markPictures.removeAt(index);
    });
  }

  void _updateMarkPictureDescription(int index, String description) {
    setState(() {
      markPictures[index] = PictureObject(
        file: markPictures[index].file,
        existingFilename: markPictures[index].existingFilename,
        description: description,
        createdDate: markPictures[index].createdDate,
        markNumber: markPictures[index].markNumber,
      );
    });
  }

  Future<void> _submitForm() async {

    setState(() => isSubmitting = true);
    print('submit form');
    try {
      final request = http.MultipartRequest('POST', Uri.parse('${ApiConfig.baseUrl}/submit-static-report'));

      // Add form fields with actual null values
      request.fields['projectId'] = projectId ?? '';
      request.fields['staticReportId'] = widget.report.id;
      request.fields['companyId'] = companyId ?? '';
      
      // Add fields conditionally to handle null values - ensure all are JSON encoded
      if (selectedProfession != null) {
        request.fields['profession'] = json.encode(selectedProfession);
      }
      if (selectedWorkers.isNotEmpty) {
        request.fields['selectedWorkers'] = json.encode(selectedWorkers);
      }
      if (selectedControlPlan != null && selectedControlPlan!.isNotEmpty) {
        request.fields['controlPlan'] = json.encode(selectedControlPlan!);
      }
      if (_commentController.text.isNotEmpty) {
        request.fields['comment'] = json.encode(_commentController.text);
      }
      if (selectedDate != null && selectedDate!.isNotEmpty) {
        request.fields['date'] = json.encode(selectedDate!);
      }
      if (selectedDrawing != null) {
        request.fields['drawing'] = json.encode(selectedDrawing);
      }
      
      // Handle user data based on role
      final isIndependentController = userRole?.toLowerCase() == 'independent controller';
      final isWorker = userRole?.toLowerCase() == 'worker';
      Map<String, dynamic>? independentControllerData;
      
      if (isIndependentController && completeUserData != null) {
        independentControllerData = completeUserData;
        print('Using complete user data as Independent Controller');
        print('Complete user data keys: ${completeUserData!.keys.toList()}');
      } else if (isWorker && completeUserData != null) {
        // For Worker role, auto-populate selectedWorkers if not already set
        if (selectedWorkers.isEmpty) {
          selectedWorkers = [completeUserData!];
          print('Auto-populated selectedWorkers for Worker role');
        }
        print('Worker role - using complete user data for workers');
      } else if (selectedIndependentController != null) {
        independentControllerData = selectedIndependentController;
        print('Using selected Independent Controller');
      } else {
        print('No Independent Controller data available');
      }
      
      if (independentControllerData != null) {
        // Send the actual object, not a JSON string
        request.fields['independentController'] = json.encode(independentControllerData);
        print('Independent Controller Data Type: ${independentControllerData.runtimeType}');
        print('Independent Controller Data: $independentControllerData');
        print('Independent Controller JSON: ${json.encode(independentControllerData)}');
      }
      if (staticReportItem != null) {
        request.fields['staticReportItem'] = json.encode(staticReportItem);
      }
      
      // Add complete entry data - Same as React Dashboard
      final entryData = {
        'pos': widget.report.itemId,
        'checkingThe': widget.report.controlOf,
        'subject': widget.report.subject,
        'constructionPart': widget.report.constructionPart,
        'basis': widget.report.basis,
        'controlMethod': widget.report.controlMethod,
        'circumference': widget.report.extent,
        'acceptanceCriteria': widget.report.acceptanceCriteria,
        'time': widget.report.time,
        'rowIndex': widget.report.id,
        'language': 'DK', // Default language
        'subjectMatterId': widget.report.subjectMatterId,
      };
      request.fields['entryData'] = json.encode(entryData);
      
      request.fields['submissionCreatedDate'] = DateTime.now().toIso8601String();

      print('Submitting form with fields:');
      print('User Role: $userRole');
      print('Is Independent Controller: $isIndependentController');
      print('Is Worker: $isWorker');
      print('Independent Controller Data: $independentControllerData');
      print('Selected Workers: ${selectedWorkers.length}');
      request.fields.forEach((key, value) {
        print('$key: $value');
      });

      // Add annotated PDFs with file existence check
      for (final entry in annotatedImages.entries) {
        final file = entry.value;
        if (file != null && file.existsSync()) {
          final fileName = entry.key.replaceAll(RegExp(r'[^\w\s.-]'), '').replaceAll(' ', '_');
          final nameWithoutExtension = fileName.split('.').first;
          final cleanFileName = '$nameWithoutExtension.png';
          
          try {
            request.files.add(await http.MultipartFile.fromPath(
              'annotatedPdfs',
              file.path,
              filename: cleanFileName,
            ));
            print('Added annotated PDF: ${file.path}');
          } catch (e) {
            print('Error adding annotated PDF ${file.path}: $e');
            // Continue with other files instead of failing
          }
        } else {
          print('Skipping annotated PDF: file does not exist or is null');
        }
      }

      // Add annotated PNG images
      for (final entry in annotatedImagePNGs.entries) {
        final fileName = entry.key.replaceAll(RegExp(r'[^\w\s.-]'), '').replaceAll(' ', '_');
        final nameWithoutExtension = fileName.split('.').first;
        final cleanFileName = '${nameWithoutExtension}_annotated.png';
        
        request.files.add(http.MultipartFile.fromBytes(
          'annotatedPdfImages',
          entry.value,
          filename: cleanFileName,
        ));
      }

      // Add main pictures with file existence check
      for (int i = 0; i < mainPictures.length; i++) {
        final picture = mainPictures[i];
        if (picture.file != null && picture.file!.existsSync()) {
          try {
            request.files.add(await http.MultipartFile.fromPath(
              'mainPictures',
              picture.file!.path,
              filename: picture.file!.path.split('/').last,
            ));
            request.fields['mainPictureDescriptions[$i]'] = json.encode(picture.description);
            request.fields['mainPictureCreatedDates[$i]'] = json.encode(picture.createdDate);
            print('Added main picture: ${picture.file!.path}');
          } catch (e) {
            print('Error adding main picture ${picture.file!.path}: $e');
            // Continue with other files instead of failing
          }
        } else {
          print('Skipping main picture: file does not exist or is null');
        }
      }

      // Add mark pictures with file existence check
      for (int i = 0; i < markPictures.length; i++) {
        final picture = markPictures[i];
        if (picture.file != null && picture.file!.existsSync()) {
          try {
            request.files.add(await http.MultipartFile.fromPath(
              'markPictures',
              picture.file!.path,
              filename: picture.file!.path.split('/').last,
            ));
            request.fields['markPictureDescriptions[$i]'] = json.encode(picture.description);
            request.fields['markPictureCreatedDates[$i]'] = json.encode(picture.createdDate);
            request.fields['markNumbers[$i]'] = json.encode(picture.markNumber.toString());
            print('Added mark picture: ${picture.file!.path}');
          } catch (e) {
            print('Error adding mark picture ${picture.file!.path}: $e');
            // Continue with other files instead of failing
          }
        } else {
          print('Skipping mark picture: file does not exist or is null');
        }
      }

      print('Total files to upload: ${request.files.length}');

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();
      
      print('Submit Response Status: ${response.statusCode}');
      print('Submit Response Body: $responseBody');
      
      if (response.statusCode == 200) {
        _showSuccessSnackBar('Registration successful!');
        // Reset form
        setState(() {
          selectedProfession = null;
          selectedWorkers.clear();
          selectedIndependentController = null;
          selectedControlPlan = null;
          selectedDate = null;
          selectedDrawing = null;
          _commentController.clear();
          mainPictures.clear();
          markPictures.clear();
          annotatedImages.clear();
          annotatedImagePNGs.clear();
          markerCount = 0;
          submitDisable = true;
        });
        
        // Navigate back after showing success message
        Future.delayed(Duration(seconds: 2), () {
          Navigator.pop(context);
        });
      } else {
        _showErrorSnackBar('Failed to submit static report: ${response.statusCode}\n$responseBody');
      }
    } catch (e) {
      print('Submit Error: $e');
      _showErrorSnackBar('Failed to submit static report: $e');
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
          'Static Report Submission',
          style: GoogleFonts.lato(
            fontSize: 20, 
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF001F54),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Refresh Data',
          ),
        ],
      ),
      body: isLoading
          ? Center(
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
                      color: Color(0xFF001F54),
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
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Project Info Card
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF001F54).withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF001F54).withOpacity(0.2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Project Information',
                            style: GoogleFonts.lato(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF001F54),
                            ),
                          ),
                          const SizedBox(height: 8),
                         
                        ],
                      ),
                    ),

                    // Data Status Card
                 

                    // Static Report Entry Display - Same as React Dashboard
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.info_outline,
                                  color: Colors.blue.shade700,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Static Report Entry Details',
                                style: GoogleFonts.lato(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue.shade800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          
                          // Entry Details Grid
                          _buildEntryDetailRow('Position', (widget.report.itemId ?? 'N/A').toString()),
                          _buildEntryDetailRow('Subject', (widget.report.subject ?? 'N/A').toString()),
                          _buildEntryDetailRow('Construction Part', (widget.report.constructionPart ?? 'N/A').toString()),
                          _buildEntryDetailRow('Basis', (widget.report.basis ?? 'N/A').toString()),
                          _buildEntryDetailRow('Control Method', (widget.report.controlMethod ?? 'N/A').toString()),
                          _buildEntryDetailRow('Circumference', (widget.report.extent ?? 'N/A').toString()),
                          _buildEntryDetailRow('Acceptance Criteria', (widget.report.acceptanceCriteria ?? 'N/A').toString()),
                          _buildEntryDetailRow('Time', (widget.report.time ?? 'N/A').toString()),
                          _buildEntryDetailRow('Subject Matter ID', (widget.report.subjectMatterId ?? 'N/A').toString()),
                        ],
                      ),
                    ),

                    // Form Fields Section
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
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
                                'Form Details',
                                style: GoogleFonts.lato(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF001F54),
                                ),
                              ),
                              const Spacer(),
                              // Debug button for user role
                              Container(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    print('=== USER ROLE DEBUG BUTTON ===');
                                    print('Current user role: $userRole');
                                    print('Complete user data: $completeUserData');
                                    if (completeUserData != null) {
                                      print('User email: ${completeUserData!['username'] ?? completeUserData!['email']}');
                                      print('User name: ${completeUserData!['name']}');
                                      print('User ID: ${completeUserData!['_id']}');
                                      print('User role from data: ${completeUserData!['role']}');
                                    }
                                    print('Selected Independent Controller: $selectedIndependentController');
                                    print('Selected Workers: ${selectedWorkers.length}');
                                    print('=== END USER ROLE DEBUG BUTTON ===');
                                    
                                    // Show in a dialog too
                                    showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: Text('User Role Debug', style: GoogleFonts.lato(fontWeight: FontWeight.bold)),
                                        content: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text('Role: $userRole', style: GoogleFonts.lato()),
                                            Text('Email: ${completeUserData?['username'] ?? completeUserData?['email'] ?? 'N/A'}', style: GoogleFonts.lato()),
                                            Text('Name: ${completeUserData?['name'] ?? 'N/A'}', style: GoogleFonts.lato()),
                                            Text('ID: ${completeUserData?['_id'] ?? 'N/A'}', style: GoogleFonts.lato()),
                                            Text('Independent Controller: ${selectedIndependentController?['name'] ?? 'Not selected'}', style: GoogleFonts.lato()),
                                            Text('Workers: ${selectedWorkers.length}', style: GoogleFonts.lato()),
                                          ],
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(context),
                                            child: Text('Close', style: GoogleFonts.lato()),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.bug_report, size: 14),
                                  label: const Text('Debug Role', style: TextStyle(fontSize: 10)),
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
                          const SizedBox(height: 20),

                          // Profession Selection - Auto-selected from static report entry
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  color: Colors.blue.shade600,
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Profession (Auto-selected)',
                                        style: GoogleFonts.lato(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.blue.shade800,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      if (isProfessionLoading)
                                        Text(
                                          'Loading profession...',
                                          style: GoogleFonts.lato(
                                            fontSize: 12,
                                            color: Colors.blue.shade600,
                                          ),
                                        )
                                      else if (selectedProfession != null)
                                        Text(
                                          selectedProfession!['GroupName'] ?? 
                                          selectedProfession!['groupName'] ?? 
                                          'Unknown Profession',
                                          style: GoogleFonts.lato(
                                            fontSize: 12,
                                            color: Colors.blue.shade700,
                                          ),
                                        )
                                      else
                                        Text(
                                          'No profession found',
                                          style: GoogleFonts.lato(
                                            fontSize: 12,
                                            color: Colors.red.shade600,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),  const SizedBox(height: 16),

                          // Workers Selection - Hide for Independent Controller, Auto-select for Worker
                          if (userRole?.toLowerCase() == 'worker') ...[
                            // Auto-selected Worker Information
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
                                              '${completeUserData?['name'] ?? 'Unknown User'} (Worker)',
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
                          ] else if (userRole?.toLowerCase() != 'independent controller') ...[
                         Container(
  width: double.infinity,
  child: DropdownButtonFormField<Map<String, dynamic>>(
    isExpanded: true, // CRITICAL - prevents overflow
    decoration: InputDecoration(
      labelText: 'Select Workers',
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
      hintText: selectedProfession == null 
        ? 'Select a profession first' 
        : workerOptions.isEmpty 
          ? 'No workers available' 
          : 'Select workers',
    ),
    style: GoogleFonts.lato(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: const Color(0xFF374151),
    ),
    value: selectedWorkers.isNotEmpty ? selectedWorkers.first : null,
    items: workerOptions.map((worker) {
      final professions = worker['userProfession'] as List?;
      final professionNames = professions?.map((p) => p['GroupName']).join(', ') ?? '';
      
      return DropdownMenuItem<Map<String, dynamic>>(
        value: worker,
        child: SizedBox(
          width: double.infinity,
          child: Text(
            '${worker['name']} ($professionNames)',
            style: GoogleFonts.lato(fontWeight: FontWeight.w500),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
      );
    }).toList(),
    onChanged: selectedProfession == null ? null : (value) {
      if (value != null) {
        setState(() {
          if (!selectedWorkers.any((w) => w['_id'] == value['_id'])) {
            selectedWorkers.add(value);
          }
        });
        _validateForm();
      }
    },
  ),
),
                          const SizedBox(height: 16),
                          ],
                          
                          // Selected Workers Display - Only show if user is not Independent Controller
                          if (userRole?.toLowerCase() != 'independent controller' && selectedWorkers.isNotEmpty) ...[
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0F9FF),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.3)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Selected Workers',
                                    style: GoogleFonts.lato(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF0EA5E9),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: selectedWorkers.map((worker) {
                                      return Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0EA5E9),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Flexible(
                                              child: Text(
                                                worker['name'] ?? '',
                                                style: GoogleFonts.lato(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                                maxLines: 1,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            GestureDetector(
                                              onTap: () {
                                                setState(() {
                                                  selectedWorkers.removeWhere((w) => w['_id'] == worker['_id']);
                                                });
                                                _validateForm();
                                              },
                                              child: const Icon(
                                                Icons.close,
                                                color: Colors.white,
                                                size: 16,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Independent Controller Selection - Hide for Worker, Auto-select for Independent Controller
                          if (userRole?.toLowerCase() == 'worker') ...[
                            // Hide for Worker role
                            const SizedBox.shrink(),
                          ] else if (userRole?.toLowerCase() == 'independent controller') ...[
                            // Auto-filled and disabled for Independent Controller users
                          const SizedBox(height: 16),
                          ] else ...[
                            // Regular dropdown for non-Independent Controller users
                            DropdownButtonFormField<Map<String, dynamic>>(
                            isExpanded: true,
                            menuMaxHeight: 100,
                            decoration: InputDecoration(
                              labelText: 'Independent Controller',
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
                            style: GoogleFonts.lato(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF374151),
                            ),
                            value: selectedIndependentController,
                            items: independentControllers.map((controller) {
                              final displayName = controller['name'] ?? controller['username'] ?? 'Unknown';
                              final role = controller['role'] ?? '';
                              return DropdownMenuItem<Map<String, dynamic>>(
                                value: controller,
                                child: Text(
                                  '$displayName ($role)',
                                  style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() {
                                selectedIndependentController = value;
                              });
                              print('Selected Independent Controller: $value');
                              _validateForm();
                            },
                          ),
                          const SizedBox(height: 16),
                          ],

                          // Control Plan Selection
                          DropdownButtonFormField<String>(
                            decoration: InputDecoration(
                              labelText: 'Select Item',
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
                            style: GoogleFonts.lato(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF374151),
                            ),
                            value: selectedControlPlan,
                            items: controlPlanOptions.map((option) {
                              return DropdownMenuItem<String>(
                                value: option,
                                child: Text(
                                  option,
                                  style: GoogleFonts.lato(fontWeight: FontWeight.w500),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() {
                                selectedControlPlan = value;
                              });
                              _validateForm();
                            },
                            validator: (value) {
                              if (value == null) return 'Please select an item';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Comment Field
                          TextFormField(
                            controller: _commentController,
                            decoration: InputDecoration(
                              labelText: 'Comment',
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
                            style: GoogleFonts.lato(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF374151),
                            ),
                            maxLines: 3,
                            onChanged: (value) => _validateForm(),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter a comment';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          
                          // Date and Drawing Selection
                          Row(
                            children: [
                              // Date Selection
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Date',
                                      style: GoogleFonts.lato(
                                        color: const Color(0xFF6B7280),
                                        fontWeight: FontWeight.w500,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    GestureDetector(
                                      onTap: _selectDate,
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
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                selectedDate ?? 'Select Date',
                                                style: GoogleFonts.lato(
                                                  color: selectedDate != null ? const Color(0xFF374151) : const Color(0xFF9CA3AF),
                                                  fontWeight: FontWeight.w500,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              // Drawing Selection
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          'Drawing',
                                          style: GoogleFonts.lato(
                                            color: const Color(0xFF6B7280),
                                            fontWeight: FontWeight.w500,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const Spacer(),
                                        // Debug button for drawings
                                        Container(
                                          child: ElevatedButton.icon(
                                            onPressed: () {
                                              print('=== DRAWINGS DEBUG ===');
                                              print('Total drawings: ${drawingAndDocument.length}');
                                              print('Drawings data: $drawingAndDocument');
                                              if (drawingAndDocument.isNotEmpty) {
                                                print('First drawing keys: ${drawingAndDocument.first.keys.toList()}');
                                                print('First drawing data: ${drawingAndDocument.first}');
                                              }
                                              print('=== END DRAWINGS DEBUG ===');
                                            },
                                            icon: const Icon(Icons.bug_report, size: 12),
                                            label: const Text('Debug', style: TextStyle(fontSize: 10)),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: const Color(0xFFDC3545),
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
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
                                                        // Debug: Print selected drawing data
                                                        print('=== DRAWING DISPLAY DEBUG ===');
                                                        print('Selected drawing: $selectedDrawing');
                                                        print('Selected drawing keys: ${selectedDrawing!.keys.toList()}');
                                                        if (selectedDrawing!['mainDrawings'] != null) {
                                                          print('Main drawings: ${selectedDrawing!['mainDrawings']}');
                                                        }
                                                        print('=== END DRAWING DISPLAY DEBUG ===');
                                                        
                                                        // Extract drawing name using the correct structure from the drawing document
                                                        String drawingName = 'Unknown Drawing';
                                                        try {
                                                          // First try to get the name from the drawing object directly
                                                          if (selectedDrawing!['name'] != null && selectedDrawing!['name'].toString().isNotEmpty) {
                                                            drawingName = selectedDrawing!['name'].toString();
                                                            print('Using name field: $drawingName');
                                                          } else {
                                                            // Try to extract from mainDrawings structure - use the stored field from index 0
                                                            if (selectedDrawing!['mainDrawings'] != null && 
                                                                selectedDrawing!['mainDrawings'] is List && 
                                                                (selectedDrawing!['mainDrawings'] as List).isNotEmpty) {
                                                              final mainDrawing = (selectedDrawing!['mainDrawings'] as List).first;
                                                              print('Main drawing: $mainDrawing');
                                                              
                                                              // Use the stored field from the main drawing (index 0)
                                                              if (mainDrawing['stored'] != null && mainDrawing['stored'].toString().isNotEmpty) {
                                                                String storedValue = mainDrawing['stored'].toString();
                                                                print('Stored value: $storedValue');
                                                                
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
                                                                print('Extracted drawing name: $drawingName');
                                                              } else if (mainDrawing['original'] != null && mainDrawing['original'].toString().isNotEmpty) {
                                                                // Fallback to original field if stored is not available
                                                                drawingName = mainDrawing['original'].toString();
                                                                print('Using original field: $drawingName');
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
                                                          print('Error extracting drawing name: $e');
                                                          drawingName = 'Drawing ${selectedDrawing!['_id'] ?? 'Unknown'}';
                                                        }
                                                        
                                                        print('Final drawing name: $drawingName');
                                                        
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
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          'Please select a drawing',
                                          style: GoogleFonts.lato(
                                            color: Colors.red,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Main Pictures Section
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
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
                                  fontSize: 18,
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
                                    print('Total mainPictures: ${mainPictures.length}');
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
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 180, // Reduced height to prevent overflow
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: mainPictures.length,
                                itemBuilder: (context, index) {
                                  final picture = mainPictures[index];
                                  return Container(
                                    width: 140, // Slightly reduced width
                                    margin: const EdgeInsets.only(right: 12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: const Color(0xFFE5E7EB)),
                                    ),
                                    child: Column(
                                      children: [
                                        // Image section with reduced height
                                        Expanded(
                                          flex: 3,
                                          child: Stack(
                                            children: [
                                              if (picture.file != null)
                                                ClipRRect(
                                                  borderRadius: const BorderRadius.only(
                                                    topLeft: Radius.circular(12),
                                                    topRight: Radius.circular(12),
                                                  ),
                                                  child: Image.file(
                                                    picture.file!,
                                                    height: 80, // Reduced height
                                                    width: 140,
                                                    fit: BoxFit.cover,
                                                  ),
                                                ),
                                              Positioned(
                                                top: 4,
                                                right: 4,
                                                child: GestureDetector(
                                                  onTap: () => _removeMainPicture(index),
                                                  child: Container(
                                                    padding: const EdgeInsets.all(3),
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
                                        ),
                                        // Description section with reduced padding
                                        Expanded(
                                          flex: 2,
                                          child: Padding(
                                            padding: const EdgeInsets.all(6),
                                            child: TextField(
                                              decoration: InputDecoration(
                                                labelText: 'Description',
                                                labelStyle: GoogleFonts.lato(fontSize: 10),
                                                border: OutlineInputBorder(
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                contentPadding: const EdgeInsets.all(6),
                                              ),
                                              style: GoogleFonts.lato(fontSize: 10),
                                              maxLines: 1, // Reduced to single line
                                              onChanged: (value) => _updateMainPictureDescription(index, value),
                                            ),
                                          ),
                                        ),
                                        // Draw button with reduced size
                                        Container(
                                          width: double.infinity,
                                          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                          child: ElevatedButton.icon(
                                            onPressed: () => _openDrawingCanvas(index),
                                            icon: const Icon(Icons.edit, size: 8),
                                            label: const Text('Draw', style: TextStyle(fontSize: 7)),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.blue,
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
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

                    // Drawing Files for PDF Marking
                    if (selectedDrawing != null) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Drawing Files',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  // Main drawings
                                  if (selectedDrawing!['mainDrawings'] != null)
                                    ...selectedDrawing!['mainDrawings'].map<Widget>((drawing) {
                                      return GestureDetector(
                                        onTap: () => _openPdfMarking(
                                          drawing['original'],
                                          '${ApiConfig.baseUrl}/uploads/${drawing['stored']}',
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            border: Border.all(color: Colors.grey),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Column(
                                            children: [
                                              const Icon(Icons.picture_as_pdf, size: 32, color: Colors.red),
                                              const SizedBox(height: 4),
                                              Text(
                                                drawing['original'],
                                                style: const TextStyle(fontSize: 12),
                                                textAlign: TextAlign.center,
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  // SUBLEMENTARY DRAWINGs
                                  if (selectedDrawing!['childDrawings'] != null)
                                    ...selectedDrawing!['childDrawings'].map<Widget>((drawing) {
                                      return GestureDetector(
                                        onTap: () => _openPdfMarking(
                                          drawing['original'],
                                          '${ApiConfig.baseUrl}/uploads/${drawing['stored']}',
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            border: Border.all(color: Colors.grey),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Column(
                                            children: [
                                              const Icon(Icons.picture_as_pdf, size: 32, color: Colors.red),
                                              const SizedBox(height: 4),
                                              Text(
                                                drawing['original'],
                                                style: const TextStyle(fontSize: 12),
                                                textAlign: TextAlign.center,
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Mark Pictures Section
                    if (markerCount > 0) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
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
                              final pictures = markPictures
                                    .where((pic) => pic.markNumber == markNumber)
                                    .toList();
                                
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
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF001F54).withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Icon(
                                            Icons.place,
                                            color: const Color(0xFF001F54),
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
                                      ElevatedButton.icon(
                                          onPressed: () => _pickMarkImages(markNumber),
                                          icon: const Icon(Icons.add_photo_alternate, size: 16),
                                          label: Text(
                                            'Add Pictures',
                                            style: GoogleFonts.lato(fontSize: 12),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF001F54),
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    if (pictures.isNotEmpty)
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                        children: pictures.asMap().entries.map((entry) {
                                            final pictureIndex = markPictures.indexOf(entry.value);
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
                                                        onTap: () => _removeMarkPicture(pictureIndex),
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
                                                  child: TextField(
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
                                                    onChanged: (value) => _updateMarkPictureDescription(pictureIndex, value),
                                                  ),
                                                ),
                                                // Draw button for mark photos
                                                Container(
                                                  width: double.infinity,
                                                  margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                                  child: ElevatedButton.icon(
                                                    onPressed: () => _openMarkDrawingCanvas(markNumber, entry.key),
                                                    icon: const Icon(Icons.edit, size: 10),
                                                    label: const Text('Draw', style: TextStyle(fontSize: 8)),
                                                    style: ElevatedButton.styleFrom(
                                                      backgroundColor: Colors.blue,
                                                      foregroundColor: Colors.white,
                                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
         if (showPdfMarking)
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
                    // Submit Button
                    Container(
                      margin: const EdgeInsets.only(top: 24, bottom: 20),
                      child: Center(
                        child: ElevatedButton(
                          onPressed: isSubmitting ? null : _submitForm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF001F54),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 4,
                            shadowColor: const Color(0xFF001F54).withOpacity(0.3),
                          ),
                          child: isSubmitting
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Submitting...',
                                      style: GoogleFonts.lato(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                )
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.send, size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Submit Static Report',
                                      style: GoogleFonts.lato(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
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

          // PDF Marking Dialog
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
                // Container(
                //   padding: const EdgeInsets.all(10),
                //   decoration: BoxDecoration(
                //     color: const Color(0xFFF8FAFC),
                //     border: Border(
                //       bottom: BorderSide(color: Colors.grey.shade200),
                //     ),
                //   ),
                //   child: Row(
                //     children: [
                //       Container(
                //         padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                //         decoration: BoxDecoration(
                //           color: const Color(0xFF001F54).withOpacity(0.1),
                //           borderRadius: BorderRadius.circular(6),
                //         ),
                //         child: Row(
                //           mainAxisSize: MainAxisSize.min,
                //           children: [
                //             Icon(
                //               Icons.place,
                //               color: const Color(0xFF001F54),
                //               size: 14,
                //             ),
                //             const SizedBox(width: 4),
                //             Text(
                //               'Markers: $markerCount',
                //               style: GoogleFonts.lato(
                //                 color: const Color(0xFF001F54),
                //                 fontWeight: FontWeight.w600,
                //                 fontSize: 12,
                //               ),
                //             ),
                //           ],
                //         ),
                //       ),
                //       const SizedBox(width: 8),
                //       ElevatedButton.icon(
                //         onPressed: _clearAllMarkers,
                //         icon: const Icon(Icons.clear_all, size: 14),
                //         label: Text(
                //           'Clear All',
                //           style: GoogleFonts.lato(fontWeight: FontWeight.w500, fontSize: 12),
                //         ),
                //         style: ElevatedButton.styleFrom(
                //           backgroundColor: Colors.red.shade500,
                //           foregroundColor: Colors.white,
                //           padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                //           shape: RoundedRectangleBorder(
                //             borderRadius: BorderRadius.circular(6),
                //           ),
                //         ),
                //       ),
                //       const Spacer(),
                //       Container(
                //         padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                //         decoration: BoxDecoration(
                //           color: Colors.grey.shade100,
                //           borderRadius: BorderRadius.circular(6),
                //         ),
                //         child: Row(
                //           mainAxisSize: MainAxisSize.min,
                //           children: [
                //             Icon(
                //               Icons.touch_app,
                //               color: Colors.grey.shade600,
                //               size: 14,
                //             ),
                //             const SizedBox(width: 4),
                //             Text(
                //               'Tap PDF to add markers',
                //               style: GoogleFonts.lato(
                //                 color: Colors.grey.shade600,
                //                 fontSize: 10,
                //               ),
                //             ),
                //           ],
                //         ),
                //       ),
                //     ],
                //   ),
                // ),
                // // PDF Viewer with markers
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
 
 