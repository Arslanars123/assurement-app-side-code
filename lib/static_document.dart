import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';
//============================= MODELS =============================
class StaticDocument {
  final String id;
  final String specialText;
  final String subjectMatter;
  final String controlOf;
  final String subject;
  final String constructionPart;
  final String controlMethod;
  final bool isSubmitted;

  StaticDocument({
    required this.id,
    required this.specialText,
    required this.subjectMatter,
    required this.controlOf,
    required this.subject,
    required this.constructionPart,
    required this.controlMethod,
    required this.isSubmitted,
  });

  factory StaticDocument.fromJson(Map<String, dynamic> json) {
    return StaticDocument(
      id: json['_id'] ?? '',
      specialText: json['specialText'] ?? '',
      subjectMatter: json['subjectMatter'] ?? '',
      controlOf: json['controlOf'] ?? '',
      subject: json['subject'] ?? '',
      constructionPart: json['constructionPart'] ?? '',
      controlMethod: json['controlMethod'] ?? '',
      isSubmitted: json['isSubmitted'] ?? false,
    );
  }
}

//============================= API SERVICE =============================
class StaticDocumentApiService {
  static const String companyId = '6818f8963183bce6ec70c141';
  static const String projectId = '6818f8ac3183bce6ec70c142';

  static Future<List<StaticDocument>> getStaticDocuments(String? professionId) async {
    try {
      String url = '${ApiConfig.baseUrl}/get-static-documents?projectId=$projectId&companyId=$companyId';
      if (professionId != null && professionId.isNotEmpty) {
        url += '&professionId=$professionId';
      }
      
      final response = await http.get(Uri.parse(url));
      
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => StaticDocument.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load static documents: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  static Future<List<Map<String, String>>> getProfessions() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-professions?companyId=$companyId&projectId=$projectId')
      );
      
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((profession) => <String, String>{
          'id': (profession['SubjectMatterId'] ?? '').toString(),
          'label': (profession['name'] ?? profession['SubjectMatterId'] ?? '').toString(),
        }).toList();
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

  static Future<void> submitTask(String documentId) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/submit-static-document'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'documentId': documentId,
          'projectId': projectId,
          'companyId': companyId,
        }),
      );
      
      if (response.statusCode != 200) {
        throw Exception('Failed to submit task: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }
}

//============================= MAIN VIEW =============================
class StaticDocumentChecklistScreen extends StatefulWidget {
  const StaticDocumentChecklistScreen({super.key});

  @override
  State<StaticDocumentChecklistScreen> createState() => _StaticDocumentChecklistScreenState();
}

class _StaticDocumentChecklistScreenState extends State<StaticDocumentChecklistScreen> {
  List<StaticDocument> _allDocuments = [];
  List<StaticDocument> _filteredDocuments = [];
  List<Map<String, String>> _professions = [];
  bool _isLoading = true;
  String? _selectedProfession;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      // Load professions and documents in parallel
      final results = await Future.wait([
        StaticDocumentApiService.getProfessions(),
        StaticDocumentApiService.getStaticDocuments(_selectedProfession),
      ]);

      setState(() {
        _professions = results[0] as List<Map<String, String>>;
        _allDocuments = results[1] as List<StaticDocument>;
        _filteredDocuments = results[1] as List<StaticDocument>;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackBar('Failed to load data: $e');
    }
  }

  void _filterDocuments(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredDocuments = _allDocuments;
      } else {
        _filteredDocuments = _allDocuments.where((doc) {
          return doc.specialText.toLowerCase().contains(query.toLowerCase()) ||
                 doc.subjectMatter.toLowerCase().contains(query.toLowerCase()) ||
                 doc.controlOf.toLowerCase().contains(query.toLowerCase()) ||
                 doc.subject.toLowerCase().contains(query.toLowerCase()) ||
                 doc.constructionPart.toLowerCase().contains(query.toLowerCase()) ||
                 doc.controlMethod.toLowerCase().contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  void _onProfessionChanged(String? professionId) async {
    setState(() {
      _selectedProfession = professionId;
      _isLoading = true;
    });

    try {
      final documents = await StaticDocumentApiService.getStaticDocuments(professionId);
      setState(() {
        _allDocuments = documents;
        _filteredDocuments = documents;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackBar('Failed to load documents: $e');
    }
  }

  Future<void> _submitTask(String documentId) async {
    try {
      await StaticDocumentApiService.submitTask(documentId);
      _showSuccessSnackBar('Task submitted successfully!');
      _loadData(); // Refresh data
    } catch (e) {
      _showErrorSnackBar('Failed to submit task: $e');
    }
  }

  void _viewDetails(StaticDocument document) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Document Details - ${document.specialText}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _detailRow('Special Text:', document.specialText),
              _detailRow('Subject Matter:', document.subjectMatter),
              _detailRow('Control Of:', document.controlOf),
              _detailRow('Subject:', document.subject),
              _detailRow('Construction Part:', document.constructionPart),
              _detailRow('Control Method:', document.controlMethod),
              _detailRow('Status:', document.isSubmitted ? 'Submitted' : 'Pending'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.lato(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.lato(fontSize: 14),
          ),
        ],
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
    
      body: Column(
        children: [
          // Profession Dropdown
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select Profession',
                  style: GoogleFonts.lato(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: DropdownButtonFormField<String>(
                    value: _selectedProfession,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    hint: const Text('Select a profession...'),
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('All Professions'),
                      ),
                      ..._professions.map((profession) => DropdownMenuItem<String>(
                        value: profession['id'],
                        child: Text(profession['label'].toString() ?? profession['id'].toString()),
                      )),
                    ],
                    onChanged: _onProfessionChanged,
                  ),
                ),
              ],
            ),
          ),

          // Main Content Card
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Title
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Static Document Checklist',
                      style: GoogleFonts.lato(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF001F54),
                      ),
                    ),
                  ),

                  // Search Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      controller: _searchController,
                      onChanged: _filterDocuments,
                      decoration: InputDecoration(
                        hintText: 'Search...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        filled: true,
                        fillColor: Colors.grey[50],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Data Table
                  Expanded(
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _filteredDocuments.isEmpty
                            ? const Center(
                                child: Text('No documents found'),
                              )
                            : SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: DataTable(
                                  columnSpacing: 20,
                                  columns: [
                                    DataColumn(
                                      label: Text(
                                        'Special Text',
                                        style: GoogleFonts.lato(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Subject Matter',
                                        style: GoogleFonts.lato(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Control Of',
                                        style: GoogleFonts.lato(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Subject',
                                        style: GoogleFonts.lato(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Construction Part',
                                        style: GoogleFonts.lato(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Control Method',
                                        style: GoogleFonts.lato(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Submit Action',
                                        style: GoogleFonts.lato(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Actions',
                                        style: GoogleFonts.lato(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                  rows: _filteredDocuments.map((document) {
                                    return DataRow(
                                      cells: [
                                        DataCell(Text(document.specialText)),
                                        DataCell(Text(document.subjectMatter)),
                                        DataCell(
                                          SizedBox(
                                            width: 200,
                                            child: Text(
                                              document.controlOf,
                                              softWrap: true,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          SizedBox(
                                            width: 200,
                                            child: Text(
                                              document.subject,
                                              softWrap: true,
                                            ),
                                          ),
                                        ),
                                        DataCell(Text(document.constructionPart)),
                                        DataCell(
                                          SizedBox(
                                            width: 150,
                                            child: Text(
                                              document.controlMethod,
                                              softWrap: true,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          ElevatedButton(
                                            onPressed: document.isSubmitted
                                                ? null
                                                : () => _submitTask(document.id),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: document.isSubmitted
                                                  ? Colors.grey
                                                  : Colors.blue,
                                              foregroundColor: Colors.white,
                                              minimumSize: const Size(100, 36),
                                            ),
                                            child: Text(
                                              document.isSubmitted ? 'Submitted' : 'Submit Task',
                                              style: const TextStyle(fontSize: 12),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          ElevatedButton.icon(
                                            onPressed: () => _viewDetails(document),
                                            icon: const Icon(Icons.visibility, size: 16),
                                            label: const Text('View Details'),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.blue,
                                              foregroundColor: Colors.white,
                                              minimumSize: const Size(120, 36),
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  }).toList(),
                                ),
                              ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

// Main App
void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Static Document Checklist',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const StaticDocumentChecklistScreen(),
    );
  }
}