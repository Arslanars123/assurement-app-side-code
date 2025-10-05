import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/app_text_field.dart';
import '../widgets/app_dropdown_field.dart';
import '../widgets/app_primart_button.dart';
import '../widgets/app_custom_app_bar.dart';

class SubmitControls extends StatefulWidget {
  const SubmitControls({super.key});

  @override
  State<SubmitControls> createState() => _SubmitStaticChecklistScreenState();
}

class _SubmitStaticChecklistScreenState extends State<SubmitControls> {
  String? selectedProfession;
  String? selectedManager;
  String? selectedControlPlan;
  String? selectedWorker;
  DateTime? selectedDate;
  final TextEditingController commentController = TextEditingController();
  List<File> selectedImages = [];

  final List<String> professions = ['Carpenter', 'Electrician', 'Plumber'];
  final List<String> managers = ['Ali Haider', 'Usman Riaz'];
  final List<String> workers = ['Worker A', 'Worker B', 'Worker C'];
  final List<String> controlPlans = [
    'understood and is buildable',
    'Approved',
    'is not clearly described',
    'Accepted',
    'Follows the project material',
  ];

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    final scale = media.textScaleFactor;

    return Scaffold(
      appBar: AppCustomAppBar(
        title: 'Submit Static Checklist',
        leadingIcon: 'assets/images/chevron-left.png',
        actions: [],
        scale: scale,
        isTablet: isTablet,
      ),
      backgroundColor: const Color(0xFFF5F6FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
              'Select Project Manager',
              AppDropdownField<String>(
                label: 'Search and select manager...',
                value: selectedManager,
                options: managers,
                onChanged: (val) => setState(() => selectedManager = val),
              ),
              isTablet,
            ),
            _formFieldBlock(
              'Select Date',
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate ?? DateTime.now(),
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    setState(() {
                      selectedDate = picked;
                    });
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    selectedDate != null
                        ? '${selectedDate!.toLocal()}'.split(' ')[0]
                        : 'Select a date',
                    style: GoogleFonts.lato(fontSize: isTablet ? 20 : 16),
                  ),
                ),
              ),
              isTablet,
            ),
            _formFieldBlock(
              'Select Control Plan',
              AppDropdownField<String>(
                label: 'Search and select control plan...',
                value: selectedControlPlan,
                options: controlPlans,
                onChanged: (val) => setState(() => selectedControlPlan = val),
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
              'Comment',
              AppTextField(
                hint: 'Enter comment here...',
                controller: commentController,
                 scale: scale,
                isTablet: isTablet,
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
          Text(label,
              style: GoogleFonts.lato(
                color: Colors.black,
                fontSize: isTablet ? 22 : 16,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}
