import 'package:flutter/material.dart';

class TableOfContentsScreen extends StatelessWidget {
  const TableOfContentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const headingStyle = TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.bold,
      color: Color(0xFF002d62),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Indhold", style: headingStyle),
              const SizedBox(height: 10),
              _tocLine("Static control report", 1),
              _tocLine("1. Generally", 4),
              _tocLine("  1.1 Structure of the report", 4),
              _tocLine("  1.2 Description of the Control Work", 4),
              _tocLine("  1.3 Organisation of the control work", 4),
              _tocLine("  1.4 Inspectors associated with", 4),
              _tocLine("  1.5 Explanation of the use of assistant inspectors", 4),
              _tocLine("  1.6 Essentials Deviations", 4),
              _tocLine("2. Documentation of general controls", 5),
              _tocLine("  2.1 Generally", 5),
              _tocLine("  2.2 Control types/levels", 5),
              _tocLine("3. List of selected Construction and execution classes", 6),
              _tocLine("  3.1 Construction and execution classes selected", 6),
              _tocLine("4. Documentation Special controls", 6),
              _tocLine("  4.1 Generally", 6),
              _tocLine("  4.2 Special checkpoints", 6),
              _tocLine("5. Follow-up on deviations", 6),
              _tocLine("  5.1 Handling of any deviations", 6),
              _tocLine("6. Control points selected in the control plan", 8),
              _tocLine("7. Control carried out by the items in the Control Plan/check", 9),
              _tocLine("  7.1 Verification of the execution basis from design B1", 9),
              _tocLine("  7.2 Verification of the basis for execution of the work B2", 9),
              _tocLine("  7.3 Checking documentation of materials and products B3", 9),
              _tocLine("  7.4 Receipt control of deliveries B4", 10),
              _tocLine("  7.5 Execution control B5", 11),
              _tocLine("  7.6 Final check B6", 11),
              _tocLine("7.1 Review of the execution basis from the design B1", 21),
              _tocLine("7.2 Kontrol af udførelsesgrundlaget for arbejdet B2", 22),
              _tocLine("7.3 Kontrol af Dokumentation af Materialer og Produkter B3", 24),
              _tocLine("7.4 MODTAGEKONTROL LEVERANCER B4", 25),
              _tocLine("7.5 KONTROL AF UDFØRELSE B5", 26),
              _tocLine("7.6 SLUTKONTROL B6", 27),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tocLine(String title, int page) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final dots = '.' * ((constraints.maxWidth - 40 - title.length * 6.5) ~/ 3);
                return Text(
                  '$title$dots',
                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                  overflow: TextOverflow.clip,
                );
              },
            ),
          ),
          Text(
            page.toString(),
            style: const TextStyle(fontSize: 14),
          ),
        ],
      ),
    );
  }
}
