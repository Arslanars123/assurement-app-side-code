import 'package:assurement/static_document_checklist/screens/static_document_checklist_data_table_screen.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'control_tasks_view.dart'; // Make sure this path is correct
import 'subcontractors_list_view.dart'; // Add this import for RoleBasedUserListView
import 'drawings_view.dart'; // Add this import for DrawingsView
import 'certificate_scheme_view.dart'; // Add this import for CertificateSchemeView
import 'static_checklist_view.dart'; // Add this import for StaticChecklistScreen
// AnyReports imports
import '../anyreports/screens/address_notes/address_notes_screen.dart';
import '../anyreports/screens/agreements/agreements_screen.dart';
import '../anyreports/screens/technical_requests/technical_requests_screen.dart';
import '../anyreports/screens/safety_mentions/safety_mentions_screen.dart';
import '../anyreports/screens/deviations/deviations_quality_assurance_screen.dart';
import '../anyreports/screens/deviations/deviations_static_report_screen.dart';
// Static Reports import
import '../static_front/static_reports_screen.dart';
// Special Control and Static Control Plan imports
import '../anyreports/screens/special_control/special_control_list.dart';
import '../anyreports/screens/static_control_plan/static_control_plan_data_table_screen.dart';
// Project Drawings import
import '../anyreports/screens/drawings/project_drawings_screen.dart';
// Documents imports
import '../anyreports/screens/documents/add_document.dart';
import '../anyreports/screens/documents/project_documents_screen.dart';
// Certificate Scheme imports
import '../anyreports/screens/certificate_scheme/add_certificate_scheme.dart';
import '../anyreports/screens/certificate_scheme/project_certificate_schemes_screen.dart';
// Project Actors import
import '../anyreports/screens/project_actors/project_actors_screen.dart';
// Name Signature import
import '../anyreports/screens/name_signature/name_signature_list.dart';
// Supervision Intern import
import '../anyreports/screens/supervision_intern/supervision_intern_list.dart';
// Checklist import
import '../anyreports/screens/checklist/checklist.dart';
// KS Report import - removed as not used in reorganized menu
import '../anyreports/screens/settings/settings.dart';
// Signatures import
import '../anyreports/screens/signatures/quality_assurance_signatures_screen.dart';
import '../anyreports/screens/signatures/static_report_signatures_screen.dart';
import '../anyreports/screens/special_text_screen.dart';
// Admin Dashboard import
import '../anyreports/screens/admin/admin_dashboard.dart';
// Project List import
import '../anyreports/screens/project/projects_list.dart';

import '../anyreports/screens/project_professions/project_professions.dart';


class HomeScreenWithDrawer extends StatefulWidget {
  const HomeScreenWithDrawer({super.key});

  @override
  State<HomeScreenWithDrawer> createState() => _HomeScreenWithDrawerState();
}

class _HomeScreenWithDrawerState extends State<HomeScreenWithDrawer> {
  int _selectedIndex = 0;
  bool _isStaticExpanded = false;
  bool _isQualityExpanded = false;
  bool _isReportsExpanded = false;
  bool _isProjectSetupExpanded = false;


  String? _userRole;
  bool _isIndependentController = false;
  String? _projectName;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _scrollController = ScrollController();

  final List<String> navLabels = ['Home', 'Settings'];
  final List<IconData> navIcons = [
    Icons.home,
    Icons.settings,
  ];



