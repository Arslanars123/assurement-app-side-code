import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class StaticCheckListSubmit extends StatefulWidget {
  const StaticCheckListSubmit({super.key});

  @override
  State<StaticCheckListSubmit> createState() => _SubmitTaskScreenState();
}

class _SubmitTaskScreenState extends State<StaticCheckListSubmit> {
  List<File> selectedImages = [];

  void _addImage(File file) {
    setState(() {
      selectedImages.add(file);
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    final scale = media.textScaleFactor;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionText("B2 - Working Drawings & Instructions", isTablet, scale, isTitle: true),
            _bodyText(
              "Control of whether self-control has been carried out on working drawings, instructions, and assembly instructions.",
              isTablet,
              scale,
            ),
            const SizedBox(height: 12),
            _sectionText("Construction Part", isTablet, scale),
            _bodyText("Construction section", isTablet, scale),
            const SizedBox(height: 12),
            _sectionText("Control Method", isTablet, scale),
            _bodyText("Review, Examination of basis, Visual", isTablet, scale),
            const SizedBox(height: 24),

            _label("Select Profession"),
            const SizedBox(height: 6),
            _dropdown(["Carpenter", "Electrician", "Plumber"], "Search and select profession..."),
            const SizedBox(height: 16),

            _label("Select Control Plan"),
            const SizedBox(height: 6),
            _dropdown(["B2 - Working Drawings", "B4 - Delivery", "B5 - Transport", "B6 - Cleanup"], "Search and select control..."),
            const SizedBox(height: 16),

            _label("Select Project Manager"),
            const SizedBox(height: 6),
            _dropdown(["Manager A", "Manager B"], "Search and select manager..."),
            const SizedBox(height: 16),

            _label("Select Worker"),
            const SizedBox(height: 6),
            _dropdown(["Worker 1", "Worker 2"], "Search and select worker..."),
            const SizedBox(height: 16),

            _label("Comment"),
            const SizedBox(height: 6),
            TextFormField(
              maxLines: 4,
              decoration: _inputDecoration("Add some comments..."),
            ),
            const SizedBox(height: 16),

            _label("Select Date"),
            const SizedBox(height: 6),
            TextFormField(
              decoration: _inputDecoration("Select Date"),
              readOnly: true,
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  // Handle selected date
                }
              },
            ),

            const SizedBox(height: 24),

            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF001F54),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
                onPressed: () {},
                child: Text("Submit", style: GoogleFonts.lato(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.grey),
      ),
    );
  }

  Widget _sectionText(String text, bool isTablet, double scale, {bool isTitle = false}) {
    return Text(
      text,
      textScaleFactor: scale,
      style: GoogleFonts.lato(
        fontSize: isTablet ? (isTitle ? 26 : 20) : (isTitle ? 20 : 16),
        fontWeight: isTitle ? FontWeight.bold : FontWeight.w700,
        color: isTitle ? const Color(0xFF001F54) : Colors.black,
      ),
    );
  }

  Widget _bodyText(String text, bool isTablet, double scale) {
    return Text(
      text,
      textScaleFactor: scale,
      style: GoogleFonts.lato(
        fontSize: isTablet ? 20 : 14,
        color: Colors.grey[700],
      ),
    );
  }

  Widget _label(String label) {
    return Text(
      label,
      style: GoogleFonts.lato(
        fontWeight: FontWeight.w600,
        fontSize: 16,
        color: Colors.black87,
      ),
    );
  }

  Widget _dropdown(List<String> options, String hint) {
    return DropdownButtonFormField<String>(
      decoration: _inputDecoration(hint),
      items: options
          .map((item) => DropdownMenuItem<String>(
                value: item,
                child: Text(item, style: GoogleFonts.lato()),
              ))
          .toList(),
      onChanged: (value) {},
    );
  }
}
