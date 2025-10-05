import 'package:flutter/material.dart';

class DocumentationScreen extends StatelessWidget {
  const DocumentationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const sectionHeaderStyle = TextStyle(
      color: Colors.white,
      fontSize: 16,
      fontWeight: FontWeight.bold,
    );
    const bodyStyle = TextStyle(fontSize: 14);
    const boldStyle = TextStyle(fontSize: 14, fontWeight: FontWeight.bold);
    const greenText = TextStyle(color: Colors.green, fontSize: 14, fontWeight: FontWeight.bold);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _blueHeader("3. LIST OF SELECTED CONSTRUCTION AND EXECUTION CLASSES"),
              const SizedBox(height: 8),
              const Text(
                "3.1 Construction and execution classes selected.",
                style: boldStyle,
              ),
              const SizedBox(height: 4),
              const Text(
                "Below, the building designer has indicated which classes have been determined from the project material.\nThese control sections are covered by the following:",
                style: bodyStyle,
              ),
              const SizedBox(height: 12),
              _buildConstructionTable(),

              const SizedBox(height: 24),
              _blueHeader("4. DOCUMENTATION SPECIAL CONTROLS"),
              const SizedBox(height: 8),
              const Text("4.1 Generally", style: boldStyle),
              const SizedBox(height: 4),
              const Text(
                "There ...\nShould ...",
                style: bodyStyle,
              ),
              const SizedBox(height: 12),
              const Text("4.2 Special control", style: boldStyle),
              const SizedBox(height: 4),
              const Text(
                "Cf. section ...\nIf the ...",
                style: bodyStyle,
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: const Text("KONTROLPLAN: ..."),
              ),

              const SizedBox(height: 24),
              _blueHeader("5. FOR DEVIATIONS"),
              const SizedBox(height: 8),
              const Text("5.1 Handling of any deviations", style: boldStyle),
              const SizedBox(height: 4),
              const Text(
                "It is the Contractor's responsibility that the corrective action is carried out, and then that the independent inspector re-checks the deviations that may have occurred during the process.\n\nThe list below shows in writing the registered deviations. If the list is empty, no one is registered.",
                style: bodyStyle,
              ),
              const SizedBox(height: 12),
              const Text("DEVIATION OVERVIEW B7", style: boldStyle),
              const SizedBox(height: 4),
              _buildDeviationTable(greenText),
            ],
          ),
        ),
      ),
    );
  }

  Widget _blueHeader(String title) {
    return Container(
      width: double.infinity,
      color: const Color(0xFF002D62),
      padding: const EdgeInsets.all(10),
      child: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildConstructionTable() {
    return Table(
      border: TableBorder.all(color: Colors.grey),
      columnWidths: const {
        0: FlexColumnWidth(2),
        1: FlexColumnWidth(4),
        2: FlexColumnWidth(2),
        3: FlexColumnWidth(2),
      },
      children: [
        TableRow(
          decoration: const BoxDecoration(color: Color(0xFFEFEFEF)),
          children: [
            _tableCell("CONTROL SECTION", bold: true),
            _tableCell("CONTROLPLAN", bold: true),
            _tableCell("CONSTRUCTION CLASS", bold: true),
            _tableCell("EXECUTION CLASS", bold: true),
          ],
        ),
        TableRow(
          children: [
            _tableCell("B3.?..?.?"),
            _tableCell("Static control report + Special text (from project setup/static setup.)"),
            _tableCell("KK?"),
            _tableCell("EXC"),
          ],
        ),
      ],
    );
  }

  Widget _buildDeviationTable(TextStyle greenText) {
    return Table(
      border: TableBorder.all(color: Colors.grey),
      columnWidths: const {
        0: FlexColumnWidth(2),
        1: FlexColumnWidth(4),
        2: FlexColumnWidth(2),
      },
      children: [
        TableRow(
          decoration: const BoxDecoration(color: Color(0xFFEFEFEF)),
          children: [
            _tableCell("DEVIATION ID", bold: true),
            _tableCell("Description", bold: true),
            _tableCell("Localization Photo/text", bold: true),
          ],
        ),
        TableRow(
          children: [
            _tableCell("File name\n....\n....."),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text("........................"),
                  SizedBox(height: 8),
                  Text(
                    "Special text (from REPORT POINT 8.4.) COLLECTED FROM PROJECT MANAGER OR WORKER ON THE PHONE",
                    style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            _tableCell("File name\n....................\n...................."),
          ],
        ),
      ],
    );
  }

  static Widget _tableCell(String text, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }
}
