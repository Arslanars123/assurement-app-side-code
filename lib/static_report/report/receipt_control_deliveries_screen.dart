import 'package:flutter/material.dart';

class ReceiptControlDeliveriesScreen extends StatelessWidget {
  const ReceiptControlDeliveriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const blueHeader = Color(0xFF002D62);
    const orangeColor = Color(0xFFFF6B35);
    const bodyText = TextStyle(fontSize: 14, color: Colors.black87);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Receipt Control of Deliveries"),
        backgroundColor: blueHeader,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Section
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      "8.1 Receipt control of deliveries",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Column(
                        children: [
                          Text(
                            "DS groupe",
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            "B4",
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),
              // Main Control Section
              Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "REGISTRATION DATE/ REGISTRATION- ID",
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green[100],
                            border: Border.all(color: Colors.green),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            "[Vælg dato]",
                            style: TextStyle(fontSize: 14),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "7.4.",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.purple),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '"Main drawing (1 or 2)"',
                          style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.brown[100],
                            border: Border.all(color: Colors.brown),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            "Unique registration",
                            style: TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    flex: 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "CONTROL TYPE",
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            "Vælg et element.",
                            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "LOCALIZATION OF CONTROLS",
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    flex: 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              "CONSTRUCTION PART:",
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              "Special text (from project setup/static setup.)",
                              style: TextStyle(fontSize: 12, color: Colors.red, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 120,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.brown[100],
                            border: Border.all(color: Colors.brown),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            "Select 1 of the posibilities under the control type.",
                            style: TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),
              // OWN CONTROL Blocks
              Row(
                children: [
                  Expanded(child: _buildOwnControlBlock("1")),
                  const SizedBox(width: 10),
                  Expanded(child: _buildOwnControlBlock("2")),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _buildOwnControlBlock("3")),
                  const SizedBox(width: 10),
                  Expanded(child: _buildOwnControlBlock("4")),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOwnControlBlock(String number) {
    const orangeColor = Color(0xFFFF6B35);
    
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade400),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          // Top row
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    "Unique Picture no.",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: Text(
                    "OWN CONTROL",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: orangeColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          // Middle row
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
            ),
            child: Text(
              "Workers text concerning the picture.",
              style: TextStyle(fontSize: 12),
            ),
          ),
          // Bottom row
          Container(
            height: 120,
            padding: const EdgeInsets.all(8),
            child: Center(
              child: Text(
                "Picture",
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ),
          ),
        ],
      ),
    );
  }
} 