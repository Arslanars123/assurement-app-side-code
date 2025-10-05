import 'package:flutter/material.dart';

class SelectedConstructionExecutionClassesScreen extends StatelessWidget {
  const SelectedConstructionExecutionClassesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const blueHeader = Color(0xFF002D62);
    const bodyText = TextStyle(fontSize: 14, color: Colors.black87);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Selected Construction & Execution Classes"),
        backgroundColor: blueHeader,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                width: double.infinity,
                color: blueHeader,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                child: const Text("3. LIST OF SELECTED CONSTRUCTION AND EXECUTION CLASSES", 
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),

              const SizedBox(height: 16),
              _subTitle("3.1 Construction and execution classes selected."),
              const Text(
                "The building designer has indicated classes from the project material.",
                style: bodyText,
              ),

              const SizedBox(height: 16),
              // Table
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: Column(
                  children: [
                    // Header row
                    Container(
                      color: blueHeader,
                      child: Row(
                        children: [
                          _tableCell("CONTROL SECTION", bold: true, color: Colors.white),
                          _tableCell("CONTROLPLAN", bold: true, color: Colors.white),
                          _tableCell("CONSTRUKTION CLASS", bold: true, color: Colors.white),
                          _tableCell("EXECUTION CLASS", bold: true, color: Colors.white),
                        ],
                      ),
                    ),
                    // Data row
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          _tableCell("B3."),
                          _tableCell("Static control report + Special text (from project setup/static setup.)", 
                            highlightText: "Special text (from project setup/static setup.)"),
                          _tableCell("KK3"),
                          _tableCell("EXC3"),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              // Header
              Container(
                width: double.infinity,
                color: blueHeader,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                child: const Text("4. DOCUMENTATION SPECIAL CONTROLS", 
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),

              const SizedBox(height: 16),
              _subTitle("4.1 Generally"),
              const Text(
                "There are no special controls assigned by the building designers, cf. This construction section.",
                style: bodyText,
              ),
              const SizedBox(height: 8),
              const Text(
                "Should there be special controls, they will be stated in section 3.2",
                style: bodyText,
              ),

              const SizedBox(height: 16),
              _subTitle("4.2 Special checkpoints"),
              const Text(
                "Cf. section 3.1, no special controls are required.",
                style: bodyText,
              ),
              const SizedBox(height: 8),
              const Text(
                "If there are special checks, it will be stated below in the form, otherwise there will be none.",
                style: bodyText,
              ),

              const SizedBox(height: 16),
              // Empty table for special controls
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: Column(
                  children: [
                    // Header row
                    Container(
                      color: blueHeader,
                      child: Row(
                        children: [
                          _tableCell("KONTROL ID", bold: true, color: Colors.white),
                          _tableCell("SÆRLIG KONTROL", bold: true, color: Colors.white),
                          _tableCell("BESKRIVELSE", bold: true, color: Colors.white),
                          _tableCell("UDFØRT AF:", bold: true, color: Colors.white),
                        ],
                      ),
                    ),
                    // Empty data row
                    Container(
                      height: 60,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          _tableCell(""),
                          _tableCell(""),
                          _tableCell(""),
                          _tableCell(""),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              // Header
              Container(
                width: double.infinity,
                color: blueHeader,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                child: const Text("5. FOLLOW-UP ON DEVIATIONS", 
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),

              const SizedBox(height: 16),
              _subTitle("5.1 Handling of any deviations"),
              const Text(
                "The Contractor is responsible for corrective action and the independent inspector re-checks.",
                style: bodyText,
              ),
              const SizedBox(height: 8),
              const Text(
                "The list below shows registered deviations. If the list is empty, no one is registered.",
                style: bodyText,
              ),

              const SizedBox(height: 16),
              _subTitle("DEVIATION OVERVIEW B7"),
              // Empty table for deviations
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: Column(
                  children: [
                    // Header row
                    Container(
                      color: blueHeader,
                      child: Row(
                        children: [
                          _tableCell("DEVIATION ID", bold: true, color: Colors.white),
                          _tableCell("Description", bold: true, color: Colors.white),
                          _tableCell("Localization Photo/text", bold: true, color: Colors.white),
                          _tableCell("File", bold: true, color: Colors.white),
                          _tableCell("Date", bold: true, color: Colors.white),
                          _tableCell("Deviation", bold: true, color: Colors.white),
                          _tableCell("File nave", bold: true, color: Colors.white),
                        ],
                      ),
                    ),
                    // Empty data row
                    Container(
                      height: 60,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          _tableCell(""),
                          _tableCell(""),
                          _tableCell(""),
                          _tableCell(""),
                          _tableCell(""),
                          _tableCell(""),
                          _tableCell(""),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _subTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
      ),
    );
  }

  Widget _tableCell(String text, {bool bold = false, Color? color, String? highlightText}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: const BoxDecoration(
          border: Border(right: BorderSide(color: Colors.grey)),
        ),
        child: highlightText != null 
          ? RichText(
              text: TextSpan(
                style: TextStyle(
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                  fontSize: 14,
                  color: color ?? Colors.black,
                ),
                children: [
                  TextSpan(text: text.replaceAll(highlightText, '')),
                  TextSpan(
                    text: highlightText,
                    style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            )
          : Text(
              text,
              style: TextStyle(
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                fontSize: 14,
                color: color ?? Colors.black,
              ),
            ),
      ),
    );
  }
} 