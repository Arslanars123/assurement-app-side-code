import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/app_custom_app_bar.dart';

class NewAgreementScreen extends StatefulWidget {
  const NewAgreementScreen({super.key});

  @override
  State<NewAgreementScreen> createState() => _NewAgreementScreenState();
}

class _NewAgreementScreenState extends State<NewAgreementScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool showSearch = false;

  final List<Map<String, String>> allNotes = [
    {
      'item': 'Change work has been notified.',
      'extraInfo': 'wcc',
      'time': 'ewce',
      'discipline': '',
      'drawing': '',
      'mainDrawings': '',
      'childDrawings': '',
      'markedDrawings': '',
      'pictures': '',
    },
  ];

  List<Map<String, String>> filteredNotes = [];

  @override
  void initState() {
    super.initState();
    filteredNotes = allNotes;
  }

  void _toggleSearch() {
    setState(() {
      showSearch = !showSearch;
      if (!showSearch) {
        _searchController.clear();
        filteredNotes = allNotes;
      }
    });
  }

  void _performSearch() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      filteredNotes = allNotes.where((note) {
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
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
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
      appBar: AppCustomAppBar(
        title: 'New Agreement',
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
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Add New Agreement Clicked")));
        },
        backgroundColor: const Color(0xFF001F54),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          if (showSearch)
            Padding(
              padding: EdgeInsets.all(isTablet ? 20 : 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      style: GoogleFonts.lato(fontSize: fontValue),
                      decoration: InputDecoration(
                        hintText: 'Search...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.grey),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _performSearch,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF001F54),
                      padding: EdgeInsets.symmetric(
                          horizontal: isTablet ? 24 : 16, vertical: 14),
                    ),
                    child: Text("Search",
                        style: GoogleFonts.lato(
                            fontSize: fontValue, color: Colors.white)),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filteredNotes.length,
              itemBuilder: (context, index) {
                final note = filteredNotes[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Card(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    elevation: 2,
                    child: Padding(
                      padding: EdgeInsets.all(isTablet ? 24 : 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Agreement Note',
                                style: GoogleFonts.lato(
                                  fontSize: fontTitle,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF001F54),
                                ),
                              ),
                              const Spacer(),
                              PopupMenuButton<String>(
                                icon: Icon(Icons.more_vert,
                                    color: Colors.grey[600],
                                    size: isTablet ? 30 : 20),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                onSelected: (value) =>
                                    _onMenuAction(value, index),
                                itemBuilder: (BuildContext context) => [
                                  PopupMenuItem<String>(
                                    value: 'edit',
                                    child: Text('Edit',
                                        style: GoogleFonts.lato(
                                            fontSize: fontValue)),
                                  ),
                                  PopupMenuItem<String>(
                                    value: 'view',
                                    child: Text('View',
                                        style: GoogleFonts.lato(
                                            fontSize: fontValue)),
                                  ),
                                  PopupMenuItem<String>(
                                    value: 'delete',
                                    child: Text('Delete',
                                        style: GoogleFonts.lato(
                                            fontSize: fontValue,
                                            color: Colors.red)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _section('Item', note['item']!, fontLabel, fontValue, scale),
                          _section('Extra info', note['extraInfo']!, fontLabel, fontValue, scale),
                          _section('Time', note['time']!, fontLabel, fontValue, scale),
                          _section('Discipline', note['discipline']!, fontLabel, fontValue, scale),
                          _section('Drawing', note['drawing']!, fontLabel, fontValue, scale),
                          _section('Main Drawings', note['mainDrawings']!, fontLabel, fontValue, scale),
                          _section('SUBLEMENTARY DRAWINGs', note['childDrawings']!, fontLabel, fontValue, scale),
                          _section('Marked Drawings', note['markedDrawings']!, fontLabel, fontValue, scale),
                          _section('Pictures', note['pictures']!, fontLabel, fontValue, scale),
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
