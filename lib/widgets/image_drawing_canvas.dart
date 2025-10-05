import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/foundation.dart';
import 'dart:typed_data';
import 'dart:io';
import 'dart:math' as math;
import 'package:google_fonts/google_fonts.dart';

class ImageDrawingCanvas extends StatefulWidget {
  final File imageFile;
  final Function(File) onSave;
  final VoidCallback? onCancel;

  const ImageDrawingCanvas({
    super.key,
    required this.imageFile,
    required this.onSave,
    this.onCancel,
  });

  @override
  State<ImageDrawingCanvas> createState() => _ImageDrawingCanvasState();
}

class _ImageDrawingCanvasState extends State<ImageDrawingCanvas> {
  List<DrawingPoint> drawingPoints = [];
  List<DrawingPoint> redoPoints = [];
  Color selectedColor = Colors.red;
  double selectedBrushSize = 3.0;
  DrawingTool selectedTool = DrawingTool.pen;
  bool isDrawing = false;
  Offset? startPoint;
  Offset? endPoint;
  String? textToAdd;
  TextEditingController textController = TextEditingController();
  Offset? textPosition;
  bool showTextInput = false;
  
  // For smooth pen drawing
  List<Offset> currentPenPoints = [];
  
  // Key for capturing the canvas
  final GlobalKey _canvasKey = GlobalKey();

  // Available colors
  final List<Color> availableColors = [
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.yellow,
    Colors.orange,
    Colors.purple,
    Colors.pink,
    Colors.black,
    Colors.white,
  ];

  // Available brush sizes
  final List<double> availableBrushSizes = [1.0, 2.0, 3.0, 5.0, 8.0, 12.0];

  @override
  void dispose() {
    textController.dispose();
    // iOS optimization: Clear memory when disposing
    drawingPoints.clear();
    redoPoints.clear();
    currentPenPoints.clear();
    super.dispose();
  }

  void _addDrawingPoint(Offset point) {
    setState(() {
      currentPenPoints.add(point);
      redoPoints.clear();
    });
  }

  void _finishPenStroke() {
    if (currentPenPoints.length > 1) {
      setState(() {
        if (selectedTool == DrawingTool.signature) {
          // For signatures, use a larger brush size for better visibility
          drawingPoints.add(DrawingPoint.pen(
            points: List.from(currentPenPoints),
            color: selectedColor,
            brushSize: selectedBrushSize * 1.5,
          ));
        } else {
          drawingPoints.add(DrawingPoint.pen(
            points: List.from(currentPenPoints),
            color: selectedColor,
            brushSize: selectedBrushSize,
          ));
        }
        currentPenPoints.clear();
      });
    }
  }

  void _addLine(Offset start, Offset end) {
    setState(() {
      drawingPoints.add(DrawingPoint.single(
        point: start,
        endPoint: end,
        color: selectedColor,
        brushSize: selectedBrushSize,
        tool: DrawingTool.line,
      ));
      redoPoints.clear();
    });
  }

  void _addArrow(Offset start, Offset end) {
    setState(() {
      drawingPoints.add(DrawingPoint.single(
        point: start,
        endPoint: end,
        color: selectedColor,
        brushSize: selectedBrushSize,
        tool: DrawingTool.arrow,
      ));
      redoPoints.clear();
    });
  }

  void _addRectangle(Offset start, Offset end) {
    setState(() {
      drawingPoints.add(DrawingPoint.single(
        point: start,
        endPoint: end,
        color: selectedColor,
        brushSize: selectedBrushSize,
        tool: DrawingTool.rectangle,
      ));
      redoPoints.clear();
    });
  }

  void _addCircle(Offset start, Offset end) {
    setState(() {
      drawingPoints.add(DrawingPoint.single(
        point: start,
        endPoint: end,
        color: selectedColor,
        brushSize: selectedBrushSize,
        tool: DrawingTool.circle,
      ));
      redoPoints.clear();
    });
  }

