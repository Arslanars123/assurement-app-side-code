import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/app_dropdown_field.dart';
import '../widgets/app_image_picker_field.dart';
import '../widgets/app_primart_button.dart';

class AddAgreementScreen extends StatefulWidget {
  const AddAgreementScreen({super.key});

  @override
  State<AddAgreementScreen> createState() => _AddAgreementScreenState();
}

class _AddAgreementScreenState extends State<AddAgreementScreen> {
  String? selectedItem;
  String? selectedExtraInfo;
  String? selectedTime;
  String? selectedDiscipline;
  String? selectedDrawing;
  String? selectedMainDrawing;
  String? selectedChildDrawing;
  String? selectedMarkedDrawing;

  List<File> selectedImages = [];

  final List<String> itemOptions = [
    'Change work has been notified.',
    'Interface issue',
    'Design change',
  ];

  final List<String> extraInfos = ['wcc', 'dcc', 'other'];
  final List<String> times = ['ewce', 'morning', 'evening'];
  final List<String> disciplines = ['Electrical', 'Mechanical', 'Civil'];
  final List<String> drawings = ['Site Plan', 'Elevation', 'Ground Layout'];
  final List<String> mainDrawings = ['Main A', 'Main B'];
  final List<String> childDrawings = ['Child A1', 'Child B1'];
  final List<String> markedDrawings = ['Marked A', 'Marked B'];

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
              'Item',
              AppDropdownField<String>(
                label: 'Select item',
                value: selectedItem,
                options: itemOptions,
                onChanged: (val) => setState(() => selectedItem = val),
               
              ),
              isTablet,
              scale,
            ),
            _formFieldBlock(
              'Extra Info',
              AppDropdownField<String>(
                label: 'Select extra info',
                value: selectedExtraInfo,
                options: extraInfos,
                onChanged: (val) => setState(() => selectedExtraInfo = val),
         
              ),
              isTablet,
              scale,
            ),
            _formFieldBlock(
              'Time',
              AppDropdownField<String>(
                label: 'Select time',
                value: selectedTime,
                options: times,
                onChanged: (val) => setState(() => selectedTime = val),
           
              ),
              isTablet,
              scale,
            ),
            _formFieldBlock(
              'Discipline',
              AppDropdownField<String>(
                label: 'Select discipline',
                value: selectedDiscipline,
                options: disciplines,
                onChanged: (val) => setState(() => selectedDiscipline = val),
               
              ),
              isTablet,
              scale,
            ),
            _formFieldBlock(
              'Drawing',
              AppDropdownField<String>(
                label: 'Select drawing',
                value: selectedDrawing,
                options: drawings,
                onChanged: (val) => setState(() => selectedDrawing = val),
              
              ),
              isTablet,
              scale,
            ),
            _formFieldBlock(
              'Main Drawings',
              AppDropdownField<String>(
                label: 'Select main drawing',
                value: selectedMainDrawing,
                options: mainDrawings,
                onChanged: (val) => setState(() => selectedMainDrawing = val),
         
              ),
              isTablet,
              scale,
            ),
            _formFieldBlock(
              'SUBLEMENTARY DRAWINGs',
              AppDropdownField<String>(
                label: 'Select SUBLEMENTARY DRAWING',
                value: selectedChildDrawing,
                options: childDrawings,
                onChanged: (val) => setState(() => selectedChildDrawing = val),
              
              ),
              isTablet,
              scale,
            ),
            _formFieldBlock(
              'Marked Drawings',
              AppDropdownField<String>(
                label: 'Select marked drawing',
                value: selectedMarkedDrawing,
                options: markedDrawings,
                onChanged: (val) => setState(() => selectedMarkedDrawing = val),
           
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
                    title: "Add Picture",
                    onImageSelected: (file) =>
                        setState(() => selectedImages.add(file)),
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

  Widget _formFieldBlock(
      String label, Widget child, bool isTablet, double scale) {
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
