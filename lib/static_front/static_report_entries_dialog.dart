import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'models.dart';
import 'package:shared_preferences/shared_preferences.dart';
class StaticReportEntriesDialog extends StatefulWidget {
  final StaticReport staticReport;
  final String projectId;

  const StaticReportEntriesDialog({
    super.key,
    required this.staticReport,
    required this.projectId,
  });

  @override
  State<StaticReportEntriesDialog> createState() => _StaticReportEntriesDialogState();
}

class _StaticReportEntriesDialogState extends State<StaticReportEntriesDialog> {
  String? companyId;
  
  List<Map<String, dynamic>> professions = [];
  String? selectedProfession;
  List<Map<String, dynamic>> entries = [];
  bool isLoading = false;
  String? error;



  @override
  void initState() {
    super.initState();
    _initializeIds();
  }

  Future<void> _initializeIds() async {
    final prefs = await SharedPreferences.getInstance();
    companyId = prefs.getString('companyId');
    
    if (companyId != null && companyId!.isNotEmpty) {
      _fetchProfessions();
    } else {
      setState(() {
        error = 'Company ID not found. Please log in again.';
      });
    }
  }

  Future<void> _fetchProfessions() async {
    if (companyId == null || companyId!.isEmpty) {
      setState(() {
        error = 'Company ID not available';
      });
      return;
    }

    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      // Use the same API call as the working api_service.dart
      final url = '${ApiConfig.baseUrl}/get-company-professions?companyId=$companyId&projectId=${widget.projectId}';
      print('API URL: $url');
      print('Company ID: $companyId');
      print('Project ID: ${widget.projectId}');
      
      final response = await http.get(Uri.parse(url));
      print('Response status code: ${response.statusCode}');
      print('Response body length: ${response.body.length}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        print('Company professions response length: ${data.length}');
        print('Company professions response: $data');
        
        // Debug: Check if data is actually a list
        print('Data type: ${data.runtimeType}');
        
        final professionList = <Map<String, dynamic>>[];
        for (final profession in data) {
          final professionId = profession['_id']?.toString() ?? '';
          final professionName = profession['GroupName'] ?? '';
          final subjectMatterId = profession['SubjectMatterId'] ?? '';
          print('Processing profession: ID: $professionId, Name: $professionName, SubjectMatterId: $subjectMatterId');
          
          // Add ALL professions like the dashboard does (no filtering)
          professionList.add({
            'id': professionId,
            'name': professionName,
            'subjectMatterId': subjectMatterId,
          });
          print('Added profession: $professionName');
        }
        print('Final profession list count: ${professionList.length}');
        print('Final profession list: ${professionList.map((p) => '${p['id']}: ${p['name']}').toList()}');
        setState(() {
          professions = professionList;
          isLoading = false;
          // Reset selected profession if it's not in the new list
          if (selectedProfession != null && !professionList.any((p) => p['id'] == selectedProfession)) {
            selectedProfession = null;
          }
        });
      } else {
        setState(() {
          error = 'Failed to load professions: HTTP ${response.statusCode}';
          isLoading = false;
        });
      }
      } catch (e) {
        print('Error fetching professions: $e');
        setState(() {
          error = 'Failed to load professions: $e';
        });
      }
  }

  Future<void> _fetchEntries() async {
    if (selectedProfession == null) {
      setState(() {
        error = 'Please select a profession';
      });
      return;
    }

    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      final url = '${ApiConfig.baseUrl}/get-static-report-entries-by-ids?staticReportId=${widget.staticReport.id}&professionId=$selectedProfession&projectId=${widget.projectId}';
      print('Fetching entries URL: $url');
      final response = await http.get(Uri.parse(url));
      print('Entries response status: ${response.statusCode}');
      print('Entries response body: ${response.body}');
      final data = jsonDecode(response.body);

      if (data['success']) {
        final entriesList = List<Map<String, dynamic>>.from(data['data'] ?? []);
        print('Found ${entriesList.length} entries');
        
        // Debug: Print details of each entry
        for (int i = 0; i < entriesList.length; i++) {
          final entry = entriesList[i];
          print('Entry $i:');
          print('  - mainPictures: ${entry['mainPictures']?.length ?? 0}');
          print('  - markPictures: ${entry['markPictures']?.length ?? 0}');
          print('  - annotatedPdfs: ${entry['annotatedPdfs']?.length ?? 0}');
          if (entry['markPictures'] != null) {
            print('  - markPictures details: ${entry['markPictures']}');
          }
        }
        
        setState(() {
          entries = entriesList;
          isLoading = false;
        });
      } else {
        setState(() {
          error = data['message'] ?? 'Failed to fetch entries';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'Failed to fetch entries: $e';
        isLoading = false;
      });
    }
  }

  void _handleProfessionChange(String? value) {
    setState(() {
      selectedProfession = value;
      entries = [];
      error = null;
    });
    print('Selected profession: $value');
    print('Available professions: ${professions.map((p) => '${p['id']}: ${p['name']}').toList()}');
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return '-';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  @override
  Widget build(BuildContext context) {
    
    return Dialog(
      child: SizedBox(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.9,
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  topRight: Radius.circular(8),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Static Report Entries',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            
            // Body
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profession Selection
                    Text(
                      'Select Profession',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    
                    // Loading indicator for professions
                    if (isLoading && professions.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 8),
                            Text('Loading professions...'),
                          ],
                        ),
                      ),
                    
                    if (!isLoading)
                                         Container(
                       width: double.infinity,
                       padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                       decoration: BoxDecoration(
                         border: Border.all(color: Colors.grey.shade400),
                         borderRadius: BorderRadius.circular(4),
                       ),
                       child: DropdownButtonHideUnderline(
                         child: DropdownButton<String>(
                           value: selectedProfession,
                           hint: Text('Choose a profession... (${professions.length} available)'),
                           isExpanded: true,
                           menuMaxHeight: 400, // Increased height for more items
                           items: professions.map((profession) {
                             final professionId = profession['id']?.toString() ?? '';
                             final displayText = '${profession['name']} ${profession['subjectMatterId'] != null && profession['subjectMatterId'].isNotEmpty ? '(${profession['subjectMatterId']})' : ''}';
                             return DropdownMenuItem<String>(
                               value: professionId,
                               child: SizedBox(
                                 width: double.infinity,
                                 child: Text(
                                   displayText,
                                   overflow: TextOverflow.ellipsis,
                                   style: TextStyle(fontSize: 14),
                                 ),
                               ),
                             );
                           }).toList(),
                           onChanged: _handleProfessionChange,
                         ),
                       ),
                     ),
                    
                    const SizedBox(height: 16),
                     
                     // Search Button
                     SizedBox(
                       width: double.infinity,
                       child: ElevatedButton(
                         onPressed: selectedProfession == null || isLoading ? null : _fetchEntries,
                         child: isLoading
                             ? Row(
                                 mainAxisAlignment: MainAxisAlignment.center,
                                 children: [
                                   SizedBox(
                                     width: 16,
                                     height: 16,
                                     child: CircularProgressIndicator(strokeWidth: 2),
                                   ),
                                   const SizedBox(width: 8),
                                   Text('Loading...'),
                                 ],
                               )
                             : Text('Search Entries'),
                       ),
                     ),
                    
                    const SizedBox(height: 16),
                    
                    // Error Display
                    if (error != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          border: Border.all(color: Colors.red.shade200),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          error!,
                          style: TextStyle(color: Colors.red.shade700),
                        ),
                      ),
                    
                    const SizedBox(height: 16),
                    
                    // Entries Display
                    Expanded(
                      child: entries.isEmpty && !isLoading && selectedProfession != null
                          ? Center(
                              child: Text(
                                'No entries found for the selected profession.',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            )
                          : SingleChildScrollView(
                              child: Column(
                                children: entries.map((entry) {
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 16),
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade50,
                                      border: Border.all(color: Colors.grey.shade300),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Entry ${entry['staticReportItem']?['DS_GroupId'] ?? '-'} ${entry['staticReportItem']?['ItemId'] ?? '-'}',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        
                                        // Profession Group Name
                                        if (entry['profession'] != null && entry['profession']['GroupName'] != null)
                                          _buildEntryRow('Profession Group', entry['profession']['GroupName']),
                                        
                                        // Comment
                                        if (entry['comment'] != null && entry['comment'].toString().isNotEmpty)
                                          _buildEntryRow('Comment', entry['comment'].toString()),
                                        
                                        // Selected Worker or Independent Controller (only one will be present)
                                        if (entry['selectedWorkers'] != null && 
                                            entry['selectedWorkers'] is List && 
                                            (entry['selectedWorkers'] as List).isNotEmpty)
                                          _buildEntryRow('Selected Worker', (entry['selectedWorkers'] as List)[0]['name'] ?? 'Unknown'),
                                        
                                        if (entry['independentController'] != null && 
                                            entry['independentController'] is Map)
                                          _buildEntryRow('Independent Controller', entry['independentController']['name'] ?? 'Unknown'),
                                        
                                        _buildEntryRow('User', entry['user']?['name'] ?? '—'),
                                        _buildEntryRow('Role', entry['user']?['userRole'] ?? entry['user']?['role'] ?? '—'),
                                        _buildEntryRow('Control Plan', entry['controlPlan'] ?? '—'),
                                        _buildEntryRow('Date', _formatDate(entry['date'])),
                                        _buildEntryRow('Status', entry['isSubmitted'] == true ? 'Submitted' : 'Draft'),
                                        
                                        // Annotated PDF Images (0 index) - Large preview
                                        if (entry['annotatedPdfImages'] != null && (entry['annotatedPdfImages'] as List).isNotEmpty)
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const SizedBox(height: 12),
                                              Text(
                                                'Annotated PDF Image',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Container(
                                                width: double.infinity,
                                                height: 300, // Large size as requested
                                                decoration: BoxDecoration(
                                                  border: Border.all(color: Colors.grey.shade300),
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: ClipRRect(
                                                  borderRadius: BorderRadius.circular(8),
                                                  child: Image.network(
                                                    '${ApiConfig.baseUrl}/uploads/${entry['annotatedPdfImages'][0]['filename']}',
                                                    fit: BoxFit.contain,
                                                    loadingBuilder: (context, child, loadingProgress) {
                                                      if (loadingProgress == null) return child;
                                                      return Center(
                                                        child: CircularProgressIndicator(
                                                          value: loadingProgress.expectedTotalBytes != null
                                                              ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                                              : null,
                                                        ),
                                                      );
                                                    },
                                                    errorBuilder: (context, error, stackTrace) {
                                                      return Container(
                                                        color: Colors.grey.shade100,
                                                        child: Column(
                                                          mainAxisAlignment: MainAxisAlignment.center,
                                                          children: [
                                                            Icon(
                                                              Icons.broken_image,
                                                              color: Colors.grey.shade400,
                                                              size: 40,
                                                            ),
                                                            const SizedBox(height: 8),
                                                            Text(
                                                              'Failed to load image',
                                                              style: TextStyle(
                                                                fontSize: 12,
                                                                color: Colors.grey.shade600,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        
                                        // Main Pictures
                                        if (entry['mainPictures'] != null && (entry['mainPictures'] as List).isNotEmpty)
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const SizedBox(height: 12),
                                              Text(
                                                'Main Pictures',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              ...(entry['mainPictures'] as List).asMap().entries.map((entry) {
                                                final index = entry.key;
                                                final picture = entry.value;
                                                return Container(
                                                  margin: const EdgeInsets.only(bottom: 12),
                                                  padding: const EdgeInsets.all(12),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    borderRadius: BorderRadius.circular(8),
                                                    border: Border.all(color: Colors.grey.shade300),
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        'Picture ${index + 1}:',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          fontWeight: FontWeight.w600,
                                                          color: Colors.grey.shade700,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        'Filename: ${picture['filename'] ?? 'N/A'}',
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          color: Colors.grey.shade600,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 8),
                                                      // Image preview
                                                      Container(
                                                        height: 150,
                                                        width: double.infinity,
                                                          decoration: BoxDecoration(
                                                          borderRadius: BorderRadius.circular(8),
                                                            border: Border.all(color: Colors.grey.shade300),
                                                          ),
                                                          child: ClipRRect(
                                                          borderRadius: BorderRadius.circular(8),
                                                            child: Image.network(
                                                              '${ApiConfig.baseUrl}/uploads/${picture['filename']}',
                                                              fit: BoxFit.cover,
                                                            loadingBuilder: (context, child, loadingProgress) {
                                                              if (loadingProgress == null) return child;
                                                                return Center(
                                                                child: CircularProgressIndicator(
                                                                  value: loadingProgress.expectedTotalBytes != null
                                                                      ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                                                      : null,
                                                                ),
                                                              );
                                                            },
                                                            errorBuilder: (context, error, stackTrace) {
                                                              return Container(
                                                                color: Colors.grey.shade100,
                                                                child: Column(
                                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                                  children: [
                                                                    Icon(
                                                                      Icons.broken_image,
                                                                      color: Colors.grey.shade400,
                                                                      size: 40,
                                                                    ),
                                                                    const SizedBox(height: 8),
                                                                    Text(
                                                                      'Failed to load image',
                                                                      style: TextStyle(
                                                                        fontSize: 10,
                                                                        color: Colors.grey.shade600,
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                              );
                                                            },
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Text(
                                                        'Description: ${picture['description'] ?? 'No description'}',
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          color: Colors.grey.shade600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                              }).toList(),
                                            ],
                                          ),
                                        
                                        // Mark Pictures
                                        if (entry['markPictures'] != null && (entry['markPictures'] as List).isNotEmpty)
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const SizedBox(height: 12),
                                              Text(
                                                'Mark Pictures',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              ...(entry['markPictures'] as List).asMap().entries.map((entry) {
                                                final index = entry.key;
                                                final picture = entry.value;
                                                return Container(
                                                  margin: const EdgeInsets.only(bottom: 12),
                                                  padding: const EdgeInsets.all(12),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    borderRadius: BorderRadius.circular(8),
                                                    border: Border.all(color: Colors.grey.shade300),
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        'Mark ${index + 1} (Mark #${picture['markNumber'] ?? 'N/A'}):',
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          fontWeight: FontWeight.w600,
                                                          color: Colors.grey.shade700,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        'Filename: ${picture['filename'] ?? 'N/A'}',
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          color: Colors.grey.shade600,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 8),
                                                      // Image preview
                                                      Container(
                                                        height: 150,
                                                        width: double.infinity,
                                                          decoration: BoxDecoration(
                                                          borderRadius: BorderRadius.circular(8),
                                                            border: Border.all(color: Colors.grey.shade300),
                                                          ),
                                                          child: ClipRRect(
                                                          borderRadius: BorderRadius.circular(8),
                                                            child: Image.network(
                                                              '${ApiConfig.baseUrl}/uploads/${picture['filename']}',
                                                              fit: BoxFit.cover,
                                                            loadingBuilder: (context, child, loadingProgress) {
                                                              if (loadingProgress == null) return child;
                                                                return Center(
                                                                child: CircularProgressIndicator(
                                                                  value: loadingProgress.expectedTotalBytes != null
                                                                      ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                                                      : null,
                                                                ),
                                                              );
                                                            },
                                                            errorBuilder: (context, error, stackTrace) {
                                                              return Container(
                                                                color: Colors.grey.shade100,
                                                                child: Column(
                                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                                  children: [
                                                                    Icon(
                                                                      Icons.broken_image,
                                                                      color: Colors.grey.shade400,
                                                                      size: 40,
                                                                    ),
                                                                    const SizedBox(height: 8),
                                                                    Text(
                                                                      'Failed to load image',
                                                                      style: TextStyle(
                                                                        fontSize: 10,
                                                                        color: Colors.grey.shade600,
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                              );
                                                            },
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Text(
                                                        'Description: ${picture['description'] ?? 'No description'}',
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          color: Colors.grey.shade600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                              }).toList(),
                                            ],
                                          ),
                                      ],
                                    ),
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
      ),
    );
  }

  Widget _buildEntryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }
} 