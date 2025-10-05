import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';
class ControlPointsInPlanScreen extends StatefulWidget {
  const ControlPointsInPlanScreen({super.key});

  @override
  State<ControlPointsInPlanScreen> createState() => _ControlPointsInPlanScreenState();
}

class _ControlPointsInPlanScreenState extends State<ControlPointsInPlanScreen> {
  final String baseUrl = '${ApiConfig.baseUrl}/uploads';
  final String apiUrl =
      '${ApiConfig.baseUrl}/get-draws?companyId=6818f8963183bce6ec70c141&projectId=6818f8ac3183bce6ec70c142';

  List<Map<String, dynamic>> mainDrawings = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchDrawings();
  }

  Future<void> fetchDrawings() async {
    try {
      final response = await http.get(Uri.parse(apiUrl));
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        final List<Map<String, dynamic>> extracted = [];

        for (var entry in data) {
          final List drawings = entry['mainDrawings'];
          for (var drawing in drawings) {
            extracted.add({
              'original': drawing['original'],
              'stored': drawing['stored'],
            });
          }
        }

        setState(() {
          mainDrawings = extracted;
          isLoading = false;
        });
      } else {
        throw Exception('Failed to load drawings');
      }
    } catch (e) {
      print('Error: $e');
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const headerStyle = TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 16,
      color: Colors.white,
    );
    const labelStyle = TextStyle(fontSize: 14, fontWeight: FontWeight.w500);
    const noteStyle = TextStyle(fontSize: 13, color: Colors.black87);

    return Scaffold(
      backgroundColor: Colors.white,
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Blue header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    color: const Color(0xFF002D62),
                    child: const Text(
                      '6. CONTROL POINTS SELECTED IN THE CONTROL PLAN',
                      style: headerStyle,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text("DRAWINGS USED:", style: labelStyle),
                  const SizedBox(height: 16),

                  // Render each main drawing
                  for (int i = 0; i < mainDrawings.length; i++) ...[
                    Text(
                      "Main Drawing ${i + 1}:  filename: ${mainDrawings[i]['original']}",
                      style: labelStyle,
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 180,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.black54),
                      ),
                      child: Image.network(
                        '${ApiConfig.baseUrl}/${mainDrawings[i]['stored']}',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Center(child: Text("Failed to load image"));
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  const Text(
                    "Above there are points ● indicated where the executor has carried out checks in accordance with the control plan.",
                    style: noteStyle,
                  ),
                ],
              ),
            ),
    );
  }
}
