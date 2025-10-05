
import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:assurement/anyreports/screens/supervision_intern/add_supervision_intern.dart';
import 'package:assurement/config/api_config.dart';import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';
class SupervisionInternListScreen extends StatefulWidget {
  const SupervisionInternListScreen({super.key});

  @override
  State<SupervisionInternListScreen> createState() => _SupervisionInternListScreenState();
}

class _SupervisionInternListScreenState extends State<SupervisionInternListScreen> {
  List<Map<String, dynamic>> supervisionInterns = [];
  bool isLoading = true;
  String? error;
  String? _projectId;
  String? _companyId;
  String? _currentProjectName;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    await _loadUserData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    print('Loading user data...');
    final prefs = await SharedPreferences.getInstance();
    
    _projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
    _companyId = prefs.getString('companyId');
    _currentProjectName = prefs.getString('current_project_name');
    
    print('Loaded Project ID: $_projectId');
    print('Loaded Company ID: $_companyId');
    print('Loaded Project Name: $_currentProjectName');
    
    if (_projectId == null || _projectId!.isEmpty) {
      print('Project ID is null or empty');
      setState(() {
        error = 'Project ID not found. Please select a project first.';
        isLoading = false;
      });
      return;
    }
    
    if (_companyId == null || _companyId!.isEmpty) {
      print('Company ID is null or empty');
      setState(() {
        error = 'Company ID not found. Please login again.';
        isLoading = false;
      });
      return;
    }
    
    await _loadSupervisionInterns();
  }

  Future<void> _loadSupervisionInterns() async {
    print('Loading supervision interns...');
    print('Project ID: $_projectId');
    print('Company ID: $_companyId');
    
    if (_projectId == null || _companyId == null) {
      print('Project ID or Company ID is null, skipping load');
      return;
    }
    
    setState(() {
      isLoading = true;
      error = null;
    });

    final url = '${ApiConfig.baseUrl}/get-supers?companyId=$_companyId&projectId=$_projectId';
    print('Fetching supervision interns from: $url');
    
    final response = await http.get(Uri.parse(url));
    
    print('Response status: ${response.statusCode}');
    print('Response body: ${response.body}');

    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      print('Parsed data count: ${data.length}');
      setState(() {
        supervisionInterns = data.cast<Map<String, dynamic>>();
        isLoading = false;
      });
    } else {
      setState(() {
        error = 'Failed to load supervision interns: ${response.statusCode} - ${response.body}';
        isLoading = false;
      });
    }
  }

  Future<void> _deleteSupervisionIntern(String supervisionInternId) async {
    final response = await http.delete(
      Uri.parse('${ApiConfig.baseUrl}/delete-super/$supervisionInternId'),
    );
    
    if (response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Supervision intern report deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );
      _loadSupervisionInterns(); // Reload the list
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete supervision intern report: ${response.statusCode}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showDeleteConfirmation(String supervisionInternId, String title) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Supervision Intern Report'),
          content: Text('Are you sure you want to delete "$title"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _deleteSupervisionIntern(supervisionInternId);
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void _viewSupervisionIntern(Map<String, dynamic> supervisionIntern) {
    print(supervisionIntern);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SupervisionInternDetailScreen(
          supervisionIntern: supervisionIntern,
          companyId: _companyId!,
          projectId: _projectId!,
        ),
      ),
    );
  }

  void _addSupervisionIntern() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddSupervisionInternScreen(
          
        ),
      ),
    );
    if (result == true) {
      _loadSupervisionInterns();
    }
  }

  List<Map<String, dynamic>> get filteredSupervisionInterns {
    if (_searchController.text.isEmpty) {
      return supervisionInterns;
    }
    return supervisionInterns.where((supervisionIntern) {
      final title = supervisionIntern['title']?.toString().toLowerCase() ?? '';
      final searchTerm = _searchController.text.toLowerCase();
      return title.contains(searchTerm);
    }).toList();
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString == 'null' || dateString.isEmpty) {
      return 'No Date';
    }
    
    final date = DateTime.tryParse(dateString);
    if (date == null) return 'Invalid Date';
    
    return '${date.day}/${date.month}/${date.year}';
  }

  String _getDisplayValue(dynamic value) {
    if (value == null || value == 'null' || value.toString().isEmpty) {
      return 'Not specified';
    }
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: RefreshIndicator(
        onRefresh: _loadSupervisionInterns,
        child: Column(
        children: [
          // Current Project Information
          if (_currentProjectName != null && _currentProjectName!.isNotEmpty)
            Container(
              margin: const EdgeInsets.all(16),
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

          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {});
              },
              decoration: InputDecoration(
                hintText: 'Search supervision intern reports...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Add Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _addSupervisionIntern,
                icon: const Icon(Icons.add),
                label: const Text('Add Supervision Intern Report'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF001F54),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Results Count
          if (!isLoading && filteredSupervisionInterns.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    'Showing ${filteredSupervisionInterns.length} of ${supervisionInterns.length} reports',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 8),

          // List
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              error!,
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 16,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _loadSupervisionInterns,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : filteredSupervisionInterns.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.description_outlined,
                                  size: 64,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _searchController.text.isNotEmpty
                                      ? 'No reports found matching "${_searchController.text}"'
                                      : 'No Supervision Intern Reports Found',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _searchController.text.isNotEmpty
                                      ? 'Try a different search term'
                                      : 'Add your first supervision intern report',
                                  style: TextStyle(
                                    color: Colors.grey[500],
                                    fontSize: 14,
                                  ),
                                ),
                                if (_searchController.text.isEmpty) ...[
                                  const SizedBox(height: 16),
                                  ElevatedButton.icon(
                                    onPressed: _addSupervisionIntern,
                                    icon: const Icon(Icons.add),
                                    label: const Text('Add First Report'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF001F54),
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: filteredSupervisionInterns.length,
                            itemBuilder: (context, index) {
                              final supervisionIntern = filteredSupervisionInterns[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: InkWell(
                                  onTap: () => _viewSupervisionIntern(supervisionIntern),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // Title and Delete Button Row
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                _getDisplayValue(supervisionIntern['title']),
                                                style: GoogleFonts.lato(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                  color: _getDisplayValue(supervisionIntern['title']) == 'Not specified' 
                                                      ? Colors.grey[600] 
                                                      : Colors.black,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            IconButton(
                                              icon: const Icon(Icons.delete, color: Colors.red),
                                              onPressed: () {
                                              //    _showDeleteConfirmation(
                                              //   supervisionIntern['_id'],
                                              //   _getDisplayValue(supervisionIntern['title']),
                                              
                                              // );
                                                print(supervisionIntern);
                                              }
                                              
                                            ),
                                          ],
                                        ),
                                        
                                        const SizedBox(height: 12),
                                        
                                        // Date Row
                                        Row(
                                          children: [
                                            Icon(Icons.event, size: 16, color: Colors.grey[500]),
                                            const SizedBox(width: 8),
                                            Text(
                                              _formatDate(supervisionIntern['executedDate']),
                                              style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                        
                                        const SizedBox(height: 8),
                                        
                                        // Tap hint
                                        Row(
                                          children: [
                                            Icon(Icons.touch_app, size: 12, color: Colors.grey[400]),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Tap to view details',
                                              style: TextStyle(
                                                color: Colors.grey[400],
                                                fontSize: 11,
                                              ),
                                            ),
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
        ),
      
    );
  }
}

// Placeholder screens - replace with your actual implementations
class SupervisionInternDetailScreen extends StatefulWidget {
  final Map<String, dynamic> supervisionIntern;
  final String companyId;
  final String projectId;

  const SupervisionInternDetailScreen({
    Key? key,
    required this.supervisionIntern,
    required this.companyId,
    required this.projectId,
  }) : super(key: key);

  @override
  State<SupervisionInternDetailScreen> createState() => _SupervisionInternDetailScreenState();
}

class _SupervisionInternDetailScreenState extends State<SupervisionInternDetailScreen> {
  String? professionName;
  bool isLoadingProfession = false;

  @override
  void initState() {
    super.initState();
    _loadProfessionName();
  }

  Future<void> _loadProfessionName() async {
    print('Loading profession for: ${widget.supervisionIntern['profession']}');
    print('Full supervision intern data: ${widget.supervisionIntern}');
    
    if (widget.supervisionIntern['profession'] == null) {
      print('Profession is null');
      return;
    }
    
    setState(() {
      isLoadingProfession = true;
    });

    // First check if we have the complete profession object stored
    if (widget.supervisionIntern['professionObject'] != null) {
      try {
        // Check if professionObject is already a Map (parsed) or needs to be parsed
        Map<String, dynamic> professionObject;
        if (widget.supervisionIntern['professionObject'] is Map) {
          professionObject = Map<String, dynamic>.from(widget.supervisionIntern['professionObject']);
        } else {
          professionObject = json.decode(widget.supervisionIntern['professionObject']);
        }
        
        if (professionObject != null && professionObject['GroupName'] != null) {
          setState(() {
            professionName = '${professionObject['GroupName']} - ${professionObject['SubjectMatterId']}';
            isLoadingProfession = false;
          });
          print('Loaded profession name from stored object: $professionName');
          return;
        }
      } catch (e) {
        print('Error parsing profession object: $e');
      }
    }
    
    // Fallback: try to get profession from the professions collection
    final url = '${ApiConfig.baseUrl}/get-profession-detail/${widget.supervisionIntern['profession']}';
    print('Fetching profession from: $url');
    
    final response = await http.get(Uri.parse(url));
    
    print('Profession response status: ${response.statusCode}');
    print('Profession response body: ${response.body}');

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      print('Profession data: $data');
      if (data != null && data['GroupName'] != null) {
        setState(() {
          professionName = '${data['GroupName']} - ${data['SubjectMatterId']}';
          isLoadingProfession = false;
        });
        return;
      }
    }
    
    // If that fails, try to get from global professions
    print('Trying global professions...');
    final globalResponse = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-global-professions'));
    
    if (globalResponse.statusCode == 200) {
      final globalData = json.decode(globalResponse.body) as List;
      print('Global professions data: $globalData');
      
      // Find the profession by ID
      final profession = globalData.firstWhere(
        (p) => p['_id'] == widget.supervisionIntern['profession'],
        orElse: () => null,
      );
      
      if (profession != null) {
        setState(() {
          professionName = '${profession['GroupName']} - ${profession['SubjectMatterId']}';
          isLoadingProfession = false;
        });
        return;
      }
    }
    
    // If all else fails, show the profession ID
    print('Could not find profession details');
    setState(() {
      professionName = 'Profession ID: ${widget.supervisionIntern['profession']}';
      isLoadingProfession = false;
    });
    

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Supervision Intern Details'),
        backgroundColor: const Color(0xFF001F54),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Title: ${widget.supervisionIntern['title'] ?? 'Not specified'}',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            Text('What: ${widget.supervisionIntern['what'] ?? 'Not specified'}'),
            SizedBox(height: 8),
            Text('When: ${widget.supervisionIntern['when'] ?? 'Not specified'}'),
            SizedBox(height: 8),
            Text('Where: ${widget.supervisionIntern['where'] ?? 'Not specified'}'),
            SizedBox(height: 8),
            Row(
              children: [
                Text('Profession: '),
                if (isLoadingProfession)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else if (professionName != null && professionName!.startsWith('Profession ID:'))
                  Text('Not available', style: TextStyle(color: Colors.grey[600], fontStyle: FontStyle.italic))
                else
                  Text(professionName ?? 'Not specified'),
              ],
            ),
            SizedBox(height: 8),
            Text('Scope: ${widget.supervisionIntern['scope'] ?? 'Not specified'}'),
            SizedBox(height: 8),
            Text('Executed Date: ${widget.supervisionIntern['executedDate'] ?? 'Not specified'}'),
          ],
        ),
      ),
    );
  }
}