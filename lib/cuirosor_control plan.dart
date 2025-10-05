import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'dart:convert';
import 'package:assurement/config/api_config.dart';
// Data Models
class Task {
  final String id;
  final String index;
  final String subjectMatterId;
  final String type;
  final int entryCount;
  final bool isSubmitted;
  final bool isActive;

  Task({
    required this.id,
    required this.index,
    required this.subjectMatterId,
    required this.type,
    required this.entryCount,
    required this.isSubmitted,
    required this.isActive,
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
    return TaskEntry(
      id: json['_id'] ?? '',
      taskId: json['taskId'] ?? '',
      userId: json['userId'] ?? '',
      userName: json['userName'] ?? '',
      userRole: json['userRole'] ?? '',
      comment: json['comment'] ?? '',
      submittedAt: DateTime.tryParse(json['submittedAt'] ?? '') ?? DateTime.now(),
      entryNumber: json['entryNumber'] ?? 0,
      pictures: List<String>.from(json['pictures'] ?? []),
      pictureObjects: List<Map<String, dynamic>>.from(json['pictureObjects'] ?? []),
      annotatedPdfs: List<Map<String, dynamic>>.from(json['annotatedPdfs'] ?? []),
      buildingParts: json['buildingParts'] ?? {},
      drawing: json['drawing'] ?? {},
    );
  }
}

// API Service
class ControlPlanApiService {
  static const String companyId = '6818f8963183bce6ec70c141';
  static const String projectId = '6818f8ac3183bce6ec70c142';

  static Future<List<Task>> getTasks() async {
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-tasks'));
      
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => Task.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load tasks');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  static Future<Map<String, dynamic>> getTaskEntriesCount() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-task-entries-count?projectId=$projectId')
      );
       print(response.body);
      if (response.statusCode == 200) {
        print(response.body);
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load task entries count');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  static Future<Map<String, dynamic>> getProjectTask(String taskId) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-project-task?projectId=$projectId&taskId=$taskId')
      );
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load project task');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  static Future<Map<String, dynamic>> getTaskSubmissionAnalytics() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-task-submission-analytics?projectId=$projectId')
      );
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load task submission analytics');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }
}

