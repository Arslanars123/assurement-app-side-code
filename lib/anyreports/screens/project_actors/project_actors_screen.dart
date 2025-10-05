import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';import 'add_user_to_project_screen.dart';
import 'package:assurement/config/api_config.dart';

class ProjectUser {
  final String id;
  final String name;
  final String email;
  final String role;
  final List<String> professions;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? picture;
  final String? profilePicture;
  final String? image;
  final String? avatar;

  ProjectUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.professions,
    this.createdAt,
    this.updatedAt,
    this.picture,
    this.profilePicture,
    this.image,
    this.avatar,
  });

  factory ProjectUser.fromJson(Map<String, dynamic> json) {
    return ProjectUser(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? '',
      professions: (json['userProfession'] as List<dynamic>? ?? [])
          .map((profession) => profession['GroupName'] ?? '')
          .where((name) => name.isNotEmpty)
          .cast<String>()
          .toList(),
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt']) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt']) : null,
      picture: json['picture'],
      profilePicture: json['profilePicture'],
      image: json['image'],
      avatar: json['avatar'],
    );
  }
}

class ProjectActorsScreen extends StatefulWidget {
  const ProjectActorsScreen({super.key});

  @override
  State<ProjectActorsScreen> createState() => _ProjectActorsScreenState();
}

class _ProjectActorsScreenState extends State<ProjectActorsScreen> with TickerProviderStateMixin {
  bool isLoading = true;
  String? error;
  final TextEditingController _searchController = TextEditingController();
  
  // IDs from SharedPreferences
  String? companyId;
  String? projectId;
  String? currentProjectName;

  // User types and their data
  final List<Map<String, dynamic>> userTypes = [
    {
      'key': 'workers',
      'label': 'Workers',
      'icon': Icons.engineering,
      'color': Colors.blue,
      'users': <ProjectUser>[],
    },
    {
      'key': 'subContractors',
      'label': 'Sub Contractors',
      'icon': Icons.people,
      'color': Colors.green,
      'users': <ProjectUser>[],
    },
    {
      'key': 'mainContractors',
      'label': 'Main contractor / Costumers',
      'icon': Icons.business,
      'color': Colors.orange,
      'users': <ProjectUser>[],
    },
    {
      'key': 'safetyCoordinators',
      'label': 'Safety Coordinators',
      'icon': Icons.security,
      'color': Colors.red,
      'users': <ProjectUser>[],
    },
    {
      'key': 'advisors',
      'label': 'Advisors',
      'icon': Icons.school,
      'color': Colors.purple,
      'users': <ProjectUser>[],
    },
    {
      'key': 'constructionManagers',
      'label': 'Construction Managers',
      'icon': Icons.manage_accounts,
      'color': Colors.teal,
      'users': <ProjectUser>[],
    },
    {
      'key': 'projectManagers',
      'label': 'Project Managers',
      'icon': Icons.person_pin,
      'color': Colors.deepPurple,
      'users': <ProjectUser>[],
    },
    {
      'key': 'inspectors',
      'label': 'Inspectors',
      'icon': Icons.visibility,
      'color': Colors.indigo,
      'users': <ProjectUser>[],
    },
    {
      'key': 'independentControllers',
      'label': 'Independent Controllers',
      'icon': Icons.admin_panel_settings,
      'color': Colors.brown,
      'users': <ProjectUser>[],
    },
  ];

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: userTypes.length, vsync: this);
    _initializeIds();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _initializeIds() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      companyId = prefs.getString('companyId');
      projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
      currentProjectName = prefs.getString('current_project_name');
    });
    
    if (companyId != null && projectId != null) {
      _loadProjectUsers();
    } else {
      setState(() {
        isLoading = false;
        error = 'Company ID or Project ID not found in preferences';
      });
    }
  }

  Future<void> _loadProjectUsers() async {
    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      if (companyId == null || projectId == null) {
        throw Exception('Company ID or Project ID not found');
      }
      
      print('=== STARTING TO LOAD PROJECT USERS ===');
      print('Company ID: $companyId');
      print('Project ID: $projectId');
      
      // Load users from specific endpoints like the dashboard does
      await _loadWorkers();
      await _loadSubContractors();
      await _loadMainContractors();
      await _loadSafetyCoordinators();
      await _loadAdvisors();
      await _loadConstructionManagers();
      await _loadProjectManagers();
      await _loadInspectors();
      await _loadIndependentControllers();
      
      print('=== FINISHED LOADING PROJECT USERS ===');
      print('Final user counts:');
      for (int i = 0; i < userTypes.length; i++) {
        final users = userTypes[i]['users'] as List<ProjectUser>;
        print('  ${userTypes[i]['label']}: ${users.length}');
      }
      
      setState(() {
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        error = 'Error loading project users: $e';
        isLoading = false;
      });
    }
  }

  Future<void> _loadWorkers() async {
    print('=== CALLING WORKERS API ===');
    try {
      final url = '${ApiConfig.baseUrl}/get-workers?companyId=$companyId&projectId=$projectId';
      print('Workers API URL: $url');
      
      final response = await http.get(Uri.parse(url));
      print('Workers API Response Status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('=== WORKERS API RESPONSE ===');
        print('Status Code: ${response.statusCode}');
        print('Response Body: ${response.body}');
        print('Data Length: ${data.length}');
        if (data.isNotEmpty) {
          print('First User Data: ${json.encode(data.first)}');
          print('First User Keys: ${data.first.keys.toList()}');
          // Check for image fields
          final firstUser = data.first;
          if (firstUser.containsKey('picture')) {
            print('Picture field found: ${firstUser['picture']}');
          }
          if (firstUser.containsKey('profilePicture')) {
            print('Profile Picture field found: ${firstUser['profilePicture']}');
          }
          if (firstUser.containsKey('image')) {
            print('Image field found: ${firstUser['image']}');
          }
          if (firstUser.containsKey('avatar')) {
            print('Avatar field found: ${firstUser['avatar']}');
          }
        }
        print('=== END WORKERS API ===');
        
        final users = data.map((json) => ProjectUser.fromJson(json)).toList();
        setState(() {
          userTypes[0]['users'] = users;
        });
        print('Workers loaded: ${users.length}');
      } else {
        print('Workers API Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Error loading workers: $e');
    }
  }

  Future<void> _loadSubContractors() async {
    print('=== CALLING SUB CONTRACTORS API ===');
    try {
      final url = '${ApiConfig.baseUrl}/get-subs?companyId=$companyId&projectId=$projectId';
      print('Sub Contractors API URL: $url');
      
      final response = await http.get(Uri.parse(url));
      print('Sub Contractors API Response Status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('=== SUB CONTRACTORS API RESPONSE ===');
        print('Status Code: ${response.statusCode}');
        print('Response Body: ${response.body}');
        print('Data Length: ${data.length}');
        if (data.isNotEmpty) {
          print('First User Data: ${json.encode(data.first)}');
          print('First User Keys: ${data.first.keys.toList()}');
          // Check for image fields
          final firstUser = data.first;
          if (firstUser.containsKey('picture')) {
            print('Picture field found: ${firstUser['picture']}');
          }
          if (firstUser.containsKey('profilePicture')) {
            print('Profile Picture field found: ${firstUser['profilePicture']}');
          }
          if (firstUser.containsKey('image')) {
            print('Image field found: ${firstUser['image']}');
          }
          if (firstUser.containsKey('avatar')) {
            print('Avatar field found: ${firstUser['avatar']}');
          }
        }
        print('=== END SUB CONTRACTORS API ===');
        
        final users = data.map((json) => ProjectUser.fromJson(json)).toList();
        setState(() {
          userTypes[1]['users'] = users;
        });
        print('Sub Contractors loaded: ${users.length}');
      } else {
        print('Sub Contractors API Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Error loading sub contractors: $e');
    }
  }

  Future<void> _loadMainContractors() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-mains?companyId=$companyId&projectId=$projectId'),
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final users = data.map((json) => ProjectUser.fromJson(json)).toList();
        setState(() {
          userTypes[2]['users'] = users;
        });
        print('Main contractor / Costumers loaded: ${users.length}');
      }
    } catch (e) {
      print('Error loading Main contractor / Costumers: $e');
    }
  }

  Future<void> _loadSafetyCoordinators() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-safety?companyId=$companyId&projectId=$projectId'),
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final users = data.map((json) => ProjectUser.fromJson(json)).toList();
        setState(() {
          userTypes[3]['users'] = users;
        });
        print('Safety Coordinators loaded: ${users.length}');
      }
    } catch (e) {
      print('Error loading safety coordinators: $e');
    }
  }

  Future<void> _loadAdvisors() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-advisors?companyId=$companyId&projectId=$projectId'),
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final users = data.map((json) => ProjectUser.fromJson(json)).toList();
        setState(() {
          userTypes[4]['users'] = users;
        });
        print('Advisors loaded: ${users.length}');
      }
    } catch (e) {
      print('Error loading advisors: $e');
    }
  }

  Future<void> _loadConstructionManagers() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-cons?companyId=$companyId&projectId=$projectId'),
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final users = data.map((json) => ProjectUser.fromJson(json)).toList();
        setState(() {
          userTypes[5]['users'] = users;
        });
        print('Construction Managers loaded: ${users.length}');
      }
    } catch (e) {
      print('Error loading construction managers: $e');
    }
  }

  Future<void> _loadProjectManagers() async {
    try {
      print('=== LOADING PROJECT MANAGERS ===');
      print('Company ID: $companyId');
      print('Project ID: $projectId');
      
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-project-managers?companyId=$companyId&projectId=$projectId&userRole=Project Manager'),
      );
      
      print('Project Managers API Response Status: ${response.statusCode}');
      print('Project Managers API Response Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('Data Length: ${data.length}');
        
        if (data.isNotEmpty) {
          print('First User Data: ${json.encode(data.first)}');
          print('First User Keys: ${data.first.keys.toList()}');
          // Check for image fields
          final firstUser = data.first;
          if (firstUser.containsKey('picture')) {
            print('Picture field found: ${firstUser['picture']}');
          }
          if (firstUser.containsKey('profilePicture')) {
            print('Profile Picture field found: ${firstUser['profilePicture']}');
          }
          if (firstUser.containsKey('image')) {
            print('Image field found: ${firstUser['image']}');
          }
          if (firstUser.containsKey('avatar')) {
            print('Avatar field found: ${firstUser['avatar']}');
          }
        }
        
        final users = data.map((json) => ProjectUser.fromJson(json)).toList();
        setState(() {
          userTypes[6]['users'] = users; // Project Managers tab
        });
        print('Project Managers loaded: ${users.length}');
      } else {
        print('Failed to load project managers: ${response.statusCode}');
      }
    } catch (e) {
      print('Error loading project managers: $e');
    }
  }

  Future<void> _loadInspectors() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-inspectors?companyId=$companyId&projectId=$projectId'),
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final users = data.map((json) => ProjectUser.fromJson(json)).toList();
        setState(() {
          userTypes[7]['users'] = users;
        });
        print('Inspectors loaded: ${users.length}');
      }
    } catch (e) {
      print('Error loading inspectors: $e');
    }
  }

  Future<void> _loadIndependentControllers() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-independent-controller?companyId=$companyId&projectId=$projectId'),
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final users = data.map((json) => ProjectUser.fromJson(json)).toList();
        setState(() {
          userTypes[8]['users'] = users;
        });
        print('Independent Controllers loaded: ${users.length}');
      }
    } catch (e) {
      print('Error loading independent controllers: $e');
    }
  }



  void _filterUsers(String query) {
    // This would filter users across all tabs
    // For now, we'll just update the search controller
    setState(() {
      // Filter logic can be implemented here
    });
  }

  void _showUserDetails(ProjectUser user) {
    // Get the best available image
    String? imageUrl;
    if (user.picture != null && user.picture!.isNotEmpty) {
      imageUrl = '${ApiConfig.baseUrl}/uploads/${user.picture}';
    } else if (user.profilePicture != null && user.profilePicture!.isNotEmpty) {
      imageUrl = '${ApiConfig.baseUrl}/uploads/${user.profilePicture}';
    } else if (user.image != null && user.image!.isNotEmpty) {
      imageUrl = '${ApiConfig.baseUrl}/uploads/${user.image}';
    } else if (user.avatar != null && user.avatar!.isNotEmpty) {
      imageUrl = '${ApiConfig.baseUrl}/uploads/${user.avatar}';
    }
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'User Details',
          style: GoogleFonts.lato(fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // User Image
              if (imageUrl != null) ...[
                Center(
                  child: CircleAvatar(
                    radius: 40,
                    backgroundImage: NetworkImage(imageUrl),
                    onBackgroundImageError: (exception, stackTrace) {
                      print('Error loading image in dialog: $exception');
                    },
                  ),
                ),
                const SizedBox(height: 16),
              ],
              _buildDetailRow('Name:', user.name),
              _buildDetailRow('Email:', user.email),
              _buildDetailRow('Role:', user.role),
              _buildDetailRow('Professions:', user.professions.join(', ')),
              if (user.picture != null && user.picture!.isNotEmpty)
                _buildDetailRow('Picture:', user.picture!),
              if (user.profilePicture != null && user.profilePicture!.isNotEmpty)
                _buildDetailRow('Profile Picture:', user.profilePicture!),
              if (user.image != null && user.image!.isNotEmpty)
                _buildDetailRow('Image:', user.image!),
              if (user.avatar != null && user.avatar!.isNotEmpty)
                _buildDetailRow('Avatar:', user.avatar!),
              if (user.createdAt != null)
                _buildDetailRow('Created:', _formatDate(user.createdAt!)),
              if (user.updatedAt != null)
                _buildDetailRow('Updated:', _formatDate(user.updatedAt!)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Close',
              style: GoogleFonts.lato(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.lato(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.lato(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  void _showAddUserDialog(String userType, int tabIndex) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Add $userType to Project',
          style: GoogleFonts.lato(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Choose how you want to add $userType to this project:',
              style: GoogleFonts.lato(fontSize: 16),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      _navigateToAddExistingUser(userType, tabIndex);
                    },
                    icon: const Icon(Icons.person_add),
                    label: Text('Add Existing $userType'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E40AF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      _navigateToCreateNewUser(userType, tabIndex);
                    },
                    icon: const Icon(Icons.person_add_alt_1),
                    label: Text('Create New $userType'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Cancel',
              style: GoogleFonts.lato(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToAddExistingUser(String userType, int tabIndex) {
    final userTypeColor = userTypes[tabIndex]['color'] as Color;
    
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddUserToProjectScreen(
          userType: userType,
          tabIndex: tabIndex,
          userTypeColor: userTypeColor,
        ),
      ),
    ).then((result) {
      // Refresh the data if users were added successfully
      if (result == true) {
        _loadProjectUsers();
      }
    });
  }

  void _navigateToCreateNewUser(String userType, int tabIndex) {
    // This would navigate to a screen to create new users
    // For now, show a message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Create new $userType functionality coming soon!'),
        backgroundColor: const Color(0xFF059669),
      ),
    );
  }

  Widget _buildUserCard(ProjectUser user, Color color) {
    // Get the best available image
    String? imageUrl;
    if (user.picture != null && user.picture!.isNotEmpty) {
      imageUrl = '${ApiConfig.baseUrl}/uploads/${user.picture}';
    } else if (user.profilePicture != null && user.profilePicture!.isNotEmpty) {
      imageUrl = '${ApiConfig.baseUrl}/uploads/${user.profilePicture}';
    } else if (user.image != null && user.image!.isNotEmpty) {
      imageUrl = '${ApiConfig.baseUrl}/uploads/${user.image}';
    } else if (user.avatar != null && user.avatar!.isNotEmpty) {
      imageUrl = '${ApiConfig.baseUrl}/uploads/${user.avatar}';
    }
    
    return InkWell(
      onTap: () {
        
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ListTile(
          leading: imageUrl != null
              ? CircleAvatar(
                  radius: 20,
                  backgroundImage: NetworkImage(imageUrl),
                  onBackgroundImageError: (exception, stackTrace) {
                    print('Error loading image: $exception');
                  },
                )
              : CircleAvatar(
                  backgroundColor: color.withOpacity(0.1),
                  child: Icon(
                    Icons.person,
                    color: color,
                    size: 24,
                  ),
                ),
          title: Text(
            user.name,
            style: GoogleFonts.lato(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF001F54),
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.email,
                style: GoogleFonts.lato(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              if (user.professions.isNotEmpty)
                Text(
                  user.professions.join(', '),
                  style: GoogleFonts.lato(
                    fontSize: 12,
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
          trailing: IconButton(
            icon: Icon(Icons.info_outline, color: color),
            onPressed: () => _showUserDetails(user),
          ),
          onTap: () => _showUserDetails(user),
        ),
      ),
    );
  }

  Widget _buildUserTypeTab(int index) {
    final userType = userTypes[index];
    final users = userType['users'] as List<ProjectUser>;
    final color = userType['color'] as Color;
    final icon = userType['icon'] as IconData;
    final label = userType['label'] as String;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddUserDialog(label, index),
        backgroundColor: color,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: Text(
          'Add $label',
          style: GoogleFonts.lato(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Column(
        children: [
          // Header with count
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: GoogleFonts.lato(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                      Text(
                        '${users.length} user(s)',
                        style: GoogleFonts.lato(
                          fontSize: 14,
                          color: color.withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          
          // Users list
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadProjectUsers,
              child: users.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            icon,
                            size: 64,
                            color: Colors.grey[300],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No $label found',
                            style: GoogleFonts.lato(
                              fontSize: 18,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Users will appear here when added to the project',
                            style: GoogleFonts.lato(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: users.length,
                      itemBuilder: (context, userIndex) {
                        return _buildUserCard(users[userIndex], color);
                      },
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
      backgroundColor: const Color(0xFFF5F6FA),
     body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    style: GoogleFonts.lato(),
                    decoration: InputDecoration(
                      hintText: 'Search users...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.grey),
                      ),
                    ),
                    onChanged: _filterUsers,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _filterUsers(_searchController.text),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF001F54),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                  child: Text("Search", style: GoogleFonts.lato(color: Colors.white)),
                ),
              ],
            ),
          ),

          // Project Info (if available)
          if (currentProjectName != null && currentProjectName!.isNotEmpty)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.business, size: 20, color: const Color(0xFF001F54)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Current Project',
                          style: GoogleFonts.lato(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[600],
                          ),
                        ),
                        Text(
                          currentProjectName!,
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF001F54),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Tab Bar
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: const Color(0xFF001F54),
              unselectedLabelColor: Colors.grey,
              indicatorColor: const Color(0xFF001F54),
              tabs: userTypes.map((userType) {
                final color = userType['color'] as Color;
                final icon = userType['icon'] as IconData;
                final label = userType['label'] as String;
                final users = userType['users'] as List<ProjectUser>;
                
                return Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 16),
                      const SizedBox(width: 8),
                      Text(label),
                      if (users.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${users.length}',
                            style: GoogleFonts.lato(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }).toList(),
            ),
          ),

          // Tab Views
          Expanded(
            child: isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          'Loading project users...',
                          style: GoogleFonts.lato(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                : error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline, size: 60, color: Colors.grey[600]),
                            const SizedBox(height: 10),
                            Text(
                              'Failed to fetch project users',
                              style: GoogleFonts.lato(
                                fontSize: 18,
                                color: Colors.grey[700],
                              ),
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton(
                              onPressed: _loadProjectUsers,
                              child: Text('Retry', style: GoogleFonts.lato()),
                            ),
                          ],
                        ),
                      )
                    : TabBarView(
                        controller: _tabController,
                        children: List.generate(
                          userTypes.length,
                          (index) => _buildUserTypeTab(index),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
} 