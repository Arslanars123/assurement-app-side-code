import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:assurement/config/api_config.dart';

// Models
class Profession {
  final String id;
  final String name;

  Profession({required this.id, required this.name});

  factory Profession.fromJson(Map<String, dynamic> json) {
    return Profession(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
    );
  }
}

// Form Data Model
class ControlFormData {
  String? euroCode;
  String? independent;
  String b222x;
  String b322x;
  String a5x;
  String specialText;
  String exc;
  String cc;
  String controllerT;
  String? controllerD;
  String? projectId;
  String? professionId;

  ControlFormData({
    this.euroCode,
    this.independent,
    this.b222x = '',
    this.b322x = '',
    this.a5x = '',
    this.specialText = '',
    this.exc = '',
    this.cc = '',
    this.controllerT = '',
    this.controllerD,
    this.projectId,
    this.professionId,
  });

  Map<String, dynamic> toJson() {
    return {
      'euroCode': euroCode,
      'independent': independent,
      'b222x': b222x,
      'b322x': b322x,
      'a5x': a5x,
      'specialText': specialText,
      'exc': exc,
      'cc': cc,
      'controllerT': controllerT,
      'controllerD': controllerD,
      'projectId': projectId,
      'professionId': professionId,
    };
  }
}

// API Service
class ControlApiService {
  static const String baseUrl = 'YOUR_BASE_URL'; // Replace with your actual base URL

  static Future<List<Profession>> getProfessions() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-professions'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => Profession.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load professions: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching professions: $e');
    }
  }

  static Future<bool> submitControl({
    required String companyId,
    required String projectId,
    required ControlFormData formData,
    File? picture,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/store-control'),
      );

      // Add form fields
      final formJson = formData.toJson();
      formJson.forEach((key, value) {
        if (value != null) {
          request.fields[key] = value.toString();
        }
      });

      // Add company and project IDs
      request.fields['companyId'] = companyId;
      request.fields['projectsId'] = projectId; // Note: matches your API field name

      // Add picture if available
      if (picture != null) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'picture',
            picture.path,
          ),
        );
      }

      final response = await request.send();
      return response.statusCode == 200;
    } catch (e) {
      throw Exception('Error submitting control: $e');
    }
  }
}

// Constants for dropdown options
class DropdownConstants {
  static const List<String> euroCodeOptions = [
    'Load on Load Structures',
    'Concrete Structures',
    'Steel Structures',
    'Composite Structures',
    'Timber Structures',
    'Masonry',
    'Geotechnics',
    'Seismic Areas',
    'EN 1520: Lightweight Concrete',
    'EN 12602: Aerated Concrete',
  ];

  static const List<String> independentOptions = [
    'Intern',
    'Extern',
  ];

  static const List<String> controllerOptions = [
    'admin',
  ];
}

// Main Add Control Page
class AddControlPage extends StatefulWidget {
  final String companyId;
  final String projectId;

  const AddControlPage({
    super.key,
    required this.companyId,
    required this.projectId,
  });

  @override
  State<AddControlPage> createState() => _AddControlPageState();
}