  Widget? _currentScreen;
  ControlTasksView? _controlTasksViewInstance;
  DrawingsView? _drawingsViewInstance;
  CertificateSchemeView? _certificateSchemeViewInstance;
  StaticDocumentChecklistDataTableScreen? _staticChecklistViewInstance;
  StaticReportsScreen? _staticReportsViewInstance;
  AddressNotesScreen? _addressNotesViewInstance;
  AgreementsScreen? _agreementsViewInstance;
  TechnicalRequestsScreen? _technicalRequestsViewInstance;
  SafetyMentionsScreen? _safetyMentionsViewInstance;
  DeviationsQualityAssuranceScreen? _deviationsQualityAssuranceViewInstance;
  DeviationsStaticReportScreen? _deviationsStaticReportViewInstance;
  // SpecialControlPointsScreen? _specialControlPointsViewInstance; // Hidden as requested
  StaticControlPlanDataTableScreen? _staticControlPlanViewInstance;
  QualityAssuranceSignaturesScreen? _qualityAssuranceSignaturesViewInstance;
  StaticReportSignaturesScreen? _staticReportSignaturesViewInstance;
  ProjectDrawingsScreen? _projectDrawingsViewInstance;
  AddDocumentScreen? _addDocumentViewInstance;
  ProjectDocumentsScreen? _projectDocumentsViewInstance;
  AddCertificateSchemeScreen? _addCertificateSchemeViewInstance;
  ProjectCertificateSchemesScreen? _projectCertificateSchemesViewInstance;
  ProjectActorsScreen? _projectActorsViewInstance;
  NameSignatureListScreen? _nameSignatureViewInstance;
  SupervisionInternListScreen? _supervisionInternViewInstance;
  CheckListScreen? _checkListViewInstance;
  SpecialTextScreen? _specialTextViewInstance;
  ProjectProfessionsScreen1? _projectProfessionsViewInstance;
  bool _controlTasksSearchVisible = false;
  bool _controlTasksFilterVisible = false;
  bool _drawingsSearchVisible = false;
  bool _drawingsFilterVisible = false;
  bool _certificateSchemeSearchVisible = false;
  bool _certificateSchemeFilterVisible = false;
  bool _staticChecklistSearchVisible = false;
  bool _staticChecklistFilterVisible = false;
  final Map<String, RoleBasedUserListView> _roleBasedViews = {};

  @override
  void initState() {
    super.initState();
    _initializeViews();
    _loadProjectName();
    // Check and fix company ID issues on startup
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndFixCompanyId();
      // Open drawer automatically when screen opens
      _scaffoldKey.currentState?.openDrawer();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh project name when dependencies change
    _loadProjectName();
  }

