import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AddDocumentBottomSheet extends StatefulWidget {
  const AddDocumentBottomSheet({super.key});

  @override
  State<AddDocumentBottomSheet> createState() => _AddDocumentBottomSheetState();
}

class _AddDocumentBottomSheetState extends State<AddDocumentBottomSheet> {
  String? selectedType;
  final TextEditingController _nameController = TextEditingController();
  final List<String> _tags = ['drawing of building plan 1'];

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 16,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: SingleChildScrollView(
            controller: scrollController,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  'Add Docuemnt',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.lato(
                    fontWeight: FontWeight.bold,
                    fontSize: isTablet ? 28 : 20,
                  ),
                ),
                const SizedBox(height: 18),
                // File picker row (mocked)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE0E3EB)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.insert_drive_file_outlined, size: 28, color: Color(0xFF001F54)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Drawing Plan.pdf',
                              style: GoogleFonts.lato(fontWeight: FontWeight.w600, fontSize: isTablet ? 17 : 15, color: const Color(0xFF001F54)),
                            ),
                            Text('200 KB',
                              style: GoogleFonts.lato(fontSize: isTablet ? 14 : 12, color: Colors.grey[700]),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: LinearProgressIndicator(
                                    value: 1.0,
                                    backgroundColor: Colors.grey[200],
                                    color: const Color(0xFF00C48C),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('100%', style: GoogleFonts.lato(fontSize: 13, color: const Color(0xFF00C48C))),
                                const SizedBox(width: 4),
                                const Icon(Icons.check_circle, color: Color(0xFF00C48C), size: 20),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                // Name field
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    hintText: 'Name',
                    hintStyle: GoogleFonts.lato(color: Colors.grey[600]),
                    filled: true,
                    fillColor: const Color(0xFFF5F6FA),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                  style: GoogleFonts.lato(fontSize: 15),
                ),
                const SizedBox(height: 14),
                // Type dropdown
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 0),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F6FA),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButtonFormField<String>(
                    value: selectedType,
                    hint: Text('Select Type', style: GoogleFonts.lato(color: Colors.grey[600])),
                    items: [
                      'Drawing',
                      'Blueprint',
                      'Other',
                    ].map((type) => DropdownMenuItem(
                      value: type,
                      child: Text(type, style: GoogleFonts.lato()),
                    )).toList(),
                    onChanged: (val) => setState(() => selectedType = val),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                // Tags (mocked as chips)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F6FA),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Wrap(
                    spacing: 6,
                    children: _tags.map((tag) => Chip(
                      label: Text(tag, style: GoogleFonts.lato(color: const Color(0xFF001F54))),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      deleteIcon: const Icon(Icons.close, size: 18),
                      onDeleted: () {},
                    )).toList(),
                  ),
                ),
                const SizedBox(height: 28),
                // Submit button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF001F54),
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      elevation: 0,
                    ),
                    onPressed: () {},
                    child: Text('SUBMIT', style: GoogleFonts.lato(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 2,color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
} 