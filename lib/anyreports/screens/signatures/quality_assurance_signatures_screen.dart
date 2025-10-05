import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';
import 'package:signature/signature.dart';

class QualityAssuranceSignaturesScreen extends StatefulWidget {
  const QualityAssuranceSignaturesScreen({super.key});

  @override
  State<QualityAssuranceSignaturesScreen> createState() => _QualityAssuranceSignaturesScreenState();
}

class _QualityAssuranceSignaturesScreenState extends State<QualityAssuranceSignaturesScreen> {
  // State for selected profession
  dynamic selectedProfession;

  // State for existing signature
  dynamic existingSignature;

  // State for form data
  final Map<String, String> formData = {
    'name': '',
    'description': '',
  };

  // State for signature pad
  final SignatureController signatureController = SignatureController(
    penStrokeWidth: 2,
    penColor: Colors.black,
    exportBackgroundColor: Colors.white,
  );

  // Other state
  List<dynamic> professions = [];
  bool isLoading = false;
  bool isSaving = false;
  String? message;

  // Controllers
  final TextEditingController nameController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _testConnection();
    _loadProfessions();
  }

  // Test API connection
  Future<void> _testConnection() async {
    try {
      print('Testing API connection to: ${ApiConfig.baseUrl}');
      final uri = Uri.parse('${ApiConfig.baseUrl}/health');
      final response = await http.get(uri);
      print('Health check response: ${response.statusCode} - ${response.body}');
    } catch (e) {
      print('Health check failed: $e');
    }
  }

  @override
  void dispose() {
    signatureController.dispose();
    nameController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  // Load professions associated with the project
  Future<void> _loadProfessions() async {
    try {
      setState(() {
        isLoading = true;
      });

      final prefs = await SharedPreferences.getInstance();
      final companyId = prefs.getString('companyId') ?? prefs.getString('user_companyId');
      final projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');

      if (companyId == null || projectId == null) {
        _showErrorSnackBar('Company ID or Project ID not found');
        return;
      }

      print('Loading professions for project: companyId=$companyId, projectId=$projectId');
      
      final uri = Uri.parse('${ApiConfig.baseUrl}/get-project-professions?companyId=$companyId&projectId=$projectId');
      final response = await http.get(uri);
      
      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        print('Project professions response: $responseData');
        
        // Check if response is a list
        if (responseData is List) {
          setState(() {
            professions = responseData;
          });
        } else if (responseData is Map && responseData.containsKey('error')) {
          _showErrorSnackBar('API Error: ${responseData['error']}');
        } else {
          print('Unexpected response format: ${responseData.runtimeType}');
          setState(() {
            professions = [];
          });
        }
      } else {
        _showErrorSnackBar('Error loading professions: ${response.statusCode}');
      }
    } catch (e) {
      print('Error loading professions: $e');
      _showErrorSnackBar('Error loading professions');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  // Load existing signature for selected profession
  Future<void> _loadSignatureForProfession(dynamic profession) async {
    if (profession == null) {
      setState(() {
        existingSignature = null;
      });
      return;
    }

    try {
      print('Loading signature for profession: $profession');
      
      final prefs = await SharedPreferences.getInstance();
      final companyId = prefs.getString('companyId') ?? prefs.getString('user_companyId');
      final projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');

      if (companyId == null || projectId == null) {
        print('Missing companyId or projectId: companyId=$companyId, projectId=$projectId');
        _showErrorSnackBar('Missing company ID or project ID');
        return;
      }

      final professionId = profession['_id'];
      print('API Call Details:');
      print('  URL: ${ApiConfig.baseUrl}/get-quality-assurance-signature');
      print('  Company ID: $companyId');
      print('  Project ID: $projectId');
      print('  Profession ID: $professionId');

      final uri = Uri.parse('${ApiConfig.baseUrl}/get-quality-assurance-signature');
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'companyId': companyId,
          'projectId': projectId,
          'professionId': professionId,
        }),
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        print('Signature response: $responseData');
        
        // Check if response is a list or has an error
        if (responseData is List) {
          print('Response is a list with ${responseData.length} items');
          setState(() {
            existingSignature = responseData.length > 0 ? responseData[0] : null;
          });
        } else if (responseData is Map && responseData.containsKey('error')) {
          print('API returned error: ${responseData['error']}');
          _showErrorSnackBar('API Error: ${responseData['error']}');
        } else {
          print('Unexpected response format: ${responseData.runtimeType}');
          print('Response content: $responseData');
          setState(() {
            existingSignature = null;
          });
        }
      } else {
        print('HTTP Error: ${response.statusCode}');
        print('Error response: ${response.body}');
        _showErrorSnackBar('Error loading signature: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Exception loading signature: $e');
      _showErrorSnackBar('Error loading signature: $e');
    }
  }

  // Handle profession selection
  void _handleProfessionChange(dynamic professionId) {
    try {
      final profession = professions.firstWhere((p) => p['_id'] == professionId);
      print('Selected profession: $profession');
      setState(() {
        selectedProfession = profession;
      });
      _loadSignatureForProfession(profession);
    } catch (e) {
      print('Error finding profession: $e');
      _showErrorSnackBar('Error selecting profession: $e');
    }
  }

  // Clear signature
  void _clearSignature() {
    signatureController.clear();
  }

  // Helper function to extract base64 data from data URL
  String _extractBase64FromDataUrl(String dataUrl) {
    if (dataUrl.startsWith('data:image/')) {
      // Extract base64 part after the comma
      final commaIndex = dataUrl.indexOf(',');
      if (commaIndex != -1) {
        return dataUrl.substring(commaIndex + 1);
      }
    }
    // If it's already pure base64, return as is
    return dataUrl;
  }

  // Build signature image with error handling
  Widget _buildSignatureImage(String signatureData) {
    try {
      final base64Data = _extractBase64FromDataUrl(signatureData);
      return Image.memory(
        base64Decode(base64Data),
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          print('Error decoding signature image: $error');
          return Container(
            color: Colors.grey[200],
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error, color: Colors.red),
                  SizedBox(height: 8),
                  Text('Error loading signature', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          );
        },
      );
    } catch (e) {
      print('Exception decoding signature: $e');
      return Container(
        color: Colors.grey[200],
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error, color: Colors.red),
              SizedBox(height: 8),
              Text('Invalid signature data', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
      );
    }
  }

  // Add new signature
  void _addSignature() {
    _showSignatureDialog(null);
  }

  // Edit existing signature
  void _editSignature() {
    if (existingSignature != null) {
      _showSignatureDialog(existingSignature);
    }
  }

  // Delete signature
  Future<void> _deleteSignature() async {
    if (existingSignature == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Signature'),
        content: const Text('Are you sure you want to delete this signature?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        setState(() {
          isSaving = true;
        });

        final prefs = await SharedPreferences.getInstance();
        final companyId = prefs.getString('companyId') ?? prefs.getString('user_companyId');
        final projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');

        final uri = Uri.parse('${ApiConfig.baseUrl}/delete-quality-assurance-signature');
        final response = await http.post(
          uri,
          headers: {
            'Content-Type': 'application/json',
          },
          body: json.encode({
            'companyId': companyId,
            'projectId': projectId,
            'professionId': selectedProfession['_id'],
            'signatureId': existingSignature['_id'],
          }),
        );

        if (response.statusCode == 200) {
          _showSuccessSnackBar('Signature deleted successfully');
          setState(() {
            existingSignature = null;
          });
        } else {
          _showErrorSnackBar('Error deleting signature: ${response.statusCode}');
        }
      } catch (e) {
        print('Error deleting signature: $e');
        _showErrorSnackBar('Error deleting signature');
      } finally {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  // Show signature dialog
  void _showSignatureDialog(dynamic existingSignature) {
    // Reset form data
    formData['name'] = existingSignature?['name'] ?? '';
    formData['description'] = existingSignature?['description'] ?? '';
    nameController.text = formData['name']!;
    descriptionController.text = formData['description']!;
    signatureController.clear();
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('${existingSignature != null ? 'Edit' : 'Add'} Quality Assurance Signature'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Name *',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (value) => setDialogState(() {
                          formData['name'] = value;
                        }),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: descriptionController,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 3,
                        onChanged: (value) => setDialogState(() {
                          formData['description'] = value;
                        }),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Signature *',
                        style: GoogleFonts.lato(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        height: 200,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Signature(
                            controller: signatureController,
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: _clearSignature,
                            child: const Text('Clear'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (formData['name']!.isEmpty) {
                      _showErrorSnackBar('Name is required');
                      return;
                    }
                    if (signatureController.isEmpty) {
                      _showErrorSnackBar('Signature is required');
                      return;
                    }
                    
                    Navigator.of(context).pop();
                    await _saveSignature(existingSignature);
                  },
                  child: Text('${existingSignature != null ? 'Update' : 'Save'} Signature'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Save signature
  Future<void> _saveSignature(dynamic existingSignature) async {
    if (formData['name']!.isEmpty) {
      _showErrorSnackBar('Name is required');
      return;
    }

    if (signatureController.isEmpty) {
      _showErrorSnackBar('Signature is required');
      return;
    }

    try {
      setState(() {
        isSaving = true;
      });

      final prefs = await SharedPreferences.getInstance();
      final companyId = prefs.getString('companyId') ?? prefs.getString('user_companyId');
      final projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');

      // Convert signature to base64
      final signatureData = await signatureController.toPngBytes();
      final signatureBase64 = base64Encode(signatureData!);

      print('Creating signature with data:');
      print('  Company ID: $companyId');
      print('  Project ID: $projectId');
      print('  Profession ID: ${selectedProfession['_id']}');
      print('  Name: ${formData['name']}');
      print('  Description: ${formData['description']}');
      print('  Signature length: ${signatureBase64.length}');

      final uri = Uri.parse('${ApiConfig.baseUrl}/${existingSignature != null ? 'update-quality-assurance-signature/${existingSignature['_id']}' : 'create-quality-assurance-signature'}');
      final response = existingSignature != null ? await http.put(uri, headers: {
        'Content-Type': 'application/json',
      }, body: json.encode({
        'name': formData['name'],
        'description': formData['description'],
        'profession': selectedProfession,
        'signature': signatureBase64,
        'signatureDate': DateTime.now().toIso8601String(),
      })) : await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'companyId': companyId,
          'projectId': projectId,
          'professionId': selectedProfession['_id'],
          'professionName': selectedProfession['GroupName'],
          'profession': selectedProfession,
          'name': formData['name'],
          'description': formData['description'],
          'signature': signatureBase64,
          'signatureDate': DateTime.now().toIso8601String(),
        }),
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        _showSuccessSnackBar('Signature ${existingSignature != null ? 'updated' : 'created'} successfully');
        _loadSignatureForProfession(selectedProfession);
      } else {
        _showErrorSnackBar('Error saving signature: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Error saving signature: $e');
      _showErrorSnackBar('Error saving signature');
    } finally {
      setState(() {
        isSaving = false;
      });
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  // Render profession selection
  Widget _renderProfessionSelection() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Profession',
              style: GoogleFonts.lato(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<dynamic>(
              value: selectedProfession?['_id'],
              decoration: const InputDecoration(
                labelText: 'Profession',
                border: OutlineInputBorder(),
              ),
              isExpanded: true,
              items: professions.map<DropdownMenuItem<dynamic>>((profession) {
                final professionName = profession['GroupName'] ?? profession['name'] ?? profession['professionName'] ?? 'Unknown';
                return DropdownMenuItem<dynamic>(
                  value: profession['_id'],
                  child: Text(
                    professionName,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  _handleProfessionChange(value);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  // Render signature list
  Widget _renderSignatureList() {
    if (selectedProfession == null) {
      return const Center(
        child: Text('Please select a profession first'),
      );
    }

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (existingSignature == null)
              ElevatedButton.icon(
                onPressed: _addSignature,
                icon: const Icon(Icons.add),
                label: const Text('Add Signature'),
              )
            else
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: _editSignature,
                    icon: const Icon(Icons.edit),
                    label: const Text('Edit'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _deleteSignature,
                    icon: const Icon(Icons.delete),
                    label: const Text('Delete'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 16),
            if (existingSignature != null) ...[
              _buildSignatureInfo(existingSignature),
            ] else ...[
              const Center(
                child: Text('No signature found for this profession'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Build signature info
  Widget _buildSignatureInfo(dynamic signature) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Name: ${signature['name'] ?? 'N/A'}',
          style: GoogleFonts.lato(fontSize: 16),
        ),
        const SizedBox(height: 8),
        Text(
          'Description: ${signature['description'] ?? 'N/A'}',
          style: GoogleFonts.lato(fontSize: 16),
        ),
        const SizedBox(height: 8),
        Text(
          'Date: ${signature['signatureDate'] != null ? DateTime.parse(signature['signatureDate']).toLocal().toString().split(' ')[0] : 'N/A'}',
          style: GoogleFonts.lato(fontSize: 16),
        ),
        const SizedBox(height: 16),
        if (signature['signature'] != null) ...[
          Text(
            'Signature:',
            style: GoogleFonts.lato(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            height: 200,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: _buildSignatureImage(signature['signature']),
            ),
          ),
        ],
      ],
    );
  }


  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          if (message != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: Colors.red,
              child: Text(
                message!,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _renderProfessionSelection(),
                  _renderSignatureList(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
