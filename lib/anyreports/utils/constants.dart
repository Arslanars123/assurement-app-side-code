import 'package:flutter/material.dart';
import 'package:assurement/config/api_config.dart';

class AppColors {
  static const Color primary = Color(0xFF1976D2);
  static const Color secondary = Color(0xFF424242);
  static const Color background = Color(0xFFF5F5F5);
  static const Color surface = Colors.white;
  static const Color error = Color(0xFFD32F2F);
  static const Color success = Color(0xFF388E3C);
  static const Color warning = Color(0xFFF57C00);
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
}

class ApiConstants {
  static String get baseUrl => ApiConfig.baseUrl;
  static const String apiVersion = '/api/v1';
  
  // Endpoints
  static const String addressNotes = '/address-notes';
  static const String agreements = '/agreements';
  static const String technicalRequests = '/technical-requests';
  static const String safetyMentions = '/safety-mentions';
  static const String professions = '/professions';
  static const String buildingParts = '/building-parts';
  static const String workers = '/workers';
  static const String projectManagers = '/project-managers';
  static const String drawings = '/drawings';
}

class AppConstants {
  static const String appName = 'AnyReports';
  static const String appVersion = '1.0.0';
  
  // Navigation
  static const String homeRoute = '/';
  static const String addressNotesRoute = '/address-notes';
  static const String agreementsRoute = '/agreements';
  static const String technicalRequestsRoute = '/technical-requests';
  static const String safetyMentionsRoute = '/safety-mentions';
} 