import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/app_custom_app_bar.dart';
import '../widgets/select_item_bottom_sheet.dart';

class WorkersListView extends StatefulWidget {
  const WorkersListView({super.key});

  @override
  State<WorkersListView> createState() => _WorkersListViewState();
}

class _WorkersListViewState extends State<WorkersListView> {
  final List<Map<String, String>> workers = [
    {
      'name': 'Devon Lane',
      'email': 'arsalan@gmail.com',
      'avatar': 'https://randomuser.me/api/portraits/men/1.jpg',
    },
    {
      'name': 'Ronald Richards',
      'email': 'arsalan@gmail.com',
      'avatar': 'https://randomuser.me/api/portraits/men/2.jpg',
    },
    {
      'name': 'Marvin McKinney',
      'email': 'arsalan@gmail.com',
      'avatar': 'https://randomuser.me/api/portraits/men/3.jpg',
    },
    {
      'name': 'Jane Cooper',
      'email': 'arsalan@gmail.com',
      'avatar': 'https://randomuser.me/api/portraits/women/1.jpg',
    },
    {
      'name': 'Darlene Robertson',
      'email': 'arsalan@gmail.com',
      'avatar': 'https://randomuser.me/api/portraits/women/2.jpg',
    },
    {
      'name': 'Savannah Nguyen',
      'email': 'arsalan@gmail.com',
      'avatar': 'https://randomuser.me/api/portraits/women/3.jpg',
    },
    {
      'name': 'Albert Flores',
      'email': 'arsalan@gmail.com',
      'avatar': 'https://randomuser.me/api/portraits/men/4.jpg',
    },
  ];

  int? _selectedWorkerIndex;
  final String _searchQuery = '';

  void _onSearch() {}
  void _onFilter() {}

  void _showWorkerSelectorSheet() async {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SelectItemBottomSheet(
          title: 'Select Worker',
          items: workers.map((w) => w['name']!).toList(),
          selectedIndex: _selectedWorkerIndex,
          isTablet: isTablet,
          onSelected: (idx) {
            setState(() => _selectedWorkerIndex = idx);
            Navigator.of(context).pop();
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    final scale = media.textScaleFactor;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppCustomAppBar(
        title: 'Workers',
        leadingIcon: 'assets/images/chevron-left.png',
        actions: [
          AppBarAction(
            icon: 'assets/images/search.png',
            onPressed: _onSearch,
          ),
          AppBarAction(
            icon: 'assets/images/sliders.png',
            onPressed: _onFilter,
          ),
        ],
        scale: scale,
        isTablet: isTablet,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        itemCount: workers.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final worker = workers[index];
          return Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {},
              child: Container(
                padding:  EdgeInsets.symmetric(vertical: isTablet ?15:10, horizontal: isTablet ?15:12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: index == 1 ? const Color(0xFF001F54) : Colors.transparent,
                    width: index == 1 ? 2 : 0,
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: isTablet ? 30 :24,
                      backgroundImage: NetworkImage(worker['avatar']!),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            worker['name']!,
                            style: GoogleFonts.lato(
                              fontSize: isTablet ? 20 : 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            worker['email']!,
                            style: GoogleFonts.lato(
                              fontSize: isTablet ? 17 : 13,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon:  Icon(Icons.more_vert, color: Colors.grey,size: isTablet ?30:20,),
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF001F54),
        onPressed: _showWorkerSelectorSheet,
        child: const Icon(Icons.add, color: Colors.white, size: 32),
      ),
    );
  }
} 