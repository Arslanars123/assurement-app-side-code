// Combined code from ControlPlanScreen and ControlTasksView with full integration + Entry Modal Dialog

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'control_submit_view.dart';
import 'package:assurement/config/api_config.dart';

//============================= MODELS =============================
class Task {
  final String id;
  final String index;
  final String subjectMatterId;
  final String type;
  final int entryCount;
  final bool isSubmitted;
  final bool isActive;
  final String activity;
  final String acceptanceCriteria;
  final String method;
  final String time;
  final String documentationRequirements;
  final String scope;
  final String language;
  final int controlId;
  final String professionGroupName; // Will be populated from inputs collection

  Task({
    required this.id,
    required this.index,
    required this.subjectMatterId,
    required this.type,
    required this.entryCount,
    required this.isSubmitted,
    required this.isActive,
    required this.activity,
    required this.acceptanceCriteria,
    required this.method,
    required this.time,
    required this.documentationRequirements,
    required this.scope,
    required this.language,
    required this.controlId,
    this.professionGroupName = '',
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['_id'] ?? '',
      index: json['Index'] ?? '',
      subjectMatterId: json['SubjectMatterId'] ?? '',
      type: json['Type'] ?? '',
      entryCount: json['entryCount'] ?? 0,
      isSubmitted: json['isSubmitted'] ?? false,
      isActive: json['isActive'] ?? false,
      activity: json['Activity'] ?? '',
      acceptanceCriteria: json['Acceptance Criteria'] ?? '',
      method: json['Method'] ?? '',
      time: json['Time'] ?? '',
      documentationRequirements: json['Documentation Requirements'] ?? '',
      scope: json['Scope'] ?? '',
      language: json['Language'] ?? '',
      controlId: json['ControlId'] ?? 0,
      professionGroupName: '', // Will be populated separately
    );
  }
}



class TaskEntry {
  final String id;
  final String taskId;
  final String userId;
  final String userName;
  final String userRole;
  final String comment;
  final DateTime submittedAt;
  final int entryNumber;
  final List<String> pictures;
  final List<Map<String, dynamic>> pictureObjects;
  final List<Map<String, dynamic>> annotatedPdfs;
  final Map<String, dynamic> buildingParts;
  final Map<String, dynamic> drawing;

  TaskEntry({
    required this.id,
    required this.taskId,
    required this.userId,
    required this.userName,
    required this.userRole,
    required this.comment,
    required this.submittedAt,
    required this.entryNumber,
    required this.pictures,
    required this.pictureObjects,
    required this.annotatedPdfs,
    required this.buildingParts,
    required this.drawing,
  });

  factory TaskEntry.fromJson(Map<String, dynamic> json) {
    // Extract user information from the user object if it exists
    final user = json['user'] != null ? Map<String, dynamic>.from(json['user']) : null;
    final userName = user?['name'] ?? json['userName'] ?? 'Unknown';
    final userRole = user?['userRole'] ?? json['userRole'] ?? '';
    final userId = user?['_id'] ?? json['userId'] ?? '';
    
    // Handle buildingParts name conversion if it's an integer
    Map<String, dynamic> buildingParts = json['buildingParts'] != null 
        ? Map<String, dynamic>.from(json['buildingParts']) 
        : {};
    if (buildingParts['name'] != null && buildingParts['name'] is int) {
      buildingParts['name'] = buildingParts['name'].toString();
    }
    
    return TaskEntry(
      id: json['_id'] ?? '',
      taskId: json['taskId'] ?? '',
      userId: userId,
      userName: userName,
      userRole: userRole,
      comment: json['comment'] ?? '',
      submittedAt: DateTime.tryParse(json['submittedAt'] ?? '') ?? DateTime.now(),
      entryNumber: json['entryNumber'] ?? 0,
      pictures: List<String>.from(json['pictures'] ?? []),
      pictureObjects: (json['pictureObjects'] as List<dynamic>? ?? [])
          .map((obj) => Map<String, dynamic>.from(obj))
          .toList(),
      annotatedPdfs: (json['annotatedPdfs'] as List<dynamic>? ?? [])
          .map((obj) => Map<String, dynamic>.from(obj))
          .toList(),
      buildingParts: buildingParts,
      drawing: json['drawing'] != null ? Map<String, dynamic>.from(json['drawing']) : {},
    );
  }
}

//============================= API SERVICE =============================
// class ControlPlanApiService {
//   static const String baseUrl = ApiConfig.baseUrl;
//   static const String companyId = '6818f8963183bce6ec70c141';
//   static const String projectId = '6818f8ac3183bce6ec70c142';

//   static Future<List<Task>> getTasks() async {
//     final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-tasks'));
//     if (response.statusCode == 200) {
//       final List<dynamic> data = json.decode(response.body);
//       return data.map((json) => Task.fromJson(json)).toList();
//     } else {
//       throw Exception('Failed to load tasks');
//     }
//   }

//   static Future<Map<String, dynamic>> getTaskEntriesCount() async {
//     final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-task-entries-count?projectId=$projectId'));
//     if (response.statusCode == 200) {
//       print(response.body);
//       return json.decode(response.body);
//     } else {
//       throw Exception('Failed to load task entries count');
//     }
//   }

//   static Future<List<TaskEntry>> getTaskEntries(String taskId) async {
//     final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-project-task?projectId=$projectId&taskId=$taskId'));
//     if (response.statusCode == 200) {
//       print(response.body);
//       final data = json.decode(response.body);
      
//       // Check if taskEntries exists in the response
//       if (data['taskEntries'] != null) {
//         final entries = data['taskEntries'] as List? ?? [];
//         return entries.map((e) => TaskEntry.fromJson(e)).toList();
//       }
      
//       // If no taskEntries, create a single entry from the task data itself
//       // This handles the case where the task data is returned directly
//       final taskEntry = TaskEntry.fromJson({
//         '_id': data['_id'] ?? '',
//         'taskId': data['_id'] ?? '',
//         'userId': data['user']?['_id'] ?? 'system',
//         'userName': data['user']?['name'] ?? 'System',
//         'userRole': data['user']?['userRole'] ?? 'Worker',
//         'comment': data['comment'] ?? '',
//         'submittedAt': data['updatedAt'] ?? DateTime.now().toIso8601String(),
//         'entryNumber': 1,
//         'pictures': data['pictures'] ?? [],
//         'pictureObjects': data['pictureObjects'] ?? [],
//         'annotatedPdfs': data['annotatedPdfs'] ?? [],
//         'buildingParts': data['buildingParts'] ?? {},
//         'drawing': data['drawing'] ?? {},
//       });
      
