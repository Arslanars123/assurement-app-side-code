import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';

class PdfViewerScreen extends StatefulWidget {
  final String? pdfUrl;
  final String? localFilePath;
  final String title;
  final bool showDownloadButton;

  const PdfViewerScreen({
    super.key,
    this.pdfUrl,
    this.localFilePath,
    required this.title,
    this.showDownloadButton = true,
  }) : assert(pdfUrl != null || localFilePath != null);

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  bool isLoading = true;
  bool hasError = false;
  String errorMessage = '';
  String? downloadedPath;

  @override
  void initState() {
    super.initState();
    _checkPdfAvailability();
  }

  Future<void> _checkPdfAvailability() async {
    if (widget.pdfUrl != null) {
      try {
        final response = await http.head(Uri.parse(widget.pdfUrl!));
        if (response.statusCode != 200) {
          setState(() {
            isLoading = false;
            hasError = true;
            errorMessage = 'PDF not accessible (Status: ${response.statusCode})';
          });
          return;
        }
      } catch (e) {
        setState(() {
          isLoading = false;
          hasError = true;
          errorMessage = 'Network error: $e';
        });
        return;
      }
    }
    
    setState(() {
      isLoading = false;
    });
  }

  Future<void> _downloadPdf() async {
    if (widget.pdfUrl == null) return;

    try {
      setState(() => isLoading = true);

      // Get downloads directory
      final directory = await getExternalStorageDirectory();
      if (directory == null) {
        _showErrorSnackBar('Could not access storage directory');
        return;
      }

      // Create filename from URL
      final fileName = widget.pdfUrl!.split('/').last;
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);

      // Download the file
      final response = await http.get(Uri.parse(widget.pdfUrl!));
      
      if (response.statusCode == 200) {
        await file.writeAsBytes(response.bodyBytes);
        setState(() {
          downloadedPath = filePath;
          isLoading = false;
        });
        
        _showSuccessSnackBar('PDF downloaded successfully');
      } else {
        setState(() => isLoading = false);
        _showErrorSnackBar('Failed to download PDF');
      }
    } catch (e) {
      setState(() => isLoading = false);
      _showErrorSnackBar('Error downloading PDF: $e');
    }
  }

  Future<void> _openDownloadedPdf() async {
    if (downloadedPath == null) return;

    try {
      await OpenFile.open(downloadedPath!);
    } catch (e) {
      _showErrorSnackBar('Could not open file: $e');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        actions: [
          if (widget.showDownloadButton && widget.pdfUrl != null) ...[
            if (downloadedPath == null)
              IconButton(
                icon: const Icon(Icons.download),
                onPressed: isLoading ? null : _downloadPdf,
                tooltip: 'Download PDF',
              )
            else
              IconButton(
                icon: const Icon(Icons.folder_open),
                onPressed: _openDownloadedPdf,
                tooltip: 'Open Downloaded PDF',
              ),
          ],
        ],
      ),
      body: isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading PDF...'),
                ],
              ),
            )
          : hasError
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 64, color: Colors.red),
                      const SizedBox(height: 16),
                      Text(
                        'Error Loading PDF',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        errorMessage,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            isLoading = true;
                            hasError = false;
                            errorMessage = '';
                          });
                          _checkPdfAvailability();
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : widget.localFilePath != null
                  ? SfPdfViewer.file(
                      File(widget.localFilePath!),
                      canShowPaginationDialog: true,
                      canShowScrollHead: true,
                      canShowScrollStatus: true,
                    )
                  : SfPdfViewer.network(
                      widget.pdfUrl!,
                      canShowPaginationDialog: true,
                      canShowScrollHead: true,
                      canShowScrollStatus: true,
                    ),
    );
  }
} 