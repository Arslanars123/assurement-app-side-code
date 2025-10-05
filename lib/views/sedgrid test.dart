import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;



class EmailSenderScreen extends StatelessWidget {
  const EmailSenderScreen({super.key});

  Future<void> sendEmail() async {
    final url = Uri.parse('https://api.sendgrid.com/v3/mail/send');

    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Bearer SG.C_26QU3LQc-nQ8ChPw7WBwWnBl6QAq3HrwkPPGMNq31lcQBM6NaJrPbz8tpw6iAvc',
        'Content-Type': 'application/json',
      },
      body: json.encode({
        'personalizations': [
          {
            'to': [
              {'email': 'devarsulan@gmail.com'}
            ],
            'subject': 'Hello from Flutter App',
          }
        ],
        'from': {'email': 'mail@assurement.dk'}, // Use a verified sender email
        'content': [
          {
            'type': 'text/plain',
            'value': 'This is a test email sent from a Flutter app using SendGrid.',
          }
        ],
      }),
    );

    if (response.statusCode == 202) {
      print('✅ Email sent successfully!');
    } else {
      print('❌ Failed to send email: ${response.body}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("SendGrid Email Demo")),
      body: Center(
        child: ElevatedButton(
          onPressed: sendEmail,
          child: const Text('Send Email'),
        ),
      ),
    );
  }
}
