import 'dart:convert';
import 'package:assurement/config/api_config.dart';import 'dart:io';
import 'package:assurement/config/api_config.dart';import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';import 'package:shared_preferences/shared_preferences.dart';
import 'package:assurement/config/api_config.dart';import 'models.dart';
import 'package:assurement/config/api_config.dart';
class StaticReportApiService {
  
  // Get company ID and project ID from SharedPreferences
  static Future<Map<String, String?>> _getIds() async {
    final prefs = await SharedPreferences.getInstance();
    final companyId = prefs.getString('companyId') ?? prefs.getString('user_companyId');
    final projectId = prefs.getString('current_project_id') ?? prefs.getString('projectId');
    
    print('=== LOADED IDs FROM SHARED PREFERENCES ===');
    print('Company ID: $companyId');
    print('Project ID: $projectId');
    print('=== END LOADED IDs ===');
    
    return {
      'companyId': companyId,
      'projectId': projectId,
    };
  }

  // Get static reports from project details
  static Future<List<StaticReport>> getStaticReports() async {
    try {
      final ids = await _getIds();
      final projectId = ids['projectId'];
      
      if (projectId == null || projectId.isEmpty) {
        print('Project ID not found in SharedPreferences');
        return [];
      }
      
      print('Fetching static reports from: ${ApiConfig.baseUrl}/get-project-detail');
      print('Using Project ID: $projectId');
      
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-project-detail'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'projectId': projectId,
        }),
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        List<StaticReport> staticReports = [];

        if (data['professionAssociatedData'] != null) {
          print('Found professionAssociatedData: ${data['professionAssociatedData'].keys}');
          for (final professionKey in data['professionAssociatedData'].keys) {
            final professionData = data['professionAssociatedData'][professionKey];
            if (professionData['staticReportRegistration'] != null) {
              print('Found staticReportRegistration for $professionKey: ${professionData['staticReportRegistration'].length} items');
              for (final report in professionData['staticReportRegistration']) {
                try {
                  if (report is Map<String, dynamic>) {
                    staticReports.add(StaticReport.fromJson(report));
                  } else {
                    print('Skipping invalid report data: $report');
                  }
                } catch (e) {
                  print('Error parsing report: $e');
                  print('Report data: $report');
                }
              }
            }
          }
        } else {
          print('No professionAssociatedData found');
        }

        print('Total static reports loaded: ${staticReports.length}');
        return staticReports;
      } else {
        print('Failed to load static reports: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('Error loading static reports: $e');
      return [];
    }
  }

  // Get static report entries
  static Future<List<StaticReportEntry>> getStaticReportEntries() async {
    try {
      final ids = await _getIds();
      final companyId = ids['companyId'];
      final projectId = ids['projectId'];
      
      if (companyId == null || projectId == null) {
        print('Company ID or Project ID not found in SharedPreferences');
        return [];
      }
      
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-static-report-entries?companyId=$companyId&projectId=$projectId'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => StaticReportEntry.fromJson(json)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Error loading static report entries: $e');
      return [];
    }
  }

  // Get professions
  static Future<List<Map<String, String>>> getProfessions() async {
    try {
      final ids = await _getIds();
      final companyId = ids['companyId'];
      final projectId = ids['projectId'];
      
      if (companyId == null || projectId == null) {
        print('Company ID or Project ID not found in SharedPreferences');
        return [];
      }
      
      print("Fetching professions with Company ID: $companyId, Project ID: $projectId");
 
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-company-professions?companyId=$companyId&projectId=$projectId'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print("Found ${data.length} professions");

        return data.map((profession) => <String, String>{
          'id': (profession['_id'] ?? '').toString(),
          'label': (profession['GroupName'] ?? profession['_id'] ?? '').toString(),
        }).toList();
      } else {
        print('Failed to fetch professions: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('Error fetching professions: $e');
      return [];
    }
  }

  // Get drawings
  static Future<List<Drawing>> getDrawings() async {
    try {
      final ids = await _getIds();
      final companyId = ids['companyId'];
      final projectId = ids['projectId'];
      
      if (companyId == null || projectId == null) {
        print('Company ID or Project ID not found in SharedPreferences');
        return [];
      }
      
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-draws?companyId=$companyId&projectId=$projectId'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => Drawing.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load drawings');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  // Get workers
  static Future<List<User>> getWorkers(String professionId) async {
    try {
      final ids = await _getIds();
      final companyId = ids['companyId'];
      final projectId = ids['projectId'];
      
      if (companyId == null || projectId == null) {
        print('Company ID or Project ID not found in SharedPreferences');
        return [];
      }
      
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/get-filter-users'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'companyId': companyId,
          'projectId': projectId,
          'professionsIds': [professionId],
          'roles': ['Worker'],
        }),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => User.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load workers');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  // Get independent controllers
  static Future<List<User>> getIndependentControllers() async {
    try {
      final ids = await _getIds();
      final companyId = ids['companyId'];
      final projectId = ids['projectId'];
      
      if (companyId == null || projectId == null) {
        print('Company ID or Project ID not found in SharedPreferences');
        return [];
      }
      
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/get-independent-controller?companyId=$companyId&projectId=$projectId'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => User.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load independent controllers');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  // Submit static report
  static Future<Map<String, dynamic>> submitStaticReport({
    required String staticReportId,
    required String comment,
    required Map<String, dynamic> profession,
    required Map<String, dynamic> user,
    required Map<String, dynamic>? independentController,
    required String controlPlan,
    required String date,
    required Map<String, dynamic> drawing,
    required List<PictureObject> mainPictures,
    required Map<int, List<PictureObject>> markPictures,
    required Map<String, File> annotatedImages,
    required Map<String, dynamic> staticReportItem,
  }) async {
    try {
      final ids = await _getIds();
      final projectId = ids['projectId'];
      
      if (projectId == null || projectId.isEmpty) {
        throw Exception('Project ID not found in SharedPreferences');
      }
      
      print('Submitting static report to: ${ApiConfig.baseUrl}/submit-static-report');
      print('Static Report ID: $staticReportId');
      print('Comment: $comment');
      print('Profession: $profession');
      print('User: $user');
      print('Independent Controller: $independentController');
      print('Control Plan: $controlPlan');
      print('Date: $date');
      print('Drawing: $drawing');
      print('Using Project ID: $projectId');
      
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/submit-static-report'),
      );

      // Add form fields - EXACTLY like the working dashboard
      request.fields['projectId'] = projectId;
      request.fields['staticReportId'] = staticReportId;
      request.fields['profession'] = json.encode(profession);
      request.fields['user'] = json.encode(user);
      request.fields['controlPlan'] = json.encode(controlPlan);
      request.fields['comment'] = comment;
      request.fields['date'] = date;
      request.fields['drawing'] = json.encode(drawing);
      request.fields['independentController'] = json.encode(independentController);
      request.fields['staticReportItem'] = json.encode(staticReportItem);
      request.fields['submissionCreatedDate'] = DateTime.now().toIso8601String();

      // Add main pictures - EXACTLY like the working dashboard
      List<String> mainPictureDescriptions = [];
      List<String> mainPictureCreatedDates = [];
      
      for (int i = 0; i < mainPictures.length; i++) {
        final picture = mainPictures[i];
        if (picture.file != null) {
          request.files.add(await http.MultipartFile.fromPath(
            'mainPictures',
            picture.file!.path,
          ));
          mainPictureDescriptions.add(picture.description);
          mainPictureCreatedDates.add(DateTime.now().toIso8601String());
        }
      }
      
      // Send as JSON arrays
      if (mainPictureDescriptions.isNotEmpty) {
        request.fields['mainPictureDescriptions'] = json.encode(mainPictureDescriptions);
        request.fields['mainPictureCreatedDates'] = json.encode(mainPictureCreatedDates);
      }

      // Add mark pictures - EXACTLY like the working dashboard
      List<String> markPictureDescriptions = [];
      List<String> markPictureCreatedDates = [];
      List<String> markNumbers = [];
      
      for (final entry in markPictures.entries) {
        final markNumber = entry.key;
        final pictures = entry.value;
        for (final picture in pictures) {
          if (picture.file != null) {
            request.files.add(await http.MultipartFile.fromPath(
              'markPictures',
              picture.file!.path,
            ));
            markPictureDescriptions.add(picture.description);
            markPictureCreatedDates.add(DateTime.now().toIso8601String());
            markNumbers.add(markNumber.toString());
          }
        }
      }
      
      // Send as JSON arrays
      if (markPictureDescriptions.isNotEmpty) {
        request.fields['markPictureDescriptions'] = json.encode(markPictureDescriptions);
        request.fields['markPictureCreatedDates'] = json.encode(markPictureCreatedDates);
        request.fields['markNumbers'] = json.encode(markNumbers);
      }

      // Add annotated images
      for (final entry in annotatedImages.entries) {
        final name = entry.key;
        final file = entry.value;
        if (await file.exists()) {
          request.files.add(await http.MultipartFile.fromPath(
            'annotatedPdfs',
            file.path,
            filename: name,
          ));
        }
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to submit static report: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  // Check submission status
  static Future<Map<String, dynamic>> checkSubmissionStatus() async {
    try {
      final ids = await _getIds();
      final companyId = ids['companyId'];
      final projectId = ids['projectId'];
      
      if (companyId == null || projectId == null) {
        print('Company ID or Project ID not found in SharedPreferences');
        return {};
      }
      
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/check-static-document-checklist-status'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'companyId': companyId,
          'projectId': projectId,
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to check submission status');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }
} 