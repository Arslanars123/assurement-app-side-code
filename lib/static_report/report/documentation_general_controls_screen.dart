import 'package:flutter/material.dart';

class DocumentationGeneralControlsScreen extends StatelessWidget {
  const DocumentationGeneralControlsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const blueHeader = Color(0xFF002D62);
    const titleStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black);
    const bodyText = TextStyle(fontSize: 14, color: Colors.black87);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Documentation General Controls"),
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
                child: const Text("2. DOCUMENTATION OF GENERAL CONTROLS", 
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),

              const SizedBox(height: 16),
              _subTitle("2.1 Generally"),
              const Text(
                "General inspection and control are carried out in accordance with DS 1140, DS/EN 1992-DS/EN 1999, associated national annexes and execution standards.",
                style: bodyText,
              ),
              const SizedBox(height: 8),
              const Text(
                "The general inspection is based on the submitted inspection plan for the current construction section and the contractor's control plan, cf. page 1 of the report.",
                style: bodyText,
              ),

              const SizedBox(height: 16),
              _subTitle("2.2 Control types/levels"),
              const Text(
                "The type of control is determined by who performs the execution check:",
                style: bodyText,
              ),
              const SizedBox(height: 8),
              const Text("• Self-monitoring", style: bodyText),
              const Text("• Independent control", style: bodyText),
              const Text("• Third-Party Control", style: bodyText),
              const SizedBox(height: 8),
              const Text(
                "Requirements are defined in DS1140 (Danish standard 2019a). Construction Designers define the necessary documentation for Construction class and execution class.",
                style: bodyText,
              ),

              const SizedBox(height: 16),
              _subTitle("Construction classes (early designations CC1-CC2-CC3-CC4)"),
              
              // First Table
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
                          _tableCell("CONSTRUCTION CLASS", bold: true, color: Colors.white),
                          _tableCell("INDEPENDENT CONTROL", bold: true, color: Colors.white),
                          _tableCell("THIRD-PARTY CONTROLS", bold: true, color: Colors.white),
                        ],
                      ),
                    ),
                    // Data rows
                    _buildTableRow("KK1", "", ""),
                    _buildTableRow("KK2", "X", ""),
                    _buildTableRow("KK3", "X", ""),
                    _buildTableRow("KK4", "X", "X"),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              const Text(
                "As a general rule, general control of the execution of the performers is carried out, see SBI 271 Section 6.6.1, Planning of general controls.",
                style: bodyText,
              ),

              const SizedBox(height: 16),
              _subTitle("Execution classes"),
              
              // Second Table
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
                          _tableCell("EXECUTION CLASS", bold: true, color: Colors.white),
                          _tableCell("KK1", bold: true, color: Colors.white),
                          _tableCell("KK2", bold: true, color: Colors.white),
                          _tableCell("KK3", bold: true, color: Colors.white),
                          _tableCell("KK4", bold: true, color: Colors.white),
                        ],
                      ),
                    ),
                    // Data rows
                    _buildExecutionRow("EXC1", "+", "(+)", "(+)", "(+)"),
                    _buildExecutionRow("EXC2", "(+)", "+", "+", "+"),
                    _buildExecutionRow("EXC3", "", "(+)", "+", "+"),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              _subTitle("Performance Classes"),
              const Text(
                "EXC1: The design has limited impact on the safety of a load-bearing structure",
                style: bodyText,
              ),
              const SizedBox(height: 8),
              const Text(
                "EXC2: The execution is important for the safety of a load-bearing structure",
                style: bodyText,
              ),
              const SizedBox(height: 8),
              const Text(
                "EXC3: The execution is of great importance for the safety of a load-bearing structure",
                style: bodyText,
              ),

              const SizedBox(height: 16),
              const Text(
                "(+): Possible choices. Additional restrictions may be set in the DS/EN 1992-DS/EN 1999 series...",
                style: bodyText,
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

  Widget _tableCell(String text, {bool bold = false, Color? color}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: const BoxDecoration(
          border: Border(right: BorderSide(color: Colors.grey)),
        ),
        child: Text(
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

  Widget _buildTableRow(String constructionClass, String independent, String thirdParty) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          _tableCell(constructionClass),
          _tableCell(independent),
          _tableCell(thirdParty),
        ],
      ),
    );
  }

  Widget _buildExecutionRow(String exc, String kk1, String kk2, String kk3, String kk4) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          _tableCell(exc),
          _tableCell(kk1),
          _tableCell(kk2),
          _tableCell(kk3),
          _tableCell(kk4),
        ],
      ),
    );
  }
} 