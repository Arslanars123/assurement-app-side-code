import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:file_picker/file_picker.dart';

class AddUserScreen extends StatefulWidget {
  const AddUserScreen({super.key});

  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // User type selection
  String selectedUserType = 'Worker';
  
  // Common controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _postalCodeController = TextEditingController();
  final TextEditingController _startDateController = TextEditingController();
  
  // Auto-fill state
  Map<String, dynamic>? _originalAutoFilledData;
  bool _hasAutoFilled = false;
  
  // Contractor controllers
  final TextEditingController _cvrController = TextEditingController();
  final TextEditingController _contactPersonController = TextEditingController();
  final TextEditingController _contactPhoneController = TextEditingController();
  
  // Inspector controller
  final TextEditingController _inspectorTypeController = TextEditingController();
  
  // Safety controller
  final TextEditingController _safetyCertificationController = TextEditingController();
  
  // Construction Manager controller
  final TextEditingController _mainConstructorController = TextEditingController();
  
  // Project Manager controller
  final TextEditingController _isProjectManagerController = TextEditingController();
  
  // Form state
  bool isSubmitting = false;
  String? companyId;
  String? projectId;
  
  // File uploads
  File? _selectedImage;
  String? _existingImageUrl; // For displaying existing user pictures
  
  // Data loading
  List<Map<String, dynamic>> companyProfessions = [];
  List<Map<String, dynamic>> availableMainConstructors = [];
  List<String> selectedProfessions = [];
  
  // User types available - EXACTLY matching React dashboard
  final List<String> userTypes = [
    'Worker',
    'Sub Contractor',
    'Main Constructor', 
    'Safety Coordinator',
    'Advisor',
    'Construction Manager',
    'Inspector',
    'Independent Controller',
    'Admin',
  ];

  @override
  void initState() {
    super.initState();
    _initLoad();
    _setDefaultDate();
    
    // Add listener to email controller for auto-fill
    _emailController.addListener(() {
      if (_emailController.text.isNotEmpty) {
        _checkUserExists(_emailController.text);
      }
    });
  }

  void _setDefaultDate() {
    _startDateController.text = DateTime.now().toIso8601String().split('T')[0];
    _isProjectManagerController.text = 'No'; // Set default Project Manager value
  }

  Future<void> _initLoad() async {
    await _loadCompanyId();
    await _loadProjectId();
    print('Company ID loaded: $companyId'); // Debug log
    print('Project ID loaded: $projectId'); // Debug log
    
    if (companyId != null) {
      await _loadCompanyProfessions();
      await _loadMainConstructors();
    } else {
      print('Company ID is null, cannot load professions and main constructors');
    }
  }

  Future<void> _loadCompanyId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCompanyId = prefs.getString('company_id');
      
      print('=== ADD_USER: COMPANY ID LOADING ===');
      print('Raw company_id from SharedPreferences: $savedCompanyId');
      
