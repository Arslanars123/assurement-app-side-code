import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:assurement/config/api_config.dart';import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';import 'dart:io';
import 'package:assurement/config/api_config.dart';import 'dart:async';
import 'package:assurement/config/api_config.dart';import 'package:image_picker/image_picker.dart';
import 'package:assurement/config/api_config.dart';
class CompanyRegistrationScreen extends StatefulWidget {
  const CompanyRegistrationScreen({super.key});

  @override
  State<CompanyRegistrationScreen> createState() => _CompanyRegistrationScreenState();
}

class _CompanyRegistrationScreenState extends State<CompanyRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _cvrController = TextEditingController();
  final TextEditingController _postalCodeController = TextEditingController();
  final TextEditingController _companyPhoneController = TextEditingController();
  final TextEditingController _contactPersonController = TextEditingController();
  final TextEditingController _contactPhoneController = TextEditingController();
  
  String selectedCompanyType = 'Construction';
  String selectedStatus = 'Active';
  bool isSubmitting = false;
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  final List<String> companyTypes = [
    'Construction',
    'Architecture',
    'Engineering',
    'Consulting',
    'Contracting',
    'Development',
    'Management',
    'Other',
  ];

  final List<String> statusOptions = [
    'Active',
    'Inactive',
    'Pending',
    'Suspended',
  ];

  @override
  void initState() {
    super.initState();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      print('Error picking image: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error selecting image. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _removeImage() {
    setState(() {
      _selectedImage = null;
    });
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    bool isRequired = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator ?? (isRequired ? (value) {
          if (value == null || value.trim().isEmpty) {
            return '$label is required';
          }
          return null;
        } : null),
        style: GoogleFonts.lato(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: const Color(0xFF374151),
        ),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          hintStyle: GoogleFonts.lato(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: const Color(0xFF9CA3AF),
          ),
          prefixIcon: Icon(
            icon,
            color: const Color(0xFF001F54),
            size: 20,
          ),
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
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
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red, width: 2),
          ),
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }

  Widget _buildPictureField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Logo',
            style: GoogleFonts.lato(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF374151),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE5E7EB)),
              borderRadius: BorderRadius.circular(12),
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                if (_selectedImage != null) ...[
                  Container(
                    height: 140,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                      color: const Color(0xFFF8FAFC),
                    ),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(12),
                            topRight: Radius.circular(12),
                          ),
                          child: Image.file(
                            _selectedImage!,
                            width: double.infinity,
                            height: 140,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: _removeImage,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.9),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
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
                  ),
                ],
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(_selectedImage != null ? 0 : 12),
                      bottomRight: Radius.circular(_selectedImage != null ? 0 : 12),
                    ),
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
                              Icons.image,
                              color: const Color(0xFF001F54),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _selectedImage != null 
                                  ? 'Image selected'
                                  : 'No file chosen',
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: _selectedImage != null 
                                    ? const Color(0xFF374151)
                                    : const Color(0xFF9CA3AF),
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF001F54),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: TextButton(
                              onPressed: _pickImage,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                backgroundColor: Colors.transparent,
                              ),
                              child: Text(
                                'Choose file',
                                style: GoogleFonts.lato(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_selectedImage != null) ...[
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.only(left: 40),
                          child: Text(
                            _selectedImage!.path.split('/').last,
                            style: GoogleFonts.lato(
                              fontSize: 12,
                              color: const Color(0xFF6B7280),
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required List<String> items,
    required Function(String?) onChanged,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        value: value,
        onChanged: onChanged,
        style: GoogleFonts.lato(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: const Color(0xFF374151),
        ),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(
            icon,
            color: const Color(0xFF001F54),
            size: 20,
          ),
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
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
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red, width: 2),
          ),
          contentPadding: const EdgeInsets.all(16),
        ),
        items: items.map((String item) {
          return DropdownMenuItem<String>(
            value: item,
            child: Text(
              item,
              style: GoogleFonts.lato(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  String? _validateCVR(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'CVR number is required';
    }
    // Temporarily relaxed validation for testing
    if (value.length < 3) {
      return 'CVR number must be at least 3 characters';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Email is optional
    }
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Phone is optional
    }
    if (!RegExp(r'^[\d\s\-\+\(\)]+$').hasMatch(value)) {
      return 'Please enter a valid phone number';
    }
    return null;
  }

Future<void> _submitForm() async {
  print('=== FORM VALIDATION START ===');
  if (!_formKey.currentState!.validate()) {
    print('Form validation failed!');
    return;
  }
  print('Form validation passed!');
  print('Form data:');
  print('  Name: ${_nameController.text.trim()}');
  print('  Address: ${_addressController.text.trim()}');
  print('  Email: ${_emailController.text.trim()}');
  print('  Phone: ${_phoneController.text.trim()}');
  print('  City: ${_cityController.text.trim()}');
  print('  CVR: ${_cvrController.text.trim()}');
  print('  Postal Code: ${_postalCodeController.text.trim()}');
  print('  Company Phone: ${_companyPhoneController.text.trim()}');
  print('=== FORM VALIDATION END ===');

  setState(() {
    isSubmitting = true;
  });

  try {
    // Use ApiConfig.baseUrl directly to ensure consistency
    final baseUrl = ApiConfig.baseUrl;
    
    // Create multipart request for file upload
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.baseUrl}/store-company'),
    );

    // Add text fields - EXACTLY as expected by backend
    request.fields['name'] = _nameController.text.trim();
    request.fields['address'] = _addressController.text.trim(); 
    request.fields['postalCode'] = _postalCodeController.text.trim();
    request.fields['city'] = _cityController.text.trim();
    request.fields['email'] = _emailController.text.trim();
    request.fields['companyPhone'] = _companyPhoneController.text.trim();
    request.fields['contactPerson'] = _contactPersonController.text.trim();
    request.fields['contactPhone'] = _contactPhoneController.text.trim();
    request.fields['cvr'] = _cvrController.text.trim();

    // Add image file if selected
    if (_selectedImage != null) {
      request.files.add(
        await http.MultipartFile.fromPath(
          'picture',
          _selectedImage!.path,
        ),
      );
    }

    print('=== REQUEST DEBUG INFO ===');
    print('Request URL: ${request.url}');
    print('Request method: ${request.method}');
    print('Request fields: ${request.fields}');
    print('Request files count: ${request.files.length}');
    print('Selected image path: ${_selectedImage?.path ?? 'No image'}');
    print('Base URL: ${ApiConfig.baseUrl}');
    print('========================');

    // Test server connectivity first
    try {
      final testResponse = await http.get(Uri.parse('${ApiConfig.baseUrl}')).timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          throw TimeoutException('Server not reachable');
        },
      );
      print('Server connectivity test: ${testResponse.statusCode}');
    } catch (e) {
      print('Server connectivity test failed: $e');
      // Continue anyway, might be a different endpoint
    }

    final streamedResponse = await request.send().timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        throw TimeoutException('Request timed out after 30 seconds');
      },
    );
    
    final response = await http.Response.fromStream(streamedResponse);

    print('=== RESPONSE DEBUG INFO ===');
    print('Response status: ${response.statusCode}');
    print('Response headers: ${response.headers}');
    print('Response body: ${response.body}');
    print('=========================');

    if (response.statusCode == 201 || response.statusCode == 200) {
      final responseData = json.decode(response.body);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Company registered successfully!',
            style: GoogleFonts.lato(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
       
      );

      // Clear form
      _formKey.currentState!.reset();
      _nameController.clear();
      _addressController.clear();
      _emailController.clear();
      _phoneController.clear();
      _cityController.clear();
      _cvrController.clear();
      _postalCodeController.clear();
      _companyPhoneController.clear();
      _contactPersonController.clear();
      _contactPhoneController.clear();
      
      setState(() {
        selectedCompanyType = 'Construction';
        selectedStatus = 'Active';
        _selectedImage = null;
      });

      // Navigate back after a short delay
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success
      }
    } else {
      // Handle error response
      String errorMessage = 'Failed to register company';
      
      try {
        final errorData = json.decode(response.body);
        errorMessage = errorData['error'] ?? errorMessage;
      } catch (e) {
        print('Could not parse error response: $e');
        errorMessage = 'Server returned status ${response.statusCode}';
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            errorMessage,
            style: GoogleFonts.lato(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  } catch (e) {
    print('Error registering company: $e');
    String errorMessage = 'Connection error. Please try again.';
    
    if (e is TimeoutException) {
      errorMessage = 'Request timed out. Please check your internet connection and try again.';
    } else if (e.toString().contains('SocketException')) {
      errorMessage = 'Cannot connect to server. Please check your internet connection.';
    } else if (e.toString().contains('HandshakeException')) {
      errorMessage = 'SSL/TLS error. Please check your connection.';
    } else if (e.toString().contains('FormatException')) {
      errorMessage = 'Invalid server response format.';
    }
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          errorMessage,
          style: GoogleFonts.lato(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  } finally {
    if (mounted) {
      setState(() {
        isSubmitting = false;
      });
    }
  }
} @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Register New Company',
          style: GoogleFonts.lato(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF001F54),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF001F54).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.business,
                        color: Color(0xFF001F54),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Company Registration',
                            style: GoogleFonts.lato(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF001F54),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Register a new company in the system',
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
              ),
              
              const SizedBox(height: 20),
              
              // Company Registration Form - Single Column Layout
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Company Information',
                      style: GoogleFonts.lato(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF001F54),
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    // Single Column Form Fields
                    _buildTextField(
                      controller: _nameController,
                      label: 'Company name',
                      hint: 'Enter company name...',
                      icon: Icons.business,
                    ),
                    
                    _buildTextField(
                      controller: _addressController,
                      label: 'Adress',
                      hint: 'Enter company address...',
                      icon: Icons.location_on,
                    ),
                    
                    _buildTextField(
                      controller: _postalCodeController,
                      label: 'Postal code',
                      hint: 'Enter postal code...',
                      icon: Icons.pin_drop,
                      keyboardType: TextInputType.number,
                    ),
                    
                    _buildTextField(
                      controller: _cityController,
                      label: 'City',
                      hint: 'Enter city...',
                      icon: Icons.location_city,
                    ),
                    
                    _buildTextField(
                      controller: _emailController,
                      label: 'Mail',
                      hint: 'Enter email address...',
                      icon: Icons.email,
                      keyboardType: TextInputType.emailAddress,
                      validator: _validateEmail,
                      isRequired: false,
                    ),
                    
                    _buildTextField(
                      controller: _companyPhoneController,
                      label: 'Company phone',
                      hint: 'Enter company phone...',
                      icon: Icons.phone_in_talk,
                      keyboardType: TextInputType.phone,
                      validator: _validatePhone,
                      isRequired: false,
                    ),
                    
                    _buildTextField(
                      controller: _contactPersonController,
                      label: 'Contact person',
                      hint: 'Enter contact person...',
                      icon: Icons.person,
                    ),
                    
                    _buildTextField(
                      controller: _contactPhoneController,
                      label: 'Contact phone',
                      hint: 'Enter contact phone...',
                      icon: Icons.phone,
                      keyboardType: TextInputType.phone,
                      validator: _validatePhone,
                      isRequired: false,
                    ),
                    
                    _buildTextField(
                      controller: _cvrController,
                      label: 'CVR',
                      hint: 'Enter CVR number...',
                      icon: Icons.numbers,
                      keyboardType: TextInputType.number,
                      validator: _validateCVR,
                    ),
                    
                    _buildPictureField(),
                  ],
                ),
              ),
              
              const SizedBox(height: 30),
              
              // Action Buttons
              Row(
                children: [
                  // Cancel Button
                  Expanded(
                    child: SizedBox(
                      height: 56,
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.grey),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: GoogleFonts.lato(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                    ),
                  ),
                  
                  const SizedBox(width: 16),
                  
                  // Submit Button
               ],
              ),
               const SizedBox(height: 10),
                 SizedBox(
                   height: 56,
                   child: ElevatedButton(
                     onPressed: isSubmitting ? null : _submitForm,
                     style: ElevatedButton.styleFrom(
                       backgroundColor: const Color(0xFF001F54),
                       foregroundColor: Colors.white,
                       shape: RoundedRectangleBorder(
                         borderRadius: BorderRadius.circular(12),
                       ),
                       elevation: 2,
                     ),
                     child: isSubmitting
                         ? const SizedBox(
                             height: 20,
                             width: 20,
                             child: CircularProgressIndicator(
                               color: Colors.white,
                               strokeWidth: 2,
                             ),
                           )
                         : Row(
                             mainAxisAlignment: MainAxisAlignment.center,
                             children: [
                               const Icon(Icons.business, size: 20),
                               const SizedBox(width: 8),
                               Text(
                                 'Register Company',
                                 style: GoogleFonts.lato(
                                   fontSize: 16,
                                   fontWeight: FontWeight.w600,
                                 ),
                               ),
                             ],
                           ),
                   ),
                 ),
                
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _cvrController.dispose();
    _postalCodeController.dispose();
    _companyPhoneController.dispose();
    _contactPersonController.dispose();
    _contactPhoneController.dispose();
    super.dispose();
  }
}