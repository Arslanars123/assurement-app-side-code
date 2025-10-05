import 'package:assurement/views/static_deviation_submit.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';


class QualityDeviationViews extends StatefulWidget {
  const QualityDeviationViews({super.key});

  @override
  State<QualityDeviationViews> createState() => _NewQueryScreenState();
}

class _NewQueryScreenState extends State<QualityDeviationViews> {
  bool showSearch = false;
  List<Map<String, String>> filteredQueries = [];

  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, String>> newQueries = [
    {
      'comment': 'Wiring issue in basement',
      'profession': 'Electrician',
      'worker': 'Worker A',
      'buildingPart': 'Basement',
      'drawing': 'Main Plan',
      'pictures': '2 attachments',
    },
  ];

  void _toggleSearch() {
    setState(() {
      showSearch = !showSearch;
      if (!showSearch) {
        _searchController.clear();
        filteredQueries = newQueries;
      }
    });
  }

  void _performSearch() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      filteredQueries = newQueries.where((note) {
        return note.values.any((value) => value.toLowerCase().contains(query));
      }).toList();
    });
  }

  void _onMenuAction(String action, int index) {
    final message = switch (action) {
      'edit' => "Edit tapped on item ${index + 1}",
      'view' => "View tapped on item ${index + 1}",
      'delete' => "Delete tapped on item ${index + 1}",
      _ => "",
    };
    if (message.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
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
          Navigator.push(context, MaterialPageRoute(builder: (_) => const StaticDeviationSubmit()));
        },
        backgroundColor: const Color(0xFF001F54),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      backgroundColor: const Color(0xFFF5F6FA),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: newQueries.length,
        itemBuilder: (context, index) {
          final query = newQueries[index];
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
                          'Query Note',
                          style: GoogleFonts.lato(
                            fontSize: fontTitle,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF001F54),
                          ),
                        ),
                        const Spacer(),
                        PopupMenuButton<String>(
                          icon: Icon(Icons.more_vert, color: Colors.grey[600], size: isTablet ? 30 : 20),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          onSelected: (value) => _onMenuAction(value, index),
                          itemBuilder: (BuildContext context) => [
                            PopupMenuItem(value: 'edit', child: Text('Edit', style: GoogleFonts.lato(fontSize: fontValue))),
                            PopupMenuItem(value: 'view', child: Text('View', style: GoogleFonts.lato(fontSize: fontValue))),
                            PopupMenuItem(value: 'delete', child: Text('Delete', style: GoogleFonts.lato(fontSize: fontValue, color: Colors.red))),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _section('Comment', query['comment']!, fontLabel, fontValue, scale),
                    _section('Profession', query['profession']!, fontLabel, fontValue, scale),
                    _section('Worker', query['worker']!, fontLabel, fontValue, scale),
                    _section('Building Part', query['buildingPart']!, fontLabel, fontValue, scale),
                    _section('Drawing', query['drawing']!, fontLabel, fontValue, scale),
                    _section('Pictures', query['pictures']!, fontLabel, fontValue, scale),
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
          Text(label, textScaleFactor: scale, style: GoogleFonts.lato(fontSize: labelSize, fontWeight: FontWeight.w600, color: Colors.black)),
          const SizedBox(height: 4),
          Text(value.isEmpty ? '-' : value, textScaleFactor: scale, style: GoogleFonts.lato(fontSize: valueSize, color: Colors.grey[800])),
        ],
      ),
    );
  }
}
