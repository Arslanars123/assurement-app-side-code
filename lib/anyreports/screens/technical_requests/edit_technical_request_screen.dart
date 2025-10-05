import 'package:flutter/material.dart';

class EditTechnicalRequestScreen extends StatelessWidget {
  final Map<String, dynamic> request;

  const EditTechnicalRequestScreen({super.key, required this.request});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Edit Technical Request'),
      ),
      body: Center(
        child: Text('Edit Technical Request Screen - Coming Soon'),
      ),
    );
  }
} 