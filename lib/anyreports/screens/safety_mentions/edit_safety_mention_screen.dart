import 'package:flutter/material.dart';

class EditSafetyMentionScreen extends StatelessWidget {
  final Map<String, dynamic> mention;

  const EditSafetyMentionScreen({super.key, required this.mention});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Edit Safety Mention'),
      ),
      body: Center(
        child: Text('Edit Safety Mention Screen - Coming Soon'),
      ),
    );
  }
} 