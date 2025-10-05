import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'image_picker_widget.dart';

/// A reusable image picker field widget that provides consistent styling across the app.
/// 
/// Features:
/// - Responsive font sizes (25 for tablet, 16 for mobile)
/// - Customizable title/label
/// - Configurable image size
/// - Image selection callbacks
/// - Initial image support
/// - Consistent styling with other form fields
/// 
/// Example usage:
/// ```dart
/// AppImagePickerField(
///   title: "Profile Picture",
///   onImageSelected: (file) => setState(() => selectedImage = file),
///   initialImagePath: selectedImage?.path,
///   scale: scale,
///   isTablet: isTablet,
/// )
/// 
/// AppImagePickerField(
///   title: "Company Logo",
///   onImageSelected: (file) => setState(() => logoImage = file),
///   imageSize: 100,
///   scale: scale,
///   isTablet: isTablet,
/// )
/// ```
class AppImagePickerField extends StatelessWidget {
  final String title;
  final Function(File) onImageSelected;
  final String? initialImagePath;
  final double scale;
  final bool isTablet;
  final double? imageSize;
  final bool showTitle;
  final EdgeInsetsGeometry? padding;
  final CrossAxisAlignment alignment;

  const AppImagePickerField({
    super.key,
    required this.title,
    required this.onImageSelected,
    required this.scale,
    required this.isTablet,
    this.initialImagePath,
    this.imageSize,
    this.showTitle = true,
    this.padding,
    this.alignment = CrossAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    final size = imageSize ?? (isTablet ? 140.0 : 120.0);
    final fieldPadding = padding ?? const EdgeInsets.symmetric(vertical: 8);

    return Padding(
      padding: fieldPadding,
      child: Column(
        crossAxisAlignment: alignment,
        children: [
          if (showTitle) ...[
            Text(
              title,
              style: GoogleFonts.lato(
                fontSize: isTablet ? 25 : 16,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF001F54),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Center(
            child: ImagePickerWidget(
              size: size,
              onImageSelected: onImageSelected,
              initialImagePath: initialImagePath,
            ),
          ),
        ],
      ),
    );
  }
} 