// Task Entries Modal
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
    setState(() {
      isLoading = true;
    });

    try {
      // Get the task details from the project
      final taskData = await ControlPlanApiService.getProjectTask(widget.taskId!);
      
      if (taskData['taskEntries'] != null) {
        final taskEntries = (taskData['taskEntries'] as List)
            .map((entry) => TaskEntry.fromJson(entry))
            .toList();
        setState(() {
          entries = taskEntries;
          isLoading = false;
        });
      } else {
        // Fallback: Try to get analytics data
        final analyticsData = await ControlPlanApiService.getTaskSubmissionAnalytics();
        
        if (analyticsData['success']) {
          final allUsers = [
            ...analyticsData['byUsers'] ?? [],
            ...analyticsData['byIndependentControllers'] ?? []
          ];
          
          final taskEntries = <TaskEntry>[];
          
          for (final user in allUsers) {
            for (final task in user['tasks'] ?? []) {
              if (task['taskId'] == widget.taskId) {
                final entry = TaskEntry.fromJson({
                  ...taskData,
                  ...task,
                  'user': user,
                });
                taskEntries.add(entry);
              }
            }
          }
          
          setState(() {
            entries = taskEntries;
            isLoading = false;
          });
        }
      }
    } catch (error) {
      print('Error fetching task entries: $error');
      setState(() {
        isLoading = false;
      });
    }
  }

  String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute}';
  }

  List<TaskEntry> getWorkers() {
    return entries.where((entry) => entry.userRole != 'Independent Controller').toList();
  }

  List<TaskEntry> getControllers() {
    return entries.where((entry) => entry.userRole == 'Independent Controller').toList();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.show) return const SizedBox.shrink();

    final workers = getWorkers();
    final controllers = getControllers();

    return Dialog(
      child: SizedBox(
        width: MediaQuery.of(context).size.width * 0.95,
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.grey[800],
              child: Row(
                children: [
                  const Icon(Icons.task, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Task Entries - ${widget.taskId}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onHide,
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            
            // Content
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : entries.isEmpty
                      ? const Center(child: Text('No entries found for this task'))
                      : Row(
                          children: [
                            // Independent Controllers Section
                            Expanded(
                              child: Card(
                                margin: const EdgeInsets.all(8),
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      color: Colors.blue,
                                      child: Row(
                                        children: [
                                          const Icon(Icons.person, color: Colors.white),
                                          const SizedBox(width: 8),
                                          const Text(
                                            'Independent Controllers',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const Spacer(),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              '${controllers.length}',
                                              style: const TextStyle(
                                                color: Colors.blue,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      child: controllers.isEmpty
                                          ? const Center(
                                              child: Text('No entries from Independent Controllers'),
                                            )
                                          : ListView.builder(
                                              padding: const EdgeInsets.all(8),
                                              itemCount: controllers.length,
                                              itemBuilder: (context, index) {
                                                final entry = controllers[index];
                                                return Card(
                                                  margin: const EdgeInsets.only(bottom: 8),
                                                  child: Padding(
                                                    padding: const EdgeInsets.all(12),
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Row(
                                                          children: [
                                                            const Icon(Icons.person, color: Colors.blue),
                                                            const SizedBox(width: 8),
                                                            Expanded(
                                                              child: Text(
                                                                entry.userName,
                                                                style: const TextStyle(
                                                                  fontWeight: FontWeight.bold,
                                                                ),
                                                              ),
                                                            ),
                                                            if (entry.entryNumber > 0)
                                                              Container(
                                                                padding: const EdgeInsets.symmetric(
                                                                  horizontal: 8,
                                                                  vertical: 4,
                                                                ),
                                                                decoration: BoxDecoration(
                                                                  color: Colors.blue[100],
                                                                  borderRadius: BorderRadius.circular(12),
                                                                ),
                                                                child: Text(
                                                                  'Entry #${entry.entryNumber}',
                                                                  style: TextStyle(
                                                                    color: Colors.blue[800],
                                                                    fontSize: 12,
                                                                  ),
                                                                ),
                                                              ),
                                                          ],
                                                        ),
                                                        const SizedBox(height: 8),
                                                        Text(
                                                          'Submitted: ${formatDate(entry.submittedAt)}',
                                                          style: TextStyle(
                                                            color: Colors.grey[600],
                                                            fontSize: 12,
                                                          ),
                                                        ),
                                                        if (entry.comment.isNotEmpty) ...[
                                                          const SizedBox(height: 8),
                                                          Text(
                                                            'Comment: ${entry.comment}',
                                                            style: const TextStyle(fontSize: 14),
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            
                            // Workers Section
                            Expanded(
                              child: Card(
                                margin: const EdgeInsets.all(8),
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      color: Colors.green,
                                      child: Row(
                                        children: [
                                          const Icon(Icons.construction, color: Colors.white),
                                          const SizedBox(width: 8),
                                          const Text(
                                            'Workers',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const Spacer(),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              '${workers.length}',
                                              style: const TextStyle(
                                                color: Colors.green,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      child: workers.isEmpty
                                          ? const Center(
                                              child: Text('No entries from Workers'),
                                            )
                                          : ListView.builder(
                                              padding: const EdgeInsets.all(8),
                                              itemCount: workers.length,
                                              itemBuilder: (context, index) {
                                                final entry = workers[index];
                                                return Card(
                                                  margin: const EdgeInsets.only(bottom: 8),
                                                  child: Padding(
                                                    padding: const EdgeInsets.all(12),
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Row(
                                                          children: [
                                                            const Icon(Icons.construction, color: Colors.green),
                                                            const SizedBox(width: 8),
                                                            Expanded(
                                                              child: Text(
                                                                entry.userName,
                                                                style: const TextStyle(
                                                                  fontWeight: FontWeight.bold,
                                                                ),
                                                              ),
                                                            ),
                                                            if (entry.entryNumber > 0)
                                                              Container(
                                                                padding: const EdgeInsets.symmetric(
                                                                  horizontal: 8,
                                                                  vertical: 4,
                                                                ),
                                                                decoration: BoxDecoration(
                                                                  color: Colors.green[100],
                                                                  borderRadius: BorderRadius.circular(12),
                                                                ),
                                                                child: Text(
                                                                  'Entry #${entry.entryNumber}',
                                                                  style: TextStyle(
                                                                    color: Colors.green[800],
                                                                    fontSize: 12,
                                                                  ),
                                                                ),
                                                              ),
                                                          ],
                                                        ),
                                                        const SizedBox(height: 8),
                                                        Text(
                                                          'Submitted: ${formatDate(entry.submittedAt)}',
                                                          style: TextStyle(
                                                            color: Colors.grey[600],
                                                            fontSize: 12,
                                                          ),
                                                        ),
                                                        if (entry.comment.isNotEmpty) ...[
                                                          const SizedBox(height: 8),
                                                          Text(
                                                            'Comment: ${entry.comment}',
                                                            style: const TextStyle(fontSize: 14),
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
            ),
            
            // Footer
            Container(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton(
                onPressed: widget.onHide,
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Main Control Plan Screen
class ControlPlanScreen extends StatefulWidget {
  const ControlPlanScreen({super.key});

  @override
  State<ControlPlanScreen> createState() => _ControlPlanScreenState();
}

class _ControlPlanScreenState extends State<ControlPlanScreen> {
  List<Task> _tasks = [];
  List<Task> _filteredTasks = [];
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  bool _showEntriesModal = false;
  String? _selectedTaskId;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final tasks = await ControlPlanApiService.getTasks();
      
      // Fetch entries count for the specific project
      final entriesData = await ControlPlanApiService.getTaskEntriesCount();
      if (entriesData['success']) {
        final tasksWithEntries = entriesData['tasks'] as List;
        final mergedTasks = tasks.map((task) {
          final taskWithEntries = tasksWithEntries.firstWhere(
            (t) => t['_id'] == task.id,
            orElse: () => {'entryCount': 0, 'isSubmitted': false},
          );
          return Task(
            id: task.id,
            index: task.index,
            subjectMatterId: task.subjectMatterId,
            type: task.type,
            entryCount: taskWithEntries['entryCount'] ?? 0,
            isSubmitted: taskWithEntries['isSubmitted'] ?? false,
            isActive: task.isActive,
          );
        }).toList();
        
        setState(() {
          _tasks = mergedTasks;
          _filteredTasks = mergedTasks;
          _isLoading = false;
        });
      } else {
        setState(() {
          _tasks = tasks;
          _filteredTasks = tasks;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('Failed to load tasks: $e');
    }
  }

  void _filterTasks(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredTasks = _tasks;
      } else {
        _filteredTasks = _tasks.where((task) {
          return task.index.toLowerCase().contains(query.toLowerCase()) ||
                 task.subjectMatterId.toLowerCase().contains(query.toLowerCase()) ||
                 task.type.toLowerCase().contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  void _showEntries(String taskId) {
    setState(() {
      _selectedTaskId = taskId;
      _showEntriesModal = true;
    });
  }

  void _hideEntries() {
    setState(() {
      _showEntriesModal = false;
      _selectedTaskId = null;
    });
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'CONTROLPLAN',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              children: [
                // Search Bar
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      filled: true,
                      fillColor: Colors.grey[100],
                    ),
                    onChanged: _filterTasks,
                  ),
                ),
                
                // Data Table
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.7,
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _filteredTasks.isEmpty
                          ? const Center(child: Text('No tasks found'))
                          : SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: DataTable(
                                columns: const [
                                  DataColumn(label: Text('Profession Index')),
                                  DataColumn(label: Text('Subject Matter Id')),
                                  DataColumn(label: Text('Type')),
                                  DataColumn(label: Text('Entries')),
                                  DataColumn(label: Text('Submit Task')),
                                ],
                                rows: _filteredTasks.map((task) {
                                  return DataRow(
                                    cells: [
                                      DataCell(Text(task.index)),
                                      DataCell(Text(task.subjectMatterId)),
                                      DataCell(Text(task.type)),
                                      DataCell(
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            OutlinedButton(
                                              onPressed: task.entryCount > 0 
                                                  ? () => _showEntries(task.id)
                                                  : null,
                                              style: OutlinedButton.styleFrom(
                                                side: const BorderSide(color: Colors.blue),
                                              ),
                                              child: Text(
                                                '${task.entryCount} ${task.entryCount == 1 ? 'Entry' : 'Entries'}',
                                                style: const TextStyle(color: Colors.blue),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            if (task.isSubmitted)
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.green,
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: const Text(
                                                  'Submitted',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      DataCell(
                                        ElevatedButton(
                                          onPressed: task.isActive ? null : () {
                                            // Navigate to submit task page
                                            // You'll need to implement this based on your navigation
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.lightBlue[100],
                                            foregroundColor: Colors.blue,
                                          ),
                                          child: const Text('Submit Task'),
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

// Main App
