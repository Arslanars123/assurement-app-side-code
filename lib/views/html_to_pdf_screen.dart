// import 'dart:convert';
// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'package:flutter_html_to_pdf/flutter_html_to_pdf.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:permission_handler/permission_handler.dart';
// import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

// class HtmlCoverPageToPdfScreen extends StatefulWidget {
//   const HtmlCoverPageToPdfScreen({super.key});

//   @override
//   State<HtmlCoverPageToPdfScreen> createState() => _HtmlCoverPageToPdfScreenState();
// }

// class _HtmlCoverPageToPdfScreenState extends State<HtmlCoverPageToPdfScreen> {
//   String? pdfPath;
//   bool isGenerating = false;

//   final String companyId = "6818f8963183bce6ec70c141";
//   final String apiBaseUrl = "http://192.168.0.103:3000"; // Change this to your base URL

//   @override
//   void initState() {
//     super.initState();
//     generatePdf();
//   }

//   Future<void> generatePdf() async {
//     if (Platform.isAndroid) {
//       final status = await Permission.storage.request();
//       if (!status.isGranted) return;
//     }

//     setState(() {
//       isGenerating = true;
//     });

//     try {
//       final res = await http.get(Uri.parse('$apiBaseUrl/get-company-detail/$companyId'));
//       if (res.statusCode != 200) throw Exception("Company not found");

//       final data = jsonDecode(res.body);

//       final companyName = data['name'] ?? 'Unknown Company';
//       final address = data['address'] ?? '';
//       final logoUrl = data['picture'] ?? 'https://i.ibb.co/FBnMH6L/logo-placeholder.png';

//       final htmlContent = '''
// <!DOCTYPE html>
// <html lang="en">
// <head>
//   <meta charset="UTF-8" />
//   <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
//   <title>Static Control Report Cover</title>
//   <style>
//     body {
//       font-family: Arial, sans-serif;
//       margin: 60px;
//       color: #002b5c;
//     }
//     .container {
//       border: 2px solid #002b5c;
//       padding: 30px;
//       position: relative;
//     }
//     .logo {
//       float: left;
//     }
//     .logo img {
//       width: 100px;
//     }
//     .top-right-text {
//       float: right;
//       color: red;
//       font-size: 14px;
//     }
//     .clear {
//       clear: both;
//     }
//     .company-info {
//       color: red;
//       font-size: 14px;
//       margin: 100px 0 40px 0;
//     }
//     .main-title {
//       font-size: 22px;
//       font-weight: bold;
//     }
//     .main-title .highlight {
//       color: red;
//     }
//     .subtitle {
//       font-weight: bold;
//       font-size: 16px;
//       margin: 10px 0 30px 0;
//     }
//     .doc-info {
//       border: 2px solid #002b5c;
//       padding: 10px;
//       margin-top: 20px;
//     }
//     .doc-info span {
//       font-weight: bold;
//     }
//     .doc-info .doc-id {
//       color: black;
//     }
//     .doc-info .doc-extra {
//       color: red;
//     }
//   </style>
// </head>
// <body>
//   <div class="container">
//     <div class="logo">
//       <img src="$logoUrl" alt="Logo" />
//       <p style="font-size: 13px; margin: 0;"><strong>Assurement</strong><br>Report - system<br><span style="font-size: 11px;">En del af Kvalitetssikring Danmark</span></p>
//     </div>

//     <div class="top-right-text">Company Logo</div>

//     <div class="clear"></div>

//     <div class="company-info">
//       $companyName<br>$address
//     </div>

//     <div class="main-title">
//       Static control report, <span class="highlight">$companyName</span>
//     </div>

//     <div class="subtitle">
//       For those who carry out within the construction section:
//     </div>

//     <div class="doc-info">
//       <span>Dokument ID.</span> “B3.<span class="doc-id">x.x.x.</span>” STATISK KONTROLRAPPORT,
//       <span class="doc-extra">Auto-generated from Flutter</span>
//     </div>
//   </div>
// </body>
// </html>
// ''';

//       final outputDir = await getTemporaryDirectory();
//       final pdfFile = await FlutterHtmlToPdf.convertFromHtmlContent(
//         htmlContent,
//         outputDir.path,
//         "cover_page_report",
//       );

//       setState(() {
//         pdfPath = pdfFile.path;
//         isGenerating = false;
//       });
//     } catch (e) {
//       print("Error: $e");
//       setState(() {
//         isGenerating = false;
//       });
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Company Cover Page PDF"),
//         backgroundColor: Colors.purple,
//         foregroundColor: Colors.white,
//       ),
//       body: Center(
//         child: isGenerating
//             ? const Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   CircularProgressIndicator(),
//                   SizedBox(height: 16),
//                   Text('Generating PDF...'),
//                 ],
//               )
//             : pdfPath != null
//                 ? Column(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       const Icon(Icons.check_circle, color: Colors.green, size: 64),
//                       const SizedBox(height: 16),
//                       const Text('PDF Generated Successfully!'),
//                       const SizedBox(height: 8),
//                       Text(pdfPath ?? '', textAlign: TextAlign.center),
//                       const SizedBox(height: 24),
//                       ElevatedButton.icon(
//                         onPressed: () {
//                           Navigator.push(
//                             context,
//                             MaterialPageRoute(
//                               builder: (_) => Scaffold(
//                                 appBar: AppBar(title: const Text("PDF Preview")),
//                                 body: SfPdfViewer.file(File(pdfPath!)),
//                               ),
//                             ),
//                           );
//                         },
//                         icon: const Icon(Icons.visibility),
//                         label: const Text('View PDF'),
//                       ),
//                     ],
//                   )
//                 : const Text("Failed to generate PDF"),
//       ),
//     );
//   }
// }
