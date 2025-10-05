import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/app_text_field.dart';
import '../widgets/app_dropdown_field.dart';
import '../widgets/app_image_picker_field.dart';

class AddWorkerView extends StatefulWidget {
  const AddWorkerView({super.key});

  @override
  State<AddWorkerView> createState() => _AddWorkerViewState();
}

class _AddWorkerViewState extends State<AddWorkerView> {
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _postCodeController = TextEditingController();
  final _professionController = TextEditingController();
  final _startDateController = TextEditingController();
  File? _selectedImage;
  String? _selectedProjectManager;
  String? _selectedProfession;

  final List<String> _projectManagerOptions = ['Yes', 'No'];
  final List<String> _professions = [
    'Carpenter',
    'Electrician',
    'Plumber',
    'Painter',
    'Welder',
    'Mason',
    'Other',
  ];

  void _handleImageSelected(File image) {
    setState(() {
      _selectedImage = image;
    });
  }

  Future<void> _pickStartDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: const Color(0xFF001F54),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF001F54),
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      _startDateController.text = "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
    }
  }

  void _handleSubmit() {
    // Simple validation
    if (_emailController.text.isEmpty ||
        _nameController.text.isEmpty ||
        _phoneController.text.isEmpty ||
        _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please fill in all required fields', style: GoogleFonts.lato()),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    // TODO: Implement actual submission logic
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Worker added successfully!', style: GoogleFonts.lato()),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = media.size.width;
    final height = media.size.height;
    final scale = media.textScaleFactor;
    final isTablet = width >=600;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: SingleChildScrollView(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 1100),
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
                    children: [
                      AppTextField(
                        hint: 'Email',
                        controller: _emailController,
                        scale: scale,
                        isTablet: isTablet,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      AppTextField(
                        hint: 'Name',
                        controller: _nameController,
                        scale: scale,
                        isTablet: isTablet,
                      ),
                      AppTextField(
                        hint: 'Phone',
                        controller: _phoneController,
                        scale: scale,
                        isTablet: isTablet,
                        keyboardType: TextInputType.phone,
                      ),
                      AppTextField(
                        hint: 'Password',
                        controller: _passwordController,
                        scale: scale,
                        isTablet: isTablet,
                        obscureText: true,
                      ),
                      AppTextField(
                        hint: 'Address',
                        controller: _addressController,
                        scale: scale,
                        isTablet: isTablet,
                      ),
                      AppTextField(
                        hint: 'City',
                        controller: _cityController,
                        scale: scale,
                        isTablet: isTablet,
                      ),
                      AppTextField(
                        hint: 'Post Code',
                        controller: _postCodeController,
                        scale: scale,
                        isTablet: isTablet,
                        keyboardType: TextInputType.number,
                      ),
                      AppTextField(
                        hint: 'Start Date',
                        controller: _startDateController,
                        scale: scale,
                        isTablet: isTablet,
                        readOnly: true,
                        onTap: _pickStartDate,
                        suffixIcon: const Icon(Icons.calendar_today),
                      ),
                      AppDropdownField<String>(
                        label: 'Is project Manager',
                        value: _selectedProjectManager,
                        options: _projectManagerOptions,
                        onChanged: (value) => setState(() => _selectedProjectManager = value),
                       
                      ),
                      AppDropdownField<String>(
                        label: 'Profession',
                        value: _selectedProfession,
                        options: _professions,
                        onChanged: (value) => setState(() => _selectedProfession = value),
                       
                      ),
                      AppImagePickerField(
                        title: 'Profile Picture',
                        onImageSelected: _handleImageSelected,
                        initialImagePath: _selectedImage?.path,
                        scale: scale,
                        isTablet: isTablet,
                      ),
                      const SizedBox(height: 24),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF001F54),
                            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: _handleSubmit,
                          child: Text('Submit', style: GoogleFonts.lato(fontSize: 18, fontWeight: FontWeight.bold)),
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