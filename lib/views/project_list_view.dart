import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ProjectListView extends StatelessWidget {
  const ProjectListView({super.key});

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    final projects = [
      {
        'id': 'Project ID-01',
        'email': 'construction@gmail.com',
        'logo': Icons.account_circle,
        'progress': 0.21,
      },
      {
        'id': 'Project ID-01',
        'email': 'construction@gmail.com',
        'logo': Icons.ac_unit,
        'progress': 0.21,
      },
      {
        'id': 'Project ID-02',
        'email': 'construction@gmail.com',
        'logo': Icons.favorite,
        'progress': 0.21,
      },
      {
        'id': 'Project ID-03',
        'email': 'construction@gmail.com',
        'logo': Icons.account_circle,
        'progress': 0.21,
      },
      {
        'id': 'Project ID-04',
        'email': 'construction@gmail.com',
        'logo': Icons.restaurant,
        'progress': 0.21,
      },
      {
        'id': 'Project ID-05',
        'email': 'construction@gmail.com',
        'logo': Icons.ac_unit,
        'progress': 0.21,
      },
      {
        'id': 'Project ID-06',
        'email': 'construction@gmail.com',
        'logo': Icons.timer,
        'progress': 0.21,
      },
      {
        'id': 'Project ID-07',
        'email': 'construction@gmail.com',
        'logo': Icons.format_paint,
        'progress': 0.21,
      },
      {
        'id': 'Project ID-08',
        'email': 'construction@gmail.com',
        'logo': Icons.format_paint,
        'progress': 0.21,
      },
      {
        'id': 'Project ID-09',
        'email': 'construction@gmail.com',
        'logo': Icons.ac_unit,
        'progress': 0.21,
      },
      {
        'id': 'Project ID-01',
        'email': 'construction@gmail.com',
        'logo': Icons.favorite,
        'progress': 0.21,
      },
      {
        'id': 'Project ID-01',
        'email': 'construction@gmail.com',
        'logo': Icons.account_circle,
        'progress': 0.21,
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              color: const Color(0xFF001F54),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
              child: Row(
                children: [
                  Text(
                    'Dashboard',
                    style: GoogleFonts.lato(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: isTablet ? 28 : 20,
                    ),
                  ),
                  const Spacer(),
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: Colors.yellow[700],
                    backgroundImage: NetworkImage('https://randomuser.me/api/portraits/women/44.jpg'),
                  ),
                ],
              ),
            ),
            // Welcome & Search
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello , Supervisor',
                    style: GoogleFonts.lato(
                      fontWeight: FontWeight.bold,
                      fontSize: isTablet ? 24 : 18,
                      color: const Color(0xFF001F54),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextField(
                            decoration: InputDecoration(
                              hintText: 'Search project',
                              hintStyle: GoogleFonts.lato(color: Colors.grey[600]),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            ),
                            style: GoogleFonts.lato(fontSize: 15),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF001F54),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.search, color: Colors.white),
                          onPressed: () {},
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Projects List
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 14),
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          'Projects',
                          style: GoogleFonts.lato(
                            fontWeight: FontWeight.bold,
                            fontSize: isTablet ? 22 : 16,
                            color: const Color(0xFF001F54),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Recent',
                          style: GoogleFonts.lato(
                            fontWeight: FontWeight.w500,
                            fontSize: isTablet ? 16 : 13,
                            color: Colors.grey[700],
                          ),
                        ),
                        const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF001F54)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.separated(
                        itemCount: projects.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (context, idx) {
                          final project = projects[idx];
                          return Container(
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: const Color(0xFFF5F6FA),
                                  child: Icon(project['logo'] as IconData, color: const Color(0xFF001F54), size: 28),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        project['id'] as String,
                                        style: GoogleFonts.lato(
                                          fontWeight: FontWeight.w600,
                                          fontSize: isTablet ? 16 : 14,
                                          color: const Color(0xFF001F54),
                                        ),
                                      ),
                                      Text(
                                        project['email'] as String,
                                        style: GoogleFonts.lato(
                                          fontSize: isTablet ? 14 : 12,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '21%',
                                  style: GoogleFonts.lato(
                                    fontWeight: FontWeight.w600,
                                    fontSize: isTablet ? 15 : 13,
                                    color: const Color(0xFF001F54),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 60,
                                  child: LinearProgressIndicator(
                                    value: project['progress'] as double,
                                    backgroundColor: Colors.grey[300],
                                    color: const Color(0xFF00C48C),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
} 