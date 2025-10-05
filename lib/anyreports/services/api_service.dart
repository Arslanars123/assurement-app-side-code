import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../config/api_config.dart';

class ApiService {
  static String get baseUrl => ApiConfig.baseUrl;
 
  // Generic HTTP methods
  static Future<Map<String, dynamic>> get(String endpoint) async {
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}$endpoint'));
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to fetch data: $e');
    }
  }

  static Future<Map<String, dynamic>> post(String endpoint, Map<String, dynamic> data) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}$endpoint'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(data),
      );
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to post data: $e');
    }
  }

  static Future<Map<String, dynamic>> postMultipart(String endpoint, Map<String, String> fields, List<http.MultipartFile> files) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse('${ApiConfig.baseUrl}$endpoint'));
      
      // Add fields
      request.fields.addAll(fields);
      
      // Add files
      request.files.addAll(files);
      
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to upload data: $e');
    }
  }

  static Future<Map<String, dynamic>> put(String endpoint, Map<String, dynamic> data) async {
    try {
      final response = await http.put(
        Uri.parse('${ApiConfig.baseUrl}$endpoint'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(data),
      );
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to update data: $e');
    }
  }

  static Future<Map<String, dynamic>> delete(String endpoint) async {
    try {
      final response = await http.delete(Uri.parse('${ApiConfig.baseUrl}$endpoint'));
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to delete data: $e');
    }
  }

  static Map<String, dynamic> _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json.decode(response.body);
    } else {
      throw Exception('HTTP ${response.statusCode}: ${response.body}');
    }
  }

  static dynamic _handleListResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json.decode(response.body);
    } else {
      throw Exception('HTTP ${response.statusCode}: ${response.body}');
    }
  }

  // Address Notes API
  static Future<List<Map<String, dynamic>>> getAddressNotes(String companyId, String projectId) async {
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-notes?companyId=$companyId&projectId=$projectId'));
      final data = _handleListResponse(response);
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }
      return [];
    } catch (e) {
      throw Exception('Failed to fetch data: $e');
    }
  }

  static Future<Map<String, dynamic>> createAddressNote(Map<String, dynamic> data) async {
    return await post('/store-note', data);
  }

  static Future<Map<String, dynamic>> updateAddressNote(String id, Map<String, dynamic> data) async {
    return await put('/update-note/$id', data);
  }

  static Future<void> deleteAddressNote(String id) async {
    await post('/delete-note/$id', {});
  }

  // Agreements API
  static Future<List<Map<String, dynamic>>> getAgreements(String companyId, String projectId) async {
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-news?companyId=$companyId&projectId=$projectId'));
      final data = _handleListResponse(response);
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }
      return [];
    } catch (e) {
      throw Exception('Failed to fetch data: $e');
    }
  }

  static Future<Map<String, dynamic>> createAgreement(Map<String, dynamic> data) async {
    return await post('/store-new', data);
  }

  static Future<Map<String, dynamic>> updateAgreement(String id, Map<String, dynamic> data) async {
    return await put('/update-news/$id', data);
  }

  static Future<void> deleteAgreement(String id) async {
    await post('/delete-new/$id', {});
  }

  // Technical Requests API
  static Future<List<Map<String, dynamic>>> getTechnicalRequests(String companyId, String projectId) async {
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-requests?companyId=$companyId&projectId=$projectId'));
      final data = _handleListResponse(response);
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }
      return [];
    } catch (e) {
      throw Exception('Failed to fetch data: $e');
    }
  }

  static Future<Map<String, dynamic>> createTechnicalRequest(Map<String, dynamic> data) async {
    return await post('/store-request', data);
  }

  static Future<Map<String, dynamic>> updateTechnicalRequest(String id, Map<String, dynamic> data) async {
    return await put('/update-request/$id', data);
  }

  static Future<void> deleteTechnicalRequest(String id) async {
    await post('/delete-request/$id', {});
  }

  // Safety Mentions API
  static Future<List<Map<String, dynamic>>> getSafetyMentions(String companyId, String projectId) async {
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/get-mentions?companyId=$companyId&projectId=$projectId'));
      final data = _handleListResponse(response);
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }
      return [];
    } catch (e) {
      throw Exception('Failed to fetch data: $e');
    }
  }

  static Future<Map<String, dynamic>> createSafetyMention(Map<String, dynamic> data) async {
    return await post('/store-mention', data);
  }

  static Future<Map<String, dynamic>> updateSafetyMention(String id, Map<String, dynamic> data) async {
    return await put('/update-mention/$id', data);
  }

  static Future<void> deleteSafetyMention(String id) async {
    await post('/delete-mention/$id', {});
  }

  // Deviations API
  static Future<List<Map<String, dynamic>>> getDeviations({String? type}) async {
    try {
      String endpoint = '${ApiConfig.baseUrl}/get-deviations';
      if (type != null) {
        endpoint += '?type=$type';
      }
      final response = await http.get(Uri.parse(endpoint));
      final data = _handleListResponse(response);
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }
      return [];
    } catch (e) {
      throw Exception('Failed to fetch deviations: $e');
    }
  }

  static Future<Map<String, dynamic>> createDeviation(Map<String, dynamic> data) async {
    return await post('/store-deviation', data);
  }

  static Future<Map<String, dynamic>> updateDeviation(String id, Map<String, dynamic> data) async {
    return await put('/update-deviation/$id', data);
  }

  static Future<void> deleteDeviation(String id) async {
    await post('/delete-deviation/$id', {});
  }

  // Common API endpoints
  static Future<List<Map<String, dynamic>>> getProfessions() async {
    final response = await get('/get-company-professions?companyId=1&projectId=1');
    return List<Map<String, dynamic>>.from(response as List);
  }

  static Future<List<Map<String, dynamic>>> getBuildingParts(String subjectMatterId) async {
    final response = await get('/get-parts?SubjectMatterId=$subjectMatterId');
    return List<Map<String, dynamic>>.from(response as List);
  }

  static Future<List<Map<String, dynamic>>> getWorkers(Map<String, dynamic> payload) async {
    final response = await post('/get-filter-users', payload);
    return List<Map<String, dynamic>>.from(response as List);
  }

  static Future<List<Map<String, dynamic>>> getProjectManagers() async {
    final response = await get('/get-project-managers?companyId=1&projectId=1');
    return List<Map<String, dynamic>>.from(response as List);
  }

  static Future<List<Map<String, dynamic>>> getDrawings() async {
    final response = await get('/get-drawings?companyId=1&projectId=1');
    return List<Map<String, dynamic>>.from(response as List);
  }
} 