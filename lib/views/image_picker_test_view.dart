import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/app_image_picker_field.dart';

class ImagePickerTestView extends StatefulWidget {
  const ImagePickerTestView({super.key});

  @override
  State<ImagePickerTestView> createState() => _ImagePickerTestViewState();
}

class _ImagePickerTestViewState extends State<ImagePickerTestView> {
  File? _profileImage;
  File? _logoImage;
  File? _documentImage;
  File? _smallImage;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = media.size.width;
    final scale = media.textScaleFactor;
    final isTablet = width >= 600;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: SingleChildScrollView(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 800),
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AppImagePickerField Examples',
                  style: GoogleFonts.lato(
                    fontSize: isTablet ? 28 : 24,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF001F54),
                  ),
                ),
                const SizedBox(height: 24),

                // Basic profile picture
                Text(
                  '1. Basic Profile Picture',
                  style: GoogleFonts.lato(
                    fontSize: isTablet ? 20 : 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                  ),
                ),
                const SizedBox(height: 8),
                AppImagePickerField(
                  title: 'Profile Picture',
                  onImageSelected: (file) => setState(() => _profileImage = file),
                  initialImagePath: _profileImage?.path,
                  scale: scale,
                  isTablet: isTablet,
                ),
                Text(
                  'Selected: ${_profileImage?.path ?? 'None'}',
                  style: GoogleFonts.lato(fontSize: 14, color: Colors.grey[600]),
                ),
                const SizedBox(height: 32),

                // Company logo with custom size
                Text(
                  '2. Company Logo (Custom Size)',
                  style: GoogleFonts.lato(
                    fontSize: isTablet ? 20 : 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                  ),
                ),
                const SizedBox(height: 8),
                AppImagePickerField(
                  title: 'Company Logo',
                  onImageSelected: (file) => setState(() => _logoImage = file),
                  initialImagePath: _logoImage?.path,
                  imageSize: 100,
                  scale: scale,
                  isTablet: isTablet,
                ),
                Text(
                  'Selected: ${_logoImage?.path ?? 'None'}',
                  style: GoogleFonts.lato(fontSize: 14, color: Colors.grey[600]),
                ),
                const SizedBox(height: 32),

                // Document image without title
                Text(
                  '3. Document Image (No Title)',
                  style: GoogleFonts.lato(
                    fontSize: isTablet ? 20 : 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                  ),
                ),
                const SizedBox(height: 8),
                AppImagePickerField(
                  title: 'Document',
                  onImageSelected: (file) => setState(() => _documentImage = file),
                  initialImagePath: _documentImage?.path,
                  showTitle: false,
                  scale: scale,
                  isTablet: isTablet,
                ),
                Text(
                  'Selected: ${_documentImage?.path ?? 'None'}',
                  style: GoogleFonts.lato(fontSize: 14, color: Colors.grey[600]),
                ),
                const SizedBox(height: 32),

                // Small image with custom padding
                Text(
                  '4. Small Image (Custom Padding)',
                  style: GoogleFonts.lato(
                    fontSize: isTablet ? 20 : 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                  ),
                ),
                const SizedBox(height: 8),
                AppImagePickerField(
                  title: 'Small Image',
                  onImageSelected: (file) => setState(() => _smallImage = file),
                  initialImagePath: _smallImage?.path,
                  imageSize: 80,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                  scale: scale,
                  isTablet: isTablet,
                ),
                Text(
                  'Selected: ${_smallImage?.path ?? 'None'}',
                  style: GoogleFonts.lato(fontSize: 14, color: Colors.grey[600]),
                ),
                const SizedBox(height: 32),

                // Test button
                Center(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF001F54),
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Profile: ${_profileImage?.path != null ? 'Selected' : 'None'}\n'
                            'Logo: ${_logoImage?.path != null ? 'Selected' : 'None'}\n'
                            'Document: ${_documentImage?.path != null ? 'Selected' : 'None'}\n'
                            'Small: ${_smallImage?.path != null ? 'Selected' : 'None'}',
                            style: GoogleFonts.lato(),
                          ),
                          backgroundColor: Colors.green,
                          duration: const Duration(seconds: 3),
                        ),
                      );
                    },
                    child: Text(
                      'Show Selected Images',
                      style: GoogleFonts.lato(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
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