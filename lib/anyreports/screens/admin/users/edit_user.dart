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

class EditUserScreen extends StatefulWidget {
  final String userId;
  final String userRole;
  
  const EditUserScreen({
    super.key,
    required this.userId,
    required this.userRole,
  });

  @override
  State<EditUserScreen> createState() => _EditUserScreenState();
}

class _EditUserScreenState extends State<EditUserScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Common controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _postalCodeController = TextEditingController();
  final TextEditingController _startDateController = TextEditingController();
  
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
  
  // State variables
  bool isLoading = true;
  bool isSubmitting = false;
  String? companyId;
  String? projectId;
  File? _selectedImage;
  String? _imagePreview;
  List<String> selectedProfessions = [];
  List<Map<String, dynamic>> companyProfessions = [];
  

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      // Load company ID
      final prefs = await SharedPreferences.getInstance();
      companyId = prefs.getString('companyId');
      projectId = prefs.getString('projectId');
      
      // Load user data
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-user-detail/${widget.userId}'),
      );
      
      if (response.statusCode == 200) {
        final userData = jsonDecode(response.body);
        
        setState(() {
          // Fill common fields
          _nameController.text = userData['name'] ?? '';
          _emailController.text = userData['username'] ?? '';
          _phoneController.text = userData['phone'] ?? '';
          _addressController.text = userData['address'] ?? '';
          _cityController.text = userData['city'] ?? '';
          _postalCodeController.text = userData['postalCode'] ?? '';
          _startDateController.text = userData['startDate'] ?? '';
          
          // Fill role-specific fields
          if (['Sub Contractor', 'Main Constructor', 'Advisor', 'Independent Controller'].contains(widget.userRole)) {
            _cvrController.text = userData['cvr'] ?? '';
            _contactPersonController.text = userData['contactPerson'] ?? '';
            _contactPhoneController.text = userData['contactPhone'] ?? '';
          }
          
          if (widget.userRole == 'Inspector') {
            _inspectorTypeController.text = userData['type'] ?? '';
          }
          
          if (widget.userRole == 'Safety Coordinator') {
            _safetyCertificationController.text = userData['safetyCertification'] ?? '';
          }
          
          if (widget.userRole == 'Construction Manager') {
            _mainConstructorController.text = userData['mainId'] ?? '';
          }
          
          if (widget.userRole == 'Worker' || widget.userRole == 'Sub Contractor') {
            _isProjectManagerController.text = userData['isProjectManager']?.toString() ?? 'No';
            
            // Load professions
            if (userData['userProfession'] != null) {
              if (userData['userProfession'] is String) {
                final professions = jsonDecode(userData['userProfession']);
                if (professions is List) {
                  selectedProfessions = professions.map((p) => p['GroupName'] ?? '').toList().cast<String>();
                }
              } else if (userData['userProfession'] is List) {
                selectedProfessions = userData['userProfession'].map((p) => p['GroupName'] ?? '').toList().cast<String>();
              }
            }
          }
          
          // Load image preview
          if (userData['picture'] != null && userData['picture'].toString().trim().isNotEmpty) {
            final pictureUrl = userData['picture'].toString();
            _imagePreview = pictureUrl.startsWith('http') 
                ? pictureUrl 
                : '${ApiConfig.getUploadUrl(pictureUrl)}';
          }
          
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to load user data'), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading user data: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => isSubmitting = true);
    
    try {
      final Map<String, dynamic> userData = {
        'name': _nameController.text.trim(),
        'username': _emailController.text.trim(),
        'role': widget.userRole,
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'city': _cityController.text.trim(),
        'postalCode': _postalCodeController.text.trim(),
        'startDate': _startDateController.text,
      };

      // Add contractor fields
      if (['Sub Contractor', 'Main Constructor', 'Advisor', 'Independent Controller'].contains(widget.userRole)) {
        userData['cvr'] = _cvrController.text.trim();
        userData['contactPerson'] = _contactPersonController.text.trim();
        userData['contactPhone'] = _contactPhoneController.text.trim();
      }

      // Add inspector fields
      if (widget.userRole == 'Inspector') {
        userData['type'] = _inspectorTypeController.text.trim();
      }

      // Add safety fields
      if (widget.userRole == 'Safety Coordinator') {
        userData['safetyCertification'] = _safetyCertificationController.text.trim();
      }

      // Add construction manager fields
      if (widget.userRole == 'Construction Manager') {
        userData['mainId'] = _mainConstructorController.text.trim();
      }

      // Add project manager fields (only for Worker and Sub Contractor)
      if (['Worker', 'Sub Contractor'].contains(widget.userRole)) {
        userData['isProjectManager'] = _isProjectManagerController.text == 'Yes';
      }

      // Add professions for workers and subcontractors
      if (['Worker', 'Sub Contractor'].contains(widget.userRole) && selectedProfessions.isNotEmpty) {
        final selectedProfessionObjects = companyProfessions
            .where((profession) => selectedProfessions.contains(profession['GroupName'] ?? ''))
            .toList();
        userData['userProfession'] = jsonEncode(selectedProfessionObjects);
      }

      final uri = Uri.parse('${ApiConfig.baseUrl}/update-user/${widget.userId}');
      final request = http.MultipartRequest('POST', uri);
      
      // Add text fields
      userData.forEach((key, value) {
        request.fields[key] = value.toString();
      });

      // Add image file
      if (_selectedImage != null) {
        request.files.add(await http.MultipartFile.fromPath('picture', _selectedImage!.path));
      }

      final response = await request.send();
      
      if (!mounted) return;

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User updated successfully!'), backgroundColor: Colors.green),
        );
        Navigator.of(context).pop();
      } else {
        final responseBody = await response.stream.bytesToString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(responseBody.isNotEmpty ? responseBody : 'Failed to update user'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating user: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) {
        setState(() => isSubmitting = false);
      }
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
                title: Text('Gallery', style: GoogleFonts.lato()),
                onTap: () => Navigator.of(context).pop('gallery'),
              ),
              ListTile(
                leading: const Icon(Icons.folder, color: Colors.orange),
                title: Text('Files', style: GoogleFonts.lato()),
                onTap: () => Navigator.of(context).pop('files'),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Pick image from camera
  Future<void> _pickFromCamera() async {
    try {
      // Request camera permission
      final cameraStatus = await Permission.camera.request();
      if (cameraStatus != PermissionStatus.granted) {
        _showSnackBar('Camera permission is required to take photos', Colors.red);
        return;
      }

      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (pickedFile != null) {
        setState(() {
          _selectedImage = File(pickedFile.path);
          _imagePreview = pickedFile.path;
        });
        _showSnackBar('Photo captured successfully', Colors.green);
      }
    } catch (e) {
      _showSnackBar('Error capturing photo: $e', Colors.red);
    }
  }

  /// Pick image from gallery
  Future<void> _pickFromGallery() async {
    try {
      // Check storage permission for gallery access (same as add_agreement_screen.dart)
      PermissionStatus storageStatus = await Permission.storage.status;
      
      if (storageStatus == PermissionStatus.denied) {
        storageStatus = await Permission.storage.request();
      }
      
      if (storageStatus != PermissionStatus.granted) {
        _showSnackBar('Storage permission is required to access photos', Colors.red);
        return;
      }

      final picker = ImagePicker();
      final pickedFiles = await picker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (pickedFiles.isNotEmpty) {
        // For user profile, we only take the first image
        final pickedFile = pickedFiles.first;
        setState(() {
          _selectedImage = File(pickedFile.path);
          _imagePreview = pickedFile.path;
        });
        _showSnackBar('Photo selected from gallery', Colors.green);
      }
    } catch (e) {
      _showSnackBar('Error selecting photo: $e', Colors.red);
    }
  }

  /// Pick image from files
  Future<void> _pickFromFiles() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: false,
        withReadStream: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (file.path != null) {
          setState(() {
            _selectedImage = File(file.path!);
            _imagePreview = file.path!;
          });
          _showSnackBar('Image selected from files', Colors.green);
        }
      }
    } catch (e) {
      _showSnackBar('Error selecting file: $e', Colors.red);
    }
  }

  /// Main image picker method
  Future<void> _pickImage() async {
    final source = await _showImageSourceDialog();
    if (source == null) return;

    switch (source) {
      case 'camera':
        await _pickFromCamera();
        break;
      case 'gallery':
        await _pickFromGallery();
        break;
      case 'files':
        await _pickFromFiles();
        break;
    }
  }

  /// Show snackbar message
  void _showSnackBar(String message, Color color) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message, style: GoogleFonts.lato(color: Colors.white)),
          backgroundColor: color,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _removeImage() {
    setState(() {
      _selectedImage = null;
      _imagePreview = null;
    });
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    bool isPassword = false,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        ),
        validator: validator,
      ),
    );
  }

  Widget _buildImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Profile Picture',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            if (_imagePreview != null)
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: _selectedImage != null
                      ? Image.file(
                          _selectedImage!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(Icons.person, size: 50);
                          },
                        )
                      : Image.network(
                          _imagePreview!,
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
                            return const Icon(Icons.person, size: 50);
                          },
                        ),
                ),
              )
            else
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.person, size: 50),
              ),
            const SizedBox(width: 16),
            Column(
              children: [
                ElevatedButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.upload, size: 18),
                  label: const Text('Change Picture'),
                ),
                const SizedBox(height: 8),
                if (_imagePreview != null)
                  TextButton(
                    onPressed: _removeImage,
                    child: const Text('Remove'),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProfessionSelector() {
    if (!['Worker', 'Sub Contractor'].contains(widget.userRole)) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Professions',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: companyProfessions.map((profession) {
            final professionName = profession['GroupName'] ?? '';
            final isSelected = selectedProfessions.contains(professionName);
            
            return FilterChip(
              label: Text(professionName),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    selectedProfessions.add(professionName);
                  } else {
                    selectedProfessions.remove(professionName);
                  }
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildProjectManagerSelector() {
    if (!['Worker', 'Sub Contractor'].contains(widget.userRole)) {
      return const SizedBox.shrink();
    }

    return DropdownButtonFormField<String>(
      value: _isProjectManagerController.text.isEmpty ? 'No' : _isProjectManagerController.text,
      decoration: const InputDecoration(
        labelText: 'Is Project Manager',
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      ),
      items: const [
        DropdownMenuItem(value: 'No', child: Text('No')),
        DropdownMenuItem(value: 'Yes', child: Text('Yes')),
      ],
      onChanged: (value) {
        setState(() {
          _isProjectManagerController.text = value ?? 'No';
        });
      },
    );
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
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Edit ${widget.userRole}'),
        backgroundColor: const Color(0xFF001F54),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Common fields
              _buildTextField(
                controller: _nameController,
                label: 'Name',
                hint: 'Enter full name',
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
              ),
              _buildTextField(
                controller: _emailController,
                label: 'Email',
                hint: 'Enter email address',
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Email is required' : null,
              ),
              _buildTextField(
                controller: _phoneController,
                label: 'Phone',
                hint: 'Enter phone number',
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Phone is required' : null,
              ),
              _buildTextField(
                controller: _addressController,
                label: 'Address',
                hint: 'Enter address',
              ),
              _buildTextField(
                controller: _cityController,
                label: 'City',
                hint: 'Enter city',
              ),
              _buildTextField(
                controller: _postalCodeController,
                label: 'Postal Code',
                hint: 'Enter postal code',
              ),
              _buildTextField(
                controller: _startDateController,
                label: 'Start Date',
                hint: 'Enter start date',
              ),

              // Role-specific fields
              if (['Sub Contractor', 'Main Constructor', 'Advisor', 'Independent Controller'].contains(widget.userRole)) ...[
                _buildTextField(
                  controller: _cvrController,
                  label: 'CVR',
                  hint: 'Enter CVR number',
                ),
                _buildTextField(
                  controller: _contactPersonController,
                  label: 'Contact Person',
                  hint: 'Enter contact person name',
                ),
                _buildTextField(
                  controller: _contactPhoneController,
                  label: 'Contact Phone',
                  hint: 'Enter contact phone number',
                ),
              ],

              if (widget.userRole == 'Inspector') ...[
                _buildTextField(
                  controller: _inspectorTypeController,
                  label: 'Type',
                  hint: 'Enter inspector type',
                ),
              ],

              if (widget.userRole == 'Safety Coordinator') ...[
                _buildTextField(
                  controller: _safetyCertificationController,
                  label: 'Safety Certification',
                  hint: 'Enter safety certification',
                ),
              ],

              if (widget.userRole == 'Construction Manager') ...[
                _buildTextField(
                  controller: _mainConstructorController,
                  label: 'Main Constructor ID',
                  hint: 'Enter main constructor ID',
                ),
              ],

              // Project Manager selector
              _buildProjectManagerSelector(),
              const SizedBox(height: 16),

              // Profession selector
              _buildProfessionSelector(),
              const SizedBox(height: 16),

              // Image picker
              _buildImagePicker(),
              const SizedBox(height: 24),

              // Submit button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSubmitting ? null : _submitForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF001F54),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          'Update User',
                          style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
