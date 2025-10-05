import 'dart:convert';
import 'package:assurement/config/api_config.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AddStaticControlPlanScreen extends StatefulWidget {
  final String companyId;
  final String projectId;

  const AddStaticControlPlanScreen({
    super.key,
    required this.companyId,
    required this.projectId,
  });

  @override
  State<AddStaticControlPlanScreen> createState() => _AddStaticControlPlanScreenState();
}

class _AddStaticControlPlanScreenState extends State<AddStaticControlPlanScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Form controllers
  final _xController = TextEditingController();
  final _textController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  
  // Form data
  Map<String, dynamic>? selectedProfession;
  String? selectedItem;
  Map<String, dynamic>? selectedIndependentController;
  String? selectedExc;
  String? selectedCc;
  String selectedPoint = 'yes'; // Set to 'yes' by default
  
  // Lists for dropdowns
  List<Map<String, dynamic>> professions = [];
  List<Map<String, dynamic>> independentControllers = [];
  
  // User role
  String? userRole;
  
  // Loading states
  bool isLoading = false;
  bool isSubmitting = false;
  
  // Static Control Item options
  final List<String> controlPlanItems = [
    'Load on Load structures',
    'Concrete structures',
    'Steel structures',
    'Composite structures',
    'Timber structures',
    'Masonry',
    'Geotechnics',
    'Seismic areas',
    'EN 1520 Lightweight concrete',
    'EN 12602 Aerated Concrete',
  ];

  // EXC options
  final List<String> excOptions = [
    'EXC1',
    'EXC2',
    'EXC3',
    'EXC4',
  ];

  // CC options
  final List<String> ccOptions = [
    'kk1',
    'kk2',
    'kk3',
    'kk4',
  ];


  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      isLoading = true;
    });

    try {
      // Load user role
      await _loadUserRole();
      
      await Future.wait([
        _fetchProfessions(),
        _fetchIndependentControllers(),
      ]);
    } catch (e) {
      _showErrorSnackBar('Error loading data: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _loadUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      userRole = prefs.getString('selected_login_role') ?? prefs.getString('user_role');
    });
  }

  Future<void> _fetchProfessions() async {
    try {
      // First get already added control plans
      final response1 = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-gammas?companyId=${widget.companyId}&projectId=${widget.projectId}'),
      );
      
      if (response1.statusCode == 200) {
        final alreadyAddedControlPlans = json.decode(response1.body) as List;
        
        // Then get all professions
        final response2 = await http.get(
          Uri.parse('${ApiConfig.baseUrl}/get-company-professions?companyId=${widget.companyId}&projectId=${widget.projectId}'),
        );
        
        if (response2.statusCode == 200) {
          final allProfessions = json.decode(response2.body) as List;
          
          // Filter out only already added professions, but show all others regardless of EuroCode/Static_report
          final filteredProfessions = allProfessions.where((profession) {
            // Check if already added
            final isAlreadyAdded = alreadyAddedControlPlans.any((control) => 
              control['profession'] != null && 
              control['profession']['_id'] == profession['_id']
            );
            
            return !isAlreadyAdded;
          }).toList();
          
          setState(() {
            professions = filteredProfessions.cast<Map<String, dynamic>>();
          });
        }
      }
    } catch (e) {
      print('Error fetching professions: $e');
    }
  }

  Future<void> _fetchIndependentControllers() async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-filter-users'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'companyId': widget.companyId,
          'projectId': widget.projectId,
          'roles': ['Independent Controller'],
        }),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List;
        setState(() {
          independentControllers = data.cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      print('Error fetching independent controllers: $e');
    }
  }



  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (selectedProfession == null) {
      _showErrorSnackBar('Please select a profession');
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/store-gamma'),
      );

      // Add required fields
      request.fields['profession'] = json.encode(selectedProfession!);
      request.fields['item'] = selectedItem ?? '';
      request.fields['x'] = _xController.text;
      request.fields['text'] = _textController.text;
      request.fields['exc'] = selectedExc ?? '';
      request.fields['cc'] = selectedCc ?? '';
      request.fields['name'] = _nameController.text;
      request.fields['email'] = _emailController.text;
      request.fields['point'] = selectedPoint;
      request.fields['projectsId'] = widget.projectId;
      request.fields['companyId'] = widget.companyId;

      // Add optional fields only if they have values (omit if null/empty)
      if (selectedIndependentController != null) {
        request.fields['independentController'] = json.encode(selectedIndependentController!);
      }

      final response = await request.send();

      if (response.statusCode == 201) {
        _showSuccessSnackBar('Static control plan added successfully!');
        Navigator.pop(context, true); // Return true to indicate success
      } else {
        _showErrorSnackBar('Failed to add control plan: ${response.statusCode}');
      }
    } catch (e) {
      _showErrorSnackBar('Error submitting form: $e');
    } finally {
      setState(() {
        isSubmitting = false;
      });
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String? value,
    required String hint,
    required List<DropdownMenuItem<String>> items,
    required Function(String?) onChanged,
    bool isRequired = false,
    IconData? icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: const Color(0xFF001F54)),
                const SizedBox(width: 8),
              ],
              Text(
                '$label${isRequired ? ' *' : ''}',
                style: GoogleFonts.lato(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: const Color(0xFF374151),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: value,
            hint: Text(
              hint,
              style: GoogleFonts.lato(color: const Color(0xFF9CA3AF)),
            ),
            items: items,
            onChanged: onChanged,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF001F54), width: 2),
              ),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            style: GoogleFonts.lato(
              fontSize: 14,
              color: const Color(0xFF374151),
            ),
            validator: isRequired ? (value) {
              if (value == null || value.isEmpty) {
                return 'This field is required';
              }
              return null;
            } : null,
          ),
        ],
      ),
    );
  }

  Widget _buildAutocompleteField({
    required String label,
    required Map<String, dynamic>? value,
    required String hint,
    required List<Map<String, dynamic>> options,
    required Function(Map<String, dynamic>?) onChanged,
    bool isRequired = false,
    IconData? icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: const Color(0xFF001F54)),
                const SizedBox(width: 8),
              ],
              Text(
                '$label${isRequired ? ' *' : ''}',
                style: GoogleFonts.lato(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: const Color(0xFF374151),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Autocomplete<Map<String, dynamic>>(
            fieldViewBuilder: (context, textEditingController, focusNode, onFieldSubmitted) {
              return TextFormField(
                controller: textEditingController,
                focusNode: focusNode,
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: GoogleFonts.lato(color: const Color(0xFF9CA3AF)),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF001F54), width: 2),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  suffixIcon: value != null
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: Color(0xFF6B7280)),
                          onPressed: () {
                            textEditingController.clear();
                            onChanged(null);
                          },
                        )
                      : null,
                ),
                style: GoogleFonts.lato(
                  fontSize: 14,
                  color: const Color(0xFF374151),
                ),
                validator: isRequired ? (value) {
                  if (selectedProfession == null) {
                    return 'This field is required';
                  }
                  return null;
                } : null,
              );
            },
            optionsBuilder: (TextEditingValue textEditingValue) {
              if (textEditingValue.text.isEmpty) {
                return options;
              }
              return options.where((option) {
                final name = option['name']?.toString().toLowerCase() ?? '';
                final groupName = option['GroupName']?.toString().toLowerCase() ?? '';
                return name.contains(textEditingValue.text.toLowerCase()) ||
                       groupName.contains(textEditingValue.text.toLowerCase());
              });
            },
            displayStringForOption: (Map<String, dynamic> option) {
              return option['name'] ?? option['GroupName'] ?? '';
            },
            onSelected: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
    bool isRequired = false,
    int maxLines = 1,
    IconData? icon,
    TextInputType? keyboardType,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: const Color(0xFF001F54)),
                const SizedBox(width: 8),
              ],
              Text(
                '$label${isRequired ? ' *' : ''}',
                style: GoogleFonts.lato(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: const Color(0xFF374151),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: GoogleFonts.lato(color: const Color(0xFF9CA3AF)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF001F54), width: 2),
              ),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            style: GoogleFonts.lato(
              fontSize: 14,
              color: const Color(0xFF374151),
            ),
            validator: isRequired ? (value) {
              if (value == null || value.isEmpty) {
                return 'This field is required';
              }
              return null;
            } : null,
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Add Static Control Plan',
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
      body: isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 20,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const CircularProgressIndicator(
                      color: Color(0xFF001F54),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Loading form data...',
                    style: GoogleFonts.lato(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF001F54),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.assignment_add,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Static Control Plan',
                                      style: GoogleFonts.lato(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    Text(
                                      'Add a new static control plan for this project',
                                      style: GoogleFonts.lato(
                                        color: const Color.fromARGB(179, 215, 175, 175),
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Form Fields
                    // Select Profession
                    _buildAutocompleteField(
                      label: 'Select Profession',
                      value: selectedProfession,
                      hint: 'Search and select profession...',
                      options: professions,
                      onChanged: (value) {
                        if (value != null) {
                          // Check if profession has EuroCode and Static_report = 'Y'
                          final hasEuroCode = value['EuroCode'] != null && 
                                            value['EuroCode'].toString().isNotEmpty;
                          final hasStaticReport = value['Static_report'] == 'Y';
                          
                          if (hasEuroCode && hasStaticReport) {
                            setState(() {
                              selectedProfession = value;
                            });
                          } else {
                            _showErrorSnackBar("you can't submit this checklist against this profession");
                            setState(() {
                              selectedProfession = null;
                            });
                          }
                        } else {
                          setState(() {
                            selectedProfession = value;
                          });
                        }
                      },
                      isRequired: true,
                      icon: Icons.work,
                    ),
                    
                    // Static Control Item
                    _buildDropdownField(
                      label: 'Static Control Item',
                      value: selectedItem,
                      hint: 'Select Item...',
                      items: controlPlanItems.map((item) {
                        return DropdownMenuItem<String>(
                          value: item,
                          child: Text(item),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedItem = value;
                        });
                      },
                      icon: Icons.list_alt,
                    ),
                    
                    // Select Independent Controller
                    _buildAutocompleteField(
                      label: 'Select Independent Controller',
                      value: selectedIndependentController,
                      hint: 'Search and select independent Controller...',
                      options: independentControllers,
                      onChanged: (value) {
                        setState(() {
                          selectedIndependentController = value;
                        });
                      },
                      icon: Icons.person,
                    ),
                    
                    // Number X
                    _buildTextField(
                      label: 'Number X',
                      controller: _xController,
                      hint: 'Enter number X...',
                      icon: Icons.numbers,
                      keyboardType: TextInputType.number,
                    ),
                    
                    // Special Text
                    _buildTextField(
                      label: 'Special Text',
                      controller: _textController,
                      hint: 'Enter special text...',
                      icon: Icons.text_fields,
                    ),
                    
                    // EXC class 1-4
                    _buildDropdownField(
                      label: 'EXC class 1-4',
                      value: selectedExc,
                      hint: 'Select Item...',
                      items: excOptions.map((exc) {
                        return DropdownMenuItem<String>(
                          value: exc,
                          child: Text(exc),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedExc = value;
                        });
                      },
                      icon: Icons.code,
                    ),
                    
                    // CC class 1-4
                    _buildDropdownField(
                      label: 'CC class 1-4',
                      value: selectedCc,
                      hint: 'Select Item...',
                      items: ccOptions.map((cc) {
                        return DropdownMenuItem<String>(
                          value: cc,
                          child: Text(cc),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedCc = value;
                        });
                      },
                      icon: Icons.copy,
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSubmitting ? null : _submitForm,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF001F54),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                        child: isSubmitting
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    'Adding Control Plan...',
                                    style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                                  ),
                                ],
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.add),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Add Static Control Plan',
                                    style: GoogleFonts.lato(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  @override
  void dispose() {
    _xController.dispose();
    _textController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }
} 