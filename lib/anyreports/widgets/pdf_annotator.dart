import 'package:flutter/material.dart';

class PdfAnnotator extends StatefulWidget {
  final String? pdfUrl;
  final Function(List<Map<String, dynamic>>) onAnnotationsSaved;
  final int markerCount;

  const PdfAnnotator({
    super.key,
    this.pdfUrl,
    required this.onAnnotationsSaved,
    this.markerCount = 0,
  });

  @override
  State<PdfAnnotator> createState() => _PdfAnnotatorState();
}

class _PdfAnnotatorState extends State<PdfAnnotator> {
  List<Map<String, dynamic>> annotations = [];
  int currentMarkerCount = 0;

  @override
  void initState() {
    super.initState();
    currentMarkerCount = widget.markerCount;
  }

  void _addAnnotation(double x, double y) {
    setState(() {
      currentMarkerCount++;
      annotations.add({
        'id': currentMarkerCount,
        'x': x,
        'y': y,
        'type': 'mark',
        'description': '',
      });
    });
  }

  void _updateAnnotationDescription(int id, String description) {
    setState(() {
      final index = annotations.indexWhere((a) => a['id'] == id);
      if (index != -1) {
        annotations[index]['description'] = description;
      }
    });
  }

  void _removeAnnotation(int id) {
    setState(() {
      annotations.removeWhere((a) => a['id'] == id);
    });
  }

  void _saveAnnotations() {
    widget.onAnnotationsSaved(annotations);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF Annotator'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveAnnotations,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.blue),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Stack(
                children: [
                  // PDF Placeholder
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.picture_as_pdf,
                          size: 64,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'PDF Document',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tap to add annotations',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Annotations
                  ...annotations.map((annotation) => Positioned(
                    left: annotation['x'],
                    top: annotation['y'],
                    child: GestureDetector(
                      onTap: () => _showAnnotationDialog(annotation),
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Center(
                          child: Text(
                            '${annotation['id']}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  )),
                  // Gesture detector for adding new annotations
                  GestureDetector(
                    onTapUp: (details) {
                      final RenderBox renderBox = context.findRenderObject() as RenderBox;
                      final localPosition = renderBox.globalToLocal(details.globalPosition);
                      _addAnnotation(localPosition.dx, localPosition.dy);
                    },
                    child: Container(
                      color: Colors.transparent,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Annotation list
          if (annotations.isNotEmpty)
            Container(
              height: 200,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                border: Border(
                  top: BorderSide(color: Colors.grey.withOpacity(0.2)),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Annotations (${annotations.length})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      itemCount: annotations.length,
                      itemBuilder: (context, index) {
                        final annotation = annotations[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.red,
                              child: Text(
                                '${annotation['id']}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(
                              annotation['description'].isEmpty
                                  ? 'No description'
                                  : annotation['description'],
                              style: TextStyle(
                                color: annotation['description'].isEmpty
                                    ? Colors.grey
                                    : Colors.black87,
                              ),
                            ),
                            subtitle: Text(
                              'Position: (${annotation['x'].toStringAsFixed(0)}, ${annotation['y'].toStringAsFixed(0)})',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _removeAnnotation(annotation['id']),
                            ),
                            onTap: () => _showAnnotationDialog(annotation),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showAnnotationDialog(Map<String, dynamic> annotation) {
    final controller = TextEditingController(text: annotation['description']);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Annotation ${annotation['id']}'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Description',
            hintText: 'Enter annotation description',
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              _updateAnnotationDescription(annotation['id'], controller.text);
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
} 