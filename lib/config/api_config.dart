class ApiConfig {
  // Production server URL
  static const String baseUrl = 'http://16.171.14.93';
  // Remote server URL for file uploads (images are stored there)
  static const String uploadBaseUrl = 'http://16.171.14.93';
  
  // API endpoints
  static const String loginEndpoint = '/users/login';
  static const String healthEndpoint = '/health';
  static const String checkAdminEndpoint = '/check-admin';
  static const String checkProjectManagerEndpoint = '/check-project-manager';
  static const String checkWorkerEndpoint = '/check-worker';
  
  // File upload endpoints
  static const String uploadsPath = '/uploads';
  static const String storeDocumentsEndpoint = '/store-documents';
  
  // Helper methods
  static String getFullUrl(String endpoint) {
    return '${ApiConfig.baseUrl}$endpoint';
  }
  
  static String getUploadUrl(String filename) {
    return '${ApiConfig.uploadBaseUrl}$uploadsPath/$filename';
  }
  
  // Common API endpoints
  static String getUsersEndpoint() => '${ApiConfig.baseUrl}/get-usersbb';
  static String getUserProjectsEndpoint() => '${ApiConfig.baseUrl}/get-user-projects';
  static String getUserDetailEndpoint(String userId) => '${ApiConfig.baseUrl}/get-user-detail/$userId';
  static String getProjectsEndpoint() => '${ApiConfig.baseUrl}/get-projects';
  static String getCompanyProfessionsEndpoint(String companyId, String projectId) => 
      '${ApiConfig.baseUrl}/get-company-professions?companyId=$companyId&projectId=$projectId';
  static String getGlobalProfessionsEndpoint() => '${ApiConfig.baseUrl}/get-global-professions';
  static String updateUserEndpoint() => '${ApiConfig.baseUrl}/updateUser';
  static String storeUserrEndpoint() => '${ApiConfig.baseUrl}/store-user';
  
  // Project Manager verification endpoint
  static String getProjectManagersEndpoint(String companyId, String projectId, String userRole) => 
      '${ApiConfig.baseUrl}/get-project-managers?companyId=$companyId&projectId=$projectId&userRole=${Uri.encodeComponent(userRole)}';
  
  // Get user companies and projects endpoint
  static String getUserCompaniesProjectsEndpoint() => '${ApiConfig.baseUrl}/get-user-companies-projects';
  
  // User verification endpoints
  static String checkUserVerificationStatusEndpoint() => '${ApiConfig.baseUrl}/check-user-verification-status';
  static String setPasswordAfterVerificationEndpoint() => '${ApiConfig.baseUrl}/set-password-after-verification';
  
  // Forgot password endpoints
  static String forgotPasswordRequestEndpoint() => '${ApiConfig.baseUrl}/forgot-password-request';
  static String verifyForgotPasswordCodeEndpoint() => '${ApiConfig.baseUrl}/verify-forgot-password-code';
  static String resetPasswordEndpoint() => '${ApiConfig.baseUrl}/reset-password';
  
  // Document storage endpoint
  static String getStoreDocumentsEndpoint() => '${ApiConfig.baseUrl}$storeDocumentsEndpoint';
  
  // Upload URLs
  static String getUploadFileUrl(String filename) => '${ApiConfig.uploadBaseUrl}/uploads/$filename';
  
  // Health check
  static String getHealthEndpoint() => '${ApiConfig.baseUrl}/health';
  
  // Role determination endpoint
  static String getDetermineUserRolesEndpoint() => '${ApiConfig.baseUrl}/determine-user-roles';
} 