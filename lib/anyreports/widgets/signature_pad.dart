import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'dart:ui' as ui;

class SignaturePad extends StatefulWidget {
  final double width;
  final double height;
  final Color backgroundColor;
  final Color strokeColor;
  final double strokeWidth;

  const SignaturePad({
    super.key,
    required this.width,
    required this.height,
    this.backgroundColor = Colors.white,
    this.strokeColor = Colors.black,
    this.strokeWidth = 2.0,
  });

  @override
  State<SignaturePad> createState() => SignaturePadState();
}

class SignaturePadState extends State<SignaturePad> {
  List<Offset> _points = [];
  bool _isDrawing = false;

  void clear() {
    setState(() {
      _points.clear();
      _isDrawing = false;
    });
  }

  bool get hasSignature => _points.isNotEmpty;

  Future<Uint8List?> getSignatureImage() async {
    if (_points.isEmpty) return null;
    
    try {
      // Use fixed dimensions to avoid NaN/Infinity issues
      const int imageWidth = 300;
      const int imageHeight = 150;
      
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final size = Size(imageWidth.toDouble(), imageHeight.toDouble());
      
      // Draw background
      final backgroundPaint = Paint()..color = widget.backgroundColor;
      canvas.drawRect(Offset.zero & size, backgroundPaint);
      
      // Draw signature - scale points to fit the image
      if (_points.isNotEmpty) {
        final paint = Paint()
          ..color = widget.strokeColor
          ..strokeWidth = widget.strokeWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke;

        final path = Path();
        
        // Scale points to fit the image dimensions
        final scaleX = imageWidth / widget.width;
        final scaleY = imageHeight / widget.height;
        
        final firstPoint = _points.first;
        final scaledFirstX = (firstPoint.dx * scaleX).clamp(0.0, imageWidth.toDouble());
        final scaledFirstY = (firstPoint.dy * scaleY).clamp(0.0, imageHeight.toDouble());
        path.moveTo(scaledFirstX, scaledFirstY);
        
        for (int i = 1; i < _points.length; i++) {
          final point = _points[i];
          final scaledX = (point.dx * scaleX).clamp(0.0, imageWidth.toDouble());
          final scaledY = (point.dy * scaleY).clamp(0.0, imageHeight.toDouble());
          path.lineTo(scaledX, scaledY);
        }
        
        canvas.drawPath(path, paint);
      }
      
      final picture = recorder.endRecording();
      final image = await picture.toImage(imageWidth, imageHeight);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      
      return byteData?.buffer.asUint8List();
    } catch (e) {
      print('Error generating signature image: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (details) {
        setState(() {
          _isDrawing = true;
          _points.add(details.localPosition);
        });
      },
      onPanUpdate: (details) {
        if (_isDrawing) {
          setState(() {
            _points.add(details.localPosition);
          });
        }
      },
      onPanEnd: (details) {
        setState(() {
          _isDrawing = false;
        });
      },
      onTapDown: (details) {
        // Handle single tap to start drawing
        setState(() {
          _isDrawing = true;
          _points.add(details.localPosition);
        });
      },
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Stack(
          children: [
            CustomPaint(
              painter: SignaturePainter(
                points: _points,
                strokeColor: widget.strokeColor,
                strokeWidth: widget.strokeWidth,
              ),
            ),
            if (_points.isEmpty)
              Center(
                child: Text(
                  'Draw your signature here',
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 16,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class SignaturePainter extends CustomPainter {
  final List<Offset> points;
  final Color strokeColor;
  final double strokeWidth;

  SignaturePainter({
    required this.points,
    required this.strokeColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final paint = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    
    if (points.isNotEmpty) {
      path.moveTo(points.first.dx, points.first.dy);
      
      for (int i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(SignaturePainter oldDelegate) {
    return oldDelegate.points.length != points.length ||
           oldDelegate.points != points ||
           oldDelegate.strokeColor != strokeColor ||
           oldDelegate.strokeWidth != strokeWidth;
  }
} 