      if (savedCompanyId != null && savedCompanyId.isNotEmpty) {
        setState(() {
          companyId = savedCompanyId;
        });
        print('ADD_USER: Loaded company ID: $companyId');
        print('ADD_USER: Company ID length: ${companyId?.length}');
      } else {
        print('ADD_USER: No company ID found in local storage');
      }
    } catch (e) {
      print('ADD_USER: Error loading company ID: $e');
    }
  }

  Future<void> _loadProjectId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedProjectId = prefs.getString('project_id');
      if (savedProjectId != null && savedProjectId.isNotEmpty) {
        setState(() {
          projectId = savedProjectId;
        });
      }
    } catch (e) {
      print('Error loading project ID: $e');
    }
  }

  Future<void> _loadCompanyProfessions() async {
    if (companyId == null) {
      print('Company ID is null, cannot load professions');
      return;
    }
    
    try {
      // Use ApiConfig.baseUrl directly to ensure consistency
      String base = ApiConfig.baseUrl;
      
      // Try with project ID first, then without if that fails
      String uriString = '$base/get-company-professions?companyId=$companyId';
      if (projectId != null && projectId!.isNotEmpty) {
        uriString += '&projectId=$projectId';
      }
      
      final uri = Uri.parse(uriString);
      print('Loading professions from: $uri'); // Debug log
      
      final response = await http.get(uri);
      print('Professions response status: ${response.statusCode}'); // Debug log
      print('Professions response body: ${response.body}'); // Debug log
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Professions response data: $data'); // Debug log
        print('Professions data type: ${data.runtimeType}'); // Debug log
        
        if (data is List) {
          print('Professions list length: ${data.length}'); // Debug log
          if (data.isNotEmpty) {
            print('First profession: ${data.first}'); // Debug log
          }
          
          setState(() {
            companyProfessions = data.cast<Map<String, dynamic>>();
          });
          print('Loaded ${companyProfessions.length} professions'); // Debug log
        } else {
          print('Professions data is not a list: ${data.runtimeType}');
        }
      } else {
        print('Failed to load professions: ${response.statusCode} - ${response.body}');
        
        // If failed with project ID, try without it
        if (projectId != null && projectId!.isNotEmpty) {
          print('Retrying without project ID...');
          final fallbackUri = Uri.parse('$base/get-company-professions?companyId=$companyId');
          final fallbackResponse = await http.get(fallbackUri);
          
          if (fallbackResponse.statusCode == 200) {
            final fallbackData = json.decode(fallbackResponse.body);
            if (fallbackData is List) {
              setState(() {
                companyProfessions = fallbackData.cast<Map<String, dynamic>>();
              });
              print('Loaded ${companyProfessions.length} professions (without project ID)'); // Debug log
            }
          }
        }
      }
    } catch (e) {
      print('Error loading professions: $e');
      print('Stack trace: ${StackTrace.current}');
    }
  }

  Future<void> _loadMainConstructors() async {
    if (companyId == null) return;
    try {
      // Use ApiConfig.baseUrl directly to ensure consistency
      String base = ApiConfig.baseUrl;
      
      final uri = Uri.parse('$base/get-mains?companyId=$companyId');
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List) {
          setState(() {
            availableMainConstructors = data.cast<Map<String, dynamic>>();
          });
        }
      }
    } catch (e) {
      print('Error loading main constructors: $e');
    }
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

  /// Pick images from camera, gallery, or files
  Future<void> _pickImage() async {
    print('=== _pickImage method called! ===');
    print('Current _selectedImage: $_selectedImage');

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
          // For user profile, we only take the first image
          _selectedImage = selectedFiles.first;
          print('Set _selectedImage to: ${_selectedImage?.path}');
        });
        _showSnackBar('Image selected successfully', false);
      } else {
        print('No files selected');
        _showSnackBar('No files selected', true);
      }
    } catch (e) {
      print('Error picking images: $e');
      _showSnackBar('Error selecting images: $e', true);
    }
    
    print('_pickImage method finished. Final _selectedImage: ${_selectedImage?.path}');
  }



  void _removeImage() {
    setState(() {
      _selectedImage = null;
      _existingImageUrl = null; // Also clear existing image URL
    });
  }



  void _toggleProfession(String profession) {
    setState(() {
      if (selectedProfessions.contains(profession)) {
        selectedProfessions.remove(profession);
      } else {
        selectedProfessions.add(profession);
      }
    });
  }

  // Check if user exists and auto-fill form
  Future<void> _checkUserExists(String email) async {
    if (email.isEmpty) return;
    
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/check-user-exists?username=${Uri.encodeComponent(email)}'),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        
        if (data['exists'] == true && data['user'] != null) {
          final user = data['user'];
          
          // Store original auto-filled data for comparison
          _originalAutoFilledData = {
            'name': user['name'] ?? '',
            'phone': user['phone'] ?? '',
            'address': user['address'] ?? '',
            'city': user['city'] ?? '',
            'postalCode': user['postalCode'] ?? '',
            'startDate': user['startDate'] ?? '',
          };
          
          setState(() {
            _hasAutoFilled = true;
            
            // Auto-fill common fields only (do NOT auto-fill professions or isProjectManager)
            _nameController.text = user['name'] ?? _nameController.text;
            _phoneController.text = user['phone'] ?? _phoneController.text;
            _addressController.text = user['address'] ?? _addressController.text;
            _cityController.text = user['city'] ?? _cityController.text;
            _postalCodeController.text = user['postalCode'] ?? _postalCodeController.text;
            _startDateController.text = user['startDate'] ?? _startDateController.text;
            
            // Auto-fill picture if available (same as React implementation)
            if (user['picture'] != null && user['picture'].toString().trim().isNotEmpty) {
              String pictureUrl = user['picture'].toString();
              // Construct the full URL for the picture (same logic as React)
              if (!pictureUrl.startsWith('http')) {
                pictureUrl = '${ApiConfig.baseUrl}/uploads/$pictureUrl';
              }
              _existingImageUrl = pictureUrl;
            }
            
            // Auto-fill contractor fields if available
            if (['Sub Contractor', 'Main Constructor', 'Advisor', 'Independent Controller'].contains(selectedUserType)) {
              _cvrController.text = user['cvr'] ?? _cvrController.text;
              _contactPersonController.text = user['contactPerson'] ?? _contactPersonController.text;
              _contactPhoneController.text = user['contactPhone'] ?? _contactPhoneController.text;
            }
            
            // Auto-fill inspector fields if available
            if (selectedUserType == 'Inspector') {
              _inspectorTypeController.text = user['type'] ?? _inspectorTypeController.text;
            }
            
            // Auto-fill safety fields if available
            if (selectedUserType == 'Safety Coordinator') {
              _safetyCertificationController.text = user['safetyCertification'] ?? _safetyCertificationController.text;
            }
            
            // Auto-fill construction manager fields if available
            if (selectedUserType == 'Construction Manager') {
              _mainConstructorController.text = user['mainId'] ?? _mainConstructorController.text;
            }
          });
          
          // Show notification
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('User with email $email already exists. Form has been auto-filled with existing details. You can modify any fields as needed.'),
                backgroundColor: Colors.blue,
                duration: const Duration(seconds: 5),
              ),
            );
          }
        }
      }
    } catch (e) {
      print('Error checking user existence: $e');
    }
  }

  // Check if any auto-filled fields have been modified
  bool _checkForAutoFilledChanges() {
    if (!_hasAutoFilled || _originalAutoFilledData == null) return false;
    
    final currentData = {
      'name': _nameController.text,
      'phone': _phoneController.text,
      'address': _addressController.text,
      'city': _cityController.text,
      'postalCode': _postalCodeController.text,
      'startDate': _startDateController.text,
    };
    
    return _originalAutoFilledData!.entries.any((entry) => 
      _originalAutoFilledData![entry.key] != currentData[entry.key]
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    
    // Check if auto-filled fields have been modified
    if (_checkForAutoFilledChanges()) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Confirm Changes'),
            content: const Text(
              'Are you sure you want to edit the basic details of the existing user? This will modify the original user\'s information across all documents.'
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Confirm'),
              ),
            ],
          );
        },
      );
      
      if (confirmed != true) {
        return;
      }
      
      // Update existing user across all documents
      try {
        final updateData = {
          'name': _nameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'address': _addressController.text.trim(),
          'city': _cityController.text.trim(),
          'postalCode': _postalCodeController.text.trim(),
          'startDate': _startDateController.text,
        };
        
        // Add contractor fields if applicable
        if (['Sub Contractor', 'Main Constructor', 'Advisor', 'Independent Controller'].contains(selectedUserType)) {
          updateData['cvr'] = _cvrController.text.trim();
          updateData['contactPerson'] = _contactPersonController.text.trim();
          updateData['contactPhone'] = _contactPhoneController.text.trim();
        }
        
        // Add inspector fields if applicable
        if (selectedUserType == 'Inspector') {
          updateData['type'] = _inspectorTypeController.text.trim();
        }
        
        // Add safety fields if applicable
        if (selectedUserType == 'Safety Coordinator') {
          updateData['safetyCertification'] = _safetyCertificationController.text.trim();
        }
        
        // Add construction manager fields if applicable
        if (selectedUserType == 'Construction Manager') {
          updateData['mainId'] = _mainConstructorController.text.trim();
        }
        
        final updateResponse = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/update-existing-user'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'username': _emailController.text.trim(),
            'updatedData': updateData,
          }),
        );
        
        if (updateResponse.statusCode == 200) {
          final updateResult = jsonDecode(updateResponse.body);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('User information updated successfully across ${updateResult['totalDocumentsUpdated']} documents!'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Failed to update existing user. Please try again.'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }
      } catch (error) {
        print('Error updating existing user: $error');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error updating existing user. Please try again.'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }
    }
    
    setState(() => isSubmitting = true);
    
    try {
      if (companyId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Company ID not found'), backgroundColor: Colors.red),
        );
        return;
      }

      final Map<String, dynamic> userData = {
        'name': _nameController.text.trim(),
        'username': _emailController.text.trim(),

        'role': selectedUserType,
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'city': _cityController.text.trim(),
        'postalCode': _postalCodeController.text.trim(),
        'startDate': _startDateController.text,
      };

      // Add contractor fields
      if (['Sub Contractor', 'Main Constructor', 'Advisor', 'Independent Controller'].contains(selectedUserType)) {
        userData['cvr'] = _cvrController.text.trim();
        userData['contactPerson'] = _contactPersonController.text.trim();
        userData['contactPhone'] = _contactPhoneController.text.trim();
      }

      // Add inspector fields
      if (selectedUserType == 'Inspector') {
        userData['type'] = _inspectorTypeController.text.trim();
      }

      // Add safety fields
      if (selectedUserType == 'Safety Coordinator') {
        userData['safetyCertification'] = _safetyCertificationController.text.trim();
      }

      // Add construction manager fields
      if (selectedUserType == 'Construction Manager') {
        userData['mainId'] = _mainConstructorController.text.trim();
      }

      // Add project manager fields
      if (['Worker', 'Sub Contractor'].contains(selectedUserType)) {
        userData['isProjectManager'] = _isProjectManagerController.text.trim();
      }

      // Add professions for workers and subcontractors
      if (['Worker', 'Sub Contractor'].contains(selectedUserType) && selectedProfessions.isNotEmpty) {
        final selectedProfessionObjects = companyProfessions
            .where((profession) => selectedProfessions.contains(profession['GroupName'] ?? ''))
            .toList();
        userData['userProfession'] = jsonEncode(selectedProfessionObjects);
      }

      // Use ApiConfig.baseUrl directly to ensure consistency
      String base = ApiConfig.baseUrl;
      
      final uri = Uri.parse('$base/store-user');
      
      final request = http.MultipartRequest('POST', uri);
      
      // Add text fields
      userData.forEach((key, value) {
        request.fields[key] = value.toString();
      });

      // Add required fields
      request.fields['companyId'] = companyId!;
      request.fields['projectsId'] = '';

      // Add image files - only if a new image was selected
      if (_selectedImage != null) {
        request.files.add(await http.MultipartFile.fromPath('picture', _selectedImage!.path));
      }
      // Note: If _existingImageUrl is set but _selectedImage is null, 
      // the existing image will be preserved on the server side



      final response = await request.send();
      
      if (!mounted) return;

      if (response.statusCode == 201 || response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User added successfully!'), backgroundColor: Colors.green),
        );
        Navigator.of(context).pop();
      } else {
        final responseBody = await response.stream.bytesToString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(responseBody.isNotEmpty ? responseBody : 'Failed to add user'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to add user. Please try again.'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    bool isPassword = false,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.lato(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF374151))),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: isPassword,
          decoration: InputDecoration(
            hintText: hint,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.all(16),
          ),
          validator: validator,
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.lato(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF374151))),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE5E7EB)),
            borderRadius: BorderRadius.circular(12),
            color: const Color(0xFFF8FAFC),
          ),
          child: DropdownButton<String>(
            value: value.isEmpty ? null : value,
            isExpanded: true,
            underline: Container(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            hint: Text('Select $label'),
            items: items.map((String item) => DropdownMenuItem<String>(
              value: item,
              child: Text(
                item.isEmpty ? 'Select' : item,
                style: GoogleFonts.lato(
                  fontSize: 14,
                  color: item.isEmpty ? const Color(0xFF9CA3AF) : const Color(0xFF374151),
                ),
              ),
            )).toList(),
            onChanged: (newValue) {
              print('Dropdown changed: $label - Old value: $value, New value: $newValue');
              onChanged(newValue);
            },
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildImageUpload({
    required String label,
    required File? image,
    required VoidCallback onPick,
    required VoidCallback onRemove,
  }) {
    // Determine what image to show: new selected image or existing image URL
    final bool hasImage = image != null || _existingImageUrl != null;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.lato(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF374151))),
        const SizedBox(height: 8),
        Text(
          'Choose from Camera, Gallery, or Files',
          style: GoogleFonts.lato(
            fontSize: 12,
            color: Colors.grey[600],
            fontStyle: FontStyle.italic,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE5E7EB)),
            borderRadius: BorderRadius.circular(12),
            color: const Color(0xFFF8FAFC),
          ),
          child: Column(
            children: [
              if (hasImage) ...[
                Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: image != null 
                        ? Image.file(image, fit: BoxFit.cover)
                        : Image.network(
                            _existingImageUrl!,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Center(
                                child: CircularProgressIndicator(
                                  value: loadingProgress.expectedTotalBytes != null
                                      ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                      : null,
                                ),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: Colors.grey[300],
                                child: Icon(
                                  Icons.error,
                                  color: Colors.red,
                                  size: 50,
                                ),
                              );
                            },
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Column(
                  children: [
                    ElevatedButton.icon(
                      onPressed: onPick,
                      icon: const Icon(Icons.camera_alt, size: 16),
                      label: const Text('Change Image'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF001F54), 
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: onRemove,
                      icon: const Icon(Icons.delete, size: 16),
                      label: const Text('Remove'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red, 
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFE5E7EB), style: BorderStyle.solid),
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.grey.shade50,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.add_photo_alternate,
                        size: 48,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No image selected',
                        style: GoogleFonts.lato(
                          fontSize: 14,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tap the button below to select an image',
                        style: GoogleFonts.lato(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: onPick,
                        icon: const Icon(Icons.add_photo_alternate, size: 18),
                        label: const Text('Select Image'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF001F54), 
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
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
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildProfessionChips() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Row(
        //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
        //   children: [
        //     Text('Professions', style: GoogleFonts.lato(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF374151))),
        //     Row(
        //       children: [
        //         IconButton(
        //           onPressed: () {
        //             if (companyId != null) {
        //               _loadCompanyProfessions();
        //             }
        //           },
        //           icon: const Icon(Icons.refresh, size: 16),
        //           tooltip: 'Refresh Professions',
        //         ),
        //         IconButton(
        //           onPressed: () {
        //             print('=== DEBUG INFO ===');
        //             print('Company ID: $companyId');
        //             print('Project ID: $projectId');
        //             print('Professions loaded: ${companyProfessions.length}');
        //             String base = dotenv.env['API_BASE_URL'] ?? '${ApiConfig.baseUrl}';
        //             print('Raw API Base URL: $base');
                    
        //             // Ensure the base URL has a proper scheme
        //             if (!base.startsWith('http://') && !base.startsWith('https://')) {
        //               base = 'http://$base';
        //               print('Corrected API Base URL: $base');
        //             }
                    
        //             print('Final API Base URL: $base');
        //             if (companyId != null) {
        //               String uriString = '$base/get-company-professions?companyId=$companyId';
        //               if (projectId != null && projectId!.isNotEmpty) {
        //                 uriString += '&projectId=$projectId';
        //               }
        //               final uri = Uri.parse(uriString);
        //               print('Professions API URL: $uri');
        //             }
        //           },
        //           icon: const Icon(Icons.info, size: 16),
        //           tooltip: 'Debug Info',
        //         ),
        //         IconButton(
        //           onPressed: () async {
        //             if (companyId != null) {
        //               print('=== TESTING API CALL ===');
        //               String base = dotenv.env['API_BASE_URL'] ?? '${ApiConfig.baseUrl}';
                      
        //               // Ensure the base URL has a proper scheme
        //               if (!base.startsWith('http://') && !base.startsWith('https://')) {
        //                 base = 'http://$base';
        //               }
                      
        //               final testUri = Uri.parse('$base/get-company-professions?companyId=$companyId');
        //               print('Testing API call to: $testUri');
                      
        //               try {
        //                 final response = await http.get(testUri);
        //                 print('Test response status: ${response.statusCode}');
        //                 print('Test response body: ${response.body}');
                        
        //                 if (response.statusCode == 200) {
        //                   final data = json.decode(response.body);
        //                   print('Parsed data: $data');
        //                   print('Data type: ${data.runtimeType}');
        //                   if (data is List) {
        //                     print('List length: ${data.length}');
        //                     if (data.isNotEmpty) {
        //                       print('First item: ${data.first}');
        //                       print('First item keys: ${(data.first as Map).keys.toList()}');
        //                     }
        //                   }
        //                 }
        //               } catch (e) {
        //                 print('Test API call failed: $e');
        //                 print('Stack trace: ${StackTrace.current}');
        //               }
        //             }
        //           },
        //           icon: const Icon(Icons.bug_report, size: 16),
        //           tooltip: 'Test API Call',
        //           style: IconButton.styleFrom(backgroundColor: Colors.orange),
        //         ),
        //         IconButton(
        //           onPressed: () async {
        //             print('=== TESTING CONNECTIVITY ===');
        //             String base = dotenv.env['API_BASE_URL'] ?? '${ApiConfig.baseUrl}';
                    
        //             // Ensure the base URL has a proper scheme
        //             if (!base.startsWith('http://') && !base.startsWith('https://')) {
        //               base = 'http://$base';
        //             }
                    
        //             final testUri = Uri.parse('$base/');
        //             print('Testing connectivity to: $testUri');
                    
        //             try {
        //               final response = await http.get(testUri);
        //               print('Connectivity test response status: ${response.statusCode}');
        //             } catch (e) {
        //               print('Connectivity test failed: $e');
        //             }
        //           },
        //           icon: const Icon(Icons.wifi, size: 16),
        //           tooltip: 'Test Connectivity',
        //           style: IconButton.styleFrom(backgroundColor: Colors.green),
        //         ),
        //       ],
        //     ),
        //   ],
        // ),
        // const SizedBox(height: 8),
        if (companyProfessions.isNotEmpty) ...[
                    Text('Select Professions', style: GoogleFonts.lato(fontSize: 14)),

          // Text('Found ${companyProfessions.length} professions', style: GoogleFonts.lato(fontSize: 12, color: Colors.green)),
          // const SizedBox(height: 4),
          // Text('Raw data: ${companyProfessions.take(2).toList()}', style: GoogleFonts.lato(fontSize: 10, color: Colors.blue)),
          // const SizedBox(height: 8),
          Wrap(
            children: companyProfessions.map((profession) {
              final professionName = profession['GroupName'] ?? 'Unknown';
              final isSelected = selectedProfessions.contains(professionName);
              print('Rendering profession: $professionName (selected: $isSelected)'); // Debug log
              return Container(
                margin: const EdgeInsets.only(right: 8, bottom: 8),
                child: FilterChip(
                  label: Text(
                    professionName,
                    style: TextStyle(
                      color: isSelected ? Colors.white : const Color(0xFF374151),
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (_) => _toggleProfession(professionName),
                  backgroundColor: const Color(0xFFF8FAFC),
                  selectedColor: const Color(0xFF001F54),
                  checkmarkColor: Colors.white,
                ),
              );
            }).toList(),
          ),
        ] else ...[
          Text('No professions available', style: GoogleFonts.lato(color: Colors.grey)),
          const SizedBox(height: 4),
          Text('Company ID: $companyId', style: GoogleFonts.lato(fontSize: 10, color: Colors.orange)),
          const SizedBox(height: 4),
          Text('Project ID: $projectId', style: GoogleFonts.lato(fontSize: 10, color: Colors.orange)),
          const SizedBox(height: 4),
          Text('Professions loaded: ${companyProfessions.length}', style: GoogleFonts.lato(fontSize: 10, color: Colors.orange)),
          const SizedBox(height: 4),
          ElevatedButton(
            onPressed: () => _loadCompanyProfessions(),
            child: const Text('Force Load Professions'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
          ),
        ],
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildWorkerForm() {
    return Column(
      children: [
        _buildTextField(controller: _nameController, label: 'Name', hint: 'Enter full name', validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null),
        _buildTextField(controller: _emailController, label: 'Email', hint: 'Enter email address', validator: (v) => (v == null || v.trim().isEmpty) ? 'Email is required' : null),
        _buildTextField(controller: _phoneController, label: 'Phone', hint: 'Enter phone number', validator: (v) => (v == null || v.trim().isEmpty) ? 'Phone is required' : null),
        // _buildTextField(controller: _passwordController, label: 'Password', hint: 'Enter password', isPassword: true, validator: (v) => (v == null || v.trim().isEmpty) ? 'Password is required' : null),
        _buildTextField(controller: _addressController, label: 'Address', hint: 'Enter address'),
        _buildTextField(controller: _cityController, label: 'City', hint: 'Enter city'),
        _buildTextField(controller: _postalCodeController, label: 'Post Code', hint: 'Enter postal code'),
        _buildTextField(controller: _startDateController, label: 'Start Date', hint: 'Enter start date'),
        _buildDropdown(
          label: 'Is Project Manager',
          value: _isProjectManagerController.text.isEmpty ? 'No' : _isProjectManagerController.text,
          items: ['No', 'Yes'],
          onChanged: (value) {
            print('Project Manager dropdown changed: $value');
            if (value != null) {
              setState(() {
                _isProjectManagerController.text = value;
              });
              print('Updated controller text to: ${_isProjectManagerController.text}');
              print('Controller text after setState: ${_isProjectManagerController.text}');
            }
          },
        ),
        _buildProfessionChips(),
        _buildImageUpload(
          label: 'Picture',
          image: _selectedImage,
          onPick: _pickImage,
          onRemove: _removeImage,
        ),
      ],
    );
  }

  Widget _buildSubContractorForm() {
    return Column(
      children: [
        _buildTextField(controller: _nameController, label: 'Name', hint: 'Enter full name', validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null),
        _buildTextField(controller: _emailController, label: 'Email', hint: 'Enter email address', validator: (v) => (v == null || v.trim().isEmpty) ? 'Email is required' : null),
        _buildTextField(controller: _phoneController, label: 'Phone', hint: 'Enter phone number', validator: (v) => (v == null || v.trim().isEmpty) ? 'Phone is required' : null),
        // _buildTextField(controller: _passwordController, label: 'Password', hint: 'Enter password', isPassword: true, validator: (v) => (v == null || v.trim().isEmpty) ? 'Password is required' : null),
        _buildTextField(controller: _addressController, label: 'Address', hint: 'Enter address'),
        _buildTextField(controller: _cityController, label: 'City', hint: 'Enter city'),
        _buildTextField(controller: _postalCodeController, label: 'Post Code', hint: 'Enter postal code'),
        _buildTextField(controller: _startDateController, label: 'Start Date', hint: 'Enter start date'),
        _buildDropdown(
          label: 'Is Project Manager',
          value: _isProjectManagerController.text.isEmpty ? 'No' : _isProjectManagerController.text,
          items: ['No', 'Yes'],
          onChanged: (value) {
            print('Project Manager dropdown changed: $value');
            if (value != null) {
              setState(() {
                _isProjectManagerController.text = value;
              });
              print('Updated controller text to: ${_isProjectManagerController.text}');
              print('Controller text after setState: ${_isProjectManagerController.text}');
            }
          },
        ),
        _buildTextField(controller: _cvrController, label: 'CVR', hint: 'Enter CVR number', validator: (v) => (v == null || v.trim().isEmpty) ? 'CVR is required' : null),
        _buildTextField(controller: _contactPersonController, label: 'Contact Person', hint: 'Enter contact person name', validator: (v) => (v == null || v.trim().isEmpty) ? 'Contact person is required' : null),
        _buildTextField(controller: _contactPhoneController, label: 'Contact Phone', hint: 'Enter contact phone number', validator: (v) => (v == null || v.trim().isEmpty) ? 'Contact phone is required' : null),
        _buildProfessionChips(),
        _buildImageUpload(
          label: 'Picture',
          image: _selectedImage,
          onPick: _pickImage,
          onRemove: _removeImage,
        ),
      ],
    );
  }

  Widget _buildMainConstructorForm() {
    return Column(
      children: [
        _buildTextField(controller: _nameController, label: 'Name', hint: 'Enter full name', validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null),
        _buildTextField(controller: _emailController, label: 'Email', hint: 'Enter email address', validator: (v) => (v == null || v.trim().isEmpty) ? 'Email is required' : null),
        _buildTextField(controller: _phoneController, label: 'Phone', hint: 'Enter phone number', validator: (v) => (v == null || v.trim().isEmpty) ? 'Phone is required' : null),
        // _buildTextField(controller: _passwordController, label: 'Password', hint: 'Enter password', isPassword: true, validator: (v) => (v == null || v.trim().isEmpty) ? 'Password is required' : null),
        _buildTextField(controller: _addressController, label: 'Address', hint: 'Enter address'),
        _buildTextField(controller: _cityController, label: 'City', hint: 'Enter city'),
        _buildTextField(controller: _postalCodeController, label: 'Post Code', hint: 'Enter postal code'),
        _buildTextField(controller: _startDateController, label: 'Case', hint: 'Enter case number'),
        _buildTextField(controller: _cvrController, label: 'CVR', hint: 'Enter CVR number', validator: (v) => (v == null || v.trim().isEmpty) ? 'CVR is required' : null),
        _buildTextField(controller: _contactPersonController, label: 'Contact Person', hint: 'Enter contact person name', validator: (v) => (v == null || v.trim().isEmpty) ? 'Contact person is required' : null),
        _buildTextField(controller: _contactPhoneController, label: 'Contact Phone', hint: 'Enter contact phone number', validator: (v) => (v == null || v.trim().isEmpty) ? 'Contact phone is required' : null),
        _buildImageUpload(
          label: 'Picture',
          image: _selectedImage,
          onPick: _pickImage,
          onRemove: _removeImage,
        ),
      ],
    );
  }

  Widget _buildSafetyCoordinatorForm() {
    return Column(
      children: [
        _buildTextField(controller: _nameController, label: 'Name', hint: 'Enter full name', validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null),
        _buildTextField(controller: _emailController, label: 'Email', hint: 'Enter email address', validator: (v) => (v == null || v.trim().isEmpty) ? 'Email is required' : null),
        _buildTextField(controller: _phoneController, label: 'Phone', hint: 'Enter phone number', validator: (v) => (v == null || v.trim().isEmpty) ? 'Phone is required' : null),
        // _buildTextField(controller: _passwordController, label: 'Password', hint: 'Enter password', isPassword: true, validator: (v) => (v == null || v.trim().isEmpty) ? 'Password is required' : null),
        _buildTextField(controller: _addressController, label: 'Address', hint: 'Enter address'),
        _buildTextField(controller: _cityController, label: 'City', hint: 'Enter city'),
        _buildTextField(controller: _postalCodeController, label: 'Post Code', hint: 'Enter postal code'),
        _buildTextField(controller: _startDateController, label: 'Start Date', hint: 'Enter start date'),
        _buildTextField(controller: _startDateController, label: 'Case', hint: 'Enter case number'),
        _buildImageUpload(
          label: 'Picture',
          image: _selectedImage,
          onPick: _pickImage,
          onRemove: _removeImage,
        ),
      ],
    );
  }

  Widget _buildAdvisorForm() {
    return Column(
      children: [
        _buildTextField(controller: _nameController, label: 'Name', hint: 'Enter full name', validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null),
        _buildTextField(controller: _emailController, label: 'Email', hint: 'Enter email address', validator: (v) => (v == null || v.trim().isEmpty) ? 'Email is required' : null),
        _buildTextField(controller: _phoneController, label: 'Phone', hint: 'Enter phone number', validator: (v) => (v == null || v.trim().isEmpty) ? 'Phone is required' : null),
        // _buildTextField(controller: _passwordController, label: 'Password', hint: 'Enter password', isPassword: true, validator: (v) => (v == null || v.trim().isEmpty) ? 'Password is required' : null),
        _buildTextField(controller: _addressController, label: 'Address', hint: 'Enter address'),
        _buildTextField(controller: _cityController, label: 'City', hint: 'Enter city'),
        _buildTextField(controller: _postalCodeController, label: 'Post Code', hint: 'Enter postal code'),
        _buildTextField(controller: _startDateController, label: 'Case', hint: 'Enter case number'),
        _buildDropdown(
          label: 'Type',
          value: _inspectorTypeController.text,
          items: [
            'Architecture',
            'Engineer',
            'Fire',
            'Acoustics',
            'Technical Subject',
            'Health And Safety',
            'Representative',
            'Trade Union Representaive',
            'Substainablity',
          ],
          onChanged: (value) {
            if (value != null) _inspectorTypeController.text = value;
          },
        ),
        _buildTextField(controller: _cvrController, label: 'CVR', hint: 'Enter CVR number', validator: (v) => (v == null || v.trim().isEmpty) ? 'CVR is required' : null),
        _buildTextField(controller: _contactPersonController, label: 'Contact Person', hint: 'Enter contact person name', validator: (v) => (v == null || v.trim().isEmpty) ? 'Contact person is required' : null),
        _buildTextField(controller: _contactPhoneController, label: 'Contact Phone', hint: 'Enter contact phone number', validator: (v) => (v == null || v.trim().isEmpty) ? 'Contact phone is required' : null),
        _buildImageUpload(
          label: 'Picture',
          image: _selectedImage,
          onPick: _pickImage,
          onRemove: _removeImage,
        ),
      ],
    );
  }

  Widget _buildConstructionManagerForm() {
    return Column(
      children: [
        _buildTextField(controller: _nameController, label: 'Name', hint: 'Enter full name', validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null),
        _buildTextField(controller: _emailController, label: 'Email', hint: 'Enter email address', validator: (v) => (v == null || v.trim().isEmpty) ? 'Email is required' : null),
        _buildTextField(controller: _phoneController, label: 'Phone', hint: 'Enter phone number', validator: (v) => (v == null || v.trim().isEmpty) ? 'Phone is required' : null),
        // _buildTextField(controller: _passwordController, label: 'Password', hint: 'Enter password', isPassword: true, validator: (v) => (v == null || v.trim().isEmpty) ? 'Password is required' : null),
        _buildTextField(controller: _addressController, label: 'Address', hint: 'Enter address'),
        _buildTextField(controller: _cityController, label: 'City', hint: 'Enter city'),
        _buildTextField(controller: _postalCodeController, label: 'Post Code', hint: 'Enter postal code'),
        _buildTextField(controller: _startDateController, label: 'Case', hint: 'Enter case number'),
        _buildDropdown(
          label: 'Main Constructor',
          value: _mainConstructorController.text,
          items: [''] + availableMainConstructors.map((mc) => (mc['_id'] ?? '').toString()).toList(),
          onChanged: (value) {
            if (value != null) _mainConstructorController.text = value;
          },
        ),
        _buildImageUpload(
          label: 'Picture',
          image: _selectedImage,
          onPick: _pickImage,
          onRemove: _removeImage,
        ),
      ],
    );
  }

  Widget _buildInspectorForm() {
    return Column(
      children: [
        _buildTextField(controller: _nameController, label: 'Name', hint: 'Enter full name', validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null),
        _buildTextField(controller: _emailController, label: 'Email', hint: 'Enter email address', validator: (v) => (v == null || v.trim().isEmpty) ? 'Email is required' : null),
        _buildTextField(controller: _phoneController, label: 'Phone', hint: 'Enter phone number', validator: (v) => (v == null || v.trim().isEmpty) ? 'Phone is required' : null),
        // _buildTextField(controller: _passwordController, label: 'Password', hint: 'Enter password', isPassword: true, validator: (v) => (v == null || v.trim().isEmpty) ? 'Password is required' : null),
        _buildTextField(controller: _addressController, label: 'Address', hint: 'Enter address'),
        _buildTextField(controller: _cityController, label: 'City', hint: 'Enter city'),
        _buildTextField(controller: _postalCodeController, label: 'Post Code', hint: 'Enter postal code'),
        _buildTextField(controller: _startDateController, label: 'Case', hint: 'Enter case number'),
        _buildDropdown(
          label: 'Inspector Type',
          value: _inspectorTypeController.text,
          items: [
            'Architecture',
            'Engineer',
            'Fire',
            'Acoustics',
            'Technical Subject',
            'Health And Safety',
            'Representative',
            'Trade Union Representaive',
            'Substainablity',
          ],
          onChanged: (value) {
            if (value != null) _inspectorTypeController.text = value;
          },
        ),
        _buildImageUpload(
          label: 'Picture',
          image: _selectedImage,
          onPick: _pickImage,
          onRemove: _removeImage,
        ),
      ],
    );
  }

  Widget _buildIndependentControllerForm() {
    return Column(
      children: [
        _buildTextField(controller: _nameController, label: 'Name', hint: 'Enter full name', validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null),
        _buildTextField(controller: _emailController, label: 'Email', hint: 'Enter email address', validator: (v) => (v == null || v.trim().isEmpty) ? 'Email is required' : null),
        // _buildTextField(controller: _passwordController, label: 'Password', hint: 'Enter password', isPassword: true, validator: (v) => (v == null || v.trim().isEmpty) ? 'Password is required' : null),
        _buildTextField(controller: _cvrController, label: 'CVR', hint: 'Enter CVR number', validator: (v) => (v == null || v.trim().isEmpty) ? 'CVR is required' : null),
        _buildTextField(controller: _contactPersonController, label: 'Contact Person', hint: 'Enter contact person name', validator: (v) => (v == null || v.trim().isEmpty) ? 'Contact person is required' : null),
        _buildTextField(controller: _contactPhoneController, label: 'Contact Phone', hint: 'Enter contact phone number', validator: (v) => (v == null || v.trim().isEmpty) ? 'Contact phone is required' : null),
      ],
    );
  }

  Widget _buildAdminForm() {
    return Column(
      children: [
        _buildTextField(controller: _nameController, label: 'Name', hint: 'Enter full name', validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null),
        _buildTextField(controller: _emailController, label: 'Email', hint: 'Enter email address', validator: (v) => (v == null || v.trim().isEmpty) ? 'Email is required' : null),
        _buildTextField(controller: _phoneController, label: 'Phone', hint: 'Enter phone number', validator: (v) => (v == null || v.trim().isEmpty) ? 'Phone is required' : null),
        // _buildTextField(controller: _passwordController, label: 'Password', hint: 'Enter password', isPassword: true, validator: (v) => (v == null || v.trim().isEmpty) ? 'Password is required' : null),
        _buildTextField(controller: _addressController, label: 'Address', hint: 'Enter address'),
        _buildTextField(controller: _cityController, label: 'City', hint: 'Enter city'),
        _buildTextField(controller: _postalCodeController, label: 'Post Code', hint: 'Enter postal code'),
        _buildTextField(controller: _startDateController, label: 'Case', hint: 'Enter case number'),
        _buildImageUpload(
          label: 'Picture',
          image: _selectedImage,
          onPick: _pickImage,
          onRemove: _removeImage,
        ),
      ],
    );
  }

  Widget _buildFormByUserType() {
    switch (selectedUserType) {
      case 'Worker':
        return _buildWorkerForm();
      case 'Sub Contractor':
        return _buildSubContractorForm();
      case 'Main Constructor':
        return _buildMainConstructorForm();
      case 'Safety Coordinator':
        return _buildSafetyCoordinatorForm();
      case 'Advisor':
        return _buildAdvisorForm();
      case 'Construction Manager':
        return _buildConstructionManagerForm();
      case 'Inspector':
        return _buildInspectorForm();
      case 'Independent Controller':
        return _buildIndependentControllerForm();
      case 'Admin':
        return _buildAdminForm();
      default:
        return _buildWorkerForm();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();

    _addressController.dispose();
    _cityController.dispose();
    _postalCodeController.dispose();
    _startDateController.dispose();
    _cvrController.dispose();
    _contactPersonController.dispose();
    _contactPhoneController.dispose();
    _inspectorTypeController.dispose();
    _safetyCertificationController.dispose();
    _mainConstructorController.dispose();
    _isProjectManagerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('Add User', style: GoogleFonts.lato(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF001F54),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Color(0xFFE5E7EB), blurRadius: 1, offset: Offset(0, 1))],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF001F54).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.person_add, color: Color(0xFF001F54), size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Add New User',
                            style: GoogleFonts.lato(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1F2937))),
                        const SizedBox(height: 4),
                        Text('Select user type and fill in the required information',
                            style: GoogleFonts.lato(fontSize: 14, color: const Color(0xFF6B7280))),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // User Type Selection
            Container(
              margin: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: Offset(0, 4))],
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('User Type Selection',
                        style: GoogleFonts.lato(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF1F2937))),
                    const SizedBox(height: 20),
                    _buildDropdown(
                      label: 'Select User Type',
                      value: selectedUserType,
                      items: userTypes,
                      onChanged: (String? value) {
                        if (value != null) {
                          setState(() {
                            selectedUserType = value;
                                                      // Clear form when user type changes
                          _nameController.clear();
                          _emailController.clear();
                          _phoneController.clear();
                      
                          _addressController.clear();
                          _cityController.clear();
                          _postalCodeController.clear();
                          _cvrController.clear();
                          _contactPersonController.clear();
                          _contactPhoneController.clear();
                          _inspectorTypeController.clear();
                          _mainConstructorController.clear();
                          _isProjectManagerController.text = 'No';
                          selectedProfessions.clear();
                          _selectedImage = null;
                          _existingImageUrl = null; // Clear existing image URL

                          _setDefaultDate();
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),

            // Dynamic Form
            Container(
              margin: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: Offset(0, 4))],
              ),
              child: Form(
                key: _formKey,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('User Information',
                          style: GoogleFonts.lato(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF1F2937))),
                      const SizedBox(height: 20),
                      _buildFormByUserType(),
                      
                      // Submit Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: isSubmitting ? null : _submitForm,
                          icon: isSubmitting
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.person_add, size: 18),
                          label: Text(isSubmitting ? 'Adding User...' : 'Add User', style: GoogleFonts.lato(fontWeight: FontWeight.w600)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF001F54),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 2,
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
      ),
    );
  }
}
