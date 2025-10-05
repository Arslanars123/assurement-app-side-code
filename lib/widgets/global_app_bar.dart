import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ControlTasksView extends StatefulWidget {
  const ControlTasksView({super.key});

  @override
  State<ControlTasksView> createState() => _ControlTasksViewState();
}

class _ControlTasksViewState extends State<ControlTasksView> {
  int selectedIndex = 0;
  final tabs = ['Receive', 'Process', 'End'];
  final TextEditingController _searchController = TextEditingController();

  String? selectedProfession;
  final List<Map<String, String>> professions = [
    {'code': 'KP01', 'name': 'Carpenter'},
    {'code': 'KP02', 'name': 'Electrician'},
  ];

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = media.size.width;
    final isTablet = width >= 600;
    final scale = media.textScaleFactor;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(130),
        child: Container(
          color: const Color(0xFF001F54),
          padding: const EdgeInsets.only(top: 40, left: 16, right: 16, bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Control Tasks',
                style: GoogleFonts.lato(
                  fontSize: isTablet ? 30 : 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      style: GoogleFonts.lato(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Search...',
                        hintStyle: GoogleFonts.lato(color: Colors.white60),
                        prefixIcon: const Icon(Icons.search, color: Colors.white),
                        filled: true,
                        fillColor: Colors.white10,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white30),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        dropdownColor: Colors.blueGrey[900],
                        value: selectedProfession,
                        hint: Text(
                          'Profession',
                          style: GoogleFonts.lato(color: Colors.white),
                        ),
                        icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                        items: professions.map((profession) {
                          return DropdownMenuItem<String>(
                            value: profession['code'],
                            child: Text(
                              profession['name']!,
                              style: GoogleFonts.lato(color: Colors.white),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() => selectedProfession = value);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      backgroundColor: const Color(0xFFF5F6FA),
      body: Column(
        children: [
          const SizedBox(height: 4),
          _buildCustomTabBar(isTablet),
          Expanded(
            child: IndexedStack(
              index: selectedIndex,
              children: const [
                Center(child: Text('Receive Tasks')),
                Center(child: Text('Process Tasks')),
                Center(child: Text('End Tasks')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomTabBar(bool isTablet) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final isSelected = index == selectedIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => selectedIndex = index),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF001F54) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF001F54), width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  tabs[index],
                  style: GoogleFonts.lato(
                    fontSize: isTablet ? 20 : 16,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : const Color(0xFF001F54),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
