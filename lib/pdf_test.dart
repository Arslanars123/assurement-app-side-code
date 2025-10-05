// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:flutter_html_to_pdf/flutter_html_to_pdf.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:permission_handler/permission_handler.dart';

// class HtmlToPdfFromCode extends StatefulWidget {
//   const HtmlToPdfFromCode({super.key});

//   @override
//   State<HtmlToPdfFromCode> createState() => _HtmlToPdfFromCodeState();
// }

// class _HtmlToPdfFromCodeState extends State<HtmlToPdfFromCode> {
//   String? pdfPath;

//   @override
//   void initState() {
//     super.initState();
//     convertInlineHtmlToPdf();
//   }

//   Future<void> convertInlineHtmlToPdf() async {
//     if (Platform.isAndroid) {
//       final status = await Permission.storage.request();
//       if (!status.isGranted) return;
//     }

//     final htmlContent = '''
// <!DOCTYPE html>
// <html lang="en">
// <head>
//   <meta charset="UTF-8">
//   <meta name="viewport" content="width=device-width, initial-scale=1.0">
//   <title>Static Control Report</title>
//   <style>
//     body {
//       font-family: Arial, sans-serif;
//       margin: 40px;
//       background-color: #fff;
//     }
//     .static-header {
//       border: 2px solid #002b5c;
//       padding: 20px;
//       margin-bottom: 40px;
//     }
//     .top-section {
//       display: flex;
//       justify-content: space-between;
//       align-items: flex-start;
//     }
//     .top-section .logo {
//       display: flex;
//       flex-direction: column;
//       align-items: flex-start;
//     }
//     .top-section .logo img {
//       width: 100px;
//     }
//     .main-title {
//       margin-top: 20px;
//     }
//     .main-title h1 {
//       color: #002b5c;
//       font-size: 22px;
//       margin: 0;
//     }
//     .main-title h1 .highlight {
//       color: red;
//     }
//     .subtitle {
//       font-weight: bold;
//       font-size: 14px;
//       border-bottom: 2px solid #002b5c;
//       margin-top: 10px;
//       padding-bottom: 4px;
//     }
//     .doc-table {
//       border: 1px solid #002b5c;
//       border-collapse: collapse;
//       margin-top: 15px;
//       width: 100%;
//     }
//     .doc-table td {
//       border: 1px solid #002b5c;
//       padding: 10px;
//     }
//     .doc-table td:first-child {
//       font-weight: bold;
//       width: 100px;
//     }
//     .section-title {
//       background-color: #002b5c;
//       color: white;
//       font-weight: bold;
//       padding: 10px;
//       margin-top: 50px;
//     }
//     .blue-header {
//       background-color: #002b5c;
//       color: white;
//       font-weight: bold;
//       padding: 6px 10px;
//       margin-top: 20px;
//     }
//     .info-table {
//       width: 100%;
//       border-collapse: collapse;
//       margin-top: 10px;
//     }
//     .info-table td {
//       padding: 6px 8px;
//       border: 1px solid #ccc;
//     }
//     .info-table td:first-child {
//       font-weight: bold;
//       background-color: #f9f9f9;
//       width: 220px;
//     }
//     .signature-table {
//       width: 100%;
//       margin-top: 30px;
//       border-collapse: collapse;
//     }
//     .signature-table td {
//       padding: 12px;
//       border: 1px solid #ccc;
//     }
//     .signature-table td:first-child {
//       font-weight: bold;
//     }
//     .contents-section {
//       margin-top: 60px;
//     }
//     .contents-section h2 {
//       color: #002b5c;
//       font-size: 20px;
//       margin-bottom: 20px;
//     }
//     .contents-section ul {
//       list-style: none;
//       padding-left: 0;
//       font-size: 15px;
//     }
//     .contents-section li {
//       margin-bottom: 4px;
//     }
//   </style>
// </head>
// <body>
// <div class="contents-section">
//   <h2>Indhold</h2>
//   <ul>
//     <li>Static control report .......................................................................................... 1</li>
//     <li>1. Generally .......................................................................................................... 4</li>
//     <li>1.1 Structure of the report ........................................................................ 4</li>
//     <li>1.2 Description of the Control Work .............................................. 4</li>
//     <li>1.3 Organisation of the control work ............................................ 4</li>
//     <li>1.4 Inspectors associated with ..................................................... 4</li>
//     <li>1.5 Explanation of the use of assistant inspectors ................. 4</li>
//     <li>1.6 Essentials Deviations ............................................................. 4</li>
//     <li>2. Documentation of general controls ........................................ 5</li>
//     <li>2.1 Generally .................................................................................................... 5</li>
//     <li>2.2 Control types/levels ................................................................... 5</li>
//     <li>3. List of selected Construction and execution classes ........ 6</li>
//     <li>3.1 Construction and execution classes selected ................. 6</li>
//     <li>4. Documentation Special controls ............................................ 6</li>
//     <li>4.1 Generally .................................................................................................... 6</li>
//     <li>4.2 Special checkpoints ................................................................... 6</li>
//     <li>5. Follow-up on deviations .......................................................... 6</li>
//     <li>5.1 Handling of any deviations .................................................. 6</li>
//     <li>6. Control points selected in the control plan .................... 8</li>
//     <li>7. Control carried out by the items in the Control Plan .... 9</li>
//     <li>7.1 Verification of the execution basis from design B1 ...... 9</li>
//     <li>7.2 Verification of the basis for execution of the work B2 9</li>
//     <li>7.3 Checking documentation of materials and products B3 9</li>
//     <li>7.4 Receipt control of deliveries B4 ...................................... 10</li>
//     <li>7.5 Execution control B5 ......................................................... 11</li>
//     <li>7.6 Final check B6 ......................................................................... 11</li>
//   </ul>
// </div>
// </body>
// </html>
// ''';

//     final outputDir = await getTemporaryDirectory();

//     final pdfFile = await FlutterHtmlToPdf.convertFromHtmlContent(
//       htmlContent,
//       outputDir.path,
//       "inline_html_report",
//     );

//     setState(() {
//       pdfPath = pdfFile.path;
//     });

//     print("PDF created at: ${pdfFile.path}");
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text("Inline HTML to PDF")),
//       body: Center(
//         child: pdfPath != null
//             ? Text("PDF generated at:\n$pdfPath")
//             : const CircularProgressIndicator(),
//       ),
//     );
//   }
// }
