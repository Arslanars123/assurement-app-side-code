import 'package:flutter/material.dart';

class ExecutionBasisReviewScreen extends StatelessWidget {
  const ExecutionBasisReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const blueHeader = Color(0xFF002D62);
    const bodyText = TextStyle(fontSize: 14, color: Colors.black87);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Execution Basis Review"),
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
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      "7.1 REVIEW OF THE EXECUTION BASIS FROM THE DESIGN B1",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Column(
                      children: [
                        Text(
                          "DS groupe",
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          "1/4",
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),
              // Table
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: Column(
                  children: [
                    // Main Headers Row
                    Container(
                      color: blueHeader,
                      child: Row(
                        children: [
                          _tableCell("ITEM ID", bold: true, color: Colors.white),
                          _tableCell("CONTROL OF", bold: true, color: Colors.white),
                          _tableCell("SUBJECT", bold: true, color: Colors.white),
                          _tableCell("CONSTRUCTION PART", bold: true, color: Colors.white),
                          _tableCell("BASIS", bold: true, color: Colors.white),
                          _tableCell("CONTROL METHODE", bold: true, color: Colors.white),
                          _tableCell("EXTEND", bold: true, color: Colors.white),
                          _tableCell("ACCEPTANCE CRITERIA", bold: true, color: Colors.white),
                          _tableCell("TIME", bold: true, color: Colors.white),
                        ],
                      ),
                    ),
                    // Sub Headers Row
                    Container(
                      color: Colors.grey[300],
                      child: Row(
                        children: [
                          _tableCell("pos", bold: true),
                          _tableCell("Kontrol af", bold: true),
                          _tableCell("Emne", bold: true),
                          _tableCell("Konstruktions del", bold: true),
                          _tableCell("Grundlag", bold: true),
                          _tableCell("kontrol metode", bold: true),
                          _tableCell("omfang", bold: true),
                          _tableCell("Acceptkriterie", bold: true),
                          _tableCell("Tid", bold: true),
                        ],
                      ),
                    ),
                    // Data Rows
                    _buildDataRow("7.1.1", "Egenkontrol", "Kontrol af projektmateriale", "Konstruktionsafsnit", 
                      "Dokumenteret egenkontrol, via referat", "Granskning Gennemgang af grundlag, visuelt", "100%", 
                      "Projektgennemgangsmøde er gennemført, har været dækkende, har omfattet alle relevante dele og er dokumenteret", "Før opstart"),
                    _buildDataRow("7.1.2", "Opfølgning på projektmateriale", "Beskrivelser, modeller og konstruktionstegninger indeholder nødvendige informationer og forudsætninger for korrekt arbejde efter projektgennemgangsmøde", "Konstruktionsafsnit", 
                      "Udfyldt i kontrolrapport", "Gennemgang af grundlag Visuelt.", "100%", 
                      "Der er fulgt op på afvigelser og mangler fundet ved projektgennemgangen", "Før opstart"),
                    _buildDataRow("7.1.3", "Informationer", "Efter modtagelse af projektmateriale", "Konstruktionsafsnit", 
                      "Udfyldt i kontrolrapport", "Visuelt", "100%", 
                      "Er de nødvendige informationer for et konditionsmæssigt byggeri til stede?", "Før opstart"),
                    _buildDataRow("7.1.4", "Bygbarhed", "Efter modtagelse af projektmateriale", "Konstruktionsafsnit", 
                      "Udfyldt i kontrolrapport", "Gennemgang af grundlag Visuelt.", "100%", 
                      "Der er fulgt op på afvigelser og mangler fundet ved projektgennemgangen", "Før opstart"),
                    _buildDataRow("7.1.5", "Materialer", "Efter modtagelse af projektmateriale", "Konstruktionsafsnit", 
                      "Udfyldt i kontrolrapport", "Gennemgang af grundlag Visuelt.", "100%", 
                      "Er materialer og typer, farver, klassificeringer, dimensioner tydeligt beskrevet?", "Før opstart"),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tableCell(String text, {bool bold = false, Color? color, bool highlight = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          border: Border(right: BorderSide(color: Colors.grey)),
          color: highlight ? Colors.yellow[100] : null,
        ),
        child: Text(
          text,
          style: TextStyle(
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            fontSize: 11,
            color: color ?? Colors.black,
          ),
        ),
      ),
    );
  }

  Widget _buildDataRow(String itemId, String controlOf, String subject, String constructionPart, 
      String basis, String controlMethod, String extend, String acceptanceCriteria, String time) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          _tableCell(itemId),
          _tableCell(controlOf),
          _tableCell(subject),
          _tableCell(constructionPart, highlight: true),
          _tableCell(basis),
          _tableCell(controlMethod),
          _tableCell(extend),
          _tableCell(acceptanceCriteria),
          _tableCell(time),
        ],
      ),
    );
  }
} 