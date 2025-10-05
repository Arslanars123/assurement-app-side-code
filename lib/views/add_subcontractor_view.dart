import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/app_text_field.dart';
import '../widgets/app_dropdown_field.dart';
import '../widgets/app_image_picker_field.dart';

class AddSubcontractorView extends StatefulWidget {
  const AddSubcontractorView({super.key});

  @override
  State<AddSubcontractorView> createState() => _AddSubcontractorViewState();
}

class _AddSubcontractorViewState extends State<AddSubcontractorView> {
  // Controllers for all fields
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _postCodeController = TextEditingController();
  final _professionController = TextEditingController();
  final _startDateController = TextEditingController();
  final _cvrController = TextEditingController();
  final _contactPersonController = TextEditingController();
  final _contactPhoneController = TextEditingController();

  File? _contactImage;
  File? _subcontractorImage;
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

  void _handleContactImage(File image) {
    setState(() {
      _contactImage = image;
    });
  }

  void _handleSubcontractorImage(File image) {
    setState(() {
      _subcontractorImage = image;
    });
  }

  void _handleSubmit() {
    // Simple validation (add more as needed)
    if (_emailController.text.isEmpty ||
        _nameController.text.isEmpty ||
        _phoneController.text.isEmpty) {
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
        content: Text('Subcontractor added successfully!', style: GoogleFonts.lato()),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = media.size.width;
    final scale = media.textScaleFactor;
    final isTablet = width >= 900;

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
            child: isTablet
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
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
                              hint: 'Phone',
                              controller: _phoneController,
                              scale: scale,
                              isTablet: isTablet,
                              keyboardType: TextInputType.phone,
                            ),
                            AppTextField(
                              hint: 'Address',
                              controller: _addressController,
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
                            AppTextField(
                              hint: 'CVR. NR.',
                              controller: _cvrController,
                              scale: scale,
                              isTablet: isTablet,
                            ),
                            AppTextField(
                              hint: 'Phone (Contact)',
                              controller: _contactPhoneController,
                              scale: scale,
                              isTablet: isTablet,
                              keyboardType: TextInputType.phone,
                            ),
                            AppImagePickerField(
                              title: 'Picture (Contact)',
                              onImageSelected: _handleContactImage,
                              initialImagePath: _contactImage?.path,
                              scale: scale,
                              isTablet: isTablet,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 32),
                      Expanded(
                        child: Column(
                          children: [
                            AppTextField(
                              hint: 'Name',
                              controller: _nameController,
                              scale: scale,
                              isTablet: isTablet,
                            ),
                            AppTextField(
                              hint: 'Password',
                              controller: _passwordController,
                              scale: scale,
                              isTablet: isTablet,
                              obscureText: true,
                            ),
                            AppTextField(
                              hint: 'City',
                              controller: _cityController,
                              scale: scale,
                              isTablet: isTablet,
                            ),
                            AppDropdownField<String>(
                              label: 'Profession',
                              value: _selectedProfession,
                              options: _professions,
                              onChanged: (value) => setState(() => _selectedProfession = value),
                             
                            ),
                            AppDropdownField<String>(
                              label: 'Is project Manager',
                              value: _selectedProjectManager,
                              options: _projectManagerOptions,
                              onChanged: (value) => setState(() => _selectedProjectManager = value),
                          
                            ),
                            AppTextField(
                              hint: 'Contact Person',
                              controller: _contactPersonController,
                              scale: scale,
                              isTablet: isTablet,
                            ),
                            AppImagePickerField(
                              title: 'Picture',
                              onImageSelected: _handleSubcontractorImage,
                              initialImagePath: _subcontractorImage?.path,
                              scale: scale,
                              isTablet: isTablet,
                            ),
                            const SizedBox(height: 48),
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
                    ],
                  )
                : Column(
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
                        label: 'Profession',
                        value: _selectedProfession,
                        options: _professions,
                        onChanged: (value) => setState(() => _selectedProfession = value),
                      
                      ),
                      AppDropdownField<String>(
                        label: 'Is project Manager',
                        value: _selectedProjectManager,
                        options: _projectManagerOptions,
                        onChanged: (value) => setState(() => _selectedProjectManager = value),
                       
                      ),
                      AppTextField(
                        hint: 'CVR. NR.',
                        controller: _cvrController,
                        scale: scale,
                        isTablet: isTablet,
                      ),
                      AppTextField(
                        hint: 'Contact Person',
                        controller: _contactPersonController,
                        scale: scale,
                        isTablet: isTablet,
                      ),
                      AppTextField(
                        hint: 'Phone (Contact)',
                        controller: _contactPhoneController,
                        scale: scale,
                        isTablet: isTablet,
                        keyboardType: TextInputType.phone,
                      ),
                      AppImagePickerField(
                        title: 'Picture (Contact)',
                        onImageSelected: _handleContactImage,
                        initialImagePath: _contactImage?.path,
                        scale: scale,
                        isTablet: isTablet,
                      ),
                      AppImagePickerField(
                        title: 'Picture',
                        onImageSelected: _handleSubcontractorImage,
                        initialImagePath: _subcontractorImage?.path,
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