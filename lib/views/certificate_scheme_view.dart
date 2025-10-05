import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';
class CertificateSchemeView extends StatefulWidget {
  final String? companyId;
  final String? projectId;
  final bool showSearch;
  final bool showFilter;
  final VoidCallback? onSearchToggle;
  final VoidCallback? onFilterToggle;

  const CertificateSchemeView({
    super.key,
    this.companyId,
    this.projectId,
    this.showSearch = false,
    this.showFilter = false,
    this.onSearchToggle,
    this.onFilterToggle,
  });

  @override
  State<CertificateSchemeView> createState() => _CertificateSchemeViewState();
}

class _CertificateSchemeViewState extends State<CertificateSchemeView> {
  List<Map<String, dynamic>> schemes = [];
  List<Map<String, dynamic>> filteredSchemes = [];
  bool isLoading = true;
  bool isError = false;
  final TextEditingController _searchController = TextEditingController();
  String? selectedFilterOption;
  List<Map<String, dynamic>> items = [];
  List<Map<String, dynamic>> levels = [];

  final fallbackCompanyId = "6818f8963183bce6ec70c141";
  final fallbackProjectId = "6818f8ac3183bce6ec70c142";

  // Filter options
  final List<Map<String, String>> filterOptions = [
    {'id': 'all', 'label': 'All'},
    {'id': 'recent', 'label': 'Recent'},
    {'id': 'old', 'label': 'Old'},
  ];

  Future<void> _fetchItemsAndLevels() async {
    try {
      final itemsRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-items'));
      final levelsRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-levels'));
      if (itemsRes.statusCode == 200 && levelsRes.statusCode == 200) {
        setState(() {
          items = List<Map<String, dynamic>>.from(json.decode(itemsRes.body));
          levels = List<Map<String, dynamic>>.from(json.decode(levelsRes.body));
        });
      }
    } catch (e) {
      debugPrint('Error fetching items/levels: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    fetchSchemes();
    _fetchItemsAndLevels();
  }

  @override
  void didUpdateWidget(CertificateSchemeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showSearch != widget.showSearch || 
        oldWidget.showFilter != widget.showFilter) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> fetchSchemes() async {
    debugPrint("Fetching certificate schemes...");
    
    setState(() {
      isLoading = true;
      isError = false;
    });

    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      setState(() {
        isLoading = false;
        isError = true;
      });
      return;
    }

    final companyId = widget.companyId ?? fallbackCompanyId;
    final projectId = widget.projectId ?? fallbackProjectId;

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/get-schemes?companyId=$companyId&projectId=$projectId',
    );

    debugPrint("Calling API: $uri");

    try {
      final response = await http.get(uri);
      debugPrint("Response status: ${response.statusCode}");
      debugPrint("Response body: ${response.body}");
      
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          schemes = data.cast<Map<String, dynamic>>();
          filteredSchemes = schemes;
          isLoading = false;
        });
        debugPrint("Loaded ${schemes.length} schemes");
      } else {
        throw Exception('Failed to load schemes: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint("Error fetching schemes: $e");
      setState(() {
        isLoading = false;
        isError = true;
      });
    }
  }

  void _performSearch() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      filteredSchemes = schemes.where((scheme) {
        final itemName = (scheme['item']?['name'] ?? '').toString().toLowerCase();
        final levelName = (scheme['level']?['name'] ?? '').toString().toLowerCase();
        return itemName.contains(query) || levelName.contains(query);
      }).toList();
    });
  }

  void _onSearch() {
    setState(() {
      if (widget.showSearch) {
        _searchController.clear();
        filteredSchemes = schemes;
      }
    });
    widget.onSearchToggle?.call();
  }

  void _onFilter() {
    setState(() {
      if (widget.showFilter) {
        selectedFilterOption = null;
        filteredSchemes = schemes;
      }
    });
    widget.onFilterToggle?.call();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: Container(
        color: const Color(0xFFF5F6FA),
        child: Column(
          children: [
          // Search bar
          if (widget.showSearch)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      style: GoogleFonts.lato(),
                      decoration: InputDecoration(
                        hintText: 'Search schemes...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.grey),
                        ),
                      ),
                      onChanged: (value) {
                        _performSearch();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _performSearch,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF001F54),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    child: Text("Search", style: GoogleFonts.lato(color: Colors.white)),
                  ),
                ],
              ),
            ),

          // Filter bar
          if (widget.showFilter)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  Text("Filter:", style: GoogleFonts.lato(fontWeight: FontWeight.w600)),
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
                          value: selectedFilterOption,
                          hint: Text('Select Filter', style: GoogleFonts.lato()),
                          icon: const Icon(Icons.arrow_drop_down),
                          items: filterOptions.map((option) {
                            return DropdownMenuItem<String>(
                              value: option['id'],
                              child: Text(option['label']!, style: GoogleFonts.lato()),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              selectedFilterOption = value;
                              // Apply filter logic here if needed
                            });
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Schemes list
          Expanded(
            child: isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          'Loading certificate schemes...',
                          style: GoogleFonts.lato(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: fetchSchemes,
                    child: filteredSchemes.isEmpty
                        ? ListView(
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 100),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Icon(Icons.verified_user_outlined, size: 60, color: Colors.grey[600]),
                                      const SizedBox(height: 10),
                                      Text(
                                        isError ? 'Failed to fetch schemes' : 'No certificate schemes found',
                                        style: GoogleFonts.lato(
                                          fontSize: 18,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                      if (isError) ...[
                                        const SizedBox(height: 8),
                                        ElevatedButton(
                                          onPressed: fetchSchemes,
                                          child: Text('Retry', style: GoogleFonts.lato()),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              )
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                            itemCount: filteredSchemes.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final scheme = filteredSchemes[index];
                              return Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    // Handle scheme tap - could show details
                                    debugPrint("Tapped on scheme: ${scheme['item']?['name']}");
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Colors.grey[200]!,
                                        width: 1,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.verified_user_outlined,
                                              size: isTablet ? 32 : 28,
                                              color: const Color(0xFF001F54),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    scheme['item']?['name'] ?? 'Unnamed Scheme',
                                                    style: GoogleFonts.lato(
                                                      fontSize: isTablet ? 18 : 16,
                                                      fontWeight: FontWeight.w600,
                                                      color: const Color(0xFF001F54),
                                                    ),
                                                  ),
                                                  if (scheme['level']?['name'] != null)
                                                    Text(
                                                      'Level: ${scheme['level']['name']}',
                                                      style: GoogleFonts.lato(
                                                        fontSize: isTablet ? 14 : 12,
                                                        color: Colors.grey[600],
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                            PopupMenuButton<String>(
                                              icon: Icon(
                                                Icons.more_vert,
                                                color: Colors.grey,
                                                size: isTablet ? 30 : 20,
                                              ),
                                              onSelected: (value) async {
                                                if (value == 'view') {
                                                  await _viewScheme(scheme);
                                                } else if (value == 'edit') {
                                                  await _editScheme(scheme);
                                                } else if (value == 'delete') {
                                                  await _deleteScheme(scheme);
                                                }
                                              },
                                              itemBuilder: (context) => [
                                                PopupMenuItem<String>(
                                                  value: 'view',
                                                  child: Row(
                                                    children: [
                                                      Icon(Icons.visibility, color: Colors.blue[600]),
                                                      const SizedBox(width: 8),
                                                      Text(
                                                        'View',
                                                        style: GoogleFonts.lato(
                                                          color: Colors.blue[600],
                                                          fontWeight: FontWeight.w500,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                PopupMenuItem<String>(
                                                  value: 'edit',
                                                  child: Row(
                                                    children: [
                                                      Icon(Icons.edit, color: Colors.orange[600]),
                                                      const SizedBox(width: 8),
                                                      Text(
                                                        'Edit',
                                                        style: GoogleFonts.lato(
                                                          color: Colors.orange[600],
                                                          fontWeight: FontWeight.w500,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                PopupMenuItem<String>(
                                                  value: 'delete',
                                                  child: Row(
                                                    children: [
                                                      Icon(Icons.delete, color: Colors.red[600]),
                                                      const SizedBox(width: 8),
                                                      Text(
                                                        'Delete',
                                                        style: GoogleFonts.lato(
                                                          color: Colors.red[600],
                                                          fontWeight: FontWeight.w500,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Icon(Icons.calendar_today, size: 16, color: Colors.grey[500]),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Start Date: ${_formatDate(scheme['startDate'])}',
                                              style: GoogleFonts.lato(
                                                fontSize: 12,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                            const Spacer(),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Colors.green[100],
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                'Active',
                                                style: GoogleFonts.lato(
                                                  fontSize: 10,
                                                  color: Colors.green[800],
                                                  fontWeight: FontWeight.w600,
                                                ),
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
          ),
        ],
      ),
    ),
    floatingActionButton: _buildFloatingActionButton(),
  );
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Unknown date';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return 'Invalid date';
    }
  }

  Future<void> _viewScheme(Map<String, dynamic> scheme) async {
    try {
      // Show scheme details in a dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            'Scheme Details',
            style: GoogleFonts.lato(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Item Name', scheme['item']?['name'] ?? 'N/A'),
              _buildDetailRow('Level', scheme['level']?['name'] ?? 'N/A'),
              _buildDetailRow('Start Date', _formatDate(scheme['startDate'])),
              _buildDetailRow('Scheme ID', scheme['_id'] ?? 'N/A'),
              _buildDetailRow('Company ID', scheme['companyId'] ?? 'N/A'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Close', style: GoogleFonts.lato()),
            ),
          ],
        ),
      );
    } catch (e) {
      debugPrint("Error viewing scheme: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error viewing scheme: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: GoogleFonts.lato(
                fontWeight: FontWeight.w600,
                color: const Color(0xFF001F54),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.lato(),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editScheme(Map<String, dynamic> scheme) async {
    try {
      // Show edit dialog
      final TextEditingController itemNameController = TextEditingController(
        text: scheme['item']?['name'] ?? '',
      );
      final TextEditingController levelNameController = TextEditingController(
        text: scheme['level']?['name'] ?? '',
      );
      final TextEditingController startDateController = TextEditingController(
        text: scheme['startDate'] ?? '',
      );

      final result = await showDialog<Map<String, String>>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            'Edit Scheme',
            style: GoogleFonts.lato(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: itemNameController,
                decoration: InputDecoration(
                  labelText: 'Item Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: levelNameController,
                decoration: InputDecoration(
                  labelText: 'Level',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: startDateController,
                decoration: InputDecoration(
                  labelText: 'Start Date (YYYY-MM-DD)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancel', style: GoogleFonts.lato()),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop({
                  'itemName': itemNameController.text,
                  'levelName': levelNameController.text,
                  'startDate': startDateController.text,
                });
              },
              child: Text('Save', style: GoogleFonts.lato()),
            ),
          ],
        ),
      );

      if (result != null) {
        // Here you would call your API to update the scheme
        debugPrint("Updating scheme with: $result");
        
        // For now, just show a success message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Scheme updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
        
        // Refresh the list
        fetchSchemes();
      }
    } catch (e) {
      debugPrint("Error editing scheme: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error editing scheme: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteScheme(Map<String, dynamic> scheme) async {
    try {
      // Show confirmation dialog
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange[600]),
              const SizedBox(width: 8),
              Text(
                'Delete Scheme',
                style: GoogleFonts.lato(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to delete "${scheme['item']?['name'] ?? 'this scheme'}"? This action cannot be undone.',
            style: GoogleFonts.lato(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text('Cancel', style: GoogleFonts.lato()),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[600],
                foregroundColor: Colors.white,
              ),
              child: Text('Delete', style: GoogleFonts.lato()),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        // Here you would call your API to delete the scheme
        debugPrint("Deleting scheme: ${scheme['_id']}");
        
        // For now, just show a success message and remove from local list
        setState(() {
          schemes.removeWhere((s) => s['_id'] == scheme['_id']);
          filteredSchemes.removeWhere((s) => s['_id'] == scheme['_id']);
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Scheme deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint("Error deleting scheme: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting scheme: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildFloatingActionButton() {
    return FloatingActionButton(
      backgroundColor: const Color(0xFF001F54),
      onPressed: () => _showAddSchemeDialog(),
      child: const Icon(Icons.add, color: Colors.white, size: 32),
    );
  }

  Future<void> _showAddSchemeDialog() async {
    Map<String, dynamic>? selectedItem;
    Map<String, dynamic>? selectedLevel;
    final TextEditingController startDateController = TextEditingController();
    final today = DateTime.now();
    startDateController.text = "${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}";

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(Icons.add_circle_outline, color: const Color(0xFF001F54)),
              const SizedBox(width: 8),
              Text(
                'Add Certificate ',
                style: GoogleFonts.lato(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF001F54),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<Map<String, dynamic>>(
                  value: selectedItem,
                  items: items.map((item) => DropdownMenuItem(
                    value: item,
                    child: Text(item['name'] ?? '', style: GoogleFonts.lato()),
                  )).toList(),
                  onChanged: (val) => setModalState(() => selectedItem = val),
                  decoration: InputDecoration(
                    labelText: 'Item',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<Map<String, dynamic>>(
                  value: selectedLevel,
                  items: levels.map((level) => DropdownMenuItem(
                    value: level,
                    child: Text(level['name'] ?? '', style: GoogleFonts.lato()),
                  )).toList(),
                  onChanged: (val) => setModalState(() => selectedLevel = val),
                  decoration: InputDecoration(
                    labelText: 'Level',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: startDateController,
                  style: GoogleFonts.lato(),
                  decoration: InputDecoration(
                    labelText: 'Start Date (YYYY-MM-DD)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancel', style: GoogleFonts.lato()),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedItem == null || selectedLevel == null || startDateController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please fill in all fields'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  return;
                }
                Navigator.of(context).pop();
                await _addScheme(
                  item: selectedItem!,
                  level: selectedLevel!,
                  startDate: startDateController.text.trim(),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF001F54),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Add Scheme',
                style: GoogleFonts.lato(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addScheme({
    required Map<String, dynamic> item,
    required Map<String, dynamic> level,
    required String startDate,
  }) async {
    try {
      final connectivity = await Connectivity().checkConnectivity();
      if (connectivity == ConnectivityResult.none) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No internet connection'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 16),
              Text('Adding scheme...', style: GoogleFonts.lato()),
            ],
          ),
        ),
      );
      final companyId = widget.companyId ?? fallbackCompanyId;
      final projectId = widget.projectId ?? fallbackProjectId;
      final requestBody = {
        'item': {'_id': item['_id'], 'name': item['name']},
        'level': {'_id': level['_id'], 'name': level['name']},
        'startDate': startDate,
        'projectsId': [projectId],
        'companyId': companyId,
      };
      debugPrint("Adding scheme with data: $requestBody");
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/store-scheme'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(requestBody),
      );
      Navigator.of(context).pop();
      debugPrint("Add scheme response status: ${response.statusCode}");
      debugPrint("Add scheme response body: ${response.body}");
      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Scheme "${item['name']}" added successfully'),
            backgroundColor: Colors.green,
          ),
        );
        fetchSchemes();
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ?? 'Failed to add scheme');
      }
    } catch (e) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      debugPrint("Error adding scheme: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error adding scheme: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
} 