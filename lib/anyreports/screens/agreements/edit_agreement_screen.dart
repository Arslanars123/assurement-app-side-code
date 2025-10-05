import 'package:flutter/material.dart';

class EditAgreementScreen extends StatelessWidget {
  final Map<String, dynamic> agreement;

  const EditAgreementScreen({super.key, required this.agreement});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Edit Agreement'),
      ),
      body: Center(
        child: Text('Edit Agreement Screen - Coming Soon'),
      ),
    );
  }
} 