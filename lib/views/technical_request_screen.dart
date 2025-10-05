import 'package:assurement/views/add_technical_request_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/app_custom_app_bar.dart';

class TechnicalRequestScreen extends StatefulWidget {
  const TechnicalRequestScreen({super.key});

  @override
  State<TechnicalRequestScreen> createState() => _TechnicalRequestScreenState();
}

class _TechnicalRequestScreenState extends State<TechnicalRequestScreen> {
   bool showSearch = false;
  List<Map<String, String>> filteredNotes = [];
  final TextEditingController _searchController = TextEditingController();
  final List<Map<String, String>> technicalRequests = [
    {
      'item': 'Cable rerouting needed',
      'recipient': 'Team A',
      'projectManager': 'Usman Riaz',
      'drawing': 'Ground Layout',
      'pictures': '1 attachment',
    },
  ];

  void _onMenuAction(String action, int index) {
    final message = switch (action) {
      'edit' => "Edit tapped on item ${index + 1}",
      'view' => "View tapped on item ${index + 1}",
      'delete' => "Delete tapped on item ${index + 1}",
      _ => "",
    };
    if (message.isNotEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }
  void _toggleSearch() {
    setState(() {
      showSearch = !showSearch;
      if (!showSearch) {
        _searchController.clear();
        filteredNotes = technicalRequests;
      }
    });
  }

  void _performSearch() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      filteredNotes = technicalRequests.where((note) {
        return note.values.any((value) => value.toLowerCase().contains(query));
      }).toList();
    });
  }
  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    final scale = media.textScaleFactor;
    final fontTitle = isTablet ? 22.0 : 16.0;
    final fontLabel = isTablet ? 18.0 : 14.0;
    final fontValue = isTablet ? 16.0 : 13.0;

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () {
  Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddTechnicalRequestScreen()),
    );
    },
        backgroundColor: const Color(0xFF001F54),
        child: const Icon(Icons.add, color: Colors.white),
      ),
       appBar: AppCustomAppBar(
        title: 'Technical Request',
        leadingIcon: 'assets/images/chevron-left.png',
        onLeadingPressed: _toggleSearch,
        actions: [
          AppBarAction(
            icon: 'assets/images/search.png',
            onPressed: _toggleSearch,
          ),
        ],
        scale: scale,
        isTablet: isTablet,
      ),
      backgroundColor: const Color(0xFFF5F6FA),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: technicalRequests.length,
        itemBuilder: (context, index) {
          final note = technicalRequests[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 2,
              child: Padding(
                padding: EdgeInsets.all(isTablet ? 24 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Technical Note',
                          style: GoogleFonts.lato(
                            fontSize: fontTitle,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF001F54),
                          ),
                        ),
                        const Spacer(),
                        PopupMenuButton<String>(
                          icon: Icon(Icons.more_vert, color: Colors.grey[600], size: isTablet ? 30 : 20),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          onSelected: (value) => _onMenuAction(value, index),
                          itemBuilder: (BuildContext context) => [
                            PopupMenuItem<String>(
                              value: 'edit',
                              child: Text('Edit',
                                  style: GoogleFonts.lato(fontSize: fontValue)),
                            ),
                            PopupMenuItem<String>(
                              value: 'view',
                              child: Text('View',
                                  style: GoogleFonts.lato(fontSize: fontValue)),
                            ),
                            PopupMenuItem<String>(
                              value: 'delete',
                              child: Text('Delete',
                                  style: GoogleFonts.lato(
                                      fontSize: fontValue, color: Colors.red)),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _section('Item', note['item']!, fontLabel, fontValue, scale),
                    _section('Recipients', note['recipient']!, fontLabel, fontValue, scale),
                    _section('Project Manager', note['projectManager']!, fontLabel, fontValue, scale),
                    _section('Drawing', note['drawing']!, fontLabel, fontValue, scale),
                    _section('Pictures', note['pictures']!, fontLabel, fontValue, scale),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _section(String label, String value, double labelSize, double valueSize, double scale) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            textScaleFactor: scale,
            style: GoogleFonts.lato(
              fontSize: labelSize,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value.isEmpty ? '-' : value,
            textScaleFactor: scale,
            style: GoogleFonts.lato(
              fontSize: valueSize,
              color: Colors.grey[800],
            ),
          ),
        ],
      ),
    );
  }
}
