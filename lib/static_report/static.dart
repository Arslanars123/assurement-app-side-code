import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';
void main() {
  runApp(const MaterialApp(
    home: StaticControlReportScreen(),
    debugShowCheckedModeBanner: false,
  ));
}

class StaticControlReportScreen extends StatefulWidget {
  const StaticControlReportScreen({super.key});

  @override
  State<StaticControlReportScreen> createState() =>
      _StaticControlReportScreenState();
}

class _StaticControlReportScreenState
    extends State<StaticControlReportScreen> {
  Map<String, dynamic> project = {};
  Map<String, dynamic> company = {};
  Map<String, dynamic> signatures = {};
  bool isLoading = true;

  final String projectId = "6818f8ac3183bce6ec70c142";
  final String baseUrl = "${ApiConfig.baseUrl}";

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchData() async {
    try {
      final projectRes =
          await http.get(Uri.parse('${ApiConfig.baseUrl}/get-project-detail/$projectId'));
      final projectData = jsonDecode(projectRes.body);

      final companyId = projectData['companyId'];
      final companyRes =
          await http.get(Uri.parse('${ApiConfig.baseUrl}/get-company-detail/$companyId'));
      final companyData = jsonDecode(companyRes.body);

      final signatureRes = await http.get(Uri.parse(
          '${ApiConfig.baseUrl}/get-signatures?companyId=$companyId&projectId=$projectId'));
      final signatureData = jsonDecode(signatureRes.body);

      setState(() {
        project = projectData;
        company = companyData;
        signatures = signatureData.isNotEmpty ? signatureData[0] : {};
        isLoading = false;
      });
    } catch (e) {
      print("Error fetching data: $e");
      setState(() => isLoading = false);
    }
  }

  Widget _signatureBlock(String title, String? imageUrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('SIGNED', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const Text('COMPANY'),
          ],
        ),
        const SizedBox(height: 8),
        const Text('[Vælg dato]'),
        if (imageUrl != null && imageUrl.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Image.network(
              "${ApiConfig.baseUrl}/uploads/$imageUrl",
              height: 80,
              fit: BoxFit.contain,
            ),
          ),
        const Divider(thickness: 1.0),
        const SizedBox(height: 20),
      ],
    );
  }

  TableRow _buildLabelRow(String left, String right) {
    return TableRow(
      children: [
        _cell(left, bold: true),
        _cell(right, bold: true),
      ],
    );
  }

  TableRow _buildValueRow(String leftValue, String rightValue) {
    return TableRow(
      children: [
        _cell(leftValue),
        _cell(rightValue),
      ],
    );
  }

  static Widget _cell(String text, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          fontSize: 14,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Static Control Report"),
        backgroundColor: const Color(0xFF002d62),
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    color: const Color(0xFF002d62),
                    padding: const EdgeInsets.all(12),
                    child: const Text(
                      'STATIC CONTROL REPORT',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'For load-bearing structures, cf. DS1140 applicable to:',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    color: const Color(0xFF002d62),
                    padding:
                        const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                    child: const Text(
                      'Construction project:',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  Table(
                    border: TableBorder.all(color: Colors.grey.shade300),
                    columnWidths: const {
                      0: FlexColumnWidth(1),
                      1: FlexColumnWidth(1),
                    },
                    children: [
                      _buildLabelRow('Project ID/ Sags nr.', 'Company Name'),
                      _buildValueRow(project['_id'] ?? '', company['name'] ?? ''),
                      _buildLabelRow('Project Name', 'Company Address'),
                      _buildValueRow(project['name'] ?? '', company['address'] ?? ''),
                      _buildLabelRow(
                          'Project Address', 'Company Post no./City.'),
                      _buildValueRow(
                          project['address'] ?? '',
                          "${company['postCode'] ?? ''} ${company['city'] ?? ''}"),
                      _buildLabelRow('Project Post No/City', 'Company CVR no.'),
                      _buildValueRow(
                          "${project['postCode'] ?? ''} ${project['city'] ?? ''}",
                          company['cvrNumber'] ?? ''),
                      _buildLabelRow(
                          'Project Contact person', 'Company email.'),
                      _buildValueRow(project['contactPerson'] ?? '',
                          company['email'] ?? ''),
                      _buildLabelRow(
                          'Project Start-up', '[Vælg dato] Company Contact'),
                      _buildValueRow(project['startDate'] ?? '',
                          company['contactPerson'] ?? ''),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Table(
                    border: TableBorder.all(color: Colors.grey),
                    columnWidths: const {
                      0: FlexColumnWidth(2),
                      1: FlexColumnWidth(1),
                      2: FlexColumnWidth(1),
                    },
                    children: const [
                      TableRow(
                        decoration: BoxDecoration(color: Color(0xFFE0E0E0)),
                        children: [
                          Padding(
                            padding: EdgeInsets.all(8.0),
                            child: Text('DOKUMENTTYPE:'),
                          ),
                          Padding(
                            padding: EdgeInsets.all(8.0),
                            child: Text('VERSION'),
                          ),
                          Padding(
                            padding: EdgeInsets.all(8.0),
                            child: Text('CONSTRUCTION CLASS'),
                          ),
                        ],
                      ),
                      TableRow(
                        children: [
                          Padding(
                            padding: EdgeInsets.all(8.0),
                            child: Text('STATIC CONTROL REPORT'),
                          ),
                          Padding(
                            padding: EdgeInsets.all(8.0),
                            child: Text('1'),
                          ),
                          Padding(
                            padding: EdgeInsets.all(8.0),
                            child: Text('KK3'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  _signatureBlock('PREPARED/APPROVED BY:', signatures['signature1']),
                  _signatureBlock('SELF-MONITORING (EK)', signatures['signature2']),
                  _signatureBlock('INDEPENDENT AUDITOR (UK)', signatures['signature3']),
                ],
              ),
            ),
    );
  }
}