  void _addText(Offset position, String text) {
    setState(() {
      drawingPoints.add(DrawingPoint.single(
        point: position,
        color: selectedColor,
        brushSize: selectedBrushSize,
        tool: DrawingTool.text,
        text: text,
      ));
      redoPoints.clear();
    });
  }

  void _undo() {
    if (drawingPoints.isNotEmpty) {
      setState(() {
        redoPoints.add(drawingPoints.removeLast());
      });
    }
  }

  void _redo() {
    if (redoPoints.isNotEmpty) {
      setState(() {
        drawingPoints.add(redoPoints.removeLast());
      });
    }
  }

  void _clearAll() {
    setState(() {
      drawingPoints.clear();
      redoPoints.clear();
      currentPenPoints.clear();
    });
  }

  void _clearCurrentStroke() {
    setState(() {
      currentPenPoints.clear();
    });
  }

    Future<void> _saveDrawing() async {
    try {
      // Show loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 16),
              Text('Capturing your drawing...'),
            ],
          ),
          duration: Duration(seconds: 2),
        ),
      );

      // iOS optimization: Wait for UI to settle and reduce memory pressure
      await Future.delayed(const Duration(milliseconds: 200));

      // Take a screenshot of the entire drawing canvas
      final boundary = _canvasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: Could not capture canvas')),
        );
        return;
      }

      // iOS optimization: Use adaptive pixel ratio based on device capabilities
      final pixelRatio = _getOptimalPixelRatio();
      print('Using pixel ratio: $pixelRatio for optimal iOS performance');

      // Capture the image with optimized quality
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

      if (byteData != null) {
        // iOS optimization: Use app documents directory for better file management
        final appDir = await _getAppDocumentsDirectory();
        final fileName = 'drawn_image_${DateTime.now().millisecondsSinceEpoch}.png';
        final drawnFile = File('${appDir.path}/$fileName');
        
        await drawnFile.writeAsBytes(byteData.buffer.asUint8List());

        print('Drawing saved to: ${drawnFile.path}');
        print('File size: ${await drawnFile.length()} bytes');
        print('Drawing points count: ${drawingPoints.length}');

        // iOS optimization: Clear memory after successful save
        image.dispose();

        // Show preview of the final image
        _showImagePreview(drawnFile);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: Could not generate image data')),
        );
      }
    } catch (e) {
      print('Error in _saveDrawing: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving drawing: $e')),
      );
    }
  }

  // iOS optimization: Get optimal pixel ratio based on device
  double _getOptimalPixelRatio() {
    // iOS devices typically have high DPI, so we can use lower ratios
    // This reduces memory usage while maintaining quality
    if (MediaQuery.of(context).devicePixelRatio >= 3.0) {
      return 2.0; // High DPI device, use 2x
    } else if (MediaQuery.of(context).devicePixelRatio >= 2.0) {
      return 1.5; // Medium DPI device, use 1.5x
    } else {
      return 1.0; // Standard DPI device, use 1x
    }
  }

  // iOS optimization: Get app documents directory for better file management
  Future<Directory> _getAppDocumentsDirectory() async {
    try {
      // Try to get app documents directory first (iOS preferred)
      final appDir = await Directory.systemTemp.createTemp('drawing_');
      return appDir;
    } catch (e) {
      print('Error getting app directory: $e');
      // Fallback to system temp
      return await Directory.systemTemp.createTemp('drawing_');
    }
  }

  void _showImagePreview(File drawnImageFile) {
    print('Showing preview for file: ${drawnImageFile.path}');
    print('File exists: ${drawnImageFile.existsSync()}');
    print('File size: ${drawnImageFile.lengthSync()} bytes');
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: MediaQuery.of(context).size.width * 0.9,
            height: MediaQuery.of(context).size.height * 0.8,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.white, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Drawing Saved Successfully!',
                          style: GoogleFonts.lato(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          print('Debug: File path: ${drawnImageFile.path}');
                          print('Debug: File exists: ${drawnImageFile.existsSync()}');
                          print('Debug: File size: ${drawnImageFile.lengthSync()} bytes');
                          print('Debug: Drawing points: ${drawingPoints.length}');
                        },
                        icon: const Icon(Icons.bug_report, color: Colors.white),
                        tooltip: 'Debug Info',
                      ),
                    ],
                  ),
                ),
                
                // Image preview with drawn image
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        drawnImageFile,
                        fit: BoxFit.contain,
                        width: double.infinity,
                        height: double.infinity,
                        errorBuilder: (context, error, stackTrace) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.error,
                                  size: 48,
                                  color: Colors.red,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Error loading image: $error',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.red),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                
                // Action buttons
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pop(); // Close preview
                            Navigator.of(context).pop(); // Return to main screen
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[600],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Continue Editing'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pop(); // Close preview
                            // Call the onSave callback to return the image
                            widget.onSave(drawnImageFile);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Use This Image'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<ui.Image?> _loadImageFromFile(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      return frame.image;
    } catch (e) {
      print('Error loading image: $e');
      return null;
    }
  }

  void _drawPointOnCanvas(Canvas canvas, DrawingPoint point, Size size) {
    final paint = Paint()
      ..color = point.color
      ..strokeWidth = point.brushSize
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    switch (point.tool) {
      case DrawingTool.pen:
        // For pen tool, we need to connect points
        break;
      case DrawingTool.line:
        if (point.point != null && point.endPoint != null) {
          canvas.drawLine(point.point!, point.endPoint!, paint);
        }
        break;
      case DrawingTool.arrow:
        if (point.point != null && point.endPoint != null) {
          _drawArrow(canvas, point.point!, point.endPoint!, paint);
        }
        break;
      case DrawingTool.rectangle:
        if (point.point != null && point.endPoint != null) {
          final rect = Rect.fromPoints(point.point!, point.endPoint!);
          canvas.drawRect(rect, paint);
        }
        break;
      case DrawingTool.circle:
        if (point.point != null && point.endPoint != null) {
          final center = Offset(
            (point.point!.dx + point.endPoint!.dx) / 2,
            (point.point!.dy + point.endPoint!.dy) / 2,
          );
          final radius = (point.point! - point.endPoint!).distance / 2;
          canvas.drawCircle(center, radius, paint);
        }
        break;
              case DrawingTool.text:
          if (point.text != null && point.point != null) {
            final textPainter = TextPainter(
              text: TextSpan(
                text: point.text,
                style: TextStyle(
                  color: point.color,
                  fontSize: point.brushSize * 4,
                  fontWeight: FontWeight.bold,
                ),
              ),
              textDirection: TextDirection.ltr,
            );
            textPainter.layout();
            textPainter.paint(canvas, point.point!);
          }
          break;
        case DrawingTool.signature:
          // Handle signature tool (same as pen for now)
          if (point.points != null && point.points!.length > 1) {
            final path = Path();
            path.moveTo(point.points![0].dx, point.points![0].dy);
            for (int j = 1; j < point.points!.length; j++) {
              path.lineTo(point.points![j].dx, point.points![j].dy);
            }
            canvas.drawPath(path, paint);
          }
          break;
    }
  }

  void _drawArrow(Canvas canvas, Offset start, Offset end, Paint paint) {
    final arrowLength = 20.0;
    final arrowAngle = 0.5;
    
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final angle = math.atan2(dy, dx);
    
    final arrowPoint1 = Offset(
      end.dx - arrowLength * math.cos(angle - arrowAngle),
      end.dy - arrowLength * math.sin(angle - arrowAngle),
    );
    final arrowPoint2 = Offset(
      end.dx - arrowLength * math.cos(angle + arrowAngle),
      end.dy - arrowLength * math.sin(angle + arrowAngle),
    );
    
    canvas.drawLine(start, end, paint);
    canvas.drawLine(end, arrowPoint1, paint);
    canvas.drawLine(end, arrowPoint2, paint);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          'Draw on Image',
          style: GoogleFonts.lato(fontWeight: FontWeight.bold),
        ),
        actions: [
          // iOS optimization: Add memory info for debugging
          if (kDebugMode)
            IconButton(
              onPressed: () {
                print('Memory info - Drawing points: ${drawingPoints.length}');
                print('Current pen points: ${currentPenPoints.length}');
                print('Device pixel ratio: ${MediaQuery.of(context).devicePixelRatio}');
              },
              icon: const Icon(Icons.info_outline),
              tooltip: 'Debug Info',
            ),
          IconButton(
            onPressed: drawingPoints.isNotEmpty ? _undo : null,
            icon: const Icon(Icons.undo),
            tooltip: 'Undo',
          ),
          IconButton(
            onPressed: redoPoints.isNotEmpty ? _redo : null,
            icon: const Icon(Icons.redo),
            tooltip: 'Redo',
          ),
          IconButton(
            onPressed: _clearAll,
            icon: const Icon(Icons.clear_all),
            tooltip: 'Clear All',
          ),
        ],
      ),
      body: Column(
        children: [
          // Toolbar
          Container(
            padding: const EdgeInsets.all(8),
            color: Colors.grey[900],
            child: Row(
              children: [
                // Tool selector
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: DrawingTool.values.map((tool) {
                        final isSelected = selectedTool == tool;
                        return Container(
                          margin: const EdgeInsets.only(right: 8),
                                                           child: ElevatedButton(
                                   onPressed: () {
                                     setState(() {
                                       selectedTool = tool;
                                       // Clear current stroke when switching tools
                                       _clearCurrentStroke();
                                     });
                                   },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isSelected ? Colors.blue : Colors.grey[700],
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(_getToolIcon(tool), size: 16),
                                const SizedBox(width: 4),
                                Text(_getToolName(tool)),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Color and brush size selector
          Container(
            padding: const EdgeInsets.all(8),
            color: Colors.grey[800],
            child: Row(
              children: [
                // Color selector
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: availableColors.map((color) {
                        final isSelected = selectedColor == color;
                        return GestureDetector(
                          onTap: () => setState(() => selectedColor = color),
                          child: Container(
                            margin: const EdgeInsets.only(right: 8),
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? Colors.white : Colors.grey,
                                width: isSelected ? 3 : 1,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                
                // Brush size selector
                Container(
                  margin: const EdgeInsets.only(left: 16),
                  child: DropdownButton<double>(
                    value: selectedBrushSize,
                    dropdownColor: Colors.grey[800],
                    style: const TextStyle(color: Colors.white),
                    underline: Container(),
                    items: availableBrushSizes.map((size) {
                      return DropdownMenuItem(
                        value: size,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: size,
                              height: size,
                              decoration: BoxDecoration(
                                color: selectedColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text('${size.toInt()}'),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => selectedBrushSize = value);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          
                    // Drawing canvas
          Expanded(
            child: RepaintBoundary(
              key: _canvasKey,
              child: GestureDetector(
                onPanStart: (details) {
                  setState(() {
                    isDrawing = true;
                    startPoint = details.localPosition;
                    
                    if (selectedTool == DrawingTool.pen || selectedTool == DrawingTool.signature) {
                      _addDrawingPoint(details.localPosition);
                    }
                  });
                },
                onPanUpdate: (details) {
                  if (isDrawing) {
                    if (selectedTool == DrawingTool.pen || selectedTool == DrawingTool.signature) {
                      _addDrawingPoint(details.localPosition);
                    }
                  }
                },
                onPanEnd: (details) {
                  if (isDrawing && startPoint != null) {
                    final endPoint = details.localPosition;
                    
                    switch (selectedTool) {
                      case DrawingTool.line:
                        _addLine(startPoint!, endPoint);
                        break;
                      case DrawingTool.arrow:
                        _addArrow(startPoint!, endPoint);
                        break;
                      case DrawingTool.rectangle:
                        _addRectangle(startPoint!, endPoint);
                        break;
                      case DrawingTool.circle:
                        _addCircle(startPoint!, endPoint);
                        break;
                      case DrawingTool.text:
                        _showTextInputDialog(startPoint!);
                        break;
                      case DrawingTool.pen:
                        // Finish the pen stroke
                        _finishPenStroke();
                        break;
                      case DrawingTool.signature:
                        // Finish the signature stroke
                        _finishPenStroke();
                        break;
                    }
                    
                    setState(() {
                      isDrawing = false;
                      startPoint = null;
                    });
                  }
                },
                child: Stack(
                  children: [
                    // Background image
                    Image.file(
                      widget.imageFile,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.contain,
                    ),
                    
                    // Drawing overlay
                    CustomPaint(
                      size: Size.infinite,
                      painter: DrawingPainter(drawingPoints),
                    ),
                    
                    // Current pen stroke overlay
                    if (currentPenPoints.isNotEmpty)
                      CustomPaint(
                        size: Size.infinite,
                        painter: CurrentStrokePainter(
                          currentPenPoints,
                          selectedColor,
                          selectedBrushSize,
                        ),
                      ),
                    
                    // Text input overlay
                    if (showTextInput && textPosition != null)
                      Positioned(
                        left: textPosition!.dx,
                        top: textPosition!.dy,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: selectedColor),
                          ),
                          child: TextField(
                            controller: textController,
                            autofocus: true,
                            style: TextStyle(
                              color: selectedColor,
                              fontSize: selectedBrushSize * 4,
                              fontWeight: FontWeight.bold,
                            ),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                            onSubmitted: (text) {
                              if (text.isNotEmpty) {
                                _addText(textPosition!, text);
                              }
                              setState(() {
                                showTextInput = false;
                                textPosition = null;
                              });
                              textController.clear();
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          
          // Bottom action buttons
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey[900],
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: widget.onCancel,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[700],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _saveDrawing,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text('Save Drawing'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showTextInputDialog(Offset position) {
    setState(() {
      textPosition = position;
      showTextInput = true;
    });
  }

  IconData _getToolIcon(DrawingTool tool) {
    switch (tool) {
      case DrawingTool.pen:
        return Icons.edit;
      case DrawingTool.line:
        return Icons.remove;
      case DrawingTool.arrow:
        return Icons.arrow_forward;
      case DrawingTool.rectangle:
        return Icons.crop_square;
      case DrawingTool.circle:
        return Icons.circle_outlined;
      case DrawingTool.text:
        return Icons.text_fields;
      case DrawingTool.signature:
        return Icons.draw;
    }
  }

  String _getToolName(DrawingTool tool) {
    switch (tool) {
      case DrawingTool.pen:
        return 'Pen';
      case DrawingTool.line:
        return 'Line';
      case DrawingTool.arrow:
        return 'Arrow';
      case DrawingTool.rectangle:
        return 'Rect';
      case DrawingTool.circle:
        return 'Circle';
      case DrawingTool.text:
        return 'Text';
      case DrawingTool.signature:
        return 'Sign';
    }
  }
}

class DrawingPoint {
  final Offset? point;
  final List<Offset>? points;
  final Offset? endPoint;
  final Color color;
  final double brushSize;
  final DrawingTool tool;
  final String? text;

  DrawingPoint({
    this.point,
    this.points,
    this.endPoint,
    required this.color,
    required this.brushSize,
    required this.tool,
    this.text,
  });

  // Constructor for pen tool with multiple points
  DrawingPoint.pen({
    required this.points,
    required this.color,
    required this.brushSize,
  }) : point = null,
       endPoint = null,
       tool = DrawingTool.pen,
       text = null;

  // Constructor for other tools with single point
  DrawingPoint.single({
    required this.point,
    this.endPoint,
    required this.color,
    required this.brushSize,
    required this.tool,
    this.text,
  }) : points = null;
}

enum DrawingTool {
  pen,
  line,
  arrow,
  rectangle,
  circle,
  text,
  signature,
}

class DrawingPainter extends CustomPainter {
  final List<DrawingPoint> drawingPoints;

  DrawingPainter(this.drawingPoints);

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < drawingPoints.length; i++) {
      final point = drawingPoints[i];
      final paint = Paint()
        ..color = point.color
        ..strokeWidth = point.brushSize
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      switch (point.tool) {
        case DrawingTool.pen:
          // Draw smooth pen strokes with multiple points
          if (point.points != null && point.points!.length > 1) {
            final path = Path();
            path.moveTo(point.points![0].dx, point.points![0].dy);
            for (int j = 1; j < point.points!.length; j++) {
              path.lineTo(point.points![j].dx, point.points![j].dy);
            }
            canvas.drawPath(path, paint);
          }
          break;
        case DrawingTool.line:
          if (point.point != null && point.endPoint != null) {
            canvas.drawLine(point.point!, point.endPoint!, paint);
          }
          break;
        case DrawingTool.arrow:
          if (point.point != null && point.endPoint != null) {
            _drawArrow(canvas, point.point!, point.endPoint!, paint);
          }
          break;
        case DrawingTool.rectangle:
          if (point.point != null && point.endPoint != null) {
            final rect = Rect.fromPoints(point.point!, point.endPoint!);
            canvas.drawRect(rect, paint);
          }
          break;
        case DrawingTool.circle:
          if (point.point != null && point.endPoint != null) {
            final center = Offset(
              (point.point!.dx + point.endPoint!.dx) / 2,
              (point.point!.dy + point.endPoint!.dy) / 2,
            );
            final radius = (point.point! - point.endPoint!).distance / 2;
            canvas.drawCircle(center, radius, paint);
          }
          break;
        case DrawingTool.text:
          if (point.text != null && point.point != null) {
            final textPainter = TextPainter(
              text: TextSpan(
                text: point.text,
                style: TextStyle(
                  color: point.color,
                  fontSize: point.brushSize * 4,
                  fontWeight: FontWeight.bold,
                ),
              ),
              textDirection: TextDirection.ltr,
            );
            textPainter.layout();
            textPainter.paint(canvas, point.point!);
          }
          break;
        case DrawingTool.signature:
          // Handle signature tool (same as pen for now)
          if (point.points != null && point.points!.length > 1) {
            final path = Path();
            path.moveTo(point.points![0].dx, point.points![0].dy);
            for (int j = 1; j < point.points!.length; j++) {
              path.lineTo(point.points![j].dx, point.points![j].dy);
            }
            canvas.drawPath(path, paint);
          }
          break;
      }
    }
  }

  void _drawArrow(Canvas canvas, Offset start, Offset end, Paint paint) {
    final arrowLength = 20.0;
    final arrowAngle = 0.5;
    
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final angle = math.atan2(dy, dx);
    
    final arrowPoint1 = Offset(
      end.dx - arrowLength * math.cos(angle - arrowAngle),
      end.dy - arrowLength * math.sin(angle - arrowAngle),
    );
    final arrowPoint2 = Offset(
      end.dx - arrowLength * math.cos(angle + arrowAngle),
      end.dy - arrowLength * math.sin(angle + arrowAngle),
    );
    
    canvas.drawLine(start, end, paint);
    canvas.drawLine(end, arrowPoint1, paint);
    canvas.drawLine(end, arrowPoint2, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class CurrentStrokePainter extends CustomPainter {
  final List<Offset> points;
  final Color color;
  final double brushSize;

  CurrentStrokePainter(this.points, this.color, this.brushSize);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = brushSize
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.moveTo(points[0].dx, points[0].dy);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class DrawnImagePainter extends CustomPainter {
  final ui.Image image;

  DrawnImagePainter(this.image);

  @override
  void paint(Canvas canvas, Size size) {
    // Calculate the scale to fit the image within the available space
    final imageAspectRatio = image.width / image.height;
    final canvasAspectRatio = size.width / size.height;
    
    double scale;
    Offset offset;
    
    if (imageAspectRatio > canvasAspectRatio) {
      // Image is wider than canvas, fit to width
      scale = size.width / image.width;
      offset = Offset(0, (size.height - image.height * scale) / 2);
    } else {
      // Image is taller than canvas, fit to height
      scale = size.height / image.height;
      offset = Offset((size.width - image.width * scale) / 2, 0);
    }
    
    // Apply transformation
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.scale(scale);
    
    // Draw the image
    canvas.drawImage(image, Offset.zero, Paint());
    
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
} 