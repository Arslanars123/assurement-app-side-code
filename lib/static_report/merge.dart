// // combined_pdf_screen.dart

// import 'dart:convert';
// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'package:path_provider/path_provider.dart';
// import 'package:permission_handler/permission_handler.dart';
// import 'package:flutter_html_to_pdf/flutter_html_to_pdf.dart';
// import 'package:syncfusion_flutter_pdf/pdf.dart';
// import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

// class CombinedPdfScreen extends StatefulWidget {
//   const CombinedPdfScreen({super.key});

//   @override
//   State<CombinedPdfScreen> createState() => _CombinedPdfScreenState();
// }

// class _CombinedPdfScreenState extends State<CombinedPdfScreen> {
//   String? pdfPath;
//   bool isLoading = true;

//   final String companyId = "6818f8963183bce6ec70c141";
//   final String projectId = "6818f8ac3183bce6ec70c142";
//   final String apiBaseUrl = "http://192.168.0.103:3000";

//   @override
//   void initState() {
//     super.initState();
//     generateCombinedPdf();
//   }

//   Future<void> generateCombinedPdf() async {
//     if (Platform.isAndroid) {
//       var status = await Permission.storage.request();
//       if (!status.isGranted) return;
//     }

//     try {
//       setState(() => isLoading = true);

//       final projectRes = await http.get(Uri.parse('$apiBaseUrl/get-project-detail/$projectId'));
//       final project = jsonDecode(projectRes.body);

//       final companyRes = await http.get(Uri.parse('$apiBaseUrl/get-company-detail/$companyId'));
//       final company = jsonDecode(companyRes.body);

//       final gammaRes = await http.get(Uri.parse('$apiBaseUrl/get-gammas?companyId=$companyId&projectId=$projectId'));
//       final gammas = jsonDecode(gammaRes.body);
//       final constructionClass = gammas.isNotEmpty ? gammas[0]['cc'] : 'N/A';

//       final sigRes = await http.get(Uri.parse('$apiBaseUrl/get-signatures?companyId=$companyId&projectId=$projectId'));
//       final sigs = jsonDecode(sigRes.body);

//       final s1 = sigs.isNotEmpty ? sigs[0]['signature1'] : null;
//       final s2 = sigs.isNotEmpty ? sigs[0]['signature2'] : null;
//       final s3 = sigs.isNotEmpty ? sigs[0]['signature3'] : null;

//       final tempDir = await getTemporaryDirectory();

//       final coverHtml = buildCoverHtml(company);
//       final reportHtml = buildFullReportHtml(project, company, constructionClass, s1, s2, s3);

//       final coverFile = await FlutterHtmlToPdf.convertFromHtmlContent(coverHtml, tempDir.path, "cover_page");
//       final reportFile = await FlutterHtmlToPdf.convertFromHtmlContent(reportHtml, tempDir.path, "full_report");

//       final mergedDoc = PdfDocument();
//       for (final file in [coverFile, reportFile]) {
//         final doc = PdfDocument(inputBytes: file.readAsBytesSync());
//         for (int i = 0; i < doc.pages.count; i++) {
//           mergedDoc.pages.add().graphics.drawPdfTemplate(doc.pages[i].createTemplate(), const Offset(0, 0));
//         }
//         doc.dispose();
//       }

//       final outputPath = "${tempDir.path}/combined_report.pdf";
//       final mergedFile = File(outputPath)..writeAsBytesSync(await mergedDoc.save());
//       mergedDoc.dispose();

//       setState(() {
//         pdfPath = outputPath;
//         isLoading = false;
//       });
//     } catch (e) {
//       print("Error: $e");
//       setState(() => isLoading = false);
//     }
//   }

//   String buildCoverHtml(Map<String, dynamic> company) {
//     final logoUrl = company['picture'] ?? 'https://i.ibb.co/FBnMH6L/logo-placeholder.png';
//     final name = company['name'] ?? '';
//     final address = company['address'] ?? '';
//     return '''
// <!DOCTYPE html><html><head><meta charset="UTF-8">
// <style>
//   body { font-family: Arial; color: #002b5c; margin: 0; padding: 0; }
//   .wrapper { width: 100%; height: 100vh; display: flex; align-items: center; justify-content: center; }
//   .container { border: 2px solid #002b5c; padding: 40px; width: 80%; box-sizing: border-box; }
//   .logo img { width: 120px; }
//   .top-right-text { float: right; color: red; font-size: 14px; }
//   .company-info { color: red; font-size: 14px; margin: 60px 0 40px 0; }
//   .main-title { font-size: 22px; font-weight: bold; }
//   .main-title .highlight { color: red; }
//   .subtitle { font-weight: bold; font-size: 16px; margin: 10px 0 30px 0; }
//   .doc-info { border: 2px solid #002b5c; padding: 10px; margin-top: 20px; }
//   .clear { clear: both; }
// </style></head><body>
// <div class="wrapper">
//   <div class="container">
//     <div class="logo"><img src="$logoUrl" /><p><strong>Assurement</strong><br>Report - system<br><span style="font-size: 11px;">En del af Kvalitetssikring Danmark</span></p></div>
//     <div class="top-right-text">Company Logo</div>
//     <div class="clear"></div>
//     <div class="company-info">$name<br>$address</div>
//     <div class="main-title">Static control report, <span class="highlight">$name</span></div>
//     <div class="subtitle">For those who carry out within the construction section:</div>
//     <div class="doc-info"><b>Dokument ID:</b> “B3.<span>...</span>” STATISK KONTROLRAPPORT, <span style="color: red;">Auto-generated from Flutter</span></div>
//   </div>
// </div>
// </body></html>
// ''';
//   }

