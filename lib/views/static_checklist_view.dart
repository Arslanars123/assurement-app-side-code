import 'package:assurement/views/static_check_list_submit.dart';
import 'package:assurement/config/api_config.dart';import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';
class StaticChecklistScreen extends StatefulWidget {
  final bool showSearch;
  final bool showFilter;
  final VoidCallback? onSearchToggle;
  final VoidCallback? onFilterToggle;

  const StaticChecklistScreen({
    super.key,
    this.showSearch = false,
    this.showFilter = false,
    this.onSearchToggle,
    this.onFilterToggle,
  });

  @override
  State<StaticChecklistScreen> createState() => _StaticChecklistScreenState();
}

class _StaticChecklistScreenState extends State<StaticChecklistScreen> {
  final TextEditingController _searchController = TextEditingController();
  String? selectedControlPoint;
  List<Map<String, dynamic>> checkList = [];
  Map<String, dynamic> allCheckList = {};
  List<String> professionKeys = [];

  @override
  void initState() {
    super.initState();
    fetchStaticDocumentChecklist();
  }

  Future<void> fetchStaticDocumentChecklist() async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-project-detail'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'projectId': '6818f8ac3183bce6ec70c142',
        }),
      );

      if (response.statusCode == 200) {
        final projectDetail = jsonDecode(response.body);

        if (projectDetail['professionAssociatedData'] == null) {
          final checklistResponse = await http.get(
            Uri.parse('${ApiConfig.baseUrl}/get-checklist'),
          );

          if (checklistResponse.statusCode == 200) {
            final checklistData = jsonDecode(checklistResponse.body);
            setState(() {
              checkList = (checklistData['data'] as List<dynamic>?)?.map((item) => Map<String, dynamic>.from(item)).toList() ?? [];
              allCheckList = {};
              professionKeys = [];
              selectedControlPoint = null;
            });
          }
        } else {
          final professionData = projectDetail['professionAssociatedData'];
          final keys = professionData.keys.toList();
          final defaultKey = keys.isNotEmpty ? keys[0] : null;

          setState(() {
            allCheckList = professionData;
            professionKeys = keys;
            selectedControlPoint = defaultKey;
            final staticList = professionData[defaultKey]?['staticDocumentCheckList'] as List<dynamic>?;
            checkList = staticList?.map((item) => Map<String, dynamic>.from(item)).toList() ?? [];
          });
        }
      }
    } catch (e) {
      print('Error fetching checklist: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading checklist data')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    final scale = media.textScaleFactor;

    List<Map<String, dynamic>> filteredTasks = checkList;
    if (_searchController.text.isNotEmpty) {
      filteredTasks = checkList.where((item) {
        final searchLower = _searchController.text.toLowerCase();
        return (item['DS_GroupId']?.toString().toLowerCase() ?? '').contains(searchLower) ||
               (item['SubjectMatterId']?.toString().toLowerCase() ?? '').contains(searchLower);
      }).toList();
    }

    return Container(
      color: const Color(0xFFF5F6FA),
      child: Column(
        children: [
          if (widget.showSearch)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      style: GoogleFonts.lato(),
                      decoration: InputDecoration(
                        hintText: 'Search...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.grey),
                        ),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => setState(() {}),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF001F54),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    child: Text("Search", style: GoogleFonts.lato(color: Colors.white)),
                  ),
                ],
              ),
            ),

          if (widget.showFilter && professionKeys.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  Text("Profession:", style: GoogleFonts.lato(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedControlPoint,
                          hint: Text('Select Profession', style: GoogleFonts.lato()),
                          icon: const Icon(Icons.arrow_drop_down),
                          items: professionKeys.map((key) {
                            return DropdownMenuItem<String>(
                              value: key,
                              child: Text(key, style: GoogleFonts.lato()),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              selectedControlPoint = value;
                              final staticList = allCheckList[value]?['staticDocumentCheckList'] as List<dynamic>?;
                              checkList = staticList?.map((item) => Map<String, dynamic>.from(item)).toList() ?? [];
                            });
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filteredTasks.length,
              itemBuilder: (context, index) {
                final task = filteredTasks[index];
                final isSubmitted = task['isSubmitted'] ?? false;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _buildChip(task['DS_GroupId'] ?? 'N/A', Colors.grey[200]!, Colors.black, isTablet),
                              const SizedBox(width: 8),
                              _buildChip(isSubmitted ? 'Submitted' : 'Not Submitted', isSubmitted ? Colors.green[100]! : Colors.red[100]!, isSubmitted ? Colors.green[800]! : Colors.red[800]!, isTablet),
                              const Spacer(),
                              PopupMenuButton<String>(
                                icon: Icon(Icons.more_vert, color: Colors.grey[600], size: isTablet ? 30 : 20),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                onSelected: (value) {
                                  if (value == 'submit' && !isSubmitted) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => StaticCheckListSubmit(),
                                      ),
                                    );
                                  }
                                },
                                itemBuilder: (BuildContext context) => [
                                  const PopupMenuItem<String>(value: 'submit', child: Text('Submit')),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(task['Subject'] ?? 'No Title', textScaleFactor: scale, style: GoogleFonts.lato(fontSize: isTablet ? 26 : 21, fontWeight: FontWeight.bold, color: const Color(0xFF001F54))),
                          const SizedBox(height: 4),
                          Text(task['Contol of'] ?? '', textScaleFactor: scale, style: GoogleFonts.lato(fontSize: isTablet ? 24 : 15, color: Colors.grey[700])),
                          const SizedBox(height: 16),
                          _sectionHeader('Acceptance Criteria', isTablet, scale),
                          Text(task['Construction part'] ?? '', textScaleFactor: scale, style: GoogleFonts.lato(fontSize: isTablet ? 22 : 14)),
                          const SizedBox(height: 12),
                          _sectionHeader('Method', isTablet, scale),
                          Text(task['Control methode'] ?? '', textScaleFactor: scale, style: GoogleFonts.lato(fontSize: isTablet ? 22 : 14)),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Icon(Icons.attachment, size: 20, color: Colors.grey[700]),
                              const SizedBox(width: 4),
                              Text('${task['attachments'] ?? 0}', style: GoogleFonts.lato(fontSize: 22, color: Colors.grey[700])),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, Color bgColor, Color textColor, bool isTablet) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: GoogleFonts.lato(fontSize: isTablet ? 18 : 13, color: textColor, fontWeight: FontWeight.w600)),
    );
  }

  Widget _sectionHeader(String title, bool isTablet, double scale) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Text(title, textScaleFactor: scale, style: GoogleFonts.lato(fontSize: isTablet ? 23 : 14, fontWeight: FontWeight.w700, color: Colors.black)),
    );
  }
}





