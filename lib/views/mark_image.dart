import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class CanvasMarkerViewer extends StatefulWidget {
  const CanvasMarkerViewer({super.key});

  @override
  State<CanvasMarkerViewer> createState() => _CanvasMarkerViewerState();
}

class _CanvasMarkerViewerState extends State<CanvasMarkerViewer> {
  final GlobalKey _paintKey = GlobalKey();
  List<Offset> markerPoints = [];
  ui.Image? backgroundImage;

  final String imageUrl =
      "https://plus.unsplash.com/premium_photo-1664474619075-644dd191935f?fm=jpg&q=60&w=3000&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxzZWFyY2h8MXx8aW1hZ2V8ZW58MHx8MHx8fDA%3D";

  double scaleFactor = 1.0;

  @override
  void initState() {
    super.initState();
    _loadNetworkImage();
  }

  Future<void> _loadNetworkImage() async {
    final response = await http.get(Uri.parse(imageUrl));
    final bytes = response.bodyBytes;
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    setState(() {
      backgroundImage = frame.image;
    });
  }

  void _onTapDown(TapDownDetails details) {
    final RenderBox box =
        _paintKey.currentContext!.findRenderObject() as RenderBox;
    final localPosition = box.globalToLocal(details.globalPosition);

    // Map tap position to image coordinates
    final adjusted = Offset(localPosition.dx / scaleFactor, localPosition.dy / scaleFactor);

    setState(() {
      markerPoints.add(adjusted);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Mark on Image")),
      body: backgroundImage == null
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(
              builder: (context, constraints) {
                // Scale image to screen width
                final screenWidth = constraints.maxWidth;
                scaleFactor = screenWidth / backgroundImage!.width;

                final displayHeight = backgroundImage!.height * scaleFactor;

                return GestureDetector(
                  onTapDown: _onTapDown,
                  child: Center(
                    child: RepaintBoundary(
                      key: _paintKey,
                      child: CustomPaint(
                        size: Size(screenWidth, displayHeight),
                        painter: MarkerPainter(
                          image: backgroundImage!,
                          points: markerPoints,
                          scale: scaleFactor,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class MarkerPainter extends CustomPainter {
  final ui.Image image;
  final List<Offset> points;
  final double scale;

  MarkerPainter({
    required this.image,
    required this.points,
    required this.scale,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();

    // Draw image scaled
    final src = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    final dst = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawImageRect(image, src, dst, paint);

    // Draw markers
    final markerPaint = Paint()..color = Colors.red;
    final textStyle = const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold);

    for (int i = 0; i < points.length; i++) {
      final point = points[i] * scale; // Scale back to screen size

      canvas.drawCircle(point, 14, markerPaint);

      final span = TextSpan(text: '${i + 1}', style: textStyle);
      final tp = TextPainter(text: span, textDirection: TextDirection.ltr);
      tp.layout();
      tp.paint(canvas, point - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant MarkerPainter oldDelegate) => true;
}
