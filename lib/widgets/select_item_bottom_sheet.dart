import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SelectItemBottomSheet extends StatefulWidget {
  final String title;
  final List<String> items;
  final int? selectedIndex;
  final ValueChanged<int?>? onSelected;
  final bool isTablet;

  const SelectItemBottomSheet({
    super.key,
    required this.title,
    required this.items,
    this.selectedIndex,
    this.onSelected,
    this.isTablet = false,
  });

  @override
  State<SelectItemBottomSheet> createState() => _SelectItemBottomSheetState();
}

class _SelectItemBottomSheetState extends State<SelectItemBottomSheet> {
  int? _selectedIndex;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.selectedIndex;
  }

  @override
  Widget build(BuildContext context) {
    final filteredItems = widget.items
        .where((item) => item.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
    final height = MediaQuery.of(context).size.height * (widget.isTablet ? 0.6 : 0.75);
    final maxWidth = widget.isTablet ? 500.0 : double.infinity;
    final horizontalMargin = widget.isTablet ? 32.0 : 0.0;

    return Center(
      child: Container(
        color: Colors.white,
        width: maxWidth,
        margin: EdgeInsets.symmetric(horizontal: horizontalMargin),
        child: SizedBox(
          height: height,
          child: Padding(
            padding: MediaQuery.of(context).viewInsets,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 12, top: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                Text(
                  widget.title,
                  style: GoogleFonts.lato(
                    fontSize: widget.isTablet ? 24 : 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(),
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Row(
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(Icons.search, color: Colors.grey),
                      ),
                      Expanded(
                        child: TextField(
                          decoration: const InputDecoration(
                            hintText: 'Search',
                            border: InputBorder.none,
                          ),
                          onChanged: (val) {
                            setState(() => _searchQuery = val);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: filteredItems.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, idx) {
                      final item = filteredItems[idx];
                      final originalIndex = widget.items.indexOf(item);
                      return ListTile(
                        title: Text(item),
                        trailing: Radio<int>(
                          value: originalIndex,
                          groupValue: _selectedIndex,
                          activeColor: const Color(0xFF001F54),
                          onChanged: (val) {
                            setState(() => _selectedIndex = val);
                            if (widget.onSelected != null) widget.onSelected!(val);
                          },
                        ),
                        onTap: () {
                          setState(() => _selectedIndex = originalIndex);
                          if (widget.onSelected != null) widget.onSelected!(originalIndex);
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
} 