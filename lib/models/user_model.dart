class User {
  final String id;
  final String email;
  final String name;
  final bool isAuthenticated;
  final List<String> roles;
  final String? selectedRole;
  final String? companyId;
  final List<String>? projectsId;

  User({
    required this.id,
    required this.email,
    required this.name,
    this.isAuthenticated = false,
    this.roles = const [],
    this.selectedRole,
    this.companyId,
    this.projectsId,
  });

  User copyWith({
    String? id,
    String? email,
    String? name,
    bool? isAuthenticated,
    List<String>? roles,
    String? selectedRole,
    String? companyId,
    List<String>? projectsId,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      roles: roles ?? this.roles,
      selectedRole: selectedRole ?? this.selectedRole,
      companyId: companyId ?? this.companyId,
      projectsId: projectsId ?? this.projectsId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'isAuthenticated': isAuthenticated,
      'roles': roles,
      'selectedRole': selectedRole,
      'companyId': companyId,
      'projectsId': projectsId,
    };
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? json['_id'] ?? '',
      email: json['email'] ?? json['username'] ?? '',
      name: json['name'] ?? '',
      isAuthenticated: json['isAuthenticated'] ?? false,
      roles: List<String>.from(json['roles'] ?? []),
      selectedRole: json['selectedRole'],
      companyId: json['companyId'],
      projectsId: json['projectsId'] != null 
          ? List<String>.from(json['projectsId']) 
          : null,
    );
  }

  // Helper methods for role checking
  bool hasRole(String role) {
    return roles.any((r) => r.toLowerCase() == role.toLowerCase());
  }

  bool isAdmin() => hasRole('Admin');
  bool isProjectManager() => hasRole('Project Manager');
  bool isWorker() => hasRole('Worker');

  // Get the primary role (highest priority)
  String get primaryRole {
    if (roles.isEmpty) return 'Worker';
    
    final rolePriority = {
      'Admin': 1,
      'Project Manager': 2,
      'Worker': 3,
    };
    
    roles.sort((a, b) => 
        (rolePriority[a] ?? 4).compareTo(rolePriority[b] ?? 4));
    
    return roles.first;
  }
} 