//   String buildFullReportHtml(Map<String, dynamic> project, Map<String, dynamic> company, String cc, String? s1, String? s2, String? s3) {
//     String base = "$apiBaseUrl/uploads/";
//     return '''
// <!DOCTYPE html>
// <html>
// <head>
//   <meta charset="UTF-8">
//   <style>
//     body { 
//       font-family: Arial, sans-serif; 
//       margin: 30px; 
//       line-height: 1.4;
//     }
//     .header { 
//       background: #0A1E4A; 
//       color: white; 
//       padding: 15px; 
//       font-size: 24px; 
//       font-weight: bold; 
//       margin-bottom: 20px;
//     }
//     .subtitle { 
//       color: #0A1E4A; 
//       font-size: 14px; 
//       margin-bottom: 30px; 
//       font-weight: bold; 
//     }
//     .highlight { color: red; }
//     .section-title { 
//       background: #0A1E4A; 
//       color: white; 
//       padding: 10px; 
//       font-size: 18px; 
//       font-weight: bold; 
//       margin: 30px 0 15px 0;
//     }
//     table { 
//       width: 100%; 
//       border-collapse: collapse; 
//       margin-bottom: 20px;
//     }
//     th, td { 
//       border: 1px solid #0A1E4A; 
//       padding: 8px 12px; 
//       text-align: left; 
//       font-size: 13px; 
//       vertical-align: top;
//     }
//     th { 
//       background: #0A1E4A; 
//       color: white; 
//       font-weight: bold; 
//     }
//     .meta { 
//       background: #f5f5f5; 
//       font-weight: bold; 
//     }
//     .signed-section { 
//       margin-top: 40px; 
//       border-top: 2px solid #0A1E4A;
//       padding-top: 20px;
//     }
//     .signed-table {
//       width: 100%;
//       border-collapse: collapse;
//       margin-top: 15px;
//     }
//     .signed-table th {
//       background: #0A1E4A;
//       color: white;
//       padding: 10px;
//       text-align: center;
//       font-size: 12px;
//     }
//     .signed-table td {
//       border: 1px solid #ccc;
//       padding: 15px 10px;
//       text-align: center;
//       vertical-align: middle;
//       height: 80px;
//     }
//     .signature-img {
//       max-width: 120px;
//       max-height: 60px;
//       display: block;
//       margin: 0 auto;
//     }
//   </style>
// </head>
// <body>

// <div class="header">STATIC CONTROL REPORT</div>
// <div class="subtitle">For load-bearing structures, cf. DS1140 applicable to: <span class="highlight">Special text (from project setup)</span></div>

// <div class="section-title">Construction Project Information</div>
// <table>
//   <tr>
//     <th style="width: 50%;">Project Information</th>
//     <th style="width: 50%;">Company Information</th>
//   </tr>
//   <tr>
//     <td><strong>Project ID:</strong> ${project['_id']}<br>
//         <strong>Project Name:</strong> ${project['name']}<br>
//         <strong>Project Address:</strong> ${project['address']}<br>
//         <strong>Contact Person:</strong> ${project['contactPerson'] ?? '-'}<br>
//         <strong>Start Date:</strong> ${project['startDate'] ?? '[Vælg dato]'}</td>
//     <td><strong>Company Name:</strong> ${company['name']}<br>
//         <strong>Company Address:</strong> ${company['address']}<br>
//         <strong>Post/City:</strong> ${project['postCode']} / ${project['city']}<br>
//         <strong>Email:</strong> ${company['phone'] ?? '-'}<br>
//         <strong>Contact:</strong> ${company['contactPerson'] ?? '-'}</td>
//   </tr>
// </table>

// <table>
//   <tr class="meta">
//     <th>DOKUMENTTYPE</th>
//     <th>VERSION</th>
//     <th>CONSTRUCTION CLASS</th>
//   </tr>
//   <tr>
//     <td>STATIC CONTROL REPORT</td>
//     <td>1</td>
//     <td>$cc</td>
//   </tr>
// </table>

// <div class="signed-section">
//   <table class="signed-table">
//     <tr>
//       <th>PREPARED BY</th>
//       <th>SELF MONITORING</th>
//       <th>INDEPENDENT CONTROLLER</th>
//     </tr>
//     <tr>
//       <td>${s1 != null ? '<img src="$base$s1" class="signature-img" alt="Signature 1"/>' : ''}</td>
//       <td>${s2 != null ? '<img src="$base$s2" class="signature-img" alt="Signature 2"/>' : ''}</td>
//       <td>${s3 != null ? '<img src="$base$s3" class="signature-img" alt="Signature 3"/>' : ''}</td>
//     </tr>
//   </table>
// </div>

// </body>
// </html>
// ''';
//   }

//   @override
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