//       return [taskEntry];
//     } else {
//       throw Exception('Failed to fetch entries');
//     }
//   }
// }

// //============================= TASK ENTRIES MODAL =============================

//============================= API SERVICE =============================
class ControlPlanApiService {
  static String get baseUrl => ApiConfig.baseUrl;
  
  // Dynamic values from SharedPreferences
  static String? companyId;
  static String? projectId;
  static String? userId;

  // Cache for profession group names to avoid repeated API calls
  static final Map<String, String> _professionGroupCache = {};
  
  // Clear profession group cache
  static void clearProfessionGroupCache() {
    _professionGroupCache.clear();
    print('Profession group cache cleared');
  }
  

  // Fetch profession group name from inputs collection based on SubjectMatterId
  static Future<String> getProfessionGroupName(String subjectMatterId) async {
    if (subjectMatterId.isEmpty) return '';
    
    // Check cache first
    if (_professionGroupCache.containsKey(subjectMatterId)) {
      print('Using cached profession group for $subjectMatterId: ${_professionGroupCache[subjectMatterId]}');
      return _professionGroupCache[subjectMatterId]!;
    }
    
    try {
      print('=== FETCHING PROFESSION GROUP ===');
      print('SubjectMatterId: $subjectMatterId');
      print('API URL: ${ApiConfig.baseUrl}/get-inputs-by-subject-matter-id');
      
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-inputs-by-subject-matter-id'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'subjectMatterId': subjectMatterId}),
      ).timeout(const Duration(seconds: 10));
      
      print('Response status: ${response.statusCode}');
      print('Response headers: ${response.headers}');
      print('Response body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final groupName = data['GroupName'] ?? '';
        print('✅ Found GroupName: $groupName');
        _professionGroupCache[subjectMatterId] = groupName;
        return groupName;
      } else if (response.statusCode == 404) {
        print('❌ No profession group found for SubjectMatterId: $subjectMatterId');
        _professionGroupCache[subjectMatterId] = 'Not Found';
        return 'Not Found';
      } else {
        print('❌ Unexpected response status: ${response.statusCode}');
        _professionGroupCache[subjectMatterId] = 'Error';
        return 'Error';
      }
    } catch (e) {
      print('❌ Error fetching profession group name for $subjectMatterId: $e');
      _professionGroupCache[subjectMatterId] = 'Error';
      return 'Error';
    }
  }

  // Updated to use get-project-detail instead of get-tasks
  static Future<List<Task>> getTasks() async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-project-detail'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'projectId': projectId}),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        // Extract tasks from the project response
        final tasksList = data['tasks'] as List<dynamic>? ?? [];
        List<Task> allTasks = tasksList.map((taskJson) => Task.fromJson(taskJson)).toList();
        
        
        // Filter tasks based on worker's subjectMatterId if user is a worker
        final prefs = await SharedPreferences.getInstance();
        final userRole = prefs.getString('current_user_role');
        
        print('=== TASK FILTERING DEBUG ===');
        print('User Role: $userRole');
        
        if (userRole == 'worker') {
          final workerSubjectMatterIdsString = prefs.getString('worker_subject_matter_ids');
          print('Worker Subject Matter IDs String: $workerSubjectMatterIdsString');
          
          if (workerSubjectMatterIdsString != null) {
            final List<dynamic> workerSubjectMatterIds = json.decode(workerSubjectMatterIdsString);
            print('=== FILTERING TASKS FOR WORKER ===');
            print('Worker Subject Matter IDs: $workerSubjectMatterIds');
            print('Total tasks before filtering: ${allTasks.length}');
            
            // Filter tasks to only show those matching worker's subjectMatterId
            allTasks = allTasks.where((task) {
              final isMatching = workerSubjectMatterIds.contains(task.subjectMatterId);
              print('Task ${task.index} (${task.subjectMatterId}): ${isMatching ? "MATCH" : "NO MATCH"}');
              return isMatching;
            }).toList();
            
            print('Filtered tasks count: ${allTasks.length}');
            print('=== END FILTERING TASKS FOR WORKER ===');
          } else {
            print('ERROR: worker_subject_matter_ids is null');
          }
        } else {
          print('User is not a worker, showing all tasks');
        }
        
        print('=== END TASK FILTERING DEBUG ===');
        
        return allTasks;
      } else {
        throw Exception('Failed to load project details: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  static Future<Map<String, dynamic>> getTaskEntriesCount() async {
    final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-task-entries-count?projectId=$projectId'));
    if (response.statusCode == 200) {
      print(response.body);
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load task entries count');
    }
  }

  static Future<List<TaskEntry>> getTaskEntries(String taskId) async {
    final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-project-task?projectId=$projectId&taskId=$taskId'));
    if (response.statusCode == 200) {
      print(response.body);
      final data = json.decode(response.body);
      
      // Check if taskEntries exists in the response
      if (data['taskEntries'] != null) {
        final entries = data['taskEntries'] as List? ?? [];
        return entries.map((e) => TaskEntry.fromJson(Map<String, dynamic>.from(e))).toList();
      }
      
      // If no taskEntries, create a single entry from the task data itself
      // This handles the case where the task data is returned directly
      final taskEntry = TaskEntry.fromJson({
        '_id': data['_id'] ?? '',
        'taskId': data['_id'] ?? '',
        'userId': data['user']?['_id'] ?? 'system',
        'userName': data['user']?['name'] ?? 'System',
        'userRole': data['user']?['userRole'] ?? 'Worker',
        'comment': data['comment'] ?? '',
        'submittedAt': data['updatedAt'] ?? DateTime.now().toIso8601String(),
        'entryNumber': 1,
        'pictures': data['pictures'] ?? [],
        'pictureObjects': data['pictureObjects'] ?? [],
        'annotatedPdfs': data['annotatedPdfs'] ?? [],
        'buildingParts': data['buildingParts'] ?? {},
        'drawing': data['drawing'] ?? {},
      });
      
      return [taskEntry];
    } else {
      throw Exception('Failed to fetch entries');
    }
  }
}


class TaskEntriesModal extends StatefulWidget {
  final bool show;
  final VoidCallback onHide;
  final String? taskId;

  const TaskEntriesModal({
    super.key,
    required this.show,
    required this.onHide,
    this.taskId,
  });

  @override
  State<TaskEntriesModal> createState() => _TaskEntriesModalState();
}

