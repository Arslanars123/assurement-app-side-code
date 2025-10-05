import 'package:flutter/material.dart';

class ControlCarriedOutScreen extends StatelessWidget {
  const ControlCarriedOutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const blueHeader = Color(0xFF002D62);
    const bodyText = TextStyle(fontSize: 14, color: Colors.black87);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Control Carried Out"),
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
                child: const Text("7. CONTROL CARRIED OUT BY THE ITEMS IN THE CONTROL PLAN/CHECK", 
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),

              const SizedBox(height: 16),
              _subTitle("7.1 Verification of the execution basis from design B1"),
              
              // Table 7.1
              _buildControlTable([
                ["7.1.1", "[Vælg dato]", "Egenkontrol", "Godkendt", "Ingen bemærkninger", "Uafhængig kontrol af egenkontrol"],
                ["7.1.2", "[Vælg dato]", "Opfølgning på projektmateriale", "Godkendt", "Ingen bemærkninger", "Uafhængig kontrol af egenkontrol"],
                ["7.1.3", "[Vælg dato]", "Bygbarhed", "Godkendt", "Ingen bemærkninger", "Uafhængig kontrol af egenkontrol"],
                ["7.1.4", "[Vælg dato]", "Fastgørelser, vindkryds", "Godkendt", "Ingen bemærkninger", "Uafhængig kontrol af egenkontrol"],
                ["7.1.5", "[Vælg dato]", "Materialer", "Godkendt", "Ingen bemærkninger", "Uafhængig kontrol af egenkontrol"],
                ["7.1.6", "[Vælg dato]", "Koordinering", "Godkendt", "Ingen bemærkninger", "Uafhængig kontrol af egenkontrol"],
              ], [
                "ITEM ID.",
                "DATE OF CHECK",
                "SUBJECT",
                "STATUS",
                "NOTE",
                "CONTROL TYPE"
              ]),

              const SizedBox(height: 20),
              _subTitle("7.2 Verification of the basis for execution of the work B2"),
              
              // Table 7.2
              _buildControlTable([
                ["7.2.1", "[Vælg dato]", "Arbejdstegninger, instruktioner, Egenkontrol", "Godkendt", "Ingen bemærkninger", "Uafhængig kontrol af egenkontrol"],
                ["7.2.2", "[Vælg dato]", "Arbejdsmiljøregler", "Godkendt", "Ingen bemærkninger", "Uafhængig kontrol af egenkontrol"],
                ["7.2.3", "[Vælg dato]", "Koordinering", "Godkendt", "Ingen bemærkninger", "Uafhængig kontrol af egenkontrol"],
                ["7.2.4", "[Vælg dato]", "Materialer", "Godkendt", "Ingen bemærkninger", "Uafhængig kontrol af egenkontrol"],
                ["7.2.5", "[Vælg dato]", "Værktøjer", "Godkendt", "Ingen bemærkninger", "Uafhængig kontrol af egenkontrol"],
                ["7.2.6", "[Vælg dato]", "Sikkerhed", "Godkendt", "Ingen bemærkninger", "Uafhængig kontrol af egenkontrol"],
              ], [
                "PO S.",
                "DATO",
                "BESKRIVELSE",
                "STATUS",
                "NOTE",
                "KONTROL/ID"
              ]),

              const SizedBox(height: 20),
              _subTitle("7.3 Checking documentation of materials and products B3"),
              
              // Table 7.3
              _buildControlTable([
                ["7.3.1", "[Vælg dato]", "Indkøbte materialer og produkter", "Godkendt", "Ingen bemærkninger", "Uafhængig kontrol af egenkontrol"],
                ["7.3.2", "[Vælg dato]", "Specifikke materialer.", "Godkendt", "Ingen bemærkninger", "Uafhængig kontrol af egenkontrol"],
                ["7.3.3", "[Vælg dato]", "Tillægskomponenter som feks.", "Godkendt", "Ingen bemærkninger", "Uafhængig kontrol af egenkontrol"],
                ["7.3.4", "[Vælg dato]", "Kvalitetsdokumentation", "Godkendt", "Ingen bemærkninger", "Uafhængig kontrol af egenkontrol"],
              ], [
                "PO S.",
                "DATO",
                "BESKRIVELSE",
                "STATUS",
                "NOTE",
                "KONTROL/ID"
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _subTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
      ),
    );
  }

  Widget _buildControlTable(List<List<String>> data, List<String> headers) {
    const blueHeader = Color(0xFF002D62);
    
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade400),
      ),
      child: Column(
        children: [
          // Header row
          Container(
            color: blueHeader,
            child: Row(
              children: headers.map((header) => _tableCell(header, bold: true, color: Colors.white)).toList(),
            ),
          ),
          // Data rows
          ...data.map((row) => Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              children: row.map((cell) => _tableCell(cell)).toList(),
            ),
          )),
        ],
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
            fontSize: 12,
            color: color ?? Colors.black,
          ),
        ),
      ),
    );
  }
} 