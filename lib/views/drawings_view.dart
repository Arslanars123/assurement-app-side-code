import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'dart:io';
import 'package:assurement/config/api_config.dart';import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';import 'package:path_provider/path_provider.dart';
import 'package:assurement/config/api_config.dart';import 'package:permission_handler/permission_handler.dart';
import 'package:assurement/config/api_config.dart';import 'package:open_file/open_file.dart';
import 'package:assurement/config/api_config.dart';import 'package:url_launcher/url_launcher.dart';
import 'package:assurement/config/api_config.dart';import '../utils/permission_handler.dart';
import 'package:assurement/config/api_config.dart';
class DrawingsView extends StatefulWidget {
  final String? companyId;
  final String? projectId;
  final bool showSearch;
  final bool showFilter;
  final VoidCallback? onSearchToggle;
  final VoidCallback? onFilterToggle;

  const DrawingsView({
    super.key,
    this.companyId,
    this.projectId,
    this.showSearch = false,
    this.showFilter = false,
    this.onSearchToggle,
    this.onFilterToggle,
  });

  @override
  State<DrawingsView> createState() => _DrawingsViewState();
}

class _DrawingsViewState extends State<DrawingsView> {
  List<Map<String, dynamic>> drawings = [];
  List<Map<String, dynamic>> filteredDrawings = [];
  bool isLoading = true;
  bool isError = false;
  final TextEditingController _searchController = TextEditingController();
  String? selectedFilterOption;

  final fallbackCompanyId = "6818f8963183bce6ec70c141";
  final fallbackProjectId = "6818f8ac3183bce6ec70c142";

  // Filter options
  final List<Map<String, String>> filterOptions = [
    {'id': 'all', 'label': 'All'},
    {'id': 'recent', 'label': 'Recent'},
    {'id': 'old', 'label': 'Old'},
  ];

  @override
  void initState() {
    super.initState();
    fetchDrawings();
  }