  Future<void> _loadProjectName() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _projectName = prefs.getString('current_project_name');
      print('Loaded project name: $_projectName');
      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      print('Error loading project name: $e');
    }
  }

  Future<void> _initializeViews() async {
    await _loadUserRole();
    _createControlTasksView();
    _createDrawingsView();
    await _createCertificateSchemeView();
    _createStaticChecklistView();
    _createStaticReportsView();
    _createAddressNotesView();
    _createAgreementsView();
    _createTechnicalRequestsView();
    _createSafetyMentionsView();
    _createDeviationsQualityAssuranceView();
    _createDeviationsStaticReportView();
    _createSpecialControlPointsView();
    _createStaticControlPlanView();
    _createProjectDrawingsView();
    _createAddDocumentView();
    _createProjectDocumentsView();
    _createAddCertificateSchemeView();
    _createProjectCertificateSchemesView();
    _createProjectActorsView();
    _createNameSignatureView();
    _createSupervisionInternView();
    await _createCheckListView();
    _createProjectProfessionsView();
    // Set Control Tasks View as default screen initially
    _currentScreen = _controlTasksViewInstance;
  }

  Future<void> _loadUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    final userRoleInProject = prefs.getString('user_role_in_project');
    final userRole = prefs.getString('user_role'); // Get general user role
    final isIndependentController = prefs.getBool('is_independent_controller_in_project') ?? false;
    final companyId = prefs.getString('companyId');
    final companyIdWithUnderscore = prefs.getString('company_id');
    
    setState(() {
      _userRole = userRoleInProject ?? userRole; // Use project role or general role
      _isIndependentController = isIndependentController;
    });
    
    // Set default screen based on user role
    if (isIndependentController) {
      _currentScreen = _staticReportsViewInstance;
    }
    
    print('=== LOADED USER ROLE ===');
    print('User Role in Project: $userRoleInProject');
    print('General User Role: $userRole');
    print('Is Independent Controller: $isIndependentController');
    print('Company ID (companyId): $companyId');
    print('Company ID (company_id): $companyIdWithUnderscore');
    print('Final _userRole: $_userRole');
    print('_isWorker: ${_isWorker}');
    print('=== END USER ROLE ===');
    
    // Check if company ID is missing
    if (companyId == null || companyId.isEmpty) {
      print('⚠️ WARNING: Company ID is missing or empty!');
      print('This may cause issues with project loading and control tasks.');
    }
  }

  // Check if user is a worker
  bool get _isWorker => _userRole?.toLowerCase() == 'worker';

  // Check if user is an independent controller
  bool get _isIndependentControllerUser => _isIndependentController;

  // Method to check and fix company ID issues
  Future<void> _checkAndFixCompanyId() async {
    final prefs = await SharedPreferences.getInstance();
    final companyId = prefs.getString('companyId');
    final companyIdWithUnderscore = prefs.getString('company_id');
    
    print('=== COMPANY ID CHECK ===');
    print('companyId: $companyId');
    print('company_id: $companyIdWithUnderscore');
    
    if (companyId == null || companyId.isEmpty) {
      print('⚠️ Company ID is missing!');
      
      // Try to get from user data
      final userDataString = prefs.getString('user_data');
      if (userDataString != null) {
        try {
          final userData = json.decode(userDataString);
          final userCompanyId = userData['companyId'];
          if (userCompanyId != null && userCompanyId.isNotEmpty) {
            print('Found company ID in user data: $userCompanyId');
            await prefs.setString('companyId', userCompanyId);
            await prefs.setString('company_id', userCompanyId);
            print('✅ Company ID restored from user data');
          } else {
            print('❌ No company ID found in user data');
          }
        } catch (e) {
          print('Error parsing user data: $e');
        }
      } else {
        print('❌ No user data found');
      }
    } else {
      print('✅ Company ID is present: $companyId');
    }
    print('=== END COMPANY ID CHECK ===');
  }

  void _createControlTasksView() {
    _controlTasksViewInstance = ControlTasksView(
    
    
    );
  }

  void _createDrawingsView() {
    _drawingsViewInstance = DrawingsView(
      showSearch: _drawingsSearchVisible,
      showFilter: _drawingsFilterVisible,
      onSearchToggle: () {
        setState(() {
          _drawingsSearchVisible = !_drawingsSearchVisible;
        });
      },
      onFilterToggle: () {
        setState(() {
          _drawingsFilterVisible = !_drawingsFilterVisible;
        });
      },
    );
  }

  Future<void> _createCertificateSchemeView() async {
    final prefs = await SharedPreferences.getInstance();
    final companyId = prefs.getString('companyId');
    final projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
    
    _certificateSchemeViewInstance = CertificateSchemeView(
      companyId: companyId,
      projectId: projectId,
      showSearch: _certificateSchemeSearchVisible,
      showFilter: _certificateSchemeFilterVisible,
      onSearchToggle: () {
        setState(() {
          _certificateSchemeSearchVisible = !_certificateSchemeSearchVisible;
        });
      },
      onFilterToggle: () {
        setState(() {
          _certificateSchemeFilterVisible = !_certificateSchemeFilterVisible;
        });
      },
    );
  }

  void _createStaticChecklistView() {
    _staticChecklistViewInstance = StaticDocumentChecklistDataTableScreen(
     
     
    );
  }

  void _createStaticReportsView() {
    print("DEBUG: Creating StaticReportsScreen");
    _staticReportsViewInstance = StaticReportsScreen();
    print("DEBUG: Created: ${_staticReportsViewInstance.runtimeType}");
  }

  void _createAddressNotesView() {
    _addressNotesViewInstance = AddressNotesScreen();
  }

  void _createAgreementsView() {
    _agreementsViewInstance = AgreementsScreen();
  }

  void _createTechnicalRequestsView() {
    _technicalRequestsViewInstance = TechnicalRequestsScreen();
  }

  void _createSafetyMentionsView() {
    _safetyMentionsViewInstance = SafetyMentionsScreen();
  }

  void _createDeviationsQualityAssuranceView() {
    _deviationsQualityAssuranceViewInstance = DeviationsQualityAssuranceScreen();
  }

  void _createDeviationsStaticReportView() {
    _deviationsStaticReportViewInstance = DeviationsStaticReportScreen();
  }

  void _createSpecialControlPointsView() {
    // _specialControlPointsViewInstance = SpecialControlPointsScreen(); // Hidden as requested
  }

  void _createStaticControlPlanView() {
    _staticControlPlanViewInstance = StaticControlPlanDataTableScreen();
  }

  void _createProjectDrawingsView() {
    _projectDrawingsViewInstance = ProjectDrawingsScreen();
  }

  void _createAddDocumentView() {
    _addDocumentViewInstance = AddDocumentScreen();
  }

  void _createProjectDocumentsView() {
    _projectDocumentsViewInstance = ProjectDocumentsScreen();
  }

  void _createAddCertificateSchemeView() {
    _addCertificateSchemeViewInstance = AddCertificateSchemeScreen();
  }

  void _createProjectCertificateSchemesView() {
    _projectCertificateSchemesViewInstance = ProjectCertificateSchemesScreen();
  }

  void _createProjectActorsView() {
    _projectActorsViewInstance = ProjectActorsScreen();
  }

  void _createNameSignatureView() {
    _nameSignatureViewInstance = NameSignatureListScreen();
  }

  void _createSupervisionInternView() {
    _supervisionInternViewInstance = SupervisionInternListScreen();
  }

  Future<void> _createCheckListView() async {
    final prefs = await SharedPreferences.getInstance();
    final companyId = prefs.getString('companyId') ?? '';
    final projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId') ?? '';
    
    _checkListViewInstance = CheckListScreen(
     
    );
  }

  void _createProjectProfessionsView() {
    _projectProfessionsViewInstance = ProjectProfessionsScreen1();
  }

  void _createQualityAssuranceSignaturesView() {
    _qualityAssuranceSignaturesViewInstance = QualityAssuranceSignaturesScreen();
  }

  void _createStaticReportSignaturesView() {
    _staticReportSignaturesViewInstance = StaticReportSignaturesScreen();
  }

  void _onDrawerItemTap(Widget screen) {
    debugPrint("Navigating to screen: ${screen.runtimeType}");
    print("DEBUG: Screen instance type: ${screen.runtimeType}");
    print("DEBUG: Is StaticReportsScreen? ${screen is StaticReportsScreen}");
    print("DEBUG: Is AddCertificateSchemeScreen? ${screen is AddCertificateSchemeScreen}");
    setState(() {
      _currentScreen = screen;
    });
    Navigator.pop(context);
  }

  Widget _buildRoleBasedView(String role) {
    debugPrint("Building role-based view for: $role");
    if (!_roleBasedViews.containsKey(role)) {
      debugPrint("Creating new RoleBasedUserListView for: $role");
      _roleBasedViews[role] = RoleBasedUserListView(
        key: ValueKey(role),
        role: role,
      );
    }
    return _roleBasedViews[role]!;
  }

  void _clearRoleBasedViewsCache() {
    _roleBasedViews.clear();
  }

  void _onBottomBarTap(int index) {
    setState(() {
      _selectedIndex = index;
      switch (index) {
        case 0:
          _currentScreen = _controlTasksViewInstance;
          break;
        case 1:
          _currentScreen = const SettingsScreen();
          break;
        default:
          _currentScreen = _controlTasksViewInstance;
      }
    });
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _navigateToHome() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userRole = prefs.getString('user_role') ?? '';
      
      if (userRole.toLowerCase() == 'admin') {
        // Navigate to admin dashboard
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const AdminDashboard(),
          ),
        );
      } else {
        // Navigate to project list screen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const ProjectListView(),
          ),
        );
      }
    } catch (e) {
      print('Error navigating to home: $e');
      // Fallback to project list screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const ProjectListView(),
        ),
      );
    }
  }

  String _getAppBarTitle() {
    if (_currentScreen is ControlTasksView) {
      return 'Control Tasks';
    } else if (_currentScreen is DrawingsView) {
      return 'Drawings';
    } else if (_currentScreen is CertificateSchemeView) {
      return 'Certificate Schemes';
    } else if (_currentScreen is StaticChecklistScreen) {
      return 'Static Document Checklist';
    } else if (_currentScreen is StaticReportsScreen) {
      return 'Static Reports';
    } else if (_currentScreen is AddressNotesScreen) {
      return 'Address Notes';
    } else if (_currentScreen is AgreementsScreen) {
      return 'New Agreements';
    } else if (_currentScreen is TechnicalRequestsScreen) {
      return 'Technical Requests';
    } else if (_currentScreen is SafetyMentionsScreen) {
      return 'Safety Mentions';
    } else if (_currentScreen is DeviationsQualityAssuranceScreen) {
      return 'Quality Assurance Deviations';
    } else if (_currentScreen is DeviationsStaticReportScreen) {
      return 'Static Report Deviations';
    } else if (_currentScreen is SpecialControlPointsScreen) {
      return 'Special Control Points';
    } else if (_currentScreen is StaticControlPlanDataTableScreen) {
      return 'Static Control Plan';
    } else if (_currentScreen is ProjectDrawingsScreen) {
      return 'Project Drawings';
    } else if (_currentScreen is AddDocumentScreen) {
      return 'Add Documents';
    } else if (_currentScreen is ProjectDocumentsScreen) {
      return 'Project Documents';
    } else if (_currentScreen is AddCertificateSchemeScreen) {
      return 'Add Certificate Scheme';
    } else if (_currentScreen is ProjectCertificateSchemesScreen) {
      return 'Certificate Schemes';
    } else if (_currentScreen is ProjectActorsScreen) {
      return 'Project Actors';
    } else if (_currentScreen is NameSignatureListScreen) {
      return 'Name and Signature';
    } else if (_currentScreen is SupervisionInternListScreen) {
      return 'Supervision Intern';
    } else if (_currentScreen is CheckListScreen) {
      return 'Checklist';
    } else if (_currentScreen is ProjectProfessionsScreen1) {
      return 'Project Professions';
    } else if (_currentScreen is SpecialTextScreen) {
      return 'Project Special Text';
    } else if (_currentScreen is RoleBasedUserListView) {
      final roleView = _currentScreen as RoleBasedUserListView;
      return roleView.role;
    } else if (_currentScreen is SettingsScreen) {
      return 'Settings';
    }
    return 'Your Screen Title';
  }

  List<Widget>? _getAppBarActions() {
    if (_currentScreen is ControlTasksView) {
      return [
        IconButton(
          icon: Image.asset(
            'assets/images/search.png',
            width: 24,
            height: 24,
            color: Colors.white,
          ),
          onPressed: () {
            setState(() {
              _controlTasksSearchVisible = !_controlTasksSearchVisible;
              _controlTasksFilterVisible = false; // Close filter when opening search
              _createControlTasksView();
              if (_currentScreen is ControlTasksView) {
                _currentScreen = _controlTasksViewInstance;
              }
            });
          },
        ),
        IconButton(
          icon: Image.asset(
            'assets/images/sliders.png',
            width: 24,
            height: 24,
            color: Colors.white,
          ),
          onPressed: () {
            setState(() {
              _controlTasksFilterVisible = !_controlTasksFilterVisible;
              _controlTasksSearchVisible = false; // Close search when opening filter
              _createControlTasksView();
              if (_currentScreen is ControlTasksView) {
                _currentScreen = _controlTasksViewInstance;
              }
            });
          },
        ),
      ];
    } else if (_currentScreen is DrawingsView) {
      return [
        IconButton(
          icon: Image.asset(
            'assets/images/search.png',
            width: 24,
            height: 24,
            color: Colors.white,
          ),
          onPressed: () {
            setState(() {
              _drawingsSearchVisible = !_drawingsSearchVisible;
              _drawingsFilterVisible = false; // Close filter when opening search
              _createDrawingsView();
              if (_currentScreen is DrawingsView) {
                _currentScreen = _drawingsViewInstance;
              }
            });
          },
        ),
        IconButton(
          icon: Image.asset(
            'assets/images/sliders.png',
            width: 24,
            height: 24,
            color: Colors.white,
          ),
          onPressed: () {
            setState(() {
              _drawingsFilterVisible = !_drawingsFilterVisible;
              _drawingsSearchVisible = false; // Close search when opening filter
              _createDrawingsView();
              if (_currentScreen is DrawingsView) {
                _currentScreen = _drawingsViewInstance;
              }
            });
          },
        ),
      ];
    } else if (_currentScreen is CertificateSchemeView) {
      return [
        IconButton(
          icon: Image.asset(
            'assets/images/search.png',
            width: 24,
            height: 24,
            color: Colors.white,
          ),
          onPressed: () async {
            setState(() {
              _certificateSchemeSearchVisible = !_certificateSchemeSearchVisible;
              _certificateSchemeFilterVisible = false; // Close filter when opening search
            });
            await _createCertificateSchemeView();
            if (_currentScreen is CertificateSchemeView) {
              setState(() {
                _currentScreen = _certificateSchemeViewInstance;
              });
            }
          },
        ),
        IconButton(
          icon: Image.asset(
            'assets/images/sliders.png',
            width: 24,
            height: 24,
            color: Colors.white,
          ),
          onPressed: () async {
            setState(() {
              _certificateSchemeFilterVisible = !_certificateSchemeFilterVisible;
              _certificateSchemeSearchVisible = false; // Close search when opening filter
            });
            await _createCertificateSchemeView();
            if (_currentScreen is CertificateSchemeView) {
              setState(() {
                _currentScreen = _certificateSchemeViewInstance;
              });
            }
          },
        ),
      ];
    } else if (_currentScreen is StaticChecklistScreen) {
      return [
        IconButton(
          icon: Image.asset(
            'assets/images/search.png',
            width: 24,
            height: 24,
            color: Colors.white,
          ),
          onPressed: () {
            setState(() {
              _staticChecklistSearchVisible = !_staticChecklistSearchVisible;
              _staticChecklistFilterVisible = false;
              _createStaticChecklistView();
              if (_currentScreen is StaticChecklistScreen) {
                _currentScreen = _staticChecklistViewInstance;
              }
            });
          },
        ),
        IconButton(
          icon: Image.asset(
            'assets/images/sliders.png',
            width: 24,
            height: 24,
            color: Colors.white,
          ),
          onPressed: () {
            setState(() {
              _staticChecklistFilterVisible = !_staticChecklistFilterVisible;
              _staticChecklistSearchVisible = false;
              _createStaticChecklistView();
              if (_currentScreen is StaticChecklistScreen) {
                _currentScreen = _staticChecklistViewInstance;
              }
            });
          },
        ),
      ];
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: _buildDrawer(),
      appBar: AppBar(
        backgroundColor: const Color(0xFF001F54),
        elevation: 0,
        leading: Builder(
          builder: (context) => IconButton(
            icon: Image.asset(
              'assets/images/align-justify.png',
              width: 24,
              height: 24,
              color: Colors.white,
            ),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Text(
          _getAppBarTitle(),
          style: GoogleFonts.lato(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          // Back to Home button
          IconButton(
            icon: const Icon(
              Icons.home,
              color: Colors.white,
              size: 24,
            ),
            onPressed: _navigateToHome,
            tooltip: 'Back to Home',
          ),
          if (_getAppBarActions() != null) ..._getAppBarActions()!,
        ],
      ),
      body: _currentScreen,
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _drawerItem(String title, String iconPath, {Widget? screenToShow}) {
    return ListTile(
      leading: Image.asset(
        iconPath,
        width: 28,
        height: 28,
      ),
      title: Text(
        title,
        style: GoogleFonts.lato(fontSize: 16, fontWeight: FontWeight.w500),
      ),
      onTap: () {
        if (screenToShow != null) {
          _onDrawerItemTap(screenToShow);
        } else {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$title tapped')),
          );
        }
      },
    );
  }

  Widget _subDrawerItem(String title, {Widget? screenToShow, VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.only(left: 55),
      child: ListTile(
        title: Text(
          title,
          style: GoogleFonts.lato(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: Colors.grey[600],
          ),
        ),
        onTap: () {
          if (onTap != null) {
            onTap();
          } else if (screenToShow != null) {
            _onDrawerItemTap(screenToShow);
          } else {
            Navigator.pop(context);
          }
        },
      ),
    );
  }

  Widget _buildDrawer() {
    print('=== BUILDING DRAWER ===');
    print('_userRole: $_userRole');
    print('_isWorker: $_isWorker');
    print('_isIndependentController: $_isIndependentController');
    print('=== END BUILDING DRAWER ===');
    
    return Drawer(
      width: MediaQuery.of(context).size.width,
      child: SafeArea(
        child: SingleChildScrollView(
          controller: _scrollController,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                child: Column(
                  children: [
                      Container(
                        width: double.infinity,
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: GestureDetector(
                          onTap: () {
                            Navigator.of(context).pop(); // Close drawer
                            _navigateToHome();
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.arrow_back_ios,
                                color: Color(0xFF001F54),
                                size: 24,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "Homepage",
                                style: GoogleFonts.lato(
                                  fontSize: MediaQuery.of(context).size.width/20,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF001F54),
                                ),
                              ),
                            ],
                          ),
                                              ),
                        ),
                      ),
                   Image.asset(
                    fit: BoxFit.cover,
                              'assets/images/Navy-Blue-Transparent 1.png',
                              width: MediaQuery.of(context).size.width/4,
                              height: MediaQuery.of(context).size.height/8,
                            ),
                         
                              Text(
                                "Project Setup ",
                                style: GoogleFonts.lato(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _projectName ?? 'No Project Selected',
                                style: GoogleFonts.lato(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: _projectName != null && _projectName!.isNotEmpty 
                                    ? const Color(0xFF001F54)
                                    : Colors.grey.shade600,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 2),
                              if (_userRole != null && _userRole!.isNotEmpty)
                                Text(
                                  _userRole!,
                                  style: GoogleFonts.lato(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                    color: const Color(0xFF001F54).withOpacity(0.7),
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                            
                 ],
                ),
              ),
              const Divider(),
              
              // 1. Project Setup - Only show these items if NOT Independent Controller and NOT Worker
              if (!_isIndependentController && !_isWorker) ...[
                ListTile(
                  leading: Image.asset('assets/images/Profession Type 1.png', width: 28, height: 28),
                  title: Text(
                    "Project Setup",
                    style: GoogleFonts.lato(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  trailing: Icon(_isProjectSetupExpanded ? Icons.expand_less : Icons.expand_more),
                  onTap: () {
                    setState(() {
                      _isProjectSetupExpanded = !_isProjectSetupExpanded;
                      if (_isProjectSetupExpanded) _scrollToBottom();
                    });
                  },
                ),
                if (_isProjectSetupExpanded)
                  Column(
                    children: [
                      _subDrawerItem("Professions", screenToShow: _projectProfessionsViewInstance),
                      _subDrawerItem("Project actors", screenToShow: _projectActorsViewInstance),
                      _subDrawerItem("Drawings", screenToShow: _projectDrawingsViewInstance),
                      _subDrawerItem("Documents", screenToShow: _projectDocumentsViewInstance),
                      _subDrawerItem("Certificate schemes", screenToShow: _projectCertificateSchemesViewInstance),
                      _subDrawerItem("Special Text", screenToShow: _specialTextViewInstance ?? const SpecialTextScreen()),
                    ],
                  ),
              ],

              // 3. Static Documentation
              ListTile(
                leading: Image.asset('assets/images/Static Report 2.png', width: 28, height: 28),
                title: Text(
                  "Static Documentation",
                  style: GoogleFonts.lato(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                trailing: Icon(_isStaticExpanded ? Icons.expand_less : Icons.expand_more),
                onTap: () {
                  setState(() {
                    _isStaticExpanded = !_isStaticExpanded;
                    if (_isStaticExpanded) _scrollToBottom();
                  });
                },
              ),
              if (_isStaticExpanded)
                Column(
                  children: [
                    // For workers, show only Static Report Registration and Deviation in Static Report
                    if (_isWorker) ...[
                      _subDrawerItem("Static document checklist", screenToShow: _staticChecklistViewInstance),
                      _subDrawerItem("Static report registration", onTap: () {
                        print("DEBUG: Static Report Registration clicked");
                        print("DEBUG: _staticReportsViewInstance type: ${_staticReportsViewInstance.runtimeType}");
                        print("DEBUG: _staticReportsViewInstance is null? ${_staticReportsViewInstance == null}");
                        if (_staticReportsViewInstance != null) {
                          _onDrawerItemTap(_staticReportsViewInstance!);
                        } else {
                          print("ERROR: _staticReportsViewInstance is null!");
                        }
                      }),
                      _subDrawerItem("Static report deviation", screenToShow: _deviationsStaticReportViewInstance),
                    ] else ...[
                      // For other roles, show all items in correct order
                      _subDrawerItem("Static document checklist", screenToShow: _staticChecklistViewInstance),
                      _subDrawerItem("Static report registration", onTap: () {
                        print("DEBUG: Static Report Registration clicked (non-worker)");
                        print("DEBUG: _staticReportsViewInstance type: ${_staticReportsViewInstance.runtimeType}");
                        print("DEBUG: _staticReportsViewInstance is null? ${_staticReportsViewInstance == null}");
                        if (_staticReportsViewInstance != null) {
                          _onDrawerItemTap(_staticReportsViewInstance!);
                        } else {
                          print("ERROR: _staticReportsViewInstance is null!");
                        }
                      }),
                      _subDrawerItem("Static report deviation", screenToShow: _deviationsStaticReportViewInstance),
                      _subDrawerItem("Static report signatures", onTap: () {
                        if (_staticReportSignaturesViewInstance == null) {
                          _createStaticReportSignaturesView();
                        }
                        _onDrawerItemTap(_staticReportSignaturesViewInstance!);
                      }),
                      _subDrawerItem("Special Controlpoint", screenToShow: _staticControlPlanViewInstance),
                    ],
                  ],
                ),

              // 4. Any Reports - Hide for Independent Controller and Workers
              if (!_isIndependentController && !_isWorker) ...[
                ListTile(
                  leading: Image.asset('assets/images/Construction.png', width: 28, height: 28),
                  title: Text(
                    "Any Reports",
                    style: GoogleFonts.lato(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  trailing: Icon(_isReportsExpanded ? Icons.expand_less : Icons.expand_more),
                  onTap: () {
                    setState(() {
                      _isReportsExpanded = !_isReportsExpanded;
                      if (_isReportsExpanded) _scrollToBottom();
                    });
                  },
                ),
                if (_isReportsExpanded)
                  Column(
                    children: [
                      _subDrawerItem("New Agreement", screenToShow: _agreementsViewInstance),
                      _subDrawerItem("Safety mention", screenToShow: _safetyMentionsViewInstance),
                      _subDrawerItem("Technical Request", screenToShow: _technicalRequestsViewInstance),
                      _subDrawerItem("Addressed Note", screenToShow: _addressNotesViewInstance),
                      _subDrawerItem("Special Controlpoint", screenToShow: _staticControlPlanViewInstance),
                    ],
                  ),
              ],

              // Supervision note - Removed as requested
              // if (!_isIndependentController && !_isWorker) ...[
              //   _drawerItem("Supervision note", 'assets/images/Supervision 1.png'),
              // ],

              // Supervision Intern - Removed from main menu as requested
              // if (!_isWorker) ...[
              //   _drawerItem("Supervision Intern", 'assets/images/Supervision 1.png', screenToShow: _supervisionInternViewInstance),
              // ],

              // 2. Quality Assurance
              ListTile(
                leading: Image.asset('assets/images/Static Report 2.png', width: 28, height: 28),
                title: Text(
                  "Quality Assurance",
                  style: GoogleFonts.lato(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                trailing: Icon(_isQualityExpanded ? Icons.expand_less : Icons.expand_more),
                onTap: () {
                  setState(() {
                    _isQualityExpanded = !_isQualityExpanded;
                    if (_isQualityExpanded) _scrollToBottom();
                  });
                },
              ),
              if (_isQualityExpanded)
                Column(
                  children: [
                    // For workers, show only Control Plan and Deviation in Quality Assurance
                    if (_isWorker) ...[
                      _subDrawerItem("Checklist", screenToShow: _checkListViewInstance),
                      _subDrawerItem("Controlplan", screenToShow: _controlTasksViewInstance),
                      _subDrawerItem("Quality Assurance Deviation", screenToShow: _deviationsQualityAssuranceViewInstance),
                    ] else ...[
                      // For other roles, show all items in correct order
                      _subDrawerItem("Checklist", screenToShow: _checkListViewInstance),
                      _subDrawerItem("Controlplan", screenToShow: _controlTasksViewInstance),
                      _subDrawerItem("Quality Assurance Deviation", screenToShow: _deviationsQualityAssuranceViewInstance),
                      _subDrawerItem("Quality Assurance Signature", onTap: () {
                        if (_qualityAssuranceSignaturesViewInstance == null) {
                          _createQualityAssuranceSignaturesView();
                        }
                        _onDrawerItemTap(_qualityAssuranceSignaturesViewInstance!);
                      }),
                      if (!_isIndependentController) ...[
                        _subDrawerItem("Supervision intern", screenToShow: _supervisionInternViewInstance),
                      ],
                    ],
                  ],
                ),


                

            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -1))
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(navIcons.length, (index) {
          return GestureDetector(
            onTap: () => _onBottomBarTap(index),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  navIcons[index],
                  size: 26,
                  color: _selectedIndex == index ? Colors.blueAccent : Colors.grey,
                ),
                const SizedBox(height: 4),
                Text(
                  navLabels[index],
                  style: GoogleFonts.lato(
                    fontWeight: FontWeight.w600,
                    color: _selectedIndex == index ? Colors.blueAccent : Colors.grey,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
