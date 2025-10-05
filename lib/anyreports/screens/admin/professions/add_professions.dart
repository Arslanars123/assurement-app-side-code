import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:assurement/config/api_config.dart';

class Profession {
  final String id;
  final String groupName;
  final List<String> euroCode;
  final String? professionID;
  final String? companyId;
  final List<String>? projectsId;
  final String? subjectMatterId;
  final String? staticReport;
  final String? qualityReport;

  Profession({
    required this.id,
    required this.groupName,
    required this.euroCode,
    this.professionID,
    this.companyId,
    this.projectsId,
    this.subjectMatterId,
    this.staticReport,
    this.qualityReport,
  });

  factory Profession.fromJson(Map<String, dynamic> json) {
    List<String> euroCodes = [];
    if (json['EuroCode'] != null) {
      if (json['EuroCode'] is List) {
        euroCodes = (json['EuroCode'] as List).map((e) => e.toString()).toList();
      } else {
        euroCodes = [json['EuroCode'].toString()];
      }
    }

    return Profession(
      id: json['_id'] ?? '',
      groupName: json['GroupName'] ?? '',
      euroCode: euroCodes,
      professionID: json['professionID'],
      companyId: json['companyId'],
      projectsId: json['projectsId'] != null 
          ? List<String>.from(json['projectsId'].map((e) => e.toString())) 
          : null,
      subjectMatterId: json['SubjectMatterId'],
      staticReport: json['Static_report'],
      qualityReport: json['Quality_report'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'GroupName': groupName,
      'EuroCode': euroCode,
      'professionID': professionID ?? id,
      'companyId': companyId,
      'projectsId': projectsId,
      'SubjectMatterId': subjectMatterId,
      'Static_report': staticReport,
      'Quality_report': qualityReport,
    };
  }

  Profession copyWith({
    String? id,
    String? groupName,
    List<String>? euroCode,
    String? professionID,
    String? companyId,
    List<String>? projectsId,
    String? subjectMatterId,
    String? staticReport,
    String? qualityReport,
  }) {
    return Profession(
      id: id ?? this.id,
      groupName: groupName ?? this.groupName,
      euroCode: euroCode ?? this.euroCode,
      professionID: professionID ?? this.professionID,
      companyId: companyId ?? this.companyId,
      projectsId: projectsId ?? this.projectsId,
      subjectMatterId: subjectMatterId ?? this.subjectMatterId,
      staticReport: staticReport ?? this.staticReport,
      qualityReport: qualityReport ?? this.qualityReport,
    );
  }
}

class AddProfessionsScreenCompany extends StatefulWidget {
  final String companyId;

  const AddProfessionsScreenCompany({
    Key? key,
    required this.companyId,
  }) : super(key: key);

  @override
  State<AddProfessionsScreenCompany> createState() => _AddProfessionsScreenState();
}

class _AddProfessionsScreenState extends State<AddProfessionsScreenCompany> {
  List<Profession> _selectedProfessions = [];
  List<Profession> _professions = [];
  bool _isSubmitting = false;
  bool _isLoading = true;
  String searchQuery = '';
  Map<String, bool> _selectedStates = {};

  @override
  void initState() {
    super.initState();
    _fetchProfessions();
  }

  Future<void> _fetchProfessions() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      // Fetch company professions
      final response1 = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-company-professions?companyId=${widget.companyId}'),
      );
      final List<dynamic> companyProfessionsJson = json.decode(response1.body);
      print('Company professions response: ${companyProfessionsJson.length} items');
      
      final companyProfessions = companyProfessionsJson
          .map((json) => Profession.fromJson(json))
          .toList();

      // Fetch global professions
      final response2 = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-global-professions'),
      );
      final List<dynamic> allProfessionsJson = json.decode(response2.body);
      print('Global professions response: ${allProfessionsJson.length} items');
      
      final allProfessions = allProfessionsJson
          .map((json) => Profession.fromJson(json))
          .toList();

      // Filter professions that are not already in company
      final filteredProfessions = allProfessions.where((profession) {
        // Filter out professions without a proper name
        if (profession.groupName.isEmpty || profession.groupName.trim().isEmpty) {
          return false;
        }
        
        // Check if profession is already in company
        final isAlreadyInCompany = companyProfessions.any(
          (cp) => cp.professionID == profession.id,
        );
        
        // Filter out professions already in company
        return !isAlreadyInCompany;
      }).toList();

      print('Filtered professions: ${filteredProfessions.length} items');

      setState(() {
        _professions = filteredProfessions;
        _isLoading = false;
        // Initialize selection states
        for (var profession in filteredProfessions) {
          _selectedStates[profession.id] = false;
        }
      });
    } catch (error) {
      print('Error fetching professions: $error');
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error fetching professions: $error')),
      );
    }
  }

  void _toggleProfessionSelection(Profession profession) {
    setState(() {
      _selectedStates[profession.id] = !(_selectedStates[profession.id] ?? false);
      
      if (_selectedStates[profession.id] == true) {
        if (!_selectedProfessions.any((p) => p.id == profession.id)) {
          _selectedProfessions.add(profession);
        }
      } else {
        _selectedProfessions.removeWhere((p) => p.id == profession.id);
      }
    });
  }

  List<Profession> get _filteredProfessions {
    if (searchQuery.isEmpty) {
      return _professions;
    }
    return _professions.where((profession) {
      final name = profession.groupName.toLowerCase();
      final subjectMatterId = profession.subjectMatterId?.toLowerCase() ?? '';
      final query = searchQuery.toLowerCase();
      return name.contains(query) || subjectMatterId.contains(query);
    }).toList();
  }

  Future<void> _submitSelectedProfessions() async {
    if (_selectedProfessions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one profession'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    int successCount = 0;
    int totalCount = _selectedProfessions.length;

    for (int i = 0; i < _selectedProfessions.length; i++) {
      final profession = _selectedProfessions[i];
      
      try {
        // Transform profession for company addition
        final professionData = {
          ...profession.toJson(),
          'companyId': widget.companyId,
          'professionID': profession.id,
        };

        print('Adding profession ${i + 1}/$totalCount: ${profession.groupName}');

        final response = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/add/professions_in_a_company'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'professions': [professionData],
          }),
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          successCount++;
          print('Successfully added: ${profession.groupName}');
        } else {
          print('Failed to add: ${profession.groupName} - ${response.statusCode}');
        }
      } catch (error) {
        print('Error adding profession ${profession.groupName}: $error');
      }
    }

    if (mounted) {
      setState(() {
        _isSubmitting = false;
        _selectedProfessions.clear();
        // Reset all selection states
        for (var key in _selectedStates.keys) {
          _selectedStates[key] = false;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully added $successCount out of $totalCount professions'),
          backgroundColor: successCount == totalCount ? Colors.green : Colors.orange,
        ),
      );

      // Navigate back after a short delay
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          Navigator.of(context).pop();
        }
      });
    }
  }

  Widget _buildProfessionCard(Profession profession) {
    final isSelected = _selectedStates[profession.id] ?? false;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? const Color(0xFF001F54) : Colors.grey.shade200,
          width: isSelected ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _toggleProfessionSelection(profession),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Checkbox
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF001F54) : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isSelected ? const Color(0xFF001F54) : Colors.grey.shade400,
                    width: 2,
                  ),
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 16,
                      )
                    : null,
              ),
              const SizedBox(width: 16),
              // Profession details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profession.groupName,
                      style: GoogleFonts.lato(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Subject Matter: ${profession.subjectMatterId ?? 'N/A'}',
                      style: GoogleFonts.lato(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    // Show Static Report and Quality Report status if available
                    if (profession.staticReport != null || profession.qualityReport != null)
                      Row(
                        children: [
                          if (profession.staticReport != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: profession.staticReport == 'Y' 
                                    ? Colors.green.withOpacity(0.1) 
                                    : Colors.grey.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: profession.staticReport == 'Y' 
                                      ? Colors.green.withOpacity(0.3) 
                                      : Colors.grey.withOpacity(0.3),
                                ),
                              ),
                              child: Text(
                                'Static: ${profession.staticReport}',
                                style: GoogleFonts.lato(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: profession.staticReport == 'Y' 
                                      ? Colors.green.shade700 
                                      : Colors.grey.shade600,
                                ),
                              ),
                            ),
                          if (profession.staticReport != null && profession.qualityReport != null)
                            const SizedBox(width: 8),
                          if (profession.qualityReport != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: profession.qualityReport == 'Y' 
                                    ? Colors.blue.withOpacity(0.1) 
                                    : Colors.grey.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: profession.qualityReport == 'Y' 
                                      ? Colors.blue.withOpacity(0.3) 
                                      : Colors.grey.withOpacity(0.3),
                                ),
                              ),
                              child: Text(
                                'Quality: ${profession.qualityReport}',
                                style: GoogleFonts.lato(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: profession.qualityReport == 'Y' 
                                      ? Colors.blue.shade700 
                                      : Colors.grey.shade600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 2),
                    // Show EuroCode if available
                    if (profession.euroCode.isNotEmpty)
                      Text(
                        'EuroCode: ${profession.euroCode.join(', ')}',
                        style: GoogleFonts.lato(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                  ],
                ),
              ),
              // Selection indicator
              if (isSelected)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF001F54).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Selected',
                    style: GoogleFonts.lato(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF001F54),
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'Add Professions',
          style: GoogleFonts.lato(
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: Column(
        children: [
          // Search Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search available professions...',
                hintStyle: GoogleFonts.lato(
                  color: const Color(0xFF9CA3AF),
                  fontWeight: FontWeight.w500,
                ),
                prefixIcon: const Icon(Icons.search, color: Color(0xFF6B7280)),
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
                contentPadding: const EdgeInsets.all(16),
              ),
              style: GoogleFonts.lato(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF374151),
              ),
              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                });
              },
            ),
          ),
          
          // Selected count indicator
          if (_selectedProfessions.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF001F54).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF001F54).withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    color: const Color(0xFF001F54),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_selectedProfessions.length} profession${_selectedProfessions.length == 1 ? '' : 's'} selected',
                    style: GoogleFonts.lato(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF001F54),
                    ),
                  ),
                ],
              ),
            ),
          
          // Professions list
          Expanded(
            child: _isLoading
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
                          'Loading available professions...',
                          style: GoogleFonts.lato(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  )
                : _filteredProfessions.isEmpty
                    ? Center(
                        child: Container(
                          margin: const EdgeInsets.all(16),
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 20,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEE2E2),
                                  borderRadius: BorderRadius.circular(50),
                                ),
                                child: const Icon(
                                  Icons.work_off,
                                  size: 48,
                                  color: Color(0xFFEF4444),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No Available Professions',
                                style: GoogleFonts.lato(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFFEF4444),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'All professions are already added to this company',
                                style: GoogleFonts.lato(
                                  fontSize: 14,
                                  color: const Color(0xFF6B7280),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _filteredProfessions.length,
                        itemBuilder: (context, index) {
                          final profession = _filteredProfessions[index];
                          return _buildProfessionCard(profession);
                        },
                      ),
          ),
        ],
      ),
      bottomNavigationBar: _selectedProfessions.isNotEmpty
          ? Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submitSelectedProfessions,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF001F54),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: _isSubmitting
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
                                'Adding Professions...',
                                style: GoogleFonts.lato(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            'Add ${_selectedProfessions.length} Profession${_selectedProfessions.length == 1 ? '' : 's'}',
                            style: GoogleFonts.lato(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
