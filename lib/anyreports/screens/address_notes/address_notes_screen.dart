import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/api_service.dart';
import 'add_address_note_screen.dart';
import '../../../config/api_config.dart';
class AddressNotesScreen extends StatefulWidget {
  const AddressNotesScreen({super.key});

  @override
  State<AddressNotesScreen> createState() => _AddressNotesScreenState();
}

class _AddressNotesScreenState extends State<AddressNotesScreen> {
  List<Map<String, dynamic>> addressNotes = [];
  bool isLoading = true;
  String? error;
  String? projectId;
  String? userId;
  String? companyId;
  String? currentProjectName;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load saved project and user data - use current_project_id as primary
      projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
      companyId = prefs.getString('companyId');
      userId = prefs.getString('userId');
      currentProjectName = prefs.getString('current_project_name');
      
      
      // Validate required data
      if (projectId == null || projectId!.isEmpty) {
        setState(() {
          error = 'Project ID not found. Please select a project first.';
          isLoading = false;
        });
        return;
      }
      
      if (companyId == null || companyId!.isEmpty) {
        setState(() {
          error = 'Company ID not found. Please login again.';
          isLoading = false;
        });
        return;
      }
      
      // Proceed with loading data
    _loadAddressNotes();
      
    } catch (e) {
      setState(() {
        error = 'Failed to load saved data: ${e.toString()}';
        isLoading = false;
      });
    }
  }

  Future<void> _loadAddressNotes() async {
    try {
      setState(() {
        isLoading = true;
        error = null;
      });

      // Validate required data before making API call
      if (companyId == null || companyId!.isEmpty) {
        setState(() {
          error = 'Company ID not found. Please login again.';
          isLoading = false;
        });
        return;
      }

      if (projectId == null || projectId!.isEmpty) {
        setState(() {
          error = 'Project ID not found. Please select a project first.';
          isLoading = false;
        });
        return;
      }

      final notes = await ApiService.getAddressNotes(companyId!, projectId!);
      setState(() {
        addressNotes = notes;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        error = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> _deleteAddressNote(String id) async {
    try {
      await ApiService.deleteAddressNote(id);
      _loadAddressNotes();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Address note deleted successfully',
                    style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Failed to delete address note: $e',
                    style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredNotes {
    return addressNotes.where((note) {
      final item = note['item']?.toString().toLowerCase() ?? '';
      final comment = note['comment']?.toString().toLowerCase() ?? '';
      final userName = note['users']?['name']?.toString().toLowerCase() ?? '';
      final professionName = note['profession']?['GroupName']?.toString().toLowerCase() ?? '';
      final query = searchQuery.toLowerCase();
      return item.contains(query) || 
             comment.contains(query) || 
             userName.contains(query) || 
             professionName.contains(query);
    }).toList();
  }

  Widget _buildNoteCard(Map<String, dynamic> note) {
    // Extract user information
    final user = note['users'] as Map<String, dynamic>?;
    final userName = user?['name'] ?? 'Unknown User';
    final userRole = user?['role'] ?? 'Unknown Role';
    
    // Extract profession information
    final profession = note['profession'] as Map<String, dynamic>?;
    final professionName = profession?['GroupName'] ?? 'Unknown Profession';
    final professionCode = profession?['SubjectMatterId'] ?? '';
    
    // Extract dates
    final createdAt = note['created_at'] ?? note['createdAt'] ?? '—';
    final formattedDate = _formatDate(createdAt);
    
    // Extract item
    final item = note['item'] ?? 'No item specified';
    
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
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with Item and Status
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF001F54).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF001F54).withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      item,
                      style: GoogleFonts.lato(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF001F54),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.green.shade100,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.green.withOpacity(0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: Colors.green.shade700,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
            Text(
                        'Active',
                        style: GoogleFonts.lato(
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // User Information
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F9FF),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF0EA5E9)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0EA5E9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.person,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
        child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                          'Created by',
                          style: GoogleFonts.lato(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF0EA5E9),
                          ),
                        ),
                        Text(
                          userName,
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          userRole,
                          style: GoogleFonts.lato(
                            fontSize: 12,
                            color: const Color(0xFF64748B),
                          ),
            ),
          ],
        ),
            ),
          ],
        ),
            ),
            
            // Profession Information
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF16A34A)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.engineering,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Profession',
                          style: GoogleFonts.lato(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF16A34A),
                          ),
                        ),
                        Text(
                          professionName,
                          style: GoogleFonts.lato(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        if (professionCode.isNotEmpty)
                          Text(
                            'Code: $professionCode',
                            style: GoogleFonts.lato(
                              fontSize: 12,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // Comment if available
            if (note['comment'] != null && note['comment'].toString().isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFF59E0B)),
                ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                        Icon(
                          Icons.comment,
                          size: 16,
                          color: const Color(0xFFF59E0B),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Comment',
                          style: GoogleFonts.lato(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFFF59E0B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      note['comment'],
                      style: GoogleFonts.lato(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF92400E),
                      ),
                    ),
                  ],
                ),
              ),
            
            // Details
            _buildInfoRow('Created', formattedDate),
            
            const SizedBox(height: 20),
            
            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showDetailDialog(note),
                    icon: const Icon(Icons.visibility, size: 18),
                    label: Text(
                      'View',
                      style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF001F54),
                      side: const BorderSide(color: Color(0xFF001F54)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _deleteAddressNote(note['_id']),
                    icon: const Icon(Icons.delete, size: 18),
                    label: Text(
                      'Delete',
                      style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(String dateString) {
    if (dateString == '—' || dateString.isEmpty) return '—';
    
    try {
      final date = DateTime.parse(dateString);
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} at ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateString;
    }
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

  void _showDetailDialog(Map<String, dynamic> note) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            constraints: const BoxConstraints(maxHeight: 600),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: Color(0xFF001F54),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: Colors.white,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Address Note Details',
                          style: GoogleFonts.lato(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildDetailSection('Item', Text(note['item'] ?? 'No item specified')),
                        
                        const SizedBox(height: 20),
                        
                        // User Information
                        _buildDetailSection('Created By', _buildUserInfo(note)),
                        
                        const SizedBox(height: 20),
                        
                        // Profession Information
                        _buildDetailSection('Profession', _buildProfessionInfo(note)),
                        
                        const SizedBox(height: 20),
                        
                        // Drawing Information
                        _buildDetailSection('Drawing', _buildDrawingInfo(note)),
                        
                        const SizedBox(height: 20),
                        
                        // Comment
                        if (note['comment'] != null && note['comment'].toString().isNotEmpty)
                          _buildDetailSection('Comment', Text(note['comment'])),
                        
                        const SizedBox(height: 20),
                        
                        // Pictures
                        _buildDetailSection('Pictures', _buildPicturesInfo(note)),
                        
                        const SizedBox(height: 20),
                        
                        // Marked Pictures
                        _buildDetailSection('Marked Pictures', _buildMarkedPicturesInfo(note)),
                        
                        const SizedBox(height: 20),
                        
                        
                        // Annotated PDF Images
                        if (note['annotatedPdfs'] != null && (note['annotatedPdfs'] as List).isNotEmpty)
                          _buildDetailSection('Annotated PDF Images', _buildAnnotatedPdfImagesInfo(note)),
                        
                        const SizedBox(height: 20),
                        
                        
                        // Creation Date
                        _buildDetailSection('Created', Text(_formatDate(note['created_at'] ?? note['createdAt'] ?? '—'))),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailSection(String title, Widget content) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.lato(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF001F54),
            ),
          ),
          const SizedBox(height: 8),
          content,
        ],
      ),
    );
  }

  Widget _buildUserInfo(Map<String, dynamic> note) {
    final user = note['users'] as Map<String, dynamic>?;
    if (user == null) return const Text('No user information available');
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Name: ${user['name'] ?? 'N/A'}'),
        Text('Role: ${user['role'] ?? 'N/A'}'),
      ],
    );
  }

  Widget _buildProfessionInfo(Map<String, dynamic> note) {
    final profession = note['profession'] as Map<String, dynamic>?;
    if (profession == null) return const Text('No profession information available');
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Group Name: ${profession['GroupName'] ?? 'N/A'}'),
      ],
    );
  }

  Widget _buildDrawingInfo(Map<String, dynamic> note) {
    final drawing = note['drawing'] as Map<String, dynamic>?;
    if (drawing == null) return const Text('No drawing information available');
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (drawing['mainDrawings'] != null) ...[
          const SizedBox(height: 8),
          const Text('Main Drawings:', style: TextStyle(fontWeight: FontWeight.bold)),
          ...(drawing['mainDrawings'] as List<dynamic>).map((drawing) => 
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Text('• ${drawing['original'] ?? 'N/A'}'),
            )
          ),
        ],
      ],
    );
  }

  Widget _buildPicturesInfo(Map<String, dynamic> note) {
    final pictures = note['pictureObjects'] as List<dynamic>?;
    if (pictures == null || pictures.isEmpty) return const Text('No pictures available');
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...pictures.map((picture) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Container(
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
                  'Picture',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF001F54),
                  ),
                ),
                const SizedBox(height: 8),
                if (picture['filename'] != null) ...[
                  Container(
                    width: double.infinity,
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        ApiConfig.getUploadUrl(picture['filename']),
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                  : null,
                              color: const Color(0xFF001F54),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: Colors.grey.shade200,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  size: 48,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Image not available',
                                  style: GoogleFonts.lato(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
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
                ],
                if (picture['description'] != null && picture['description'].toString().isNotEmpty)
                  Text('Description: ${_parseMarkDescription(picture['description'])}'),
              ],
            ),
          ),
        )),
      ],
    );
  }

  Widget _buildMarkedPicturesInfo(Map<String, dynamic> note) {
    final markedPictures = note['markPictureObjects'] as List<dynamic>?;
    if (markedPictures == null || markedPictures.isEmpty) return const Text('No marked pictures available');
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...markedPictures.map((picture) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Container(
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
                  'Marked Picture',
                  style: GoogleFonts.lato(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF001F54),
                  ),
                ),
                const SizedBox(height: 8),
                if (picture['filename'] != null) ...[
                  Container(
                    width: double.infinity,
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        ApiConfig.getUploadUrl(picture['filename']),
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                  : null,
                              color: const Color(0xFF001F54),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: Colors.grey.shade200,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  size: 48,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Image not available',
                                  style: GoogleFonts.lato(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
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
                ],
                if (picture['description'] != null && picture['description'].toString().isNotEmpty)
                  Text('Description: ${_parseMarkDescription(picture['description'])}'),
              ],
            ),
          ),
        )),
      ],
    );
  }


  Widget _buildAnnotatedPdfImagesInfo(Map<String, dynamic> note) {
    final annotatedPdfs = note['annotatedPdfs'] as List<dynamic>?;
    if (annotatedPdfs == null || annotatedPdfs.isEmpty) return const Text('No annotated PDF images available');
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...annotatedPdfs.map((image) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (image['filename'] != null) ...[
                  Container(
                    width: double.infinity,
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        ApiConfig.getUploadUrl(image['filename']),
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                  : null,
                              color: const Color(0xFF001F54),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: Colors.grey.shade200,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  size: 48,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Image not available',
                                  style: GoogleFonts.lato(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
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
                ],
              ],
            ),
          ),
        )),
      ],
    );
  }

  Widget _buildSelectedWorkersInfo(Map<String, dynamic> note) {
    final selectedWorkers = note['selectedWorkers'] as List<dynamic>?;
    if (selectedWorkers == null || selectedWorkers.isEmpty) return const Text('No selected workers available');
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...selectedWorkers.map((worker) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Name: ${worker['name'] ?? 'N/A'}'),
                Text('Role: ${worker['role'] ?? 'N/A'}'),
                Text('Email: ${worker['username'] ?? 'N/A'}'),
                Text('Phone: ${worker['phone'] ?? 'N/A'}'),
                Text('User Role: ${worker['userRole'] ?? 'N/A'}'),
              ],
            ),
          ),
        )),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: RefreshIndicator(
        onRefresh: _loadAddressNotes,
        color: const Color(0xFF001F54),
        backgroundColor: Colors.white,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              // Current Project Information
              if (currentProjectName != null && currentProjectName!.isNotEmpty)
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
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.business,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Current Project',
                              style: GoogleFonts.lato(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withOpacity(0.8),
                              ),
                            ),
                            Text(
                              currentProjectName!,
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              
              // Search Section
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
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
                    // Search Bar
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Search by item, comment, user, or profession...',
                        hintStyle: GoogleFonts.lato(
                          color: const Color(0xFF9CA3AF),
                          fontWeight: FontWeight.w500,
                        ),
                        prefixIcon: const Icon(Icons.search, color: Color(0xFF6B7280)),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFF001F54), width: 2),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.all(16),
                      ),
                      style: GoogleFonts.lato(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF374151),
                      ),
                      onChanged: (value) {
                        setState(() {
                          searchQuery = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              
              // Notes List
              isLoading
                  ? SizedBox(
                      height: MediaQuery.of(context).size.height * 0.6,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 20,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const CircularProgressIndicator(
                                color: Color(0xFF001F54),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Loading address notes...',
                              style: GoogleFonts.lato(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : error != null
                      ? SizedBox(
                          height: MediaQuery.of(context).size.height * 0.6,
                          child: Center(
                            child: Container(
                              margin: const EdgeInsets.all(16),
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
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEE2E2),
                                      borderRadius: BorderRadius.circular(50),
                                    ),
                                    child: const Icon(
                                      Icons.error,
                                      size: 48,
                                      color: Color(0xFFEF4444),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Error Loading Data',
                                    style: GoogleFonts.lato(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFFEF4444),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    error!,
                                    style: GoogleFonts.lato(
                                      fontSize: 14,
                                      color: const Color(0xFF6B7280),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 16),
                                  ElevatedButton(
                                    onPressed: _loadAddressNotes,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF001F54),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      'Retry',
                                      style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : _filteredNotes.isEmpty
                          ? SizedBox(
                              height: MediaQuery.of(context).size.height * 0.6,
                              child: Center(
                                child: Container(
                                  margin: const EdgeInsets.all(16),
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
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFEE2E2),
                                          borderRadius: BorderRadius.circular(50),
                                        ),
                                        child: const Icon(
                                          Icons.note_add,
                                          size: 48,
                                          color: Color(0xFFEF4444),
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'No Address Notes Found',
                                        style: GoogleFonts.lato(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFFEF4444),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Try adding a new address note or adjusting your search',
                                        style: GoogleFonts.lato(
                                          fontSize: 14,
                                          color: const Color(0xFF6B7280),
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : Column(
                              children: [
                                ..._filteredNotes.map((note) => _buildNoteCard(note)),
                                const SizedBox(height: 100), // Space for FAB
                              ],
                            ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddNoteScreen(
               
              ),
            ),
          );
          if (result == true) {
            _loadAddressNotes();
          }
        },
        backgroundColor: const Color(0xFF001F54),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(
          'Add Note',
          style: GoogleFonts.lato(fontWeight: FontWeight.w600),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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