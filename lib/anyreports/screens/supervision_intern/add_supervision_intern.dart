import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'dart:convert';
import 'package:assurement/config/api_config.dart';
class AddSupervisionInternScreen extends StatefulWidget {
  const AddSupervisionInternScreen({super.key});

  @override
  State<AddSupervisionInternScreen> createState() => _AddSupervisionInternScreenState();
}

class _AddSupervisionInternScreenState extends State<AddSupervisionInternScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _whatController = TextEditingController();
  final TextEditingController _whenController = TextEditingController();
  final TextEditingController _whereController = TextEditingController();
  final TextEditingController _professionController = TextEditingController();
  final TextEditingController _recipientsController = TextEditingController();
  final TextEditingController _executedDateController = TextEditingController();
  
  bool _isSubmitting = false;
  String? _projectId;
  String? _companyId;
  String? _currentProjectName;
  String? _selectedTitle;
  String? _selectedWhat;
  String? _selectedWhen;
  String? _selectedWhere;
  Map<String, dynamic>? _selectedProfession; // Changed from String? to Map<String, dynamic>?
  List<String> _selectedRecipients = [];
  List<Map<String, dynamic>> _professions = [];
  List<Map<String, dynamic>> _users = [];

  // Predefined options from dashboard
  final List<String> _titleOptions = [
    'Process - Project Review',
    'Miscellaneous',
    'Controls for the contractor'
  ];

  final List<String> _whatOptions = [
    'Consistency in project materials (drawings/descriptions/contract)',
    'Planning of execution method incl. Risk assessment (work environment) and establishment of KS and APV folders.',
    'Photo registration of existing conditions has been carried out.',
    'Submission of KS materials to Construction Management.',
    'Submission of APV Folder to Construction Management.',
    'Submitted completed KS continuously to construction management, in connection with construction meetings or monthly digitally.',
    'Controlled execution of receiving and process control, including inspection notes for deficiencies and errors.',
    'Master review/final inspection, including verification that there is a quality assurance for the completed work.'
  ];

  final List<String> _whenOptions = [
    'During process/project review',
    'Before kickoff meeting',
    'Before startup',
    'At construction meetings or via email',
    'Continuously, but at least every 14 days and possibly before the construction meeting',
    'Before closing off hidden building components, and before handing over sections or surfaces to another contractor. And upon completion of their work'
  ];

  final List<String> _whereOptions = [
    'Documented in Item in Ks-material.',
    'Generally',
    'Documented in the KS Folder.'
  ];

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _whatController.dispose();
    _whenController.dispose();
    _whereController.dispose();
    _professionController.dispose();
    _recipientsController.dispose();
    _executedDateController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      _projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
      _companyId = prefs.getString('companyId');
      _currentProjectName = prefs.getString('current_project_name');
      
      print('Loaded user data:');
      print('Project ID: $_projectId');
      print('Company ID: $_companyId');
      print('Project Name: $_currentProjectName');
      
      if (_projectId == null || _projectId!.isEmpty) {
        _showError('Project ID not found. Please select a project first.');
        return;
      }
      
      if (_companyId == null || _companyId!.isEmpty) {
        _showError('Company ID not found. Please login again.');
        return;
      }
      
    } catch (e) {
      print('Error loading saved data: $e');
      _showError('Failed to load saved data: ${e.toString()}');
    }
    
    // Load professions and users after user data is loaded
    await _loadProfessions();
    await _loadUsers();
  }

  Future<void> _loadProfessions() async {
    try {
      // Try company-specific professions first
      final url = '${ApiConfig.baseUrl}/get-company-professions?companyId=$_companyId&projectId=$_projectId';
      print('Loading professions from: $url');
      
      final response = await http.get(Uri.parse(url));
      
      print('Professions response status: ${response.statusCode}');
      print('Professions response body: ${response.body}');

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        if (data.isNotEmpty) {
                  setState(() {
          _professions = data.cast<Map<String, dynamic>>();
        });
        print('Loaded ${_professions.length} company professions');
        if (_professions.isNotEmpty) {
          print('Sample profession object: ${_professions.first}');
        }
          return;
        }
      }
      
      // If company professions are empty, load global professions
      print('Company professions empty, loading global professions...');
      final globalResponse = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-global-professions'));
      
      if (globalResponse.statusCode == 200) {
        final List<dynamic> globalData = json.decode(globalResponse.body);
        setState(() {
          _professions = globalData.cast<Map<String, dynamic>>();
        });
        print('Loaded ${_professions.length} global professions');
        if (_professions.isNotEmpty) {
          print('Sample global profession object: ${_professions.first}');
        }
      }
    } catch (e) {
      print('Error loading professions: $e');
    }
  }

  Future<void> _loadUsers() async {
    try {
      final url = '${ApiConfig.baseUrl}/get-users?projectId=$_projectId';
      print('Loading users from: $url');
      
      final response = await http.get(Uri.parse(url));
      
      print('Users response status: ${response.statusCode}');
      print('Users response body: ${response.body}');

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _users = data.cast<Map<String, dynamic>>();
        });
        print('Loaded ${_users.length} users');
      }
    } catch (e) {
      print('Error loading users: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _submitSupervisionIntern() async {
    print('Submitting supervision intern report...');
    print('Selected title: $_selectedTitle');
    print('Selected what: $_selectedWhat');
    print('Selected when: $_selectedWhen');
    print('Selected where: $_selectedWhere');
    print('Selected profession: $_selectedProfession');
    print('Selected recipients: $_selectedRecipients');
    print('Executed date: ${_executedDateController.text}');
    
    if (_selectedTitle == null || _selectedTitle!.isEmpty) {
      _showError('Please select a title');
      return;
    }

    if (_selectedWhat == null || _selectedWhat!.isEmpty) {
      _showError('Please select what');
      return;
    }

    if (_selectedWhen == null || _selectedWhen!.isEmpty) {
      _showError('Please select when');
      return;
    }

    if (_selectedWhere == null || _selectedWhere!.isEmpty) {
      _showError('Please select where');
      return;
    }

    if (_selectedProfession == null || _selectedProfession!['_id'] == null || _selectedProfession!['_id']!.isEmpty) {
      _showError('Please select a profession');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // Create multipart request for file upload support
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/store-super'),
      );

      // Add text fields
      request.fields['title'] = _selectedTitle ?? '';
      request.fields['what'] = _selectedWhat ?? '';
      request.fields['when'] = _selectedWhen ?? '';
      request.fields['where'] = _selectedWhere ?? '';
      request.fields['profession'] = _selectedProfession!['_id'];
      request.fields['professionObject'] = json.encode(_selectedProfession); // Store complete profession object
      request.fields['users'] = _selectedRecipients.join(',');
      request.fields['scope'] = '100'; // Default value as requested
      request.fields['executedDate'] = _executedDateController.text.trim();
      request.fields['companyId'] = _companyId ?? '';
      request.fields['projectsId'] = _projectId ?? '';

      print('Sending supervision intern request...');
      print('URL: ${request.url}');
      print('Fields: ${request.fields}');
      print('Selected profession object: $_selectedProfession');
      print('Profession object JSON: ${json.encode(_selectedProfession)}');
      
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      final responseData = json.decode(response.body);

      if (response.statusCode == 201) {
        _showSuccess('Supervision intern report added successfully');
        Navigator.of(context).pop(true); // Return true to indicate success
      } else {
        _showError('Failed to add supervision intern report: ${responseData['error'] ?? 'Unknown error'}');
      }
    } catch (e) {
      print('Error submitting supervision intern: $e');
      _showError('Error submitting supervision intern report: ${e.toString()}');
    } finally {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  void _showTitleDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select Title'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _titleOptions.length,
              itemBuilder: (context, index) {
                final title = _titleOptions[index];
                return ListTile(
                  title: Text(title),
                  onTap: () {
                    setState(() {
                      _selectedTitle = title;
                      _titleController.text = title;
                    });
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _showWhatDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select What'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _whatOptions.length,
              itemBuilder: (context, index) {
                final what = _whatOptions[index];
                return ListTile(
                  title: Text(what),
                  onTap: () {
                    setState(() {
                      _selectedWhat = what;
                      _whatController.text = what;
                    });
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _showWhenDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select When'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _whenOptions.length,
              itemBuilder: (context, index) {
                final when = _whenOptions[index];
                return ListTile(
                  title: Text(when),
                  onTap: () {
                    setState(() {
                      _selectedWhen = when;
                      _whenController.text = when;
                    });
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _showWhereDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select Where'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _whereOptions.length,
              itemBuilder: (context, index) {
                final where = _whereOptions[index];
                return ListTile(
                  title: Text(where),
                  onTap: () {
                    setState(() {
                      _selectedWhere = where;
                      _whereController.text = where;
                    });
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _showProfessionDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select Profession'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _professions.length,
              itemBuilder: (context, index) {
                final profession = _professions[index];
                return ListTile(
                  title: Text('${profession['GroupName']} - ${profession['SubjectMatterId']}'),
                  onTap: () {
                    print('Selected profession object: $profession');
                    setState(() {
                      _selectedProfession = profession;
                      _professionController.text = '${profession['GroupName']} - ${profession['SubjectMatterId']}';
                    });
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _showRecipientsDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select Recipients'),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setDialogState) {
              return SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ..._users.map((user) {
                      final isSelected = _selectedRecipients.contains(user['_id']);
                      return CheckboxListTile(
                        title: Text('${user['name'] ?? user['username']} - ${user['role'] ?? 'User'}'),
                        value: isSelected,
                        onChanged: (bool? value) {
                          setDialogState(() {
                            if (value == true) {
                              _selectedRecipients.add(user['_id']);
                            } else {
                              _selectedRecipients.remove(user['_id']);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ],
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _recipientsController.text = _selectedRecipients.join(', ');
                });
                Navigator.of(context).pop();
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Add Supervision Intern Report',
          style: GoogleFonts.lato(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFF001F54),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Current Project Information
            if (_currentProjectName != null && _currentProjectName!.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF001F54),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.work,
                      color: Colors.white,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Current Project',
                            style: GoogleFonts.lato(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            _currentProjectName!,
                            style: GoogleFonts.lato(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // Scope Field (Read-only)
            Text(
              'Scope *',
              style: GoogleFonts.lato(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              enabled: false,
              decoration: InputDecoration(
                hintText: '100',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Default value: 100',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 16),

            // Executed Date Field
            Text(
              'Executed Date',
              style: GoogleFonts.lato(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _executedDateController,
              decoration: InputDecoration(
                hintText: 'Select date',
                suffixIcon: const Icon(Icons.calendar_today),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2030),
                );
                if (date != null) {
                  _executedDateController.text = date.toIso8601String().split('T')[0];
                }
              },
              readOnly: true,
            ),

            const SizedBox(height: 16),

            // Title Field
            Text(
              'Title *',
              style: GoogleFonts.lato(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _titleController,
              readOnly: true,
              onTap: _showTitleDialog,
              decoration: InputDecoration(
                hintText: 'Select title',
                suffixIcon: const Icon(Icons.arrow_drop_down),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),

            const SizedBox(height: 16),

            // What Field
            Text(
              'What *',
              style: GoogleFonts.lato(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _whatController,
              readOnly: true,
              onTap: _showWhatDialog,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Select what',
                suffixIcon: const Icon(Icons.arrow_drop_down),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),

            const SizedBox(height: 16),

            // When Field
            Text(
              'When *',
              style: GoogleFonts.lato(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _whenController,
              readOnly: true,
              onTap: _showWhenDialog,
              decoration: InputDecoration(
                hintText: 'Select when',
                suffixIcon: const Icon(Icons.arrow_drop_down),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),

            const SizedBox(height: 16),

            // Where Field
            Text(
              'Where *',
              style: GoogleFonts.lato(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _whereController,
              readOnly: true,
              onTap: _showWhereDialog,
              decoration: InputDecoration(
                hintText: 'Select where',
                suffixIcon: const Icon(Icons.arrow_drop_down),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),

            const SizedBox(height: 16),

            // Profession Field
            Text(
              'Profession *',
              style: GoogleFonts.lato(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _professionController,
              readOnly: true,
              onTap: _showProfessionDialog,
              decoration: InputDecoration(
                hintText: 'Select profession',
                suffixIcon: const Icon(Icons.arrow_drop_down),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),

            const SizedBox(height: 16),

            // Recipients Field
            Text(
              'Recipients',
              style: GoogleFonts.lato(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _recipientsController,
              readOnly: true,
              onTap: _showRecipientsDialog,
              decoration: InputDecoration(
                hintText: 'Select recipients',
                suffixIcon: const Icon(Icons.arrow_drop_down),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),

            const SizedBox(height: 24),

            // Submit Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitSupervisionIntern,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF001F54),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Add Supervision Intern Report',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
} 