class _TaskEntriesModalState extends State<TaskEntriesModal> {
  List<TaskEntry> entries = [];
  bool isLoading = true;
  String selectedRole = 'Worker';

  @override
  void initState() {
    super.initState();
    
    if (widget.show && widget.taskId != null) {
      fetchTaskEntries();
    }
  }

  @override
  void didUpdateWidget(TaskEntriesModal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.show && widget.taskId != null) {
      fetchTaskEntries();
    }
  }

  Future<void> fetchTaskEntries() async {
    if (!mounted) return;
    setState(() => isLoading = true);
    try {
      final taskEntries = await ControlPlanApiService.getTaskEntries(widget.taskId!);
      if (mounted) {
        setState(() {
          entries = taskEntries;
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching entries: $e');
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  List<TaskEntry> get filteredEntries {
    return entries.where((e) =>
        selectedRole == 'Worker'
            ? e.userRole != 'Independent Controller'
            : e.userRole == 'Independent Controller').toList();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.show) return const SizedBox.shrink();

    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.95,
        height: MediaQuery.of(context).size.height * 0.9,
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Task Entries',
                  style: GoogleFonts.lato(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: widget.onHide,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Filter
            Row(
              children: [
                const Icon(Icons.filter_alt_outlined),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: selectedRole,
                  items: const [
                    DropdownMenuItem(value: 'Worker', child: Text('Workers')),
                    DropdownMenuItem(value: 'Independent Controller', child: Text('Independent Controllers')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedRole = value);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Content
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filteredEntries.isEmpty
                      ? Center(child: Text('No entries found', style: GoogleFonts.lato()))
                      : ListView.builder(
                          itemCount: filteredEntries.length,
                          itemBuilder: (context, index) {
                            final entry = filteredEntries[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 14),
                              elevation: 3,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Entry Number
                                    if (entry.entryNumber > 0)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF001F54),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          'Entry #${entry.entryNumber}',
                                          style: GoogleFonts.lato(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    if (entry.entryNumber > 0) const SizedBox(height: 12),
                                    
                                    // User Information
                                    Row(
                                      children: [
                                        Icon(
                                          selectedRole == 'Worker'
                                              ? Icons.construction
                                              : Icons.person,
                                          color: selectedRole == 'Worker' ? Colors.green : Colors.blue,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                entry.userName,
                                                style: GoogleFonts.lato(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                              ),
                                              Text(
                                                entry.userRole,
                                                style: GoogleFonts.lato(
                                                  fontSize: 12,
                                                  color: Colors.grey[600],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    
                                    // Date and Time
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.access_time,
                                          size: 16,
                                          color: Colors.grey[600],
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Submitted: ${DateFormat('MMM dd, yyyy HH:mm').format(entry.submittedAt)}',
                                          style: GoogleFonts.lato(
                                            fontSize: 12, 
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (entry.comment.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Text(
                                          'Comment: ${entry.comment}',
                                          style: GoogleFonts.lato(fontSize: 14),
                                        ),
                                      ),

                                    const SizedBox(height: 10),

                                    // Images
                                    if (entry.pictures.isNotEmpty)
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Pictures:', style: GoogleFonts.lato(fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 8),
                                          SingleChildScrollView(
                                            scrollDirection: Axis.horizontal,
                                            child: Row(
                                              children: entry.pictures.map((pic) {
                                                final url = '${ApiConfig.baseUrl}/uploads/$pic'; // adjust to your base
                                                return Padding(
                                                  padding: const EdgeInsets.only(right: 8.0),
                                                  child: Image.network(
                                                    url,
                                                    width: 100,
                                                    height: 100,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
                                                  ),
                                                );
                                              }).toList(),
                                            ),
                                          ),
                                        ],
                                      ),

                                    const SizedBox(height: 10),

                                    // Marked Pictures
                                    if (entry.pictureObjects.isNotEmpty)
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Marked Pictures:', style: GoogleFonts.lato(fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 8),
                                          SingleChildScrollView(
                                            scrollDirection: Axis.horizontal,
                                            child: Row(
                                              children: entry.pictureObjects.map((picObj) {
                                                final url = '${ApiConfig.baseUrl}/uploads/${picObj['filename']}';
                                                return Padding(
                                                  padding: const EdgeInsets.only(right: 8.0),
                                                  child: Image.network(
                                                    url,
                                                    width: 100,
                                                    height: 100,
                                                    fit: BoxFit.cover,
                                                  ),
                                                );
                                              }).toList(),
                                            ),
                                          ),
                                        ],
                                      ),

                                    const SizedBox(height: 10),

                                                                         // Annotated PDFs
                                     if (entry.annotatedPdfs.isNotEmpty)
                                       Column(
                                         crossAxisAlignment: CrossAxisAlignment.start,
                                         children: [
                                           Text('Annotated PDFs:', style: GoogleFonts.lato(fontWeight: FontWeight.w600)),
                                           const SizedBox(height: 8),
                                           SingleChildScrollView(
                                             scrollDirection: Axis.horizontal,
                                             child: Row(
                                               children: entry.annotatedPdfs.map((pdf) {
                                                 final url = '${ApiConfig.baseUrl}/uploads/${pdf['filename']}';
                                                 return Padding(
                                                   padding: const EdgeInsets.only(right: 8.0),
                                                   child: Column(
                                                     children: [
                                                       Image.network(
                                                         url,
                                                         width: 100,
                                                         height: 100,
                                                         fit: BoxFit.cover,
                                                         errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
                                                       ),
                                                       const SizedBox(height: 4),
                                                       Text(
                                                         pdf['originalName'] ?? 'PDF',
                                                         style: GoogleFonts.lato(fontSize: 10),
                                                         textAlign: TextAlign.center,
                                                       ),
                                                     ],
                                                   ),
                                                 );
                                               }).toList(),
                                             ),
                                           ),
                                         ],
                                       ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),

            // Footer
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: widget.onHide,
                child: Text('Close', style: GoogleFonts.lato()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

//============================= MAIN VIEW =============================
class ControlTasksView extends StatefulWidget {
  const ControlTasksView({super.key});

  @override
  State<ControlTasksView> createState() => _ControlTasksViewState();
}

class _ControlTasksViewState extends State<ControlTasksView> {
  List<Task> _allTasks = [];
  List<Task> _filteredTasks = [];
  bool _isLoading = true;
  bool _isLoadingProfessionGroups = false;
  String? error;
  final TextEditingController _searchController = TextEditingController();
  bool _showEntriesModal = false;
  String? _selectedTaskId;

  // Dynamic values from SharedPreferences
  String? projectId;
  String? companyId;
  String? userId;
  List<Map<String, dynamic>> userProfessions = [];
  
  // Add drawing cache to avoid multiple API calls
  final Map<String, String> _drawingNameCache = {};
  
  /// Gets drawing display name from available data
  Future<String> _getDrawingDisplayName(Map<String, dynamic> drawing) async {
    final String drawingId = drawing['_id'] ?? '';
    final String drawingName = drawing['name'] ?? '';
    
    // Debug: Print the drawing object to see what's available
    print('=== DRAWING DEBUG ===');
    print('Drawing ID: $drawingId');
    print('Drawing Name: $drawingName');
    print('Full Drawing Object: $drawing');
    print('Drawing Keys: ${drawing.keys.toList()}');
    print('=== END DRAWING DEBUG ===');
    
    // If we already have the name cached, return it
    if (_drawingNameCache.containsKey(drawingId)) {
      return _drawingNameCache[drawingId]!;
    }
    
    // If name is not empty, cache and return it
    if (drawingName.isNotEmpty) {
      _drawingNameCache[drawingId] = drawingName;
      return drawingName;
    }
    
    // If name is empty, try to use the stored field directly if available
    if (drawing['stored'] != null && drawing['stored'].toString().isNotEmpty) {
      String storedName = drawing['stored'].toString();
      print('Found stored field: $storedName');
      if (storedName.contains('-')) {
        // Remove timestamp prefix (everything before the last dash)
        String displayName = storedName.split('-').last;
        print('Extracted filename: $displayName');
        _drawingNameCache[drawingId] = displayName;
        return displayName;
      } else {
        print('Using stored name directly: $storedName');
        _drawingNameCache[drawingId] = storedName;
        return storedName;
      }
    }
    
    // Try to get from mainDrawingFilename if available
    if (drawing['mainDrawingFilename'] != null && drawing['mainDrawingFilename'].toString().isNotEmpty) {
      String filename = drawing['mainDrawingFilename'].toString();
      print('Found mainDrawingFilename: $filename');
      _drawingNameCache[drawingId] = filename;
      return filename;
    }
    
    // Try to get from mainDrawings array if available
    if (drawing['mainDrawings'] != null && drawing['mainDrawings'] is List && drawing['mainDrawings'].isNotEmpty) {
      print('Found mainDrawings array: ${drawing['mainDrawings']}');
      final mainDrawing = drawing['mainDrawings'][0];
      if (mainDrawing is Map && mainDrawing['stored'] != null) {
        String storedName = mainDrawing['stored'].toString();
        print('Found stored in mainDrawings: $storedName');
        if (storedName.contains('-')) {
          String displayName = storedName.split('-').last;
          print('Extracted filename from mainDrawings: $displayName');
          _drawingNameCache[drawingId] = displayName;
          return displayName;
        } else {
          _drawingNameCache[drawingId] = storedName;
          return storedName;
        }
      }
    }
    
    // If we still don't have a name, fetch the full drawing document from the API
    if (drawingId.isNotEmpty && companyId != null && projectId != null) {
      try {
        print('=== STARTING DRAWING FETCH ===');
        print('Drawing ID to find: $drawingId');
        print('Company ID: $companyId');
        print('Project ID: $projectId');
        print('API URL: ${ApiConfig.baseUrl}/get-draws?companyId=$companyId&projectId=$projectId');
        
        final response = await http.get(
          Uri.parse('${ApiConfig.baseUrl}/get-draws?companyId=$companyId&projectId=$projectId'),
          headers: {'Content-Type': 'application/json'},
        );
        
        print('=== API RESPONSE ===');
        print('Response Status: ${response.statusCode}');
        print('Response Headers: ${response.headers}');
        print('Response Body Length: ${response.body.length}');
        print('Response Body Preview: ${response.body.substring(0, response.body.length > 500 ? 500 : response.body.length)}');
        
        if (response.statusCode == 200) {
          try {
            final List<dynamic> drawings = json.decode(response.body);
            print('=== PARSED DRAWINGS ===');
            print('Total drawings found: ${drawings.length}');
            
            // Log first few drawings to see structure
            for (int i = 0; i < (drawings.length > 3 ? 3 : drawings.length); i++) {
              print('Drawing $i: ${drawings[i]}');
            }
            
            // Find the drawing with matching ID
            bool found = false;
            for (final drawingData in drawings) {
              print('Checking drawing: ${drawingData['_id']} against target: $drawingId');
              if (drawingData['_id'] == drawingId) {
                found = true;
                print('=== FOUND MATCHING DRAWING ===');
                print('Full drawing data: $drawingData');
                print('Drawing keys: ${drawingData.keys.toList()}');
                
                // Check if it has mainDrawings array
                if (drawingData['mainDrawings'] != null) {
                  print('mainDrawings type: ${drawingData['mainDrawings'].runtimeType}');
                  print('mainDrawings content: ${drawingData['mainDrawings']}');
                  
                  if (drawingData['mainDrawings'] is List && drawingData['mainDrawings'].isNotEmpty) {
                    final mainDrawing = drawingData['mainDrawings'][0];
                    print('First mainDrawing: $mainDrawing');
                    print('mainDrawing type: ${mainDrawing.runtimeType}');
                    print('mainDrawing keys: ${mainDrawing is Map ? mainDrawing.keys.toList() : 'Not a Map'}');
                    
                    if (mainDrawing is Map && mainDrawing['stored'] != null) {
                      String storedName = mainDrawing['stored'].toString();
                      print('=== EXTRACTING FILENAME ===');
                      print('Raw stored value: $storedName');
                      
                      if (storedName.contains('-')) {
                        // Remove timestamp prefix (everything before the last dash)
                        String displayName = storedName.split('-').last;
                        print('Extracted filename: $displayName');
                        _drawingNameCache[drawingId] = displayName;
                        print('Cached result: ${_drawingNameCache[drawingId]}');
                        return displayName;
                      } else {
                        print('Using stored name directly: $storedName');
                        _drawingNameCache[drawingId] = storedName;
                        print('Cached result: ${_drawingNameCache[drawingId]}');
                        return storedName;
                      }
                    } else {
                      print('mainDrawing is not a Map or has no stored field');
                      print('mainDrawing: $mainDrawing');
                      print('stored field: ${mainDrawing is Map ? mainDrawing['stored'] : 'N/A'}');
                    }
                  } else {
                    print('mainDrawings is empty or not a List');
                  }
                } else {
                  print('No mainDrawings field found in drawing');
                }
                break;
              }
            }
            
            if (!found) {
              print('=== NO MATCHING DRAWING FOUND ===');
              print('Searched through ${drawings.length} drawings but none matched ID: $drawingId');
            }
            
          } catch (jsonError) {
            print('=== JSON PARSE ERROR ===');
            print('Error parsing drawings JSON response: $jsonError');
            print('Response body: ${response.body.substring(0, response.body.length > 500 ? 500 : response.body.length)}');
          }
        } else {
          print('=== API REQUEST FAILED ===');
          print('Drawing API request failed with status: ${response.statusCode}');
          print('Error response body: ${response.body}');
        }
      } catch (e) {
        print('=== EXCEPTION OCCURRED ===');
        print('Error fetching drawing details: $e');
        print('Stack trace: ${StackTrace.current}');
      }
    } else {
      print('=== SKIPPING API CALL ===');
      print('drawingId: $drawingId');
      print('companyId: $companyId');
      print('projectId: $projectId');
    }
    
    // Final fallback
    print('No drawing name found, using ID as fallback');
    _drawingNameCache[drawingId] = 'Drawing ID: $drawingId';
    return _drawingNameCache[drawingId]!;
  }
  
  /// Gets building part display name from available data
  String _getBuildingPartDisplayName(Map<String, dynamic> buildingPart) {
    final String buildingPartId = buildingPart['_id'] ?? '';
    final String buildingPartName = buildingPart['name'] ?? '';
    
    // If name is not empty, return it
    if (buildingPartName.isNotEmpty) {
      return buildingPartName;
    }
    
    // Fallback - show the ID if name is empty
    return 'Building Part ID: $buildingPartId';
  }

  @override
  void initState() {
    super.initState();
    print("=== INITIALIZING CONTROL TASKS VIEW ===");
    _loadSavedData();
  }

  Future<void> _loadSavedData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load saved project and user data
      projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
      companyId = prefs.getString('companyId');
      userId = prefs.getString('userId') ?? prefs.getString('user_id');
      
      // Debug: Print all saved preferences
            print('=== SHARED PREFERENCES DEBUG ===');
      print('All keys: ${prefs.getKeys()}');
      print('Project ID: $projectId');
      print('Company ID: $companyId');
      print('User ID: $userId');
      print('User Role: ${prefs.getString('user_role')}');
      print('User ID from prefs: ${prefs.getString('user_id')}');
      print('User ID from prefs (userId): ${prefs.getString('userId')}');
      print('=== END SHARED PREFERENCES DEBUG ===');
      
      // Set static values for API service
      ControlPlanApiService.projectId = projectId;
      ControlPlanApiService.companyId = companyId;
      ControlPlanApiService.userId = userId;
      
      print("=== LOADED DATA FROM SHARED PREFERENCES ===");
      print("Project ID: $projectId");
      print("Company ID: $companyId");
      print("User ID: $userId");
      print("=== END LOADED DATA ===");
      
      // Validate required data
      if (projectId == null || projectId!.isEmpty) {
        setState(() {
          error = 'Project ID not found. Please select a project first.';
          _isLoading = false;
        });
        return;
      }
      
      if (companyId == null || companyId!.isEmpty) {
        setState(() {
          error = 'Company ID not found. Please login again.';
          _isLoading = false;
        });
        return;
      }
      
      // Load user professions if user is a worker
      print('=== ABOUT TO CALL _loadUserProfessions() ===');
      try {
        await _loadUserProfessions();
        print('=== FINISHED CALLING _loadUserProfessions() ===');
      } catch (e) {
        print('=== ERROR IN _loadUserProfessions(): $e ===');
      }
      
      // Proceed with fetching data
      await _loadTasks();
      
    } catch (e) {
      print('Error loading saved data: $e');
      if (mounted) {
        setState(() {
          error = 'Failed to load saved data: ${e.toString()}';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadUserProfessions() async {
    print('=== _loadUserProfessions() CALLED ===');
    try {
      // Get user role from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final userRole = prefs.getString('user_role') ?? '';
      
      print('=== USER PROFESSIONS DEBUG ===');
      print('User Role: $userRole');
      print('User ID: $userId');
      
      // Only load professions for workers
      if (userRole.toLowerCase() == 'worker') {
        print('User is a worker, loading professions...');
        final url = '${ApiConfig.baseUrl}/get-user-professions?userId=$userId';
        print('Calling API: $url');
        
        final response = await http.get(
          Uri.parse(url),
        );
        
        print('Response status: ${response.statusCode}');
        print('Response body: ${response.body}');
        
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          if (data['success'] == true) {
            setState(() {
              userProfessions = List<Map<String, dynamic>>.from(data['professions'] ?? []);
            });
            print('Loaded user professions: $userProfessions');
          } else {
            print('API returned success: false');
          }
        } else {
          print('Failed to load professions, status: ${response.statusCode}');
        }
      } else {
        print('User is not a worker, role: $userRole');
      }
      print('=== END USER PROFESSIONS DEBUG ===');
    } catch (e) {
      print('Error loading user professions: $e');
    }
  }

  Future<void> _loadTasks() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final tasks = await ControlPlanApiService.getTasks();
      final entriesData = await ControlPlanApiService.getTaskEntriesCount();
      
      // Set loading state for profession groups
      if (mounted) {
        setState(() {
          _isLoadingProfessionGroups = true;
        });
      }
      
      if (!mounted) return; // Check again after async operations
      
      if (entriesData['success']) {
        final enriched = tasks.map((task) {
          final match = (entriesData['tasks'] as List).firstWhere(
            (e) => e['_id'] == task.id,
            orElse: () => {'entryCount': 0, 'isSubmitted': false},
          );
          return Task(
            id: task.id,
            index: task.index,
            subjectMatterId: task.subjectMatterId,
            type: task.type,
            entryCount: match['entryCount'] ?? 0,
            isSubmitted: match['isSubmitted'] ?? false,
            isActive: task.isActive,
            activity: task.activity,
            acceptanceCriteria: task.acceptanceCriteria,
            method: task.method,
            time: task.time,
            documentationRequirements: task.documentationRequirements,
            scope: task.scope,
            language: task.language,
            controlId: task.controlId,
            professionGroupName: task.professionGroupName,
          );
        }).toList();

        // Filter tasks based on user role and professions
        List<Task> filteredTasks = enriched;
        
        // Get user role from SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        final userRole = prefs.getString('user_role') ?? '';
        
        print('=== TASK FILTERING DEBUG ===');
        print('User Role: $userRole');
        print('User Professions Count: ${userProfessions.length}');
        print('User Professions: $userProfessions');
        
        // If user is a worker, filter tasks based on their professions
        if (userRole.toLowerCase() == 'worker' && userProfessions.isNotEmpty) {
          print('User is a worker with professions, filtering tasks...');
          
          // Extract SubjectMatterIds from user's professions
          final userSubjectMatterIds = userProfessions
              .map((profession) => profession['SubjectMatterId'] as String?)
              .where((id) => id != null)
              .map((id) => id!.toUpperCase())
              .toSet();
          
          print('User SubjectMatterIds: $userSubjectMatterIds');
          print('Total tasks before filtering: ${enriched.length}');
          print('Available tasks:');
          for (final task in enriched) {
            print('  - ${task.index} (SubjectMatterId: ${task.subjectMatterId})');
          }
          
          // Filter tasks to only show those matching user's professions
          filteredTasks = enriched.where((task) {
            final taskSubjectMatterId = task.subjectMatterId.toUpperCase();
            final taskIndex = task.index.toUpperCase();
            
            // Check if any user profession SubjectMatterId matches the task's SubjectMatterId or Index prefix
            final matches = userSubjectMatterIds.any((userSubjectMatterId) {
              // Check if task SubjectMatterId starts with user's SubjectMatterId
              final subjectMatterMatch = taskSubjectMatterId.startsWith(userSubjectMatterId);
              // Check if task Index starts with user's SubjectMatterId
              final indexMatch = taskIndex.startsWith(userSubjectMatterId);
              
              return subjectMatterMatch || indexMatch;
            });
            
            print('Task ${task.index} (${task.subjectMatterId}) -> ${taskSubjectMatterId} matches: $matches');
            return matches;
          }).toList();
          
          print('Filtered tasks count: ${filteredTasks.length} out of ${enriched.length}');
        } else {
          print('User is not a worker OR has no professions');
          print('User role: $userRole');
          print('Professions count: ${userProfessions.length}');
        }
        print('=== END TASK FILTERING DEBUG ===');

        // Load profession group names for all tasks
        print('Loading profession groups for ${enriched.length} tasks...');
        final professionGroupFutures = enriched.map((task) => 
          ControlPlanApiService.getProfessionGroupName(task.subjectMatterId)
        ).toList();
        
        final professionGroupNames = await Future.wait(professionGroupFutures);
        print('Loaded ${professionGroupNames.length} profession group names');
        
        // Update tasks with profession group names
        for (int i = 0; i < enriched.length; i++) {
          enriched[i] = Task(
            id: enriched[i].id,
            index: enriched[i].index,
            subjectMatterId: enriched[i].subjectMatterId,
            type: enriched[i].type,
            entryCount: enriched[i].entryCount,
            isSubmitted: enriched[i].isSubmitted,
            isActive: enriched[i].isActive,
            activity: enriched[i].activity,
            acceptanceCriteria: enriched[i].acceptanceCriteria,
            method: enriched[i].method,
            time: enriched[i].time,
            documentationRequirements: enriched[i].documentationRequirements,
            scope: enriched[i].scope,
            language: enriched[i].language,
            controlId: enriched[i].controlId,
            professionGroupName: professionGroupNames[i],
          );
        }
        
        // Update filtered tasks as well
        for (int i = 0; i < filteredTasks.length; i++) {
          final originalIndex = enriched.indexWhere((task) => task.id == filteredTasks[i].id);
          if (originalIndex != -1) {
            filteredTasks[i] = enriched[originalIndex];
          }
        }

        if (mounted) {
          setState(() {
            _allTasks = enriched;
            _filteredTasks = filteredTasks;
            _isLoading = false;
            _isLoadingProfessionGroups = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  void _filterTasks(String query) {
    setState(() {
      // Use _allTasks for search, but apply profession filtering first
      List<Task> baseTasks = _allTasks;
      
      // If user is a worker with professions, apply profession filtering
      if (userProfessions.isNotEmpty) {
        final userSubjectMatterIds = userProfessions
            .map((profession) => profession['SubjectMatterId'] as String?)
            .where((id) => id != null)
            .map((id) => id!.toUpperCase())
            .toSet();
        
        baseTasks = _allTasks.where((task) {
          final taskSubjectMatterId = task.subjectMatterId.toUpperCase();
          final taskIndex = task.index.toUpperCase();
          
          return userSubjectMatterIds.any((userSubjectMatterId) {
            final subjectMatterMatch = taskSubjectMatterId.startsWith(userSubjectMatterId);
            final indexMatch = taskIndex.startsWith(userSubjectMatterId);
            return subjectMatterMatch || indexMatch;
          });
        }).toList();
      }
      
      // Then apply search filtering
      _filteredTasks = baseTasks.where((task) {
        return task.index.toLowerCase().contains(query.toLowerCase()) ||
            task.subjectMatterId.toLowerCase().contains(query.toLowerCase()) ||
            task.type.toLowerCase().contains(query.toLowerCase()) ||
            task.professionGroupName.toLowerCase().contains(query.toLowerCase()) ||
            task.activity.toLowerCase().contains(query.toLowerCase()) ||
            task.acceptanceCriteria.toLowerCase().contains(query.toLowerCase()) ||
            task.method.toLowerCase().contains(query.toLowerCase());
      }).toList();
    });
  }

  void _hideEntries() {
    setState(() {
      _showEntriesModal = false;
      _selectedTaskId = null;
    });
  }

  void _navigateToSubmitTask(Task task) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SubmitTaskScreen(
          taskId: task.id,
          taskName: task.subjectMatterId,
        ),
      ),
    ).then((_) {
      // Refresh data when returning from submit screen
      _loadTasks();
    });
  }

  void _showEntriesDialog(Task task) async {
    final entries = await ControlPlanApiService.getTaskEntries(task.id);

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 0,
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.95,
            maxWidth: MediaQuery.of(context).size.width * 0.98,
          ),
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
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF001F54).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.list_alt,
                      color: const Color(0xFF001F54),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Task Entries - ${task.subjectMatterId}',
                      style: GoogleFonts.lato(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Color(0xFF6B7280)),
                  ),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // Content
              Expanded(
          child: entries.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.inbox,
                              size: 64,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No Entries Found',
                              style: GoogleFonts.lato(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'No task entries have been submitted yet.',
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                color: Colors.grey.shade500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
              : ListView.builder(
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                          return _buildEntryCard(entry, index + 1);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEntryCard(TaskEntry entry, int entryNumber) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Entry Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF001F54).withOpacity(0.05),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Entry Number
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF001F54),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Entry #$entryNumber',
                    style: GoogleFonts.lato(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                
                // User Information
                Row(
                  children: [
                    Icon(
                      Icons.person,
                      size: 20,
                      color: const Color(0xFF001F54),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.userName,
                            style: GoogleFonts.lato(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF001F54),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            entry.userRole,
                            style: GoogleFonts.lato(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                // Date and Time
                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      size: 20,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Submitted: ${DateFormat('MMM dd, yyyy HH:mm').format(entry.submittedAt)}',
                      style: GoogleFonts.lato(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
        ),
          
          // Entry Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Comment
                if (entry.comment.isNotEmpty) ...[
                  _buildInfoSection('Comment', entry.comment),
                  const SizedBox(height: 16),
                ],
                
                // Building Parts
                if (entry.buildingParts.isNotEmpty) ...[
                  _buildInfoSection('Building Part', _getBuildingPartDisplayName(entry.buildingParts)),
                  const SizedBox(height: 16),
                ],
                
                // Drawing Information
                if (entry.drawing.isNotEmpty) ...[
                  FutureBuilder<String>(
                    future: _getDrawingDisplayName(entry.drawing),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _buildInfoSection('Drawing', 'Loading...');
                      } else if (snapshot.hasError) {
                        return _buildInfoSection('Drawing', 'Error loading drawing');
                      } else {
                        return _buildInfoSection('Drawing', snapshot.data ?? 'N/A');
                      }
                    },
                  ),
                  if (entry.drawing['description'] != null && entry.drawing['description'].toString().isNotEmpty)
                    _buildInfoSection('Drawing Description', entry.drawing['description']),
                  const SizedBox(height: 16),
                ],
                
                // Pictures
                if (entry.pictures.isNotEmpty) ...[
                  _buildPicturesSection('Pictures', entry.pictures),
                  const SizedBox(height: 16),
                ],
                
                // Marked Pictures with Descriptions
                if (entry.pictureObjects.isNotEmpty) ...[
                  _buildMarkedPicturesSection(entry.pictureObjects),
                  const SizedBox(height: 16),
                ],
                
                // Annotated PDFs
                if (entry.annotatedPdfs.isNotEmpty) ...[
                  _buildAnnotatedPdfsSection(entry.annotatedPdfs),
                  const SizedBox(height: 16),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.lato(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF001F54),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Text(
            value,
            style: GoogleFonts.lato(
              fontSize: 14,
              color: const Color(0xFF374151),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPicturesSection(String title, List<String> pictures) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.lato(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF001F54),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: pictures.length,
            itemBuilder: (context, index) {
              final picture = pictures[index];
              return Container(
                margin: const EdgeInsets.only(right: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    '${ApiConfig.baseUrl}/uploads/$picture',
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.broken_image, color: Colors.grey.shade400),
                          const SizedBox(height: 4),
                          Text(
                            'Image not found',
                            style: GoogleFonts.lato(
                              fontSize: 10,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMarkedPicturesSection(List<Map<String, dynamic>> pictureObjects) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Marked Pictures',
          style: GoogleFonts.lato(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF001F54),
          ),
        ),
        const SizedBox(height: 8),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: pictureObjects.length,
          itemBuilder: (context, index) {
            final picture = pictureObjects[index];
            return Container(
      margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
                  // Header with filename
            Row(
              children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.image,
                          color: Colors.blue.shade700,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              picture['originalName'] ?? 'Unknown Image',
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF374151),
                              ),
                            ),
                            Text(
                              'Marked image with annotations',
                              style: GoogleFonts.lato(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Marked Image
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      '${ApiConfig.baseUrl}/uploads/${picture['filename']}',
                      width: double.infinity,
                      height: 200,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Container(
                        width: double.infinity,
                        height: 200,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(8),
                ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.broken_image,
                              size: 48,
                              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 8),
            Text(
                              'Marked image not found',
              style: GoogleFonts.lato(
                                fontSize: 12,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  
                  // Description Section
                  if (picture['description'] != null && picture['description'].toString().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.description,
                                size: 16,
                                color: Colors.orange.shade700,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Mark Description',
                                style: GoogleFonts.lato(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange.shade700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _parseMarkDescription(picture['description']),
                            style: GoogleFonts.lato(
                              fontSize: 13,
                              color: const Color(0xFF374151),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAnnotatedPdfsSection(List<Map<String, dynamic>> annotatedPdfs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Annotated PDFs',
          style: GoogleFonts.lato(
            fontSize: 14,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF001F54),
              ),
            ),
        const SizedBox(height: 8),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: annotatedPdfs.length,
          itemBuilder: (context, index) {
            final pdf = annotatedPdfs[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with filename
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.picture_as_pdf,
                          color: Colors.red.shade700,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
            Text(
                              pdf['originalName'] ?? 'Unknown PDF',
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF374151),
                              ),
                            ),
                            Text(
                              'Annotated version',
                              style: GoogleFonts.lato(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
            ),
                    ],
                  ),
                  
            const SizedBox(height: 12),
                  
                  // Annotated PDF Image
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      '${ApiConfig.baseUrl}/uploads/${pdf['filename']}',
                      width: double.infinity,
                      height: 200,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Container(
                        width: double.infinity,
                        height: 200,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.broken_image,
                              size: 48,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Annotated PDF image not found',
                              style: GoogleFonts.lato(
                                fontSize: 12,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildTaskCard(Task task) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: Colors.blue,
          width: 1,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
         
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with Index and Status
            Row(
              children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.blue.withOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        // task.index,
                        "Activity",
                        style: GoogleFonts.lato(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF001F54),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                //   Container(
                //     padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                //     decoration: BoxDecoration(
                //       color: Colors.blue,
                //       borderRadius: BorderRadius.circular(20),
                //       boxShadow: [
                //         BoxShadow(
                //           color: Colors.blue,
                //           blurRadius: 4,
                //           offset: const Offset(0, 2),
                //         ),
                //       ],
                //     ),
                //     child: Row(
                //       mainAxisSize: MainAxisSize.min,
                //       children: [
                       
                // const SizedBox(width: 4),
                //         Text(
                //           'Control Tasks',
                //           style: GoogleFonts.lato(
                //             color: Colors.white,
                //             fontWeight: FontWeight.bold,
                //             fontSize: 12,
                //           ),
                //         ),
                //       ],
                //     ),
                //   ),
               
                ],
              ),
              const SizedBox(height: 16),
              
              // Activity as subtitle
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Text(
                  task.activity.isNotEmpty ? task.activity : 'No activity description',
                  style: GoogleFonts.lato(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF374151),
                  ),
                ),
              ),

              // Information rows
              _buildInfoRow('Type', task.type),
              // Profession Group with retry option
              Row(
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(
                      'Profession Group:',
                      style: GoogleFonts.lato(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              if (task.professionGroupName.isEmpty && _isLoadingProfessionGroups) ...[
                                SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.blue.shade600,
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Expanded(
                                child: Text(
                                  task.professionGroupName.isEmpty 
                                    ? (_isLoadingProfessionGroups ? 'Loading...' : 'Loading...')
                                    : task.professionGroupName == 'Not Found' 
                                      ? 'Not Available' 
                                      : task.professionGroupName == 'Error'
                                        ? 'Error Loading'
                                        : task.professionGroupName,
                                  style: GoogleFonts.lato(
                                    fontSize: 13,
                                    color: task.professionGroupName == 'Error' 
                                      ? Colors.red.shade600 
                                      : Colors.grey.shade800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (task.professionGroupName == 'Error' || task.professionGroupName.isEmpty) ...[
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () async {
                              print('=== RELOAD BUTTON CLICKED ===');
                              print('Task ID: ${task.id}');
                              print('SubjectMatterId: ${task.subjectMatterId}');
                              print('Current profession group: ${task.professionGroupName}');
                              
                              // Clear cache and retry
                              ControlPlanApiService.clearProfessionGroupCache();
                              print('Cache cleared, reloading tasks...');
                              await _loadTasks();
                              print('Tasks reloaded');
                            },
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade100,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Icon(
                                Icons.refresh,
                                size: 16,
                                color: Colors.blue.shade700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              _buildInfoRow('Method', task.method),
              _buildInfoRow('Time', task.time),
              _buildInfoRow('Scope', task.scope),
              _buildInfoRow('Entries', '${task.entryCount} entries'),
              
              // Acceptance Criteria Section
              if (task.acceptanceCriteria.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F9FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF0EA5E9).withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.checklist,
                            color: const Color(0xFF0EA5E9),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Acceptance Criteria',
                            style: GoogleFonts.lato(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0EA5E9),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        task.acceptanceCriteria,
                        style: GoogleFonts.lato(
                          fontSize: 13,
                          color: const Color(0xFF374151),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              
              // Documentation Requirements Section
              if (task.documentationRequirements.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.description,
                        color: const Color(0xFFF59E0B),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Documentation: ${task.documentationRequirements}',
                          style: GoogleFonts.lato(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              
              const SizedBox(height: 20),
              
              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _navigateToSubmitTask(task),
                      icon: const Icon(Icons.upload, size: 18),
                      label: Text(
                        'Submit Task',
                        style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF001F54),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () => _showEntriesDialog(task),
                    icon: const Icon(Icons.visibility, size: 18),
                    label: Text(
                      'View Entries',
                      style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                    ),
                      elevation: 2,
                  ),
                ),
              ],
            ),
          ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
      child: Text(
              '$label:',
        style: GoogleFonts.lato(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: GoogleFonts.lato(
                fontSize: 13,
                color: Colors.grey.shade800,
              ),
            ),
          ),
        ],
      ),
    );
  }




  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          Column(
            children: [
              // Debug info (remove in production)
              // if (projectId != null || companyId != null) _buildProjectInfo(),
              
              // Search and Filter Section
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 1,
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
              // Search Bar
              TextField(
                controller: _searchController,
                onChanged: _filterTasks,
                decoration: InputDecoration(
                  hintText: 'Search by Index, Activity, Type, Profession Group, Method...',
                  hintStyle: GoogleFonts.lato(color: Colors.grey.shade500),
                  prefixIcon: Icon(Icons.search, color: Colors.grey.shade600),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF001F54)),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
                  ],
                  ),
                ),

              // Tasks Section
              Expanded(
                child: _isLoading
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const CircularProgressIndicator(
                              color: Color(0xFF001F54),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Loading tasks data...',
                              style: GoogleFonts.lato(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      )
                    : error != null
                        ? Center(
                            child: Container(
                              margin: const EdgeInsets.all(16),
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: Colors.white,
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
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.error_outline, 
                                    size: 64, 
                                    color: Colors.red.shade300
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Error Loading Data',
                                    style: GoogleFonts.lato(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red.shade700,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    error!,
                                    style: GoogleFonts.lato(
                                      color: Colors.red.shade600,
                                      fontSize: 14,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 20),
                                  ElevatedButton.icon(
                                    onPressed: _loadSavedData,
                                    icon: const Icon(Icons.refresh),
                                    label: const Text('Retry'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF001F54),
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                    : _filteredTasks.isEmpty
                            ? Center(
                                child: Container(
                                  margin: const EdgeInsets.all(16),
                                  padding: const EdgeInsets.all(24),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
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
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.inbox, 
                                        size: 64, 
                                        color: Colors.grey.shade400
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'No Tasks Found',
                                        style: GoogleFonts.lato(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'No tasks found for the current selection.',
                                        style: GoogleFonts.lato(
                                          fontSize: 14,
                                          color: Colors.grey.shade500,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              )
                        : ListView.builder(
                                padding: const EdgeInsets.all(16),
                            itemCount: _filteredTasks.length,
                                itemBuilder: (context, index) {
                              
                                  return _buildTaskCard(_filteredTasks[index]);
                                },
                          ),
              ),
            ],
          ),
          
          // Entries Modal
          TaskEntriesModal(
            show: _showEntriesModal,
            onHide: _hideEntries,
            taskId: _selectedTaskId,
          ),
        ],
      ),
    );
  }

  /// Parse mark description from JSON array format to clean text
  String _parseMarkDescription(dynamic description) {
    if (description == null) return 'No description';
    
    if (description is String) {
      // Try to parse JSON string like "[\"nm b\"]"
      try {
        final parsed = json.decode(description);
        if (parsed is List && parsed.isNotEmpty) {
          return parsed.first.toString();
        } else {
          return description;
        }
      } catch (e) {
        return description;
      }
    } else if (description is List && description.isNotEmpty) {
      return description.first.toString();
    } else {
      return description.toString();
    }
  }
}