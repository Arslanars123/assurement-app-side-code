// import 'dart:convert';
// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'package:path_provider/path_provider.dart';
// import 'package:permission_handler/permission_handler.dart';
// import 'package:flutter_html_to_pdf/flutter_html_to_pdf.dart';
// import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

// class FullReportPdfScreen extends StatefulWidget {
//   const FullReportPdfScreen({super.key});

//   @override
//   State<FullReportPdfScreen> createState() => _FullReportPdfScreenState();
// }

// class _FullReportPdfScreenState extends State<FullReportPdfScreen> {
//   String? pdfPath;
//   bool isLoading = true;

//   final String projectId = "6818f8ac3183bce6ec70c142";
//   final String baseUrl = "http://192.168.0.103:3000";

//   @override
//   void initState() {
//     super.initState();
//     generatePdf();
//   }

//   Future<void> generatePdf() async {
//     if (Platform.isAndroid) {
//       var status = await Permission.storage.request();
//       if (!status.isGranted) return;
//     }

//     try {
//       final projectRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-project-detail/$projectId'));
//       final project = jsonDecode(projectRes.body);

//       final companyId = project['companyId'];
//       final companyRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-company-detail/$companyId'));
//       final company = jsonDecode(companyRes.body);

//       final sigRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-signatures?companyId=$companyId&projectId=$projectId'));
//       final sigs = jsonDecode(sigRes.body);

//       final s1 = sigs.isNotEmpty ? sigs[0]['signature1'] : null;
//       final s2 = sigs.isNotEmpty ? sigs[0]['signature2'] : null;
//       final s3 = sigs.isNotEmpty ? sigs[0]['signature3'] : null;

//       final htmlContent = buildHtml(project, company, s1, s2, s3);
//       final outputDir = await getTemporaryDirectory();

//       final pdfFile = await FlutterHtmlToPdf.convertFromHtmlContent(
//         htmlContent,
//         outputDir.path,
//         "static_report_page",
//       );

//       setState(() {
//         pdfPath = pdfFile.path;
//         isLoading = false;
//       });
//     } catch (e) {
//       print("PDF Generation Error: $e");
//       setState(() => isLoading = false);
//     }
//   }
// String buildHtml(Map<String, dynamic> project, Map<String, dynamic> company, String? s1, String? s2, String? s3) {
//   final String base = "${ApiConfig.baseUrl}/uploads/";
//   return '''
// <!DOCTYPE html>
// <html lang="en">
// <head>
//   <meta charset="UTF-8" />
//   <title>Static Control Report</title>
//   <style>
//     body {
//       font-family: Arial, sans-serif;
//       margin: 40px;
//       background: #ffffff;
//       color: #000000;
//     }
//     .title-bar {
//       background-color: #002d62;
//       color: white;
//       padding: 12px;
//       font-size: 24px;
//       font-weight: bold;
//     }
//     .subtitle {
//       margin-top: 8px;
//       color: #666666;
//       font-size: 14px;
//     }
//     .section-header {
//       background-color: #002d62;
//       color: white;
//       font-size: 18px;
//       font-weight: bold;
//       padding: 10px;
//       margin-top: 30px;
//     }
//     table {
//       width: 100%;
//       border-collapse: collapse;
//       margin-top: 0;
//     }
//     th, td {
//       border: 1px solid #ccc;
//       padding: 10px;
//       vertical-align: top;
//     }
//     th {
//       background-color: #eeeeee;
//     }
//     .bold {
//       font-weight: bold;
//     }
//     .signature-block {
//       margin-top: 40px;
//     }
//     .signature-title {
//       font-weight: bold;
//       margin-bottom: 8px;
//     }
//     .signature-line {
//       border-top: 1px solid #ccc;
//       margin-top: 10px;
//       margin-bottom: 30px;
//     }
//     .label-cell {
//       font-weight: bold;
//       background-color: #f9f9f9;
//     }
//     .signature-img {
//       max-height: 60px;
//     }
//   </style>
// </head>
// <body>

//   <div class="title-bar">STATIC CONTROL REPORT</div>
//   <div class="subtitle">For load-bearing structures, cf. DS1140 applicable to:</div>
//   <div class="section-header">Construction project:</div>

//   <table>
//     <tr><td class="label-cell">Project ID/ Sags nr.</td><td class="label-cell">Company Name</td></tr>
//     <tr><td>${project['_id'] ?? ''}</td><td>${company['name'] ?? ''}</td></tr>

//     <tr><td class="label-cell">Project Name</td><td class="label-cell">Company Address</td></tr>
//     <tr><td>${project['name'] ?? ''}</td><td>${company['address'] ?? ''}</td></tr>

//     <tr><td class="label-cell">Project Address</td><td class="label-cell">Company Post no./City.</td></tr>
//     <tr><td>${project['address'] ?? ''}</td><td>${company['postCode'] ?? ''} ${company['city'] ?? ''}</td></tr>

//     <tr><td class="label-cell">Project Post No/City</td><td class="label-cell">Company CVR no.</td></tr>
//     <tr><td>${project['postCode'] ?? ''} ${project['city'] ?? ''}</td><td>${company['cvrNumber'] ?? ''}</td></tr>

//     <tr><td class="label-cell">Project Contact person</td><td class="label-cell">Company email.</td></tr>
//     <tr><td>${project['contactPerson'] ?? ''}</td><td>${company['email'] ?? ''}</td></tr>

//     <tr><td class="label-cell">Project Start-up</td><td class="label-cell">[Vælg dato] Company Contact</td></tr>
//     <tr><td>${project['startDate'] ?? ''}</td><td>${company['contactPerson'] ?? ''}</td></tr>
//   </table>

//   <table style="margin-top: 30px;">
//     <tr><th>DOKUMENTTYPE:</th><th>VERSION</th><th>CONSTRUCTION CLASS</th></tr>
//     <tr><td>STATIC CONTROL REPORT</td><td>1</td><td>KK3</td></tr>
//   </table>

//   <div class="signature-block">
//     <div class="signature-title">SIGNED</div>
//     <div><strong>PREPARED/APPROVED BY:</strong> COMPANY</div>
//     <div>[Vælg dato]</div>
//     ${s1 != null ? '<img class="signature-img" src="$base$s1" />' : ''}
//     <div class="signature-line"></div>
//   </div>

//   <div class="signature-block">
//     <div class="signature-title">SIGNED</div>
//     <div><strong>SELF-MONITORING (EK)</strong> COMPANY</div>
//     <div>[Vælg dato]</div>
//     ${s2 != null ? '<img class="signature-img" src="$base$s2" />' : ''}
//     <div class="signature-line"></div>
//   </div>

//   <div class="signature-block">
//     <div class="signature-title">SIGNED</div>
//     <div><strong>INDEPENDENT AUDITOR (UK)</strong> COMPANY</div>
//     <div>[Vælg dato]</div>
//     ${s3 != null ? '<img class="signature-img" src="$base$s3" />' : ''}
//     <div class="signature-line"></div>
//   </div>

// </body>
// </html>
// ''';
// }
// @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Static Report PDF"),
//         backgroundColor: Colors.blue[900],
//         foregroundColor: Colors.white,
//       ),
//       body: Center(
//         child: isLoading
//             ? const CircularProgressIndicator()
//             : pdfPath != null
//                 ? SfPdfViewer.file(File(pdfPath!))
//                 : const Text("Failed to generate PDF"),
//       ),
//     );
//   }
// }
