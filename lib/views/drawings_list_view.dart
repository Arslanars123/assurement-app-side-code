import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'add_document_bottom_sheet.dart';

class DrawingsListView extends StatelessWidget {
  const DrawingsListView({super.key});

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    final docs = List.generate(7, (i) => {
      'name': 'Drawing Plan.pdf',
      'size': '200 KB',
      'url': '#',
    });

    return Scaffold(
    
      appBar: AppBar(
        title: Text('Drawings', style: GoogleFonts.lato(fontWeight: FontWeight.bold, fontSize: isTablet ? 30 : 22)),
        backgroundColor: const Color(0xFF001F54),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      backgroundColor: const Color(0xFFF5F6FA),
      body: Container(
        child: Column(
          children: [
           
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, idx) {
                  final doc = docs[idx];
                  return Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.insert_drive_file_outlined, size: 32, color: const Color(0xFF001F54)),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  doc['name']!,
                                  style: GoogleFonts.lato(
                                    fontSize: isTablet ? 18 : 16,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF001F54),
                                  ),
                                ),
                                Text(
                                  doc['size']!,
                                  style: GoogleFonts.lato(
                                    fontSize: isTablet ? 15 : 13,
                                    color: Colors.grey[700],
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {},
                                  child: Text(
                                    'Click to view',
                                    style: GoogleFonts.lato(
                                      fontSize: isTablet ? 15 : 13,
                                      color: const Color(0xFF001F54),
                                      decoration: TextDecoration.underline,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Color(0xFF001F54)),
                            onPressed: () {},
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF001F54),
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (context) => const AddDocumentBottomSheet(),
          );
        },
        child: const Icon(Icons.add, color: Colors.white, size: 32),
      ),
    );
  }
} 