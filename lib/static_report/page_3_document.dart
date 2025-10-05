import 'package:flutter/material.dart';

class DocumentCompletionStatusScreen extends StatelessWidget {
  const DocumentCompletionStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const headerStyle = TextStyle(fontWeight: FontWeight.bold, fontSize: 14);
    const cellTextStyle = TextStyle(fontSize: 14, color: Colors.black87);
    const descriptionStyle = TextStyle(fontSize: 13);
    const italicBold = TextStyle(
      fontSize: 13,
      fontStyle: FontStyle.italic,
      fontWeight: FontWeight.bold,
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Document completion status",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 250,
                  width: 160,
                  child: Image.asset(
                    'assets/images/status_flow.png', // Replace with your actual image path
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 20),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "An image containing text, screenshot, chart, font/font Automatically generated description",
                        style: descriptionStyle,
                      ),
                      SizedBox(height: 8),
                      Text(
                        "The document is signed when this has been approved by the structural engineer, until then the document is a dynamic document.",
                        style: descriptionStyle,
                      ),
                      SizedBox(height: 8),
                      Text(
                        "Expected approval time 14 days, after which the content of the document is considered approved.",
                        style: italicBold,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            // Header row
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                border: Border.all(color: Colors.grey.shade400),
              ),
              child: Row(
                children: const [
                  Expanded(child: Text("Date:", style: headerStyle)),
                  Expanded(child: Text("Fase", style: headerStyle)),
                  Expanded(child: Text("APPROVAL", style: headerStyle)),
                ],
              ),
            ),

            // Row 1
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.grey)),
              ),
              child: Row(
                children: const [
                  Expanded(child: Text("19-06-2025", style: cellTextStyle)),
                  Expanded(child: Text("Vælg et element.", style: cellTextStyle)),
                  Expanded(child: Text("Status", style: cellTextStyle)),
                ],
              ),
            ),

            // Row 2
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.grey)),
              ),
              child: Row(
                children: const [
                  Expanded(child: Text("19-06-2025", style: cellTextStyle)),
                  Expanded(child: Text("Vælg et element.", style: cellTextStyle)),
                  Expanded(child: Text("Status", style: cellTextStyle)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
