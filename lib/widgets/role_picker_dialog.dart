import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class RolePickerDialog extends StatefulWidget {
  final List<String> availableRoles;
  final Map<String, Map<String, dynamic>> roleDetails;
  final Function(String) onRoleSelected;
  final Function()? onCancel;

  const RolePickerDialog({
    super.key,
    required this.availableRoles,
    required this.roleDetails,
    required this.onRoleSelected,
    this.onCancel,
  });

  @override
  State<RolePickerDialog> createState() => _RolePickerDialogState();
}

class _RolePickerDialogState extends State<RolePickerDialog> {
  String? _selectedRole;

  @override
  void initState() {
    super.initState();
    // Pre-select the first role
    if (widget.availableRoles.isNotEmpty) {
      _selectedRole = widget.availableRoles.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Select Your Role',
        style: GoogleFonts.lato(
          fontWeight: FontWeight.bold,
          color: const Color(0xFF001F54),
          fontSize: 20,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Choose how you want to continue:',
              style: GoogleFonts.lato(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 20),
            ...widget.availableRoles.map((role) => _buildRoleOption(role)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
            widget.onCancel?.call();
          },
          child: Text(
            'Cancel',
            style: GoogleFonts.lato(
              color: Colors.grey[600],
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: _selectedRole != null ? _handleRoleSelection : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF001F54),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Text(
            'Continue',
            style: GoogleFonts.lato(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRoleOption(String role) {
    final details = widget.roleDetails[role] ?? {};
    final isSelected = _selectedRole == role;
    final color = _getRoleColor(role);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedRole = role;
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected ? color : Colors.grey[300]!,
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(12),
            color: isSelected ? color.withOpacity(0.1) : Colors.grey[50],
          ),
          child: Row(
            children: [
              // Radio button
              Radio<String>(
                value: role,
                groupValue: _selectedRole,
                onChanged: (value) {
                  setState(() {
                    _selectedRole = value;
                  });
                },
                activeColor: color,
              ),
              const SizedBox(width: 12),
              // Role icon
              Icon(
                _getRoleIcon(details['icon']),
                color: isSelected ? color : Colors.grey[600],
                size: 24,
              ),
              const SizedBox(width: 12),
              // Role details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      details['title'] ?? role,
                      style: GoogleFonts.lato(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? color : Colors.black87,
                      ),
                    ),
                    if (details['description'] != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        details['description'],
                        style: GoogleFonts.lato(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getRoleColor(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return const Color(0xFF001F54);
      case 'project manager':
        return const Color(0xFF2E7D32);
      case 'worker':
        return const Color(0xFF1976D2);
      case 'independent controller':
        return const Color(0xFFFF6B35);
      default:
        return const Color(0xFF6C757D);
    }
  }

  IconData _getRoleIcon(String? iconName) {
    switch (iconName) {
      case 'admin_panel_settings':
        return Icons.admin_panel_settings;
      case 'manage_accounts':
        return Icons.manage_accounts;
      case 'work':
        return Icons.work;
      case 'verified_user':
        return Icons.verified_user;
      default:
        return Icons.person;
    }
  }

  void _handleRoleSelection() {
    if (_selectedRole != null) {
      Navigator.of(context).pop();
      widget.onRoleSelected(_selectedRole!);
    }
  }
}