  @override
  void didUpdateWidget(DrawingsView oldWidget) {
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

  Future<void> fetchDrawings() async {
    debugPrint("Fetching drawings...");
    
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
      '${ApiConfig.baseUrl}/get-draws?companyId=$companyId&projectId=$projectId',
    );

    debugPrint("Calling API: $uri");

    try {
      final response = await http.get(uri);
      debugPrint("Response status: ${response.statusCode}");
      debugPrint("Response body: ${response.body}");
      
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          drawings = data.cast<Map<String, dynamic>>();
          filteredDrawings = drawings;
          isLoading = false;
        });
        debugPrint("Loaded ${drawings.length} drawings");
      } else {
        throw Exception('Failed to load drawings: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint("Error fetching drawings: $e");
      setState(() {
        isLoading = false;
        isError = true;
      });
    }
  }

  void _performSearch() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      filteredDrawings = drawings.where((drawing) {
        final name = (drawing['name'] ?? '').toString().toLowerCase();
        final description = (drawing['description'] ?? '').toString().toLowerCase();
        return name.contains(query) || description.contains(query);
      }).toList();
    });
  }

  void _onSearch() {
    setState(() {
      if (widget.showSearch) {
        _searchController.clear();
        filteredDrawings = drawings;
      }
    });
    widget.onSearchToggle?.call();
  }

  void _onFilter() {
    setState(() {
      if (widget.showFilter) {
        selectedFilterOption = null;
        filteredDrawings = drawings;
      }
    });
    widget.onFilterToggle?.call();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;

    return Container(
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
                        hintText: 'Search drawings...',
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

          // Drawings list
          Expanded(
            child: isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          'Loading drawings...',
                          style: GoogleFonts.lato(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: fetchDrawings,
                    child: filteredDrawings.isEmpty
                        ? ListView(
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 100),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Icon(Icons.insert_drive_file_outlined, size: 60, color: Colors.grey[600]),
                                      const SizedBox(height: 10),
                                      Text(
                                        isError ? 'Failed to fetch drawings' : 'No drawings found',
                                        style: GoogleFonts.lato(
                                          fontSize: 18,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                      if (isError) ...[
                                        const SizedBox(height: 8),
                                        ElevatedButton(
                                          onPressed: fetchDrawings,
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
                            itemCount: filteredDrawings.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final drawing = filteredDrawings[index];
                              return Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    // Handle drawing tap - could open PDF viewer
                                    debugPrint("Tapped on drawing: ${drawing['name']}");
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
                                              Icons.insert_drive_file_outlined,
                                              size: isTablet ? 32 : 28,
                                              color: const Color(0xFF001F54),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    drawing['name'] ?? 'Unnamed Drawing',
                                                    style: GoogleFonts.lato(
                                                      fontSize: isTablet ? 18 : 16,
                                                      fontWeight: FontWeight.w600,
                                                      color: const Color(0xFF001F54),
                                                    ),
                                                  ),
                                                  if (drawing['description'] != null && 
                                                      drawing['description'].toString().isNotEmpty)
                                                    Text(
                                                      drawing['description'],
                                                      style: GoogleFonts.lato(
                                                        fontSize: isTablet ? 14 : 12,
                                                        color: Colors.grey[600],
                                                      ),
                                                      maxLines: 2,
                                                      overflow: TextOverflow.ellipsis,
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
                                                   await _viewDrawing(drawing);
                                                 } else if (value == 'download') {
                                                   await _downloadDrawing(drawing);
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
                                                  value: 'download',
                                                  child: Row(
                                                    children: [
                                                      Icon(Icons.download, color: Colors.green[600]),
                                                      const SizedBox(width: 8),
                                                      Text(
                                                        'Download',
                                                        style: GoogleFonts.lato(
                                                          color: Colors.green[600],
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
                                            Icon(Icons.folder, size: 16, color: Colors.grey[500]),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Main: ${(drawing['mainDrawings'] as List?)?.length ?? 0}',
                                              style: GoogleFonts.lato(
                                                fontSize: 12,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                            const SizedBox(width: 16),
                                            Icon(Icons.subdirectory_arrow_right, size: 16, color: Colors.grey[500]),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Child: ${(drawing['childDrawings'] as List?)?.length ?? 0}',
                                              style: GoogleFonts.lato(
                                                fontSize: 12,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                            const Spacer(),
                                            Text(
                                              _formatDate(drawing['createdAt']),
                                              style: GoogleFonts.lato(
                                                fontSize: 12,
                                                color: Colors.grey[500],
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

  Future<void> _viewDrawing(Map<String, dynamic> drawing) async {
    try {
      // Get the first main drawing for viewing
      final mainDrawings = drawing['mainDrawings'] as List?;
      if (mainDrawings == null || mainDrawings.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No main drawings available to view'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      final mainDrawing = mainDrawings.first;
      final fileName = mainDrawing['stored'];
      
      if (fileName == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Drawing file not found'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Construct the URL for viewing
      final companyId = widget.companyId ?? fallbackCompanyId;
      final projectId = widget.projectId ?? fallbackProjectId;
      final viewUrl = '${ApiConfig.baseUrl}/drawings/$companyId/$projectId/$fileName';

      debugPrint("Viewing drawing: $viewUrl");

      // Try to launch the URL in browser
      final uri = Uri.parse(viewUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open drawing viewer'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      debugPrint("Error viewing drawing: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error viewing drawing: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _downloadDrawing(Map<String, dynamic> drawing) async {
    try {
      // Request storage permission using our enhanced handler
      final hasPermission = await PermissionHandler.requestStoragePermission(context);
      if (!hasPermission) {
        return;
      }

      // Get the first main drawing for download
      final mainDrawings = drawing['mainDrawings'] as List?;
      if (mainDrawings == null || mainDrawings.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No main drawings available to download'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      final mainDrawing = mainDrawings.first;
      final fileName = mainDrawing['stored'];
      final originalName = mainDrawing['original'] ?? 'drawing.pdf';
      
      if (fileName == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Drawing file not found'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Downloading drawing...'),
            ],
          ),
        ),
      );

      // Construct the download URL
      final companyId = widget.companyId ?? fallbackCompanyId;
      final projectId = widget.projectId ?? fallbackProjectId;
      final downloadUrl = '${ApiConfig.baseUrl}/drawings/$companyId/$projectId/$fileName';

      debugPrint("Downloading drawing: $downloadUrl");

      // Download the file
      final response = await http.get(Uri.parse(downloadUrl));
      
      // Close loading dialog
      Navigator.of(context).pop();

      if (response.statusCode == 200) {
        // Get the downloads directory
        final directory = await getExternalStorageDirectory();
        if (directory == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not access storage directory'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        // Create the file path
        final filePath = '${directory.path}/$originalName';
        final file = File(filePath);

        // Write the file
        await file.writeAsBytes(response.bodyBytes);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Drawing downloaded successfully: $originalName'),
            backgroundColor: Colors.green,
            action: SnackBarAction(
              label: 'Open',
              onPressed: () async {
                try {
                  await OpenFile.open(filePath);
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Could not open file: $e'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
              },
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to download drawing: ${response.statusCode}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      // Close loading dialog if still open
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      
      debugPrint("Error downloading drawing: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error downloading drawing: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
} 