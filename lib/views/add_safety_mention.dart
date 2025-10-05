import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/app_dropdown_field.dart';
import '../widgets/app_image_picker_field.dart';
import '../widgets/app_primart_button.dart';
import '../widgets/app_text_field.dart';

class AddSafetyMentionScreen extends StatefulWidget {
  const AddSafetyMentionScreen({super.key});

  @override
  State<AddSafetyMentionScreen> createState() => _AddSafetyMentionScreenState();
}

class _AddSafetyMentionScreenState extends State<AddSafetyMentionScreen> {
  String? selectedItem;
  String? selectedRecipient;
  String? selectedManager;
  String? selectedDrawing;
  final TextEditingController commentController = TextEditingController();
  List<File> selectedImages = [];

final List<String> itemOptions = [
  'Work has stopped',
  'Shielding is missing here',
  'A safety hazard',
  'Lacks cleanup',
  'Security shielding inhibits my work',
  'Scaffolding is not done appropriately',
];

  final List<String> recipients = ['Team A', 'Team B', 'Team C'];
  final List<String> managers = ['Ali Haider', 'Fatima Noor'];
  final List<String> drawings = ['Site Plan', 'Ground Layout'];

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
                label: 'Search and select Project Users...',
                value: selectedRecipient,
                options: recipients,
                onChanged: (val) => setState(() => selectedRecipient = val),
               
              ),
              isTablet,
              scale,
            ),
            _formFieldBlock(
              'Comment',
              AppTextField(
                hint: 'Add some comments...',
                controller: commentController,
                scale: scale,
                isTablet: isTablet,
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
