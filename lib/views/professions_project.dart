import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:assurement/config/api_config.dart';import '../widgets/app_custom_app_bar.dart';
import 'package:assurement/config/api_config.dart';
class ProjectProfessionsScreen extends StatefulWidget {
  final String? companyId;
  final String? projectId;

  const ProjectProfessionsScreen({super.key, this.companyId, this.projectId});

  @override
  State<ProjectProfessionsScreen> createState() => _ProjectProfessionsScreenState();
}

class _ProjectProfessionsScreenState extends State<ProjectProfessionsScreen> {
  final String fallbackCompanyId = '6818f8963183bce6ec70c141';
  final String fallbackProjectId = '6818f8ac3183bce6ec70c142';

  List<Map<String, dynamic>> professions = [];
  List<Map<String, dynamic>> companyProfessions = [];
  List<Map<String, dynamic>> selectedProfessions = [];
  bool isLoading = true;
  bool hasInternet = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    checkInternetAndFetch();
  }

  Future<void> checkInternetAndFetch() async {
    final result = await Connectivity().checkConnectivity();
    if (result == ConnectivityResult.none) {
      setState(() {
        hasInternet = false;
        isLoading = false;
        errorMessage = null;
      });
    } else {
      fetchProfessions();
    }
  }

  Future<void> fetchProfessions() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
      hasInternet = true;
    });

    final companyId = widget.companyId ?? fallbackCompanyId;
    final projectId = widget.projectId ?? fallbackProjectId;

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-company-professions?companyId=$companyId&projectId=$projectId'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          professions = data.cast<Map<String, dynamic>>();
        });
      } else {
        setState(() {
          errorMessage = 'Something went wrong. Try again.';
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Something went wrong. Try again.';
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> fetchCompanyProfessionsInModal() async {
    final companyId = widget.companyId ?? fallbackCompanyId;
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-company-professions?companyId=$companyId'),
      );
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        setState(() => companyProfessions = List<Map<String, dynamic>>.from(data));
      }
    } catch (_) {
      setState(() => companyProfessions = []);
    }
  }

  Future<void> submitSelectedProfessions() async {
    final projectId = widget.projectId ?? fallbackProjectId;
    final url = '${ApiConfig.baseUrl}/add/professions_in_a_company';

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'professions': selectedProfessions,
          'projectsId': projectId,
        }),
      );

      if (response.statusCode == 200) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Professions added successfully'),
          backgroundColor: Colors.green,
        ));
        fetchProfessions();
      } else {
        throw Exception('Failed to add');
      }
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Something went wrong. Try again.'),
        backgroundColor: Colors.red,
      ));
    }
  }

  void _showBottomSheet() async {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    
    // Show loading bottom sheet first
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar and close button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.grey),
                  ),
                ],
              ),
            ),
            // Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Select Professions',
                style: GoogleFonts.lato(
                  fontSize: isTablet ? 24 : 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Divider(),
            // Loading indicator
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );

    // Fetch data
    await fetchCompanyProfessionsInModal();
    
    // Close loading bottom sheet and show data
    Navigator.pop(context);
    
    // Show data bottom sheet
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          String searchQuery = '';
          
          final filtered = searchQuery.isEmpty
              ? companyProfessions
              : companyProfessions.where((item) {
                  final s = searchQuery.toLowerCase();
                  return item['GroupName']?.toLowerCase().contains(s) == true ||
                      item['SubjectMatterId']?.toLowerCase().contains(s) == true;
                }).toList();

          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar and close button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                // Title
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Select Professions',
                    style: GoogleFonts.lato(
                      fontSize: isTablet ? 24 : 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(),
                // Search field
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: TextField(
                    onChanged: (value) {
                      setModalState(() {
                        searchQuery = value;
                      });
                    },
                    style: GoogleFonts.lato(),
                    decoration: InputDecoration(
                      hintText: 'Search professions...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.grey[100],
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                // Profession list
                Flexible(
                  child: Container(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.6,
                    ),
                    child: companyProfessions.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.work_outline, size: 60, color: Colors.grey[400]),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No professions found',
                                    style: GoogleFonts.lato(
                                      fontSize: 18,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              final isSelected = selectedProfessions.contains(item);
                              
                              return ListTile(
                                leading: CircleAvatar(
                                  radius: 20,
                                  backgroundColor: const Color(0xFFF5F6FA),
                                  child: Icon(
                                    Icons.work,
                                    color: const Color(0xFF001F54),
                                    size: isTablet ? 24 : 20,
                                  ),
                                ),
                                title: Text(
                                  item['SubjectMatterId'] ?? 'Unknown',
                                  style: GoogleFonts.lato(
                                    fontSize: isTablet ? 18 : 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['GroupName'] ?? 'No group',
                                      style: GoogleFonts.lato(
                                        fontSize: isTablet ? 14 : 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.blue[100],
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        'Available',
                                        style: GoogleFonts.lato(
                                          fontSize: 10,
                                          color: Colors.blue[800],
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                trailing: Checkbox(
                                  value: isSelected,
                                  onChanged: (value) {
                                    setModalState(() {
                                      if (value == true) {
                                        selectedProfessions.add(item);
                                      } else {
                                        selectedProfessions.remove(item);
                                      }
                                    });
                                    // Also update the main widget state
                                    setState(() {});
                                  },
                                  activeColor: const Color(0xFF001F54),
                                ),
                                onTap: () {
                                  setModalState(() {
                                    if (isSelected) {
                                      selectedProfessions.remove(item);
                                    } else {
                                      selectedProfessions.add(item);
                                    }
                                  });
                                  // Ensure outer widget updates too
                                  WidgetsBinding.instance.addPostFrameCallback((_) {
                                    setState(() {});
                                  });
                                },
                              );
                            },
                          ),
                  ),
                ),
                // Action buttons
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton(
                    onPressed: selectedProfessions.isEmpty ? null : submitSelectedProfessions,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF001F54),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: Text(
                      'Add Selected Professions',
                      style: GoogleFonts.lato(fontSize: 16, color: Colors.white),
                    ),
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    final scale = media.textScaleFactor;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppCustomAppBar(
        title: 'Professions',
        leadingIcon: 'assets/images/chevron-left.png',
        actions: [],
        scale: scale,
        isTablet: isTablet,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showBottomSheet,
        backgroundColor: const Color(0xFF001F54),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: RefreshIndicator(
        onRefresh: checkInternetAndFetch,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : !hasInternet
                ? Center(
                    child: Text(
                      "No internet connection. Pull to refresh.",
                      style: GoogleFonts.lato(fontSize: 16, color: Colors.grey[700]),
                      textAlign: TextAlign.center,
                    ),
                  )
                : errorMessage != null
                    ? Center(
                        child: Text(
                          errorMessage!,
                          style: GoogleFonts.lato(fontSize: 16, color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : professions.isEmpty
                        ? Center(
                            child: Text(
                              "No professions found.",
                              style: GoogleFonts.lato(fontSize: 16, color: Colors.grey[700]),
                            ),
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: professions.length,
                            itemBuilder: (context, index) {
                              final item = professions[index];
                              return ListTile(
                                title: Text(item['SubjectMatterId'] ?? '',
                                    style: GoogleFonts.lato(fontWeight: FontWeight.bold)),
                                subtitle: Text(item['GroupName'] ?? '', style: GoogleFonts.lato()),
                              );
                            },
                          ),
      ),
    );
  }
}