class _AddControlPageState extends State<AddControlPage> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  // Form controllers
  final _b222xController = TextEditingController();
  final _b322xController = TextEditingController();
  final _a5xController = TextEditingController();
  final _specialTextController = TextEditingController();
  final _excController = TextEditingController();
  final _ccController = TextEditingController();
  final _controllerTController = TextEditingController();

  // Form data
  final ControlFormData _formData = ControlFormData();
  List<Profession> _professions = [];
  File? _picture;

  bool _isLoading = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadProfessions();
  }

  Future<void> _loadProfessions() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final professions = await ControlApiService.getProfessions();
      setState(() {
        _professions = professions;
      });
    } catch (e) {
      _showErrorSnackBar('Error loading professions: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _picture = File(image.path);
        });
      }
    } catch (e) {
      _showErrorSnackBar('Error picking image: $e');
    }
  }

  void _removePicture() {
    setState(() {
      _picture = null;
    });
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Update form data with text field values
    _formData.b222x = _b222xController.text;
    _formData.b322x = _b322xController.text;
    _formData.a5x = _a5xController.text;
    _formData.specialText = _specialTextController.text;
    _formData.exc = _excController.text;
    _formData.cc = _ccController.text;
    _formData.controllerT = _controllerTController.text;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final success = await ControlApiService.submitControl(
        companyId: widget.companyId,
        projectId: widget.projectId,
        formData: _formData,
        picture: _picture,
      );

      if (success) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Static control plan added successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        _showErrorSnackBar('Failed to submit control');
      }
    } catch (e) {
      _showErrorSnackBar('Error submitting form: $e');
    } finally {
      setState(() {
        _isSubmitting = false;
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

  Widget _buildTextFormField({
    required TextEditingController controller,
    required String label,
    String? validator(String)?,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        ),
        keyboardType: keyboardType,
        validator: validator,
      ),
    );
  }

  Widget _buildDropdownField<T>({
    required String label,
    required T? value,
    required List<T> items,
    required String Function(T) getLabel,
    required void Function(T?) onChanged,
    String? Function(T?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<T>(
        value: value,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        ),
        items: items.map((item) {
          return DropdownMenuItem<T>(
            value: item,
            child: Text(getLabel(item)),
          );
        }).toList(),
        onChanged: onChanged,
        validator: validator,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Static Control Plan'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Card Container
                    Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Add Static Control Plan',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Row 1: B.2.2.2X and B.3.2.2X
                            Row(
                              children: [
                                Expanded(
                                  child: _buildTextFormField(
                                    controller: _b222xController,
                                    label: 'B.2.2.2X',
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildTextFormField(
                                    controller: _b322xController,
                                    label: 'B.3.2.2X',
                                  ),
                                ),
                              ],
                            ),

                            // Row 2: A5.X and Special Text
                            Row(
                              children: [
                                Expanded(
                                  child: _buildTextFormField(
                                    controller: _a5xController,
                                    label: 'A5.X',
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildTextFormField(
                                    controller: _specialTextController,
                                    label: 'Special Text',
                                  ),
                                ),
                              ],
                            ),

                            // Row 3: EXC Class and CC Class
                            Row(
                              children: [
                                Expanded(
                                  child: _buildTextFormField(
                                    controller: _excController,
                                    label: 'EXC Class Number 1 to 4',
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildTextFormField(
                                    controller: _ccController,
                                    label: 'CC Class Number 1 to 4',
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                              ],
                            ),

                            // Row 4: Controller and Select Controller
                            Row(
                              children: [
                                Expanded(
                                  child: _buildTextFormField(
                                    controller: _controllerTController,
                                    label: 'Controller',
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildDropdownField<String>(
                                    label: 'Select Controller',
                                    value: _formData.controllerD,
                                    items: DropdownConstants.controllerOptions,
                                    getLabel: (item) => item.toUpperCase(),
                                    onChanged: (value) {
                                      setState(() {
                                        _formData.controllerD = value;
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),

                            // Row 5: EURO Code and Independent
                            Row(
                              children: [
                                Expanded(
                                  child: _buildDropdownField<String>(
                                    label: 'Select EURO Code',
                                    value: _formData.euroCode,
                                    items: DropdownConstants.euroCodeOptions,
                                    getLabel: (item) => item,
                                    onChanged: (value) {
                                      setState(() {
                                        _formData.euroCode = value;
                                      });
                                    },
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildDropdownField<String>(
                                    label: 'Select Independent',
                                    value: _formData.independent,
                                    items: DropdownConstants.independentOptions,
                                    getLabel: (item) => item,
                                    onChanged: (value) {
                                      setState(() {
                                        _formData.independent = value;
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),

                            // Profession Dropdown (Full Width)
                            _buildDropdownField<Profession>(
                              label: 'Select Profession',
                              value: _professions.firstWhere(
                                (p) => p.id == _formData.professionId,
                                orElse: () => Profession(id: '', name: ''),
                              ).id.isEmpty ? null : _professions.firstWhere(
                                (p) => p.id == _formData.professionId,
                              ),
                              items: _professions,
                              getLabel: (profession) => profession.name,
                              onChanged: (profession) {
                                setState(() {
                                  _formData.professionId = profession?.id;
                                });
                              },
                            ),

                            // Picture Upload Section
                            const Text(
                              'Picture (Optional):',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),

                            if (_picture == null) ...[
                              Container(
                                width: double.infinity,
                                height: 120,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: Colors.grey.shade400,
                                    style: BorderStyle.solid,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: InkWell(
                                  onTap: _pickImage,
                                  child: const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_a_photo,
                                        size: 48,
                                        color: Colors.grey,
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        'Tap to add picture',
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ] else ...[
                              Stack(
                                children: [
                                  Container(
                                    width: double.infinity,
                                    height: 200,
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.file(
                                        _picture!,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: GestureDetector(
                                      onTap: _removePicture,
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: const BoxDecoration(
                                          color: Colors.red,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],

                            const SizedBox(height: 32),

                            // Submit Button
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: _isSubmitting ? null : _submitForm,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  foregroundColor: Colors.white,
                                ),
                                child: _isSubmitting
                                    ? const CircularProgressIndicator(color: Colors.white)
                                    : const Text(
                                        'Submit',
                                        style: TextStyle(fontSize: 16),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  @override
  void dispose() {
    _b222xController.dispose();
    _b322xController.dispose();
    _a5xController.dispose();
    _specialTextController.dispose();
    _excController.dispose();
    _ccController.dispose();
    _controllerTController.dispose();
    super.dispose();
  }
}

// Usage Example
class ControlsListPage extends StatelessWidget {
  const ControlsListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Controls'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AddControlPage(
                    companyId: 'your-company-id',
                    projectId: 'your-project-id',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: const Center(
        child: Text('Controls List'),
      ),
    );
  }
}