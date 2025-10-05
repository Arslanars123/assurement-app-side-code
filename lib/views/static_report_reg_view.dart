import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:assurement/config/api_config.dart';

import '../widgets/app_custom_app_bar.dart';

class ControlPointsScreen extends StatefulWidget {
  final String? companyId;
  final String? projectId;

  const ControlPointsScreen({super.key, this.companyId, this.projectId});

  @override
  State<ControlPointsScreen> createState() => _ControlPointsScreenState();
}

class _ControlPointsScreenState extends State<ControlPointsScreen> {
  bool showSearch = false;
  bool showFilter = false;

  final TextEditingController _searchController = TextEditingController();
  String? selectedControlPoint;

  List<Map<String, dynamic>> staticReports = [];
  Map<String, dynamic> allStaticReports = {};
  List<String> professionKeys = [];
  String? selectedProfessionKey;
  String searchQuery = '';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchStaticReports();
  }

  Future<void> fetchStaticReports() async {
    setState(() => isLoading = true);
    try {
      // First try to get static reports directly
      final staticReportsResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-statics'),
      );

      if (staticReportsResponse.statusCode == 200) {
        final staticReportsData = jsonDecode(staticReportsResponse.body);
        print('Static reports data: $staticReportsData'); // Debug print
        
        setState(() {
          if (staticReportsData is List) {
            staticReports = staticReportsData.map((item) => Map<String, dynamic>.from(item)).toList();
          } else if (staticReportsData is Map && staticReportsData['data'] is List) {
            staticReports = (staticReportsData['data'] as List).map((item) => Map<String, dynamic>.from(item)).toList();
          } else if (staticReportsData is Map && staticReportsData['staticReports'] is List) {
            staticReports = (staticReportsData['staticReports'] as List).map((item) => Map<String, dynamic>.from(item)).toList();
          } else {
            staticReports = [];
          }
          allStaticReports = {};
          professionKeys = [];
          selectedProfessionKey = null;
        });
        
        print('Parsed static reports: ${staticReports.length} items');
        if (staticReports.isNotEmpty) {
          print('First item: ${staticReports.first}');
        }
      } else {
        print('Failed to fetch static reports: ${staticReportsResponse.statusCode}');
        // Fallback to project detail API
        await _fetchFromProjectDetail();
      }
    } catch (e) {
      debugPrint('Error fetching static reports: $e');
      // Fallback to project detail API
      await _fetchFromProjectDetail();
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _fetchFromProjectDetail() async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-project-detail'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'projectId': "6818f8ac3183bce6ec70c142",
        }),
      );

      if (response.statusCode == 200) {
        final projectDetail = jsonDecode(response.body);
        print('Project detail: $projectDetail');

        if (projectDetail['professionAssociatedData'] != null) {
          final professionData = projectDetail['professionAssociatedData'];
          final keys = professionData.keys.toList();
          final defaultKey = keys.isNotEmpty ? keys[0] : null;

          setState(() {
            allStaticReports = Map<String, dynamic>.from(professionData);
            professionKeys = keys;
            selectedProfessionKey = defaultKey;
            final staticList = professionData[defaultKey]?['staticReportRegistration'] as List<dynamic>?;
            staticReports = staticList?.map((item) => Map<String, dynamic>.from(item)).toList() ?? [];
          });
          
          print('Parsed from project detail: ${staticReports.length} items');
        } else {
          print('No profession associated data found');
          setState(() {
            staticReports = [];
            allStaticReports = {};
            professionKeys = [];
            selectedProfessionKey = null;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching from project detail: $e');
      setState(() {
        staticReports = [];
        allStaticReports = {};
        professionKeys = [];
        selectedProfessionKey = null;
      });
    }
  }

  void filterBySearch(String query) {
    setState(() {
      searchQuery = query;
    });
  }

  List<Map<String, dynamic>> get filteredStaticReports {
    if (searchQuery.isEmpty) return staticReports;

    return staticReports.where((item) {
      final query = searchQuery.toLowerCase();
      return (item['DS_GroupId']?.toString().toLowerCase() ?? '').contains(query) ||
          (item['SubjectMatterId']?.toString().toLowerCase() ?? '').contains(query) ||
          (item['Contol of']?.toString().toLowerCase() ?? '').contains(query) ||
          (item['Subject']?.toString().toLowerCase() ?? '').contains(query) ||
          (item['Construction part']?.toString().toLowerCase() ?? '').contains(query) ||
          (item['Control methode']?.toString().toLowerCase() ?? '').contains(query);
    }).toList();
  }

  void _toggleSearch() {
    setState(() {
      showSearch = !showSearch;
      if (!showSearch) _searchController.clear();
    });
  }

  void _toggleFilter() {
    setState(() => showFilter = !showFilter);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    final scale = media.textScaleFactor;

    return Scaffold(
      appBar: AppCustomAppBar(
        title: 'Static Report Registration',
        leadingIcon: 'assets/images/chevron-left.png',
        onLeadingPressed: _toggleFilter,
        actions: [
          AppBarAction(
            icon: 'assets/images/search.png',
            onPressed: _toggleSearch,
          ),
          AppBarAction(
            icon: 'assets/images/sliders.png',
            onPressed: _toggleFilter,
          ),
        ],
        scale: scale,
        isTablet: isTablet,
      ),
      backgroundColor: const Color(0xFFF5F6FA),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : staticReports.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inbox_outlined, size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(
                        'No static reports found',
                        style: GoogleFonts.lato(
                          fontSize: 18,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: fetchStaticReports,
                        child: Text('Refresh', style: GoogleFonts.lato()),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    if (showSearch)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                onChanged: filterBySearch,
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
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () {
                                debugPrint("Searching: ${_searchController.text}");
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF001F54),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              ),
                              child: Text("Search", style: GoogleFonts.lato(color: Colors.white)),
                            ),
                          ],
                        ),
                      ),
                    if (professionKeys.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.all(12),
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
                                    value: selectedProfessionKey,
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
                                        selectedProfessionKey = value;
                                        if (value != null && allStaticReports[value] != null) {
                                          final staticList = allStaticReports[value]['staticReportRegistration'] as List<dynamic>?;
                                          staticReports = staticList?.map((item) => Map<String, dynamic>.from(item)).toList() ?? [];
                                        }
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
                        itemCount: filteredStaticReports.length,
                        itemBuilder: (context, index) {
                          final task = filteredStaticReports[index];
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
                                        _buildChip(task['DS_GroupId']?.toString() ?? 'N/A', Colors.grey[200]!, Colors.black, isTablet),
                                        const SizedBox(width: 8),
                                        _buildChip(task['status']?.toString() ?? 'Not Submitted', Colors.red[100]!, Colors.red[800]!, isTablet),
                                        const Spacer(),
                                        PopupMenuButton<String>(
                                          icon: Icon(Icons.more_vert, color: Colors.grey[600], size: isTablet ? 30 : 20),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          onSelected: (value) {
                                            // Handle actions if needed
                                          },
                                          itemBuilder: (BuildContext context) => [
                                            PopupMenuItem<String>(
                                              value: 'submit',
                                              child: Text('Submit', style: GoogleFonts.lato()),
                                            ),
                                            PopupMenuItem<String>(
                                              value: 'view',
                                              child: Text('View', style: GoogleFonts.lato()),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      task['Subject']?.toString() ?? 'No Subject',
                                      textScaleFactor: scale,
                                      style: GoogleFonts.lato(
                                        fontSize: isTablet ? 26 : 21,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF001F54),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      task['Contol of']?.toString() ?? 'No Control Info',
                                      textScaleFactor: scale,
                                      style: GoogleFonts.lato(
                                        fontSize: isTablet ? 24 : 15,
                                        color: Colors.grey[700],
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    _sectionHeader('Construction Part', isTablet, scale),
                                    Text(
                                      task['Construction part']?.toString() ?? 'No Construction Part',
                                      textScaleFactor: scale,
                                      style: GoogleFonts.lato(fontSize: isTablet ? 22 : 14),
                                    ),
                                    const SizedBox(height: 12),
                                    _sectionHeader('Control Method', isTablet, scale),
                                    Text(
                                      task['Control methode']?.toString() ?? 'No Control Method',
                                      textScaleFactor: scale,
                                      style: GoogleFonts.lato(fontSize: isTablet ? 22 : 14),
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
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.lato(
          fontSize: isTablet ? 18 : 13,
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, bool isTablet, double scale) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Text(
        title,
        textScaleFactor: scale,
        style: GoogleFonts.lato(
          fontSize: isTablet ? 23 : 14,
          fontWeight: FontWeight.w700,
          color: Colors.black,
        ),
      ),
    );
  }
}
