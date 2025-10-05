import 'dart:convert';
import 'package:assurement/anyreports/screens/agreements/add_agreement_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/api_service.dart';
import '../../../config/api_config.dart';
class AgreementsScreen extends StatefulWidget {
  const AgreementsScreen({super.key});

  @override
  State<AgreementsScreen> createState() => _AgreementsScreenState();
}

class _AgreementsScreenState extends State<AgreementsScreen> {
  List<Map<String, dynamic>> agreements = [];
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
    _loadAgreements();
      
    } catch (e) {
      setState(() {
        error = 'Failed to load saved data: ${e.toString()}';
        isLoading = false;
      });
    }
  }

  Future<void> _loadAgreements() async {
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

      final data = await ApiService.getAgreements(companyId!, projectId!);
      setState(() {
        agreements = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        error = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> _deleteAgreement(String id) async {
    try {
      await ApiService.deleteAgreement(id);
      _loadAgreements();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Agreement deleted successfully',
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
                    'Failed to delete agreement: $e',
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

  List<Map<String, dynamic>> get _filteredAgreements {
    return agreements.where((agreement) {
      final item = agreement['item']?.toString().toLowerCase() ?? '';
      final supplementory = agreement['supplementory']?.toString().toLowerCase() ?? '';
      final time = agreement['time']?.toString().toLowerCase() ?? '';
      final projectNames = agreement['projectNames']?.toString().toLowerCase() ?? '';
      final profession = agreement['profession']?['GroupName']?.toString().toLowerCase() ?? '';
      final query = searchQuery.toLowerCase();
      return item.contains(query) || 
             supplementory.contains(query) || 
             time.contains(query) || 
             projectNames.contains(query) || 
             profession.contains(query);
    }).toList();
  }

  Widget _buildAgreementCard(Map<String, dynamic> agreement) {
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
                      agreement['item'] ?? 'No item specified',
                      style: GoogleFonts.lato(
                        fontSize: 14,
                      fontWeight: FontWeight.bold,
                        color: const Color(0xFF001F54),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade100,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withOpacity(0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.description,
                        color: Colors.blue.shade700,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Agreement',
                        style: GoogleFonts.lato(
                          color: Colors.blue.shade700,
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
            
            // Main Information Cards
            Row(
              children: [
                // Created Date Card
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.schedule,
                              size: 16,
                              color: Colors.green.shade700,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Created',
                              style: GoogleFonts.lato(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatDate(agreement['created_at'] ?? '—'),
                          style: GoogleFonts.lato(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Colors.green.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Profession Card
                Expanded(
                  child: Container(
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
                              Icons.work,
                              size: 16,
                              color: Colors.orange.shade700,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Profession',
                              style: GoogleFonts.lato(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.orange.shade700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          agreement['profession']?['GroupName'] ?? 'N/A',
                          style: GoogleFonts.lato(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Colors.orange.shade800,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Additional Details
            if (agreement['supplementory'] != null && agreement['supplementory'].toString().isNotEmpty)
              _buildInfoRow('Supplementary', agreement['supplementory']),
            if (agreement['time'] != null && agreement['time'].toString().isNotEmpty)
              _buildInfoRow('Time', agreement['time']),
            if (agreement['projectNames'] != null)
              _buildInfoRow('Project', agreement['projectNames']),
            
            const SizedBox(height: 20),
            
            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showDetailDialog(agreement),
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
                    onPressed: () => _deleteAgreement(agreement['_id']),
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

  String _formatDate(String dateString) {
    if (dateString == '—' || dateString.isEmpty) return '—';
    
    try {
      final date = DateTime.parse(dateString);
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} at ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateString;
    }
  }

  void _showDetailDialog(Map<String, dynamic> agreement) {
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
                        Icons.description,
                        color: Colors.white,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Agreement Details',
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
                        _buildDetailSection('Item', Text(agreement['item'] ?? 'No item specified')),
                        
                        const SizedBox(height: 20),
                        
                        if (agreement['supplementory'] != null && agreement['supplementory'].toString().isNotEmpty)
                          _buildDetailSection('Supplementary', Text(agreement['supplementory'])),
                        
                        const SizedBox(height: 20),
                        
                        if (agreement['time'] != null && agreement['time'].toString().isNotEmpty)
                          _buildDetailSection('Time', Text(agreement['time'])),
                        
                        const SizedBox(height: 20),
                        
                        _buildDetailSection('Created', Text(_formatDate(agreement['created_at'] ?? '—'))),
                        
                        const SizedBox(height: 20),
                        
                        if (agreement['projectNames'] != null)
                          _buildDetailSection('Project', Text(agreement['projectNames'])),
                        
                        const SizedBox(height: 20),
                        
                        // Project Manager Information
                        if (agreement['projectManager'] != null)
                          _buildProjectManagerInfo(agreement['projectManager']),
                        
                        const SizedBox(height: 20),
                        
                        // Recipients Information
                        if (agreement['recipients'] != null)
                          _buildRecipientsInfo(agreement['recipients']),
                        
                        const SizedBox(height: 20),
                        
                        // Drawing Information
                        if (agreement['drawing'] != null)
                          _buildDrawingInfo(agreement['drawing']),
                        
                        const SizedBox(height: 20),
                        
                        // Profession Information
                        if (agreement['profession'] != null)
                          _buildProfessionInfo(agreement['profession']),
                        
                        const SizedBox(height: 20),
                        
                        // Building Part Information
                        if (agreement['buildingPart'] != null)
                          _buildBuildingPartInfo(agreement['buildingPart']),
                        
                        const SizedBox(height: 20),
                        
                        // Pictures
                        if (agreement['pictureObjects'] != null && (agreement['pictureObjects'] as List).isNotEmpty)
                          _buildPicturesInfo(agreement['pictureObjects']),
                        
                        const SizedBox(height: 20),
                        
                        // Marked Pictures
                        if (agreement['markPictureObjects'] != null && (agreement['markPictureObjects'] as List).isNotEmpty)
                          _buildMarkedPicturesInfo(agreement['markPictureObjects']),
                        
                        const SizedBox(height: 20),
                        
                        
                        // Annotated PDF Images
                        if (agreement['annotatedPdfs'] != null && (agreement['annotatedPdfs'] as List).isNotEmpty)
                          _buildAnnotatedPdfImagesInfo(agreement['annotatedPdfs']),
                        
                        const SizedBox(height: 20),
                        
                        // Selected Workers
                        if (agreement['selectedWorkers'] != null && (agreement['selectedWorkers'] as List).isNotEmpty)
                          _buildSelectedWorkersInfo(agreement['selectedWorkers']),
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

  Widget _buildProjectManagerInfo(Map<String, dynamic> projectManager) {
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
            'Project Manager',
            style: GoogleFonts.lato(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF001F54),
            ),
          ),
          const SizedBox(height: 8),
          Text('Name: ${projectManager['name'] ?? 'N/A'}'),
        ],
        ),
      );
    }

  Widget _buildRecipientsInfo(Map<String, dynamic> recipients) {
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
            'Recipients',
            style: GoogleFonts.lato(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF001F54),
            ),
          ),
          const SizedBox(height: 8),
          Text('Name: ${recipients['name'] ?? 'N/A'}'),
          Text('Role: ${recipients['role'] ?? 'N/A'}'),
        ],
      ),
    );
  }

  Widget _buildDrawingInfo(Map<String, dynamic> drawing) {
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
            'Drawing',
            style: GoogleFonts.lato(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF001F54),
            ),
          ),
          const SizedBox(height: 8),
          if (drawing['mainDrawings'] != null && (drawing['mainDrawings'] as List).isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Main Drawings:', style: GoogleFonts.lato(fontWeight: FontWeight.w600)),
            ...(drawing['mainDrawings'] as List).map((mainDrawing) => 
              Padding(
                padding: const EdgeInsets.only(left: 16, top: 4),
                child: Text('• ${mainDrawing['original'] ?? 'N/A'}'),
              )
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProfessionInfo(Map<String, dynamic> profession) {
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
            'Profession',
            style: GoogleFonts.lato(
              fontSize: 16,
                      fontWeight: FontWeight.bold,
              color: const Color(0xFF001F54),
            ),
          ),
          const SizedBox(height: 8),
          Text('Group Name: ${profession['GroupName'] ?? 'N/A'}'),
        ],
      ),
    );
  }

  Widget _buildBuildingPartInfo(Map<String, dynamic> buildingPart) {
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
            'Building Part',
            style: GoogleFonts.lato(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF001F54),
            ),
          ),
          const SizedBox(height: 8),
          Text('Name: ${buildingPart['name'] ?? 'N/A'}'),
        ],
      ),
    );
  }

  Widget _buildPicturesInfo(List<dynamic> pictures) {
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
      ),
    );
  }

  Widget _buildMarkedPicturesInfo(List<dynamic> markedPictures) {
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
      ),
    );
  }


  Widget _buildAnnotatedPdfImagesInfo(List<dynamic> annotatedPdfs) {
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
            'Annotated PDF Images',
            style: GoogleFonts.lato(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF001F54),
            ),
          ),
          const SizedBox(height: 8),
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
                          image['filename'].toString().startsWith('http') 
                            ? image['filename'].toString()
                            : '${ApiConfig.baseUrl}/uploads/${image['filename']}',
                          fit: BoxFit.cover,
                          headers: {
                            'Accept': 'image/*',
                          },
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
                            print('Image loading error: $error');
                            print('Stack trace: $stackTrace');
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
                                  const SizedBox(height: 4),
                                  Text(
                                    'URL: ${ApiConfig.baseUrl}/uploads/${image['filename']}',
                                    style: GoogleFonts.lato(
                                      color: Colors.grey.shade500,
                                      fontSize: 10,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Error: ${error.toString()}',
                                    style: GoogleFonts.lato(
                                      color: Colors.red.shade500,
                                      fontSize: 10,
                                    ),
                                    textAlign: TextAlign.center,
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
      ),
    );
  }

  Widget _buildSelectedWorkersInfo(List<dynamic> selectedWorkers) {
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
            'Selected Workers',
            style: GoogleFonts.lato(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF001F54),
            ),
          ),
          const SizedBox(height: 8),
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
                  Text('Email: ${worker['username'] ?? 'N/A'}'),
                  Text('Phone: ${worker['phone'] ?? 'N/A'}'),
                  Text('Role: ${worker['userRole'] ?? 'N/A'}'),
                  Text('Address: ${worker['address'] ?? 'N/A'}'),
                  Text('City: ${worker['city'] ?? 'N/A'}'),
                ],
              ),
            ),
          )),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: RefreshIndicator(
        onRefresh: _loadAgreements,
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
                        hintText: 'Search by item, supplementary, time, project, or profession...',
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
              
              // Agreements List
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
                              'Loading agreements...',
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
                                    onPressed: _loadAgreements,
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
                      : _filteredAgreements.isEmpty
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
                                          Icons.description,
                                          size: 48,
                                          color: Color(0xFFEF4444),
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'No Agreements Found',
                                        style: GoogleFonts.lato(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFFEF4444),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Try adding a new agreement or adjusting your search',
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
                                ..._filteredAgreements.map((agreement) => _buildAgreementCard(agreement)),
                                const SizedBox(height: 100), // Space for FAB
                              ],
                            ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
            onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddAgreementScreen(
              
              ),
            ),
          );
        },
        backgroundColor: const Color(0xFF001F54),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(
          'Add Agreement',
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