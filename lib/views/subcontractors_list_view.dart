import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';
class RoleBasedUserListView extends StatefulWidget {
  final String role;
  final String? companyId;
  final String? projectId;
  final VoidCallback? onSearchToggle;
  final VoidCallback? onFilterToggle;

  const RoleBasedUserListView({
    super.key,
    required this.role,
    this.companyId,
    this.projectId,
    this.onSearchToggle,
    this.onFilterToggle,
  });

  @override
  State<RoleBasedUserListView> createState() => _RoleBasedUserListViewState();
}

class _RoleBasedUserListViewState extends State<RoleBasedUserListView> {
  List<Map<String, dynamic>> users = [];
  List<Map<String, dynamic>> companyUsers = [];
  Set<String> selectedCompanyUsers = {};
  bool isLoading = true;
  bool isError = false;
  bool showSearch = false;
  bool showFilter = false;
  final TextEditingController _searchController = TextEditingController();
  String? selectedFilterOption;

  final fallbackCompanyId = "6818f8963183bce6ec70c141";
  final fallbackProjectId = "6818f8ac3183bce6ec70c142";

  final Map<String, String> endpointMap = {
    'Worker': 'get-workers',
    'Sub Contractor': 'get-subs',
    'Main contractor / Costumer / Costumer': 'get-mains',
    'Inspector': 'get-inspectors',
    'Construction Manager': 'get-cons',
    'Independent Controller': 'get-independent-controller',
    'Project Manager': 'get-project-managers',
    'Safety Coordinator': 'get-safety',
    'Advisor': 'get-advisors',
  };

  // Filter options based on role
  final List<Map<String, String>> filterOptions = [
    {'id': 'all', 'label': 'All'},
    {'id': 'active', 'label': 'Active'},
    {'id': 'inactive', 'label': 'Inactive'},
  ];

  @override
  void initState() {
 
    super.initState();
    fetchUsers();
  }

  @override
  void didUpdateWidget(RoleBasedUserListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Fetch new data when role changes
    if (oldWidget.role != widget.role) {
      debugPrint("Role changed from ${oldWidget.role} to ${widget.role}");
      fetchUsers();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> fetchUsers() async {
    debugPrint("Fetching users for role: ${widget.role}");
    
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

    final endpoint = endpointMap[widget.role] ?? '';
    final companyId = widget.companyId ?? fallbackCompanyId;
    final projectId = widget.projectId ?? fallbackProjectId;

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/$endpoint?companyId=$companyId&projectId=$projectId',
    );

    debugPrint("Calling API: $uri");

    try {
      final response = await http.get(uri);
      debugPrint("Response status: ${response.statusCode}");
      debugPrint("Response body: ${response.body}");
      
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          users = data.cast<Map<String, dynamic>>();
          isLoading = false;
        });
        debugPrint("Loaded ${users.length} users for role: ${widget.role}");
      } else {
        throw Exception('Failed to load data: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint("Error fetching users: $e");
      setState(() {
        isLoading = false;
        isError = true;
      });
    }
  }

  void _onSearch() {
    setState(() {
      showSearch = !showSearch;
      if (!showSearch) {
        _searchController.clear();
      }
    });
    widget.onSearchToggle?.call();
  }

  void _onFilter() {
    setState(() {
      showFilter = !showFilter;
    });
    widget.onFilterToggle?.call();
  }

  Future<void> fetchCompanyUsers() async {
    print('arslan');
    print(widget.role);
    debugPrint("Fetching filtered company users (NOT already in project) for role: ${widget.role}");

    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No internet connection')),
      );
      return;
    }

    final companyId = widget.companyId ?? fallbackCompanyId;
    final projectId = widget.projectId ?? fallbackProjectId;

    try {
      // Check if user is NOT Sub Contractor or Worker
      if (widget.role != 'Sub Contractor' && widget.role != 'Worker') {
        // Use the endpoint based on widget.role
        final endpoint = endpointMap[widget.role] ?? 'get-safety';
        
        // Step 1: Get all users from company (without projectId)
        final companyUri = Uri.parse('${ApiConfig.baseUrl}/$endpoint?companyId=$companyId');
        debugPrint("Calling company API: $companyUri");
        
        final companyResponse = await http.get(companyUri);
        debugPrint("Company API Response status: ${companyResponse.statusCode}");
        
        if (companyResponse.statusCode != 200) {
          throw Exception('Failed to load company data: ${companyResponse.statusCode}');
        }
        
        final List<dynamic> companyWorkers = json.decode(companyResponse.body);
        
        // Step 2: Get users already in project (with projectId)
        final projectUri = Uri.parse('${ApiConfig.baseUrl}/$endpoint?companyId=$companyId&projectId=$projectId');
        debugPrint("Calling project API: $projectUri");
        
        final projectResponse = await http.get(projectUri);
        debugPrint("Project API Response status: ${projectResponse.statusCode}");
        
        if (projectResponse.statusCode != 200) {
          throw Exception('Failed to load project data: ${projectResponse.statusCode}');
        }
        
        final List<dynamic> alreadyInProjectWorkers = json.decode(projectResponse.body);
        
        // Step 3: Filter out users that are already in the project
        final Set<String> alreadyInProjectIds = alreadyInProjectWorkers.map((w) => w['_id'].toString()).toSet();
        final filteredWorkers = companyWorkers.where((worker) => !alreadyInProjectIds.contains(worker['_id'])).toList();
        
        debugPrint("Company workers: ${companyWorkers.length}");
        debugPrint("Already in project: ${alreadyInProjectWorkers.length}");
        debugPrint("Filtered workers: ${filteredWorkers.length}");
        
        setState(() {
          companyUsers = filteredWorkers.cast<Map<String, dynamic>>();
        });
        
        _showCompanyUsersBottomSheet();
      } else {
        // Original logic for Sub Contractor and Worker
        // Step 1: Get professions of this company
        final profRes = await http.get(
          Uri.parse('${ApiConfig.baseUrl}/get-company-professions?companyId=$companyId&projectId=$projectId'),
        );
        final List<dynamic> professions = json.decode(profRes.body);
        final professionIds = professions.map((e) => e['_id']).toList();

        // Step 2: Get all workers with these professions in the company
        final allRes = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/get-filter-users'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'companyId': companyId,
            'professionsIds': professionIds,
            'roles': [widget.role],
          }),
        );
        final allWorkers = json.decode(allRes.body);

        // Step 3: Get already assigned workers to the project
        final assignedRes = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/get-filter-users'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({
            'companyId': companyId,
            'projectId': projectId,
            'professionsIds': professionIds,
            'roles': [widget.role],
          }),
        );
        final assignedWorkers = json.decode(assignedRes.body);

        final assignedIds = assignedWorkers.map((w) => w['_id']).toSet();
        final filteredWorkers = allWorkers.where((w) => !assignedIds.contains(w['_id'])).toList();

        setState(() {
          companyUsers = filteredWorkers.cast<Map<String, dynamic>>();
        });

        _showCompanyUsersBottomSheet();
      }
    } catch (e) {
      debugPrint("Error filtering users: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }void _showCompanyUsersBottomSheet() {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    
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
                'Select ${widget.role}s (Company)',
                style: GoogleFonts.lato(
                  fontSize: isTablet ? 24 : 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Divider(),
            // User list with pending status and multi-selection
            Flexible(
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.6,
                ),
                child: companyUsers.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.people_outline, size: 60, color: Colors.grey[400]),
                              const SizedBox(height: 16),
                              Text(
                                'No ${widget.role}s found',
                                style: GoogleFonts.lato(
                                  fontSize: 18,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : StatefulBuilder(
                        builder: (context, setModalState) {
                          return ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: companyUsers.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final user = companyUsers[index];
                              final isSelected = selectedCompanyUsers.contains(user['_id']);
                              
                              return ListTile(
                                leading: CircleAvatar(
                                  radius: 20,
                                  backgroundColor: const Color(0xFFF5F6FA),
                                  backgroundImage: NetworkImage(
                                    user['picture'] != null && user['picture'] != 'null' && user['picture'].isNotEmpty
                                        ? user['picture']
                                        : 'https://randomuser.me/api/portraits/men/1.jpg',
                                  ),
                                ),
                                title: Text(
                                  user['name'] ?? 'Unknown Name',
                                  style: GoogleFonts.lato(
                                    fontSize: isTablet ? 18 : 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user['username'] ?? user['email'] ?? 'No email',
                                      style: GoogleFonts.lato(
                                        fontSize: isTablet ? 14 : 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.orange[100],
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        'Pending',
                                        style: GoogleFonts.lato(
                                          fontSize: 10,
                                          color: Colors.orange[800],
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
                                        selectedCompanyUsers.add(user['_id']);
                                        debugPrint("Added user ${user['_id']} to selection. Total: ${selectedCompanyUsers.length}");
                                      } else {
                                        selectedCompanyUsers.remove(user['_id']);
                                        debugPrint("Removed user ${user['_id']} from selection. Total: ${selectedCompanyUsers.length}");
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
      selectedCompanyUsers.remove(user['_id']);
      debugPrint("Removed user ${user['_id']} from selection (tap). Total: ${selectedCompanyUsers.length}");
    } else {
      selectedCompanyUsers.add(user['_id']);
      debugPrint("Added user ${user['_id']} to selection (tap). Total: ${selectedCompanyUsers.length}");
    }
  });

  // Ensure outer widget updates too (e.g., to enable the button)
  WidgetsBinding.instance.addPostFrameCallback((_) {
    setState(() {});
  });
},
 );
                            },
                          );
                        },
                      ),
              ),
            ),
            // Action buttons
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Full width Add button
                 SizedBox(
  width: double.infinity,
  child: ElevatedButton(
    onPressed: () {
      if (selectedCompanyUsers.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select users first'),
            backgroundColor: Colors.orange,
          ),
        );
      } else {
        _addSelectedUsersToProject();
      }
    },
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFF001F54),
      padding: const EdgeInsets.symmetric(vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    child: Text(
      'Add',
      style: GoogleFonts.lato(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 16,
      ),
    ),
  ),
),const SizedBox(height: 8),
                  // Cancel button
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        selectedCompanyUsers.clear();
                      },
                      child: Text(
                        'Cancel',
                        style: GoogleFonts.lato(
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addSelectedUsersToProject() async {
    if (selectedCompanyUsers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select users first')),
      );
      return;
    }

    debugPrint("Adding ${selectedCompanyUsers.length} users to project");
    
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No internet connection')),
      );
      return;
    }

    final projectId = widget.projectId ?? fallbackProjectId;
    final userIds = selectedCompanyUsers.toList();

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/updateUser'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'userIds': userIds,
          'projectId': projectId,
          'userRole': widget.role,
        }),
      );

      debugPrint("Update API Response status: ${response.statusCode}");
      debugPrint("Update API Response body: ${response.body}");

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        Navigator.pop(context);
        selectedCompanyUsers.clear();
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully added ${result['modifiedCount']} users to project'),
            backgroundColor: Colors.green,
          ),
        );
        
        // Refresh the main user list
        fetchUsers();
      } else {
        throw Exception('Failed to update users: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint("Error updating users: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showAllUsersBottomSheet() {
    fetchCompanyUsers();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    final scale = media.textScaleFactor;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAllUsersBottomSheet,
        backgroundColor: const Color(0xFF001F54),
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
      body: Column(
        children: [
          // Search and Filter buttons
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _onSearch,
                    icon: Image.asset(
                      'assets/images/search.png',
                      width: 20,
                      height: 20,
                      color: Colors.white,
                    ),
                    label: Text('Search', style: GoogleFonts.lato(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF001F54),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _onFilter,
                    icon: Image.asset(
                      'assets/images/sliders.png',
                      width: 20,
                      height: 20,
                      color: Colors.white,
                    ),
                    label: Text('Filter', style: GoogleFonts.lato(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF001F54),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (showSearch)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      style: GoogleFonts.lato(),
                      decoration: InputDecoration(
                        hintText: 'Search ${widget.role}s...',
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
                        // Implement search functionality here
                        debugPrint("Searching: $value");
                      },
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

          if (showFilter)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  Text("Status:", style: GoogleFonts.lato(fontWeight: FontWeight.w600)),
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
                          hint: Text('Select Status', style: GoogleFonts.lato()),
                          icon: const Icon(Icons.arrow_drop_down),
                          items: filterOptions.map((option) {
                            return DropdownMenuItem<String>(
                              value: option['id'],
                              child: Text(option['label']!, style: GoogleFonts.lato()),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() => selectedFilterOption = value);
                            debugPrint("Selected Status: $value");
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          Expanded(
            child: isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          'Loading ${widget.role}s...',
                          style: GoogleFonts.lato(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'API: ${endpointMap[widget.role] ?? 'Unknown'}',
                          style: GoogleFonts.lato(
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: fetchUsers,
                    child: users.isEmpty
                        ? ListView(
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 100),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Icon(Icons.warning_amber_rounded, size: 60, color: Colors.grey[600]),
                                      const SizedBox(height: 10),
                                      Text(
                                        isError ? 'Failed to fetch data' : 'No ${widget.role}s found',
                                        style: GoogleFonts.lato(
                                          fontSize: 18,
                                          color: Colors.grey[700],
                                        ),
                                      )
                                    ],
                                  ),
                                ),
                              )
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                            itemCount: users.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final user = users[index];
                              return Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {},
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: index == 1 ? const Color(0xFF001F54) : Colors.transparent,
                                        width: index == 1 ? 2 : 0,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 25,
                                          backgroundColor: const Color(0xFFF5F6FA),
                                          backgroundImage: NetworkImage(
                                            user['avatar'] ?? 'https://randomuser.me/api/portraits/men/1.jpg',
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                user['name'] ?? 'Unknown Name',
                                                style: GoogleFonts.lato(
                                                  fontSize: isTablet ? 20 : 16,
                                                  fontWeight: FontWeight.w600,
                                                  color: const Color(0xFF001F54),
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                user['email'] ?? 'No email provided',
                                                style: GoogleFonts.lato(
                                                  fontSize: isTablet ? 16 : 14,
                                                  color: Colors.grey[600],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                       PopupMenuButton<String>(
                      icon: Icon(Icons.more_vert, color: Colors.grey, size: isTablet ? 30 : 20),
                      onSelected: (value) async {
                        if (value == 'remove') {
                          await _showRemoveConfirmationDialog(user);
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem<String>(
                          value: 'remove',
                          child: Row(
                            children: [
                              Icon(Icons.remove_circle_outline, color: Colors.red[600]),
                              const SizedBox(width: 8),
                              Text(
                                'Remove from Project',
                                style: GoogleFonts.lato(
                                  color: Colors.red[600],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuItem<String>(
                          value: 'cancel',
                          child: Row(
                            children: [
                              Icon(Icons.cancel_outlined, color: Colors.grey[600]),
                              const SizedBox(width: 8),
                              Text(
                                'Cancel',
                                style: GoogleFonts.lato(
                                  color: Colors.grey[600],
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

  Future<void> _showRemoveConfirmationDialog(Map<String, dynamic> user) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange[600]),
              const SizedBox(width: 8),
              Text(
                'Remove User',
                style: GoogleFonts.lato(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF001F54),
                ),
              ),
            ],
          ),
          content: Text(
            'Do you really want to remove ${user['name'] ?? 'this user'} from the project?',
            style: GoogleFonts.lato(
              fontSize: 16,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'No',
                style: GoogleFonts.lato(
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await _removeUserFromProject(user);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[600],
                foregroundColor: Colors.white,
              ),
              child: Text(
                'Yes, Remove',
                style: GoogleFonts.lato(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _removeUserFromProject(Map<String, dynamic> user) async {
    try {
      final companyId = widget.companyId ?? fallbackCompanyId;
      final projectId = widget.projectId ?? fallbackProjectId;
      final userId = user['_id'];

      debugPrint("Removing user $userId from project $projectId");

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/remove-user-from-project'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'userId': userId,
          'projectId': projectId,
        }),
      );

      debugPrint("Remove user response status: ${response.statusCode}");
      debugPrint("Remove user response body: ${response.body}");

      if (response.statusCode == 200) {
        // Remove user from local list
        setState(() {
          users.removeWhere((u) => u['_id'] == userId);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${user['name'] ?? 'User'} removed from project successfully'),
            backgroundColor: Colors.green[600],
          ),
        );
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ?? 'Failed to remove user from project');
      }
    } catch (e) {
      debugPrint("Error removing user from project: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red[600],
        ),
      );
    }
  }
}
