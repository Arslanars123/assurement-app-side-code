import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:assurement/config/api_config.dart';

class DataProvider with ChangeNotifier {
  List<dynamic> _addressNotes = [];
  List<dynamic> _agreements = [];
  List<dynamic> _technicalRequests = [];
  List<dynamic> _safetyMentions = [];
  List<dynamic> _professions = [];
  List<dynamic> _buildingParts = [];
  List<dynamic> _workers = [];
  List<dynamic> _projectManagers = [];
  List<dynamic> _drawings = [];
  
  bool _isLoading = false;
  String? _error;

  // Getters
  List<dynamic> get addressNotes => _addressNotes;
  List<dynamic> get agreements => _agreements;
  List<dynamic> get technicalRequests => _technicalRequests;
  List<dynamic> get safetyMentions => _safetyMentions;
  List<dynamic> get professions => _professions;
  List<dynamic> get buildingParts => _buildingParts;
  List<dynamic> get workers => _workers;
  List<dynamic> get projectManagers => _projectManagers;
  List<dynamic> get drawings => _drawings;
  bool get isLoading => _isLoading;
  String? get error => _error;

  String get baseUrl => ApiConfig.baseUrl;

  // API Methods
  Future<void> fetchAddressNotes(String companyId, String projectId) async {
    _setLoading(true);
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-notes?companyId=$companyId&projectId=$projectId'),
      );
      if (response.statusCode == 200) {
        _addressNotes = json.decode(response.body);
        _error = null;
      } else {
        _error = 'Failed to load address notes';
      }
    } catch (e) {
      _error = e.toString();
    }
    _setLoading(false);
  }

  Future<void> fetchAgreements(String companyId, String projectId) async {
    _setLoading(true);
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-news?companyId=$companyId&projectId=$projectId'),
      );
      if (response.statusCode == 200) {
        _agreements = json.decode(response.body);
        _error = null;
      } else {
        _error = 'Failed to load agreements';
      }
    } catch (e) {
      _error = e.toString();
    }
    _setLoading(false);
  }

  Future<void> fetchTechnicalRequests(String companyId, String projectId) async {
    _setLoading(true);
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-requests?companyId=$companyId&projectId=$projectId'),
      );
      if (response.statusCode == 200) {
        _technicalRequests = json.decode(response.body);
        _error = null;
      } else {
        _error = 'Failed to load technical requests';
      }
    } catch (e) {
      _error = e.toString();
    }
    _setLoading(false);
  }

  Future<void> fetchSafetyMentions(String companyId, String projectId) async {
    _setLoading(true);
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-mentions?companyId=$companyId&projectId=$projectId'),
      );
      if (response.statusCode == 200) {
        _safetyMentions = json.decode(response.body);
        _error = null;
      } else {
        _error = 'Failed to load safety mentions';
      }
    } catch (e) {
      _error = e.toString();
    }
    _setLoading(false);
  }

  Future<void> fetchProfessions(String companyId, String projectId) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-company-professions?companyId=$companyId&projectId=$projectId'),
      );
      if (response.statusCode == 200) {
        _professions = json.decode(response.body);
      }
    } catch (e) {
      print('Error fetching professions: $e');
    }
  }

  Future<void> fetchBuildingParts(String subjectMatterId) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-parts?SubjectMatterId=$subjectMatterId'),
      );
      if (response.statusCode == 200) {
        _buildingParts = json.decode(response.body);
      }
    } catch (e) {
      print('Error fetching building parts: $e');
    }
  }

  Future<void> fetchWorkers(String companyId, String projectId, List<String> professionIds) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-filter-users'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'companyId': companyId,
          'projectId': projectId,
          'professionsIds': professionIds,
          'roles': ['Worker'],
        }),
      );
      if (response.statusCode == 200) {
        _workers = json.decode(response.body);
      }
    } catch (e) {
      print('Error fetching workers: $e');
    }
  }

  Future<void> fetchProjectManagers(String companyId, String projectId) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-project-managers?companyId=$companyId&projectId=$projectId'),
      );
      if (response.statusCode == 200) {
        _projectManagers = json.decode(response.body);
      }
    } catch (e) {
      print('Error fetching project managers: $e');
    }
  }

  Future<void> fetchDrawings(String companyId, String projectId) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-drawings?companyId=$companyId&projectId=$projectId'),
      );
      if (response.statusCode == 200) {
        _drawings = json.decode(response.body);
      }
    } catch (e) {
      print('Error fetching drawings: $e');
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
} 