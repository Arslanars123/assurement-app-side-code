import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';

class Deviation {
  final String id;
  final String comment;
  final Map<String, dynamic>? profession;
  final Map<String, dynamic>? buildingPart;
  final String? type;
  final String? createdAt;

  Deviation({
    required this.id,
    required this.comment,
    this.profession,
    this.buildingPart,
    this.type,
    this.createdAt,
  });

  factory Deviation.fromJson(Map<String, dynamic> json) {
    return Deviation(
      id: json['_id'] ?? '',
      comment: json['comment'] ?? '',
      profession: json['profession'],
      buildingPart: json['buildingPart'],
      type: json['type'],
      createdAt: json['createdAt'],
    );
  }
}

class DeviationsListScreen extends StatefulWidget {
  final String companyId;
  final String projectId;
  
  const DeviationsListScreen({
    super.key, 
    required this.companyId, 
    required this.projectId
  });

  @override
  State<DeviationsListScreen> createState() => _DeviationsListScreenState();
}

class _DeviationsListScreenState extends State<DeviationsListScreen> {
  List<Deviation> deviations = [];
  List<Deviation> filteredDeviations = [];
  bool isLoading = true;
  String? error;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadDeviations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDeviations() async {
    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-deviations?companyId=${widget.companyId}&projectId=${widget.projectId}'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          deviations = data.map((json) => Deviation.fromJson(json)).toList();
          filteredDeviations = List.from(deviations);
          isLoading = false;
        });
      } else {
        setState(() {
          error = 'Failed to load deviations: ${response.statusCode}';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'Error loading deviations: $e';
        isLoading = false;
      });
    }
  }

  void _filterDeviations(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredDeviations = List.from(deviations);
      } else {
        filteredDeviations = deviations.where((deviation) {
          final comment = deviation.comment.toLowerCase();
          final profession = deviation.profession?['GroupName']?.toString().toLowerCase() ?? '';
          final buildingPart = deviation.buildingPart?['name']?.toString().toLowerCase() ?? '';
          final type = deviation.type?.toLowerCase() ?? '';
          
          return comment.contains(query.toLowerCase()) ||
                 profession.contains(query.toLowerCase()) ||
                 buildingPart.contains(query.toLowerCase()) ||
                 type.contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  void _showDeviationDetails(Deviation deviation) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Deviation Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Comment:', deviation.comment),
              _buildDetailRow('Profession:', deviation.profession?['GroupName'] ?? 'N/A'),
              _buildDetailRow('Building Part:', deviation.buildingPart?['name'] ?? 'N/A'),
              _buildDetailRow('Type:', deviation.type ?? 'N/A'),
              _buildDetailRow('Created:', deviation.createdAt ?? 'N/A'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Close'),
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
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(fontSize: 16),
          ),
          SizedBox(height: 8),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Deviations'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadDeviations,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search deviations...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
              onChanged: _filterDeviations,
            ),
          ),

          // Results Count
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  'Showing ${filteredDeviations.length} of ${deviations.length} deviations',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 8),

          // Deviations List
          Expanded(
            child: isLoading
                ? Center(child: CircularProgressIndicator())
                : error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error, size: 64, color: Colors.red),
                            SizedBox(height: 16),
                            Text(
                              error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.red),
                            ),
                            SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _loadDeviations,
                              child: Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : filteredDeviations.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.inbox, size: 64, color: Colors.grey),
                                SizedBox(height: 16),
                                Text(
                                  deviations.isEmpty ? 'No deviations found' : 'No deviations match your search',
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: EdgeInsets.symmetric(horizontal: 16),
                            itemCount: filteredDeviations.length,
                            itemBuilder: (context, index) {
                              final deviation = filteredDeviations[index];
                              return Card(
                                margin: EdgeInsets.only(bottom: 12),
                                elevation: 2,
                                child: ListTile(
                                  contentPadding: EdgeInsets.all(16),
                                  title: Text(
                                    deviation.comment,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w500,
                                      fontSize: 16,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Icon(Icons.work, size: 16, color: Colors.blue),
                                          SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              deviation.profession?['GroupName'] ?? 'N/A',
                                              style: TextStyle(
                                                color: Colors.blue,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(Icons.location_on, size: 16, color: Colors.green),
                                          SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              deviation.buildingPart?['name'] ?? 'N/A',
                                              style: TextStyle(
                                                color: Colors.green,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (deviation.type != null) ...[
                                        SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Icon(Icons.category, size: 16, color: Colors.orange),
                                            SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                deviation.type!,
                                                style: TextStyle(
                                                  color: Colors.orange,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                  trailing: ElevatedButton(
                                    onPressed: () => _showDeviationDetails(deviation),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.teal,
                                      foregroundColor: Colors.white,
                                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.visibility, size: 16),
                                        SizedBox(width: 4),
                                        Text('View'),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
} 