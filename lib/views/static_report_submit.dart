import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:image_picker/image_picker.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'dart:io';
import 'package:assurement/config/api_config.dart';import 'package:intl/intl.dart';
import 'package:assurement/config/api_config.dart';import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:assurement/config/api_config.dart';
class StaticReportsSubmitScreen extends StatefulWidget {
  final String companyId;
  final String projectId;
  final String staticReportId;

  const StaticReportsSubmitScreen({
    super.key,
    required this.companyId,
    required this.projectId,
    required this.staticReportId,
  });

  @override
  State<StaticReportsSubmitScreen> createState() => _StaticReportsSubmitScreenState();
}

class _StaticReportsSubmitScreenState extends State<StaticReportsSubmitScreen> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _imagePicker = ImagePicker();
  
  // Form controllers
  final _commentController = TextEditingController();
  
  // Form data
  Map<String, dynamic>? selectedProfession;
  Map<String, dynamic>? selectedUser;
  String? selectedControlPlan;
  DateTime? selectedDate;
  Map<String, dynamic>? selectedDrawing;
  
  // Lists for dropdowns
  List<Map<String, dynamic>> professions = [];
  List<Map<String, dynamic>> users = [];
  List<Map<String, dynamic>> drawings = [];
  
  // Control plan options
  final List<String> controlPlanOptions = [
    "understood and is buildable",
    "Approved",
    "is not clearly described",
    "Accepted",
    "Follows the project material"
  ];
  
  // File uploads
  List<File> annotatedPdfs = [];
  List<Map<String, dynamic>> pictures = []; // {file: File, description: String, markNumber: int}
  int numberOfMarks = 0;
  
  // Loading states
  bool isLoading = false;
  bool isSubmitting = false;
  
  @override
  void initState() {
    super.initState();
    _loadData();
  }
  
  Future<void> _loadData() async {
    setState(() => isLoading = true);
    
    try {
      // Load professions
      await _loadProfessions();
      
      // Load drawings
      await _loadDrawings();
      
    } catch (e) {
      _showErrorSnackBar('Error loading data: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }
  
  Future<void> _loadProfessions() async {
    try {
      final response = await http.get(
        Uri.parse('${_getBaseUrl()}/get-company-professions?companyId=${widget.companyId}&projectId=${widget.projectId}'),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          professions = List<Map<String, dynamic>>.from(data);
        });
      }
    } catch (e) {
      print('Error loading professions: $e');
    }
  }
  
  Future<void> _loadUsers() async {
    if (selectedProfession == null) return;
    
    try {
      final response = await http.post(
        Uri.parse('${_getBaseUrl()}/get-filter-users'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'companyId': widget.companyId,
          'projectId': widget.projectId,
          'professionsIds': [selectedProfession!['_id']],
          'roles': ['Sub Contractor', 'Worker']
        }),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          users = List<Map<String, dynamic>>.from(data);
        });
      }
    } catch (e) {
      print('Error loading users: $e');
    }
  }
  
  Future<void> _loadDrawings() async {
    try {
      final response = await http.get(
        Uri.parse('${_getBaseUrl()}/get-draws?companyId=${widget.companyId}&projectId=${widget.projectId}'),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          drawings = List<Map<String, dynamic>>.from(data);
        });
      }
    } catch (e) {
      print('Error loading drawings: $e');
    }
  }
  
  Future<void> _pickAnnotatedPdfs() async {
    try {
      final List<XFile> images = await _imagePicker.pickMultiImage();
      
      if (images.isNotEmpty) {
        setState(() {
          annotatedPdfs.addAll(images.map((image) => File(image.path)));
        });
        _showSuccessSnackBar('${images.length} file(s) added');
      }
    } catch (e) {
      _showErrorSnackBar('Error picking files: $e');
    }
  }
  
  Future<void> _pickPictures(int markNumber) async {
    try {
      final List<XFile> images = await _imagePicker.pickMultiImage();
      
      if (images.isNotEmpty) {
        setState(() {
          for (var image in images) {
            pictures.add({
              'file': File(image.path),
              'description': '',
              'markNumber': markNumber,
            });
          }
        });
        _showSuccessSnackBar('${images.length} picture(s) added for mark #$markNumber');
      }
    } catch (e) {
      _showErrorSnackBar('Error picking pictures: $e');
    }
  }
  
  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_isFormComplete()) {
      _showErrorSnackBar('Please fill all required fields');
      return;
    }
    
    setState(() => isSubmitting = true);
    
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${_getBaseUrl()}/submit-static-report'),
      );
      
      // Add form fields
      request.fields['projectId'] = widget.projectId;
      request.fields['staticReportId'] = widget.staticReportId;
      request.fields['profession'] = json.encode(selectedProfession);
      request.fields['user'] = json.encode(selectedUser);
      request.fields['controlPlan'] = json.encode(selectedControlPlan);
      request.fields['comment'] = _commentController.text;
      request.fields['date'] = DateFormat('yyyy-MM-dd').format(selectedDate!);
      request.fields['drawing'] = json.encode(selectedDrawing);
      
      // Add annotated PDFs
      for (var pdf in annotatedPdfs) {
        request.files.add(await http.MultipartFile.fromPath(
          'annotatedPdfs',
          pdf.path,
        ));
      }
      
      // Add pictures
      for (var picture in pictures) {
        request.files.add(await http.MultipartFile.fromPath(
          'pictures',
          picture['file'].path,
        ));
        
        String description = picture['markNumber'] != null 
            ? 'Mark #${picture['markNumber']}: ${picture['description']}'
            : picture['description'];
        request.fields['pictureDescriptions'] = description;
      }
      
      final response = await request.send();
      
      if (response.statusCode == 200) {
        _showSuccessSnackBar('Static report submitted successfully!');
        Navigator.pop(context);
      } else {
        _showErrorSnackBar('Failed to submit static report');
      }
      
    } catch (e) {
      _showErrorSnackBar('Error submitting form: $e');
    } finally {
      setState(() => isSubmitting = false);
    }
  }
  
  bool _isFormComplete() {
    return selectedProfession != null &&
           selectedUser != null &&
           selectedControlPlan != null &&
           _commentController.text.isNotEmpty &&
           selectedDate != null &&
           selectedDrawing != null;
  }
  
  String _getBaseUrl() {
    // Replace with your actual API base URL
    return '${ApiConfig.baseUrl}';
  }
  
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }
  
  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }
  
  Future<void> _viewDrawing(Map<String, dynamic> drawing) async {
    try {
      final fileName = drawing['stored'];
      if (fileName == null) {
        _showErrorSnackBar('Drawing file not found');
        return;
      }
      
      final companyId = widget.companyId;
      final projectId = widget.projectId;
      final pdfUrl = '${_getBaseUrl()}/drawings/$companyId/$projectId/$fileName';
      
      print('Attempting to view PDF: $pdfUrl');
      
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Loading PDF...'),
            ],
          ),
        ),
      );
      
      try {
        // Test if the URL is accessible
        final response = await http.head(Uri.parse(pdfUrl));
        Navigator.pop(context); // Close loading dialog
        
        if (response.statusCode != 200) {
          _showErrorSnackBar('PDF not accessible (Status: ${response.statusCode})');
          return;
        }
        
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => Scaffold(
              appBar: AppBar(
                title: Text(drawing['original'] ?? 'PDF Viewer'),
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              body: SfPdfViewer.network(
                pdfUrl,
                canShowPaginationDialog: true,
                canShowScrollHead: true,
                canShowScrollStatus: true,
              ),
            ),
          ),
        );
      } catch (e) {
        Navigator.pop(context); // Close loading dialog
        _showErrorSnackBar('Network error: $e');
      }
    } catch (e) {
      // Close loading dialog if still open
      if (Navigator.of(context).canPop()) {
        Navigator.pop(context);
      }
      print('PDF viewer error: $e');
      _showErrorSnackBar('Error viewing PDF: $e');
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Static Reports Submit'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Select Profession
                    _buildDropdownField(
                      label: 'Select Profession',
                      value: selectedProfession,
                      items: professions.map((p) => DropdownMenuItem(
                        value: p,
                        child: Text(p['GroupName'] ?? ''),
                      )).toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedProfession = value;
                          selectedUser = null; // Reset user when profession changes
                        });
                        _loadUsers();
                      },
                      validator: (value) => selectedProfession == null ? 'Please select a profession' : null,
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Select User
                    _buildDropdownField(
                      label: 'Select User',
                      value: selectedUser,
                      items: users.map((u) => DropdownMenuItem(
                        value: u,
                        child: Text('${u['name']} (${(u['userProfession'] as List?)?.map((p) => p['GroupName']).join(', ') ?? ''})'),
                      )).toList(),
                      onChanged: (value) {
                        setState(() => selectedUser = value);
                      },
                      validator: (value) => selectedUser == null ? 'Please select a user' : null,
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Select Item (Control Plan)
                    _buildDropdownField(
                      label: 'Select Item',
                      value: selectedControlPlan,
                      items: controlPlanOptions.map((option) => DropdownMenuItem(
                        value: option,
                        child: Text(option),
                      )).toList(),
                      onChanged: (value) {
                        setState(() => selectedControlPlan = value);
                      },
                      validator: (value) => selectedControlPlan == null ? 'Please select an item' : null,
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Comment
                    TextFormField(
                      controller: _commentController,
                      decoration: const InputDecoration(
                        labelText: 'Comment',
                        border: OutlineInputBorder(),
                        hintText: 'Add some comments...',
                      ),
                      maxLines: 3,
                      validator: (value) => value?.isEmpty == true ? 'Please add a comment' : null,
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Select Date
                    InkWell(
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (date != null) {
                          setState(() => selectedDate = date);
                        }
                      },
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Select Date',
                          border: const OutlineInputBorder(),
                          suffixIcon: const Icon(Icons.calendar_today),
                        ),
                        child: Text(
                          selectedDate != null 
                              ? DateFormat('yyyy-MM-dd').format(selectedDate!)
                              : 'Select a date',
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Select Drawing
                    _buildDropdownField(
                      label: 'Select Drawing',
                      value: selectedDrawing,
                      items: drawings.map((d) => DropdownMenuItem(
                        value: d,
                        child: Text(d['name'] ?? ''),
                      )).toList(),
                      onChanged: (value) {
                        setState(() => selectedDrawing = value);
                      },
                      validator: (value) => selectedDrawing == null ? 'Please select a drawing' : null,
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Drawing Preview
                    if (selectedDrawing != null) ...[
                      Text('Drawing Preview:', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      _buildDrawingPreview(),
                      const SizedBox(height: 16),
                    ],
                    
                    // Annotated PDFs
                    _buildFileUploadSection(
                      title: 'Annotated PDFs',
                      files: annotatedPdfs,
                      onAdd: _pickAnnotatedPdfs,
                      onRemove: (index) {
                        setState(() => annotatedPdfs.removeAt(index));
                      },
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Number of Marks
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            decoration: const InputDecoration(
                              labelText: 'Number of Marks',
                              border: OutlineInputBorder(),
                            ),
                            keyboardType: TextInputType.number,
                            onChanged: (value) {
                              setState(() => numberOfMarks = int.tryParse(value) ?? 0);
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton(
                          onPressed: () {
                            setState(() => numberOfMarks = numberOfMarks + 1);
                          },
                          child: const Text('Add Mark'),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Pictures for Marks
                    if (numberOfMarks > 0) ...[
                      Text('Pictures for Marks ($numberOfMarks):', 
                           style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      ...List.generate(numberOfMarks, (index) => _buildMarkPictureSection(index + 1)),
                      const SizedBox(height: 16),
                    ],
                    
                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSubmitting || !_isFormComplete() ? null : _submitForm,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.purple,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: isSubmitting
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text('Submit', style: TextStyle(fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
  
  Widget _buildDropdownField({
    required String label,
    required dynamic value,
    required List<DropdownMenuItem> items,
    required Function(dynamic) onChanged,
    String? Function(dynamic)? validator,
  }) {
    return DropdownButtonFormField(
      value: value,
      items: items,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: validator,
    );
  }
  
  Widget _buildDrawingPreview() {
    final mainDrawings = selectedDrawing?['mainDrawings'] as List? ?? [];
    final childDrawings = selectedDrawing?['childDrawings'] as List? ?? [];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (mainDrawings.isNotEmpty) ...[
          Text('Main Drawings:', style: Theme.of(context).textTheme.titleSmall),
          Wrap(
            spacing: 8,
            children: mainDrawings.map((drawing) => _buildDrawingItem(drawing)).toList(),
          ),
        ],
        if (childDrawings.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('SUBLEMENTARY DRAWINGs:', style: Theme.of(context).textTheme.titleSmall),
          Wrap(
            spacing: 8,
            children: childDrawings.map((drawing) => _buildDrawingItem(drawing)).toList(),
          ),
        ],
      ],
    );
  }
  
  Widget _buildDrawingItem(Map<String, dynamic> drawing) {
    return InkWell(
      onTap: () => _viewDrawing(drawing),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          children: [
            const Icon(Icons.picture_as_pdf, color: Colors.red, size: 32),
            const SizedBox(height: 4),
            Text(
              drawing['original'] ?? '',
              style: const TextStyle(fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildFileUploadSection({
    required String title,
    required List<File> files,
    required VoidCallback onAdd,
    required Function(int) onRemove,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(width: 16),
            ElevatedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add Files'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (files.isNotEmpty)
          ...files.asMap().entries.map((entry) {
            final index = entry.key;
            final file = entry.value;
            return ListTile(
              leading: const Icon(Icons.file_present),
              title: Text(file.path.split('/').last),
              trailing: IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () => onRemove(index),
              ),
            );
          }),
      ],
    );
  }
  
  Widget _buildMarkPictureSection(int markNumber) {
    final markPictures = pictures.where((p) => p['markNumber'] == markNumber).toList();
    
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Upload pictures for mark #$markNumber', 
                     style: Theme.of(context).textTheme.titleSmall),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: () => _pickPictures(markNumber),
                  icon: const Icon(Icons.add_photo_alternate),
                  label: const Text('Add Pictures'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (markPictures.isNotEmpty)
              ...markPictures.asMap().entries.map((entry) {
                final index = entry.key;
                final picture = entry.value;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: [
                        Image.file(
                          picture['file'],
                          height: 100,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          decoration: const InputDecoration(
                            labelText: 'Description',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (value) {
                            setState(() {
                              picture['description'] = value;
                            });
                          },
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              pictures.removeWhere((p) => p == picture);
                            });
                          },
                          icon: const Icon(Icons.delete),
                          label: const Text('Remove'),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
  
  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }
}