import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'package:google_fonts/google_fonts.dart';
import 'package:assurement/config/api_config.dart';import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:assurement/config/api_config.dart';import '../widgets/app_custom_app_bar.dart';
import 'package:assurement/config/api_config.dart';
class MainContractersListView extends StatefulWidget {
  const MainContractersListView({super.key, this.companyId, this.projectId});

  final String? companyId;
  final String? projectId;

  @override
  State<MainContractersListView> createState() => _MainContractersListViewState();
}

class _MainContractersListViewState extends State<MainContractersListView> {
  List<Map<String, dynamic>> workers = [];
  bool isLoading = true;
  bool isError = false;

  final fallbackCompanyId = "6818f8963183bce6ec70c141";
  final fallbackProjectId = "6818f8ac3183bce6ec70c142";

  @override
  void initState() {
    super.initState();
    fetchMainContractors();
  }

  Future<void> fetchMainContractors() async {
    setState(() {
      isLoading = true;
      isError = false;
    });

    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      setState(() {
        isLoading = false;
        isError = true;
      });
      return;
    }

    final companyId = widget.companyId ?? fallbackCompanyId;
    final projectId = widget.projectId ?? fallbackProjectId;

    final uri = Uri.parse(
              '${ApiConfig.baseUrl}/get-mains?companyId=$companyId&projectId=$projectId',
    );

    try {
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
                print(data);

        setState(() {
          workers = data.cast<Map<String, dynamic>>();
          isLoading = false;
        });
      } else {
        throw Exception('Failed to load data');
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        isError = true;
      });
      print('Error: $e');
    }
  }

  void _onSearch() {}
  void _onFilter() {}
  void _onAddWorker() {}

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTablet = media.size.width >= 600;
    final scale = media.textScaleFactor;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppCustomAppBar(
        title: 'Main Contracters',
        leadingIcon: 'assets/images/chevron-left.png',
        actions: [
          AppBarAction(icon: 'assets/images/search.png', onPressed: _onSearch),
          AppBarAction(icon: 'assets/images/sliders.png', onPressed: _onFilter),
        ],
        scale: scale,
        isTablet: isTablet,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: fetchMainContractors,
              child: workers.isEmpty
                  ? ListView(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 100),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(Icons.warning_amber_rounded, size: 60, color: Colors.grey[600]),
                                const SizedBox(height: 10),
                                Text(
                                  isError ? 'Failed to fetch data' : 'No Main contractor / Costumers found',
                                  style: GoogleFonts.lato(
                                    fontSize: 18,
                                    color: Colors.grey[700],
                                  ),
                                )
                              ],
                            ),
                          ),
                        )
                      ],
                    )
                  : ListView.separated(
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
                              padding: EdgeInsets.symmetric(
                                vertical: isTablet ? 15 : 10,
                                horizontal: isTablet ? 15 : 12,
                              ),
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
                                    radius: isTablet ? 30 : 24,
                                    backgroundImage: NetworkImage(
                                      "https://"+worker['picture'] ?? 'https://via.placeholder.com/150',
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          worker['name'] ?? 'No Name',
                                          style: GoogleFonts.lato(
                                            fontSize: isTablet ? 20 : 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          worker['username'] ?? 'No Email',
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
                                    icon: Icon(Icons.more_vert,
                                        color: Colors.grey, size: isTablet ? 30 : 20),
                                    onPressed: () {},
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF001F54),
        onPressed: _onAddWorker,
        child: const Icon(Icons.add, color: Colors.white, size: 32),
      ),
    );
  }
}
