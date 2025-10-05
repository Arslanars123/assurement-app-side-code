import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/app_dropdown_field.dart';
import '../widgets/app_image_picker_field.dart';
import '../widgets/app_primart_button.dart';
import '../widgets/app_text_field.dart';

class QualityDeviationSubmit extends StatefulWidget {
  const QualityDeviationSubmit({super.key});

  @override
  State<QualityDeviationSubmit> createState() => _AddNewQueryScreenState();
}

class _AddNewQueryScreenState extends State<QualityDeviationSubmit> {
  final TextEditingController commentController = TextEditingController();
  String? selectedProfession;
  String? selectedWorker;
  String? selectedBuildingPart;
  String? selectedDrawing;
  List<File> selectedImages = [];

  final List<String> professions = ['Plumber', 'Electrician', 'Carpenter'];
  final List<String> workers = ['Worker A', 'Worker B'];
  final List<String> buildingParts = ['Basement', 'Ground Floor', 'Roof'];
  final List<String> drawings = ['Main Plan', 'Elevation', 'Foundation Plan'];

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    final scale = media.textScaleFactor;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _formFieldBlock(
              'Comment',
              AppTextField(
                hint: "Enter the Comment",
                controller: commentController,
               
                 scale: scale,
        isTablet: isTablet,
              ),
              isTablet,
            ),
            _formFieldBlock(
              'Select Profession',
              AppDropdownField<String>(
                label: 'Search and select profession...',
                value: selectedProfession,
                options: professions,
                onChanged: (val) => setState(() => selectedProfession = val),
              ),
              isTablet,
            ),
            _formFieldBlock(
              'Select Worker',
              AppDropdownField<String>(
                label: 'Search and select worker...',
                value: selectedWorker,
                options: workers,
                onChanged: (val) => setState(() => selectedWorker = val),
              ),
              isTablet,
            ),
            _formFieldBlock(
              'Select Building Parts',
              AppDropdownField<String>(
                label: 'Search and select building parts...',
                value: selectedBuildingPart,
                options: buildingParts,
                onChanged: (val) => setState(() => selectedBuildingPart = val),
              ),
              isTablet,
            ),
            _formFieldBlock(
              'Select Drawing',
              AppDropdownField<String>(
                label: 'Search and select drawing...',
                value: selectedDrawing,
                options: drawings,
                onChanged: (val) => setState(() => selectedDrawing = val),
              ),
              isTablet,
            ),
            _formFieldBlock(
              'Pictures',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...selectedImages.map((file) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Image.file(file, height: 80),
                      )),
                  AppImagePickerField(
                    title: "Choose files",
                    onImageSelected: (file) => setState(() => selectedImages.add(file)),
                    scale: scale,
                    isTablet: isTablet,
                    showTitle: selectedImages.isEmpty,
                  ),
                ],
              ),
              isTablet,
            ),
            const SizedBox(height: 20),
            AppPrimaryButton(
              text: "Submit",
              onPressed: () {
                Navigator.pop(context);
              },
              isTablet: isTablet,
            )
          ],
        ),
      ),
    );
  }

  Widget _formFieldBlock(String label, Widget child, bool isTablet) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label.isNotEmpty)
            Text(
              label,
              style: GoogleFonts.lato(
                color: Colors.black,
                fontSize: isTablet ? 22 : 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}
