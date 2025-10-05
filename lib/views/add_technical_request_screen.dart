import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/app_dropdown_field.dart';
import '../widgets/app_image_picker_field.dart';
import '../widgets/app_primart_button.dart';

class AddTechnicalRequestScreen extends StatefulWidget {
  const AddTechnicalRequestScreen({super.key});

  @override
  State<AddTechnicalRequestScreen> createState() => _AddTechnicalRequestScreenState();
}

class _AddTechnicalRequestScreenState extends State<AddTechnicalRequestScreen> {
  String? selectedItem;
  String? selectedRecipient;
  String? selectedManager;
  String? selectedDrawing;
  List<File> selectedImages = [];

final List<String> itemOptions = [
  'Does not include project material.',
  'Meeting at the construction site is required.',
  'There is no preparation as told.',
  'A new instruction is requested here, as it is not possible',
];
  final List<String> recipients = ['Team A', 'Team B', 'Team C'];
  final List<String> managers = ['Ali Haider', 'Usman Riaz'];
  final List<String> drawings = ['Ground Layout', 'Site Plan', 'Electrical Map'];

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
              'Select Item',
              AppDropdownField<String>(
                label: 'Select Item',
                value: selectedItem,
                options: itemOptions,
                onChanged: (val) => setState(() => selectedItem = val),
           
              ),
              isTablet,
              scale,
            ),
            _formFieldBlock(
              'Recipients',
              AppDropdownField<String>(
                label: 'Search and project Users drawing...',
                value: selectedRecipient,
                options: recipients,
                onChanged: (val) => setState(() => selectedRecipient = val),
            
              ),
              isTablet,
              scale,
            ),
            _formFieldBlock(
              'Select Project Manager',
              AppDropdownField<String>(
                label: 'Search and select Project Manager...',
                value: selectedManager,
                options: managers,
                onChanged: (val) => setState(() => selectedManager = val),
               
              ),
              isTablet,
              scale,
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
              scale,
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
              scale,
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

  Widget _formFieldBlock(String label, Widget child, bool isTablet, double scale) {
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
