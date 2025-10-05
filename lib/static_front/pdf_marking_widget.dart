import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'models.dart';

class PDFMarkingWidget extends StatefulWidget {
  final String pdfUrl;
  final String fileName;
  final Function(File annotatedImage, int markersCount, Map<String, dynamic> markData) onSave;
  final VoidCallback onClose;

  const PDFMarkingWidget({
    super.key,
    required this.pdfUrl,
    required this.fileName,
    required this.onSave,
    required this.onClose,
  });

  @override
  State<PDFMarkingWidget> createState() => _PDFMarkingWidgetState();
}

class _PDFMarkingWidgetState extends State<PDFMarkingWidget> {
  List<Offset> markers = [];
  int markerCount = 0;
  bool isLoading = true;
  String? errorMessage;
  Map<int, List<PictureObject>> markPictures = {};
  Map<int, String> markDescriptions = {};

  @override
  void initState() {
    super.initState();
    _checkPdfUrl();
  }

  void _checkPdfUrl() async {
    try {
      final response = await http.head(Uri.parse(widget.pdfUrl));
      if (response.statusCode != 200) {
        setState(() {
          errorMessage = 'PDF not accessible (Status: ${response.statusCode})';
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Error loading PDF: $e';
        isLoading = false;
      });
    }
  }

  void _addMarker(TapDownDetails details) {
    setState(() {
      markers.add(details.localPosition);
      markerCount++;
      final markNumber = markerCount;
      markPictures[markNumber] = [];
      markDescriptions[markNumber] = '';
    });
  }

  Future<void> _addPicturesForMark(int markNumber) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: true,
      );
      if (result != null) {
        final newPictures = result.files.map((file) => PictureObject(
          file: File(file.path!),
          description: '',
          createdDate: DateTime.now().toIso8601String(),
          markNumber: markNumber,
        )).toList();
        setState(() {
          markPictures[markNumber] = [...(markPictures[markNumber] ?? []), ...newPictures];
        });
      }
    } catch (e) {
      print('Error picking images: $e');
    }
  }

  void _updateMarkDescription(int markNumber, String description) {
    setState(() {
      markDescriptions[markNumber] = description;
    });
  }

  void _removeMarkPicture(int markNumber, int pictureIndex) {
    setState(() {
      markPictures[markNumber]?.removeAt(pictureIndex);
    });
  }

  void _showMarkDetails(int markNumber) {
    final pictures = markPictures[markNumber] ?? [];
    final description = markDescriptions[markNumber] ?? '';
    final descriptionController = TextEditingController(text: description);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Mark #$markNumber Details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Description
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                onChanged: (value) => _updateMarkDescription(markNumber, value),
              ),
              const SizedBox(height: 16),
              // Pictures Section
              Row(
                children: [
                  const Text('Pictures:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: () => _addPicturesForMark(markNumber),
                    icon: const Icon(Icons.add_photo_alternate),
                    label: const Text('Add Pictures'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Pictures List
              if (pictures.isNotEmpty) ...[
                ...pictures.asMap().entries.map((entry) {
                  final index = entry.key;
                  final picture = entry.value;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (picture.file != null)
                            Image.file(
                              picture.file!,
                              height: 100,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: TextEditingController(text: picture.description),
                            decoration: const InputDecoration(
                              labelText: 'Picture Description',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (value) {
                              setState(() {
                                pictures[index] = PictureObject(
                                  file: picture.file,
                                  existingFilename: picture.existingFilename,
                                  description: value,
                                  createdDate: picture.createdDate,
                                  markNumber: picture.markNumber,
                                );
                              });
                            },
                          ),
                          TextButton(
                            onPressed: () => _removeMarkPicture(markNumber, index),
                            child: const Text('Remove'),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ] else ...[
                const Text('No pictures added yet', style: TextStyle(color: Colors.grey)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _saveMarkedImage() async {
    // Create a comprehensive data structure with all mark information
    final markData = {
      'fileName': widget.fileName,
      'markerCount': markerCount,
      'markers': markers,
      'markPictures': markPictures,
      'markDescriptions': markDescriptions,
    };

    try {
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/annotated_${widget.fileName}');
      
      // Create a simple text file with mark information
      final markInfo = StringBuffer();
      markInfo.writeln('Annotated PDF: ${widget.fileName}');
      markInfo.writeln('Total Markers: $markerCount');
      markInfo.writeln();
      
      for (int i = 1; i <= markerCount; i++) {
        final pictures = markPictures[i] ?? [];
        final description = markDescriptions[i] ?? '';
        markInfo.writeln('Mark #$i:');
        markInfo.writeln(' Description: $description');
        markInfo.writeln(' Pictures: ${pictures.length}');
        markInfo.writeln(' Position: ${markers[i-1]}');
        markInfo.writeln();
      }
      
      await file.writeAsString(markInfo.toString());
      widget.onSave(file, markerCount, markData);
    } catch (e) {
      print('Error creating annotated file: $e');
      // Fallback: create a simple placeholder file
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/annotated_${widget.fileName}');
      await file.writeAsString('Annotated PDF with $markerCount markers');
      widget.onSave(file, markerCount, markData);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: SizedBox(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.grey[800],
              child: Row(
                children: [
                  const Icon(Icons.edit, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mark PDF - ${widget.fileName}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            // PDF Viewer with markers
            Expanded(
              child: GestureDetector(
                onTapDown: _addMarker,
                child: Container(
                  color: Colors.grey[100],
                  child: Stack(
                    children: [
                      // PDF Viewer
                      if (isLoading)
                        const Center(child: CircularProgressIndicator())
                      else if (errorMessage != null)
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.error, size: 64, color: Colors.red),
                              const SizedBox(height: 16),
                              Text('Error: $errorMessage'),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: () {
                                  setState(() {
                                    isLoading = true;
                                    errorMessage = null;
                                  });
                                  _checkPdfUrl();
                                },
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          height: double.infinity,
                          child: SfPdfViewer.network(
                            widget.pdfUrl,
                            onDocumentLoaded: (details) {
                              print('PDF loaded successfully');
                            },
                            onDocumentLoadFailed: (details) {
                              setState(() {
                                errorMessage = 'Failed to load PDF: ${details.error}';
                              });
                            },
                          ),
                        ),
                      // Markers
                      ...markers.asMap().entries.map((entry) {
                        final index = entry.key;
                        final marker = entry.value;
                        final markNumber = index + 1;
                        final pictures = markPictures[markNumber] ?? [];
                        return Positioned(
                          left: marker.dx - 10,
                          top: marker.dy - 10,
                          child: GestureDetector(
                            onTap: () => _showMarkDetails(markNumber),
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: pictures.isNotEmpty ? Colors.green : Colors.red,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: Center(
                                child: Text(
                                  '$markNumber',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
            // Footer
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Text('Markers: $markerCount'),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: _saveMarkedImage,
                    child: const Text('Save'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
} 