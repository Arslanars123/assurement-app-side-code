import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';
import 'package:signature/signature.dart';

class StaticReportSignaturesScreen extends StatefulWidget {
  const StaticReportSignaturesScreen({super.key});

  @override
  State<StaticReportSignaturesScreen> createState() => _StaticReportSignaturesScreenState();
}

class _StaticReportSignaturesScreenState extends State<StaticReportSignaturesScreen> {
  // State for selected profession
  dynamic selectedProfession;

  // State for signatures filtered by selected profession
  Map<int, dynamic> filteredSignatures = {
    1: null,
    2: null,
    3: null,
  };

  // State for form data
  final Map<String, String> formData = {
    'name': '',
    'description': '',
  };

  // State for signature pads
  Map<int, SignatureController> signaturePads = {};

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
    _loadProfessions();
    _initializeSignaturePads();
  }

  @override
  void dispose() {
    for (var controller in signaturePads.values) {
      controller.dispose();
    }
    nameController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  // Initialize signature pads
  void _initializeSignaturePads() {
    for (int i = 1; i <= 3; i++) {
      signaturePads[i] = SignatureController(
        penStrokeWidth: 2,
        penColor: Colors.black,
        exportBackgroundColor: Colors.white,
      );
    }
  }

  // Load professions from gammas collection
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

  // Load signatures for selected profession
  Future<void> _loadSignaturesForProfession(dynamic profession) async {
    if (profession == null) {
      setState(() {
        filteredSignatures = {1: null, 2: null, 3: null};
      });
      return;
    }

    try {
      print('Loading signatures for profession: $profession');
      print('Selected profession SubjectMatterId: ${profession['SubjectMatterId']}');
      
      final prefs = await SharedPreferences.getInstance();
      final companyId = prefs.getString('companyId') ?? prefs.getString('user_companyId');
      final projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');

      // Get ALL signatures for this company/project
      final uri = Uri.parse('${ApiConfig.baseUrl}/get-static-report-signatures');
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'companyId': companyId,
          'projectId': projectId,
        }),
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        print('ALL signatures response: $responseData');
        
        // Check if response is a list or has an error
        List<dynamic> allSignatures = [];
        if (responseData is List) {
          allSignatures = responseData;
        } else if (responseData is Map && responseData.containsKey('error')) {
          _showErrorSnackBar('API Error: ${responseData['error']}');
          return;
        } else {
          print('Unexpected response format: ${responseData.runtimeType}');
          allSignatures = [];
        }

        print('ALL signatures for company/project: $allSignatures');

        // Filter by subjectMatterId to match the selected profession
        final filteredBySubjectMatter = allSignatures.where((sig) {
          if (sig is Map<String, dynamic>) {
            return sig['subjectMatterId'] == profession['SubjectMatterId'];
          }
          return false;
        }).toList();

        print('Filtered by subjectMatterId: $filteredBySubjectMatter');

        // Organize signatures by type
        final organizedSignatures = <int, dynamic>{1: null, 2: null, 3: null};
        for (var signature in filteredBySubjectMatter) {
          if (signature is Map<String, dynamic>) {
            print('Processing signature: $signature');
            final signatureType = signature['signatureType'];
            if (signatureType is int && signatureType >= 1 && signatureType <= 3) {
              organizedSignatures[signatureType] = signature;
            }
          }
        }

        print('Organized signatures: $organizedSignatures');
        setState(() {
          filteredSignatures = organizedSignatures;
        });
      } else {
        _showErrorSnackBar('Error loading signatures: ${response.statusCode}');
      }
    } catch (e) {
      print('Error loading signatures: $e');
      _showErrorSnackBar('Error loading signatures');
    }
  }

  // Handle profession selection
  void _handleProfessionChange(dynamic professionId) {
    final profession = professions.firstWhere((p) => p['_id'] == professionId);
    setState(() {
      selectedProfession = profession;
    });
    _loadSignaturesForProfession(profession);
  }

  // Clear signature
  void _clearSignature(int type) {
    signaturePads[type]?.clear();
  }

  // Add new signature
  void _addSignature(int type) {
    _showSignatureDialog(type, null);
  }

  // Edit existing signature
  void _editSignature(int type) {
    final signature = filteredSignatures[type];
    if (signature != null) {
      _showSignatureDialog(type, signature);
    }
  }

  // Delete signature
  Future<void> _deleteSignature(int type) async {
    final signature = filteredSignatures[type];
    if (signature == null) return;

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

        final uri = Uri.parse('${ApiConfig.baseUrl}/delete-static-report-signature');
        final response = await http.post(
          uri,
          headers: {
            'Content-Type': 'application/json',
          },
          body: json.encode({
            'companyId': companyId,
            'projectId': projectId,
            'subjectMatterId': selectedProfession['SubjectMatterId'] ?? selectedProfession['_id'],
            'signatureType': type,
            'signatureId': signature['_id'],
          }),
        );

        if (response.statusCode == 200) {
          _showSuccessSnackBar('Signature deleted successfully');
          setState(() {
            filteredSignatures[type] = null;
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
  void _showSignatureDialog(int type, dynamic existingSignature) {
    // Reset form data
    formData['name'] = existingSignature?['name'] ?? '';
    formData['description'] = existingSignature?['description'] ?? '';
    nameController.text = formData['name']!;
    descriptionController.text = formData['description']!;
    signaturePads[type]?.clear();
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('${existingSignature != null ? 'Edit' : 'Add'} Static Report Signature - Type $type'),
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
                            controller: signaturePads[type]!,
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: () => _clearSignature(type),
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
                    if (signaturePads[type]?.isEmpty ?? true) {
                      _showErrorSnackBar('Signature is required');
                      return;
                    }
                    
                    Navigator.of(context).pop();
                    await _saveSignature(type, existingSignature);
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
  Future<void> _saveSignature(int type, dynamic existingSignature) async {
    if (formData['name']!.isEmpty) {
      _showErrorSnackBar('Name is required');
      return;
    }

    if (signaturePads[type]?.isEmpty ?? true) {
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
      final signatureData = await signaturePads[type]!.toPngBytes();
      final signatureBase64 = base64Encode(signatureData!);

      final uri = Uri.parse('${ApiConfig.baseUrl}/${existingSignature != null ? 'update-static-report-signature/${existingSignature['_id']}' : 'create-static-report-signature'}');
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
          'subjectMatterId': selectedProfession['SubjectMatterId'] ?? selectedProfession['_id'],
          'signatureType': type,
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
        _loadSignaturesForProfession(selectedProfession);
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
            const SizedBox(height: 16),
            // Use ListView instead of DataTable to avoid overflow
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 3,
              itemBuilder: (context, index) {
                final type = index + 1;
                final signature = filteredSignatures[type];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: signature != null ? Colors.green : Colors.grey,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Signature $type',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (signature != null) ...[
                              IconButton(
                                onPressed: () => _editSignature(type),
                                icon: const Icon(Icons.edit, color: Colors.blue),
                                tooltip: 'Edit',
                              ),
                              IconButton(
                                onPressed: () => _deleteSignature(type),
                                icon: const Icon(Icons.delete, color: Colors.red),
                                tooltip: 'Delete',
                              ),
                            ] else ...[
                              IconButton(
                                onPressed: () => _addSignature(type),
                                icon: const Icon(Icons.add, color: Colors.green),
                                tooltip: 'Add',
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Name: ${signature?['name'] ?? '-'}',
                          style: GoogleFonts.lato(fontSize: 14),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Description: ${signature?['description'] ?? '-'}',
                          style: GoogleFonts.lato(fontSize: 14),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Subject Matter ID: ${signature?['subjectMatterId'] ?? '-'}',
                          style: GoogleFonts.lato(fontSize: 14),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Date: ${signature?['signatureDate'] != null 
                              ? DateTime.parse(signature['signatureDate']).toLocal().toString().split(' ')[0] 
                              : '-'}',
                          style: GoogleFonts.lato(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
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
