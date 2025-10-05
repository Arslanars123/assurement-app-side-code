import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';

class SectionOneGenerallyScreen extends StatefulWidget {
  const SectionOneGenerallyScreen({super.key});

  @override
  State<SectionOneGenerallyScreen> createState() => _SectionOneGenerallyScreenState();
}

class _SectionOneGenerallyScreenState extends State<SectionOneGenerallyScreen> {
  List<Map<String, dynamic>> inspectors = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchInspectors();
  }

  Future<void> fetchInspectors() async {
    final url = Uri.parse(
        '${ApiConfig.baseUrl}/get-independent-controller?companyId=6818f8963183bce6ec70c141&projectId=6818f8ac3183bce6ec70c142');

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          inspectors = data.map((e) => e as Map<String, dynamic>).toList();
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });
    }
  }

  static const blueHeader = Color(0xFF002D62);
  static const titleStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black);
  static const sectionHeaderStyle = TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white);
  static const bodyText = TextStyle(fontSize: 14, color: Colors.black87);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Blue Section Header
              Container(
                width: double.infinity,
                color: blueHeader,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                child: const Text("1. GENERALLY", style: sectionHeaderStyle),
              ),

              const SizedBox(height: 16),
              _subTitle("1.1 Structure of the report"),
              const Text(
                "This inspection report is structured, cf. SBI Guideline 271 (3rd edition 2020), Table 15.",
                style: bodyText,
              ),

              const SizedBox(height: 16),
              _subTitle("1.2 Description of the Control Work"),
              const Text(
                "The general inspection has been carried out in accordance with DS/EN 1990 DK NA, Annex B5, DS 1140 and associated execution standards and is documented in accordance with SBI 271 and forms the basis for this inspection report.",
                style: bodyText,
              ),

              const SizedBox(height: 16),
              _subTitle("1.3 Organisation of the control work"),
              const Text(
                "The executing contractor carries out his contract for a Main or Turnkey Contractor and only submits the report for his construction section on this case.",
                style: bodyText,
              ),
              const SizedBox(height: 8),
              const Text(
                "The self-monitoring has been carried out by the individual performer or a designated person from the company on the work in question, name appears on page 2.",
                style: bodyText,
              ),
              const SizedBox(height: 8),
              const Text(
                "The independent inspection has been carried out in accordance with the requirements specified in DS/EN 1990 DK NA, Annex B5.\nThe associated inspectors will be stated below in section 1.4",
                style: bodyText,
              ),

              const SizedBox(height: 16),
              _subTitle("1.4 Inspectors associated with"),

              Container(
                width: double.infinity,
                color: Colors.grey.shade300,
                padding: const EdgeInsets.all(8),
                child: const Text(
                  "THERE ARE THE FOLLOWING INSPECTORS ON THE SPECIFIC PROJECT:",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),

              // Table Header
              Container(
                decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade400)),
                child: Row(
                  children: [
                    _tableCell("Name", bold: true),
                    _tableCell("Inspector type", bold: true),
                  ],
                ),
              ),

              // Table Data (from API)
              if (isLoading)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (inspectors.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text("No inspectors found."),
                )
              else
                ...inspectors.map((inspector) {
                  return Container(
                    decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300)),
                    child: Row(
                      children: [
                        _tableCell(inspector['name'] ?? '-'),
                        _tableCell(inspector['role'] ?? '-'),
                      ],
                    ),
                  );
                }),

              const SizedBox(height: 16),
              _subTitle("1.5 Explanation of the use of assistant inspectors"),
              const Text(
                "Where co-inspectors have been used, these are listed under section 1.4.",
                style: bodyText,
              ),
              const SizedBox(height: 8),
              const Text(
                "For practical reasons, an assistant inspector is most often used, as this is the optimal workflow in the executing company's process for independent control.",
                style: bodyText,
              ),
              const SizedBox(height: 8),
              const Text(
                "If an inspector makes use of co-inspectors, he or she follows up on the inspection carried out by co-inspectors and ensures that the inspection has been carried out sensibly by checking the documentation for the inspection and signs this as the responsible inspector.",
                style: bodyText,
              ),
              const SizedBox(height: 8),
              const Text(
                "The responsibility for the independent verification lies with the appointed independent auditor, who ensures that the overall documentation is consistent.",
                style: bodyText,
              ),

              const SizedBox(height: 16),
              _subTitle("1.6 Essentials Deviations"),
              const Text(
                "If there are deviations, these will be registered separately and be included in the contract under clause:\nA so-called deviation note will be prepared separately.",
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

  static Widget _tableCell(String text, {bool bold = false}) {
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
          ),
        ),
      ),
    );
  }
}
