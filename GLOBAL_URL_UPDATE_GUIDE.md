# Global URL Update Guide

## Overview
This guide helps you update all hardcoded URLs in your Flutter app to use the global `ApiConfig.baseUrl` instead of declaring base URLs in each screen.

## Files Already Updated ✅
1. `lib/config/api_config.dart` - Enhanced with helper methods
2. `lib/anyreports/screens/project/projects_list.dart` - Now uses `ApiConfig.baseUrl`
3. `lib/services/user_service.dart` - Now uses `ApiConfig.getUserDetailEndpoint()`
4. `lib/anyreports/providers/data_provider.dart` - Now uses `ApiConfig.baseUrl`

## Files That Need Updating 🔄

### High Priority Files (Most Used)
1. `lib/anyreports/screens/checklist/checklist.dart`
2. `lib/anyreports/screens/documents/add_document.dart`
3. `lib/anyreports/screens/address_notes/add_address_note_screen.dart`
4. `lib/anyreports/screens/agreements/add_agreement_screen.dart`
5. `lib/anyreports/screens/deviations/add_deviation_quality.dart`

### Medium Priority Files
1. `lib/views/control_tasks_view.dart`
2. `lib/views/certificate_scheme_view.dart`
3. `lib/views/subcontractors_list_view.dart`
4. `lib/views/drawings_view.dart`
5. `lib/views/static_checklist_view.dart`

### Low Priority Files
1. `lib/static_front/api_service.dart`
2. `lib/static_report/static.dart`
3. `lib/project_creation/screens/basic_details_screen.dart`

## How to Update Each File

### Step 1: Add Import
Add this import at the top of each file:
```dart
import 'package:assurement/config/api_config.dart';
```

### Step 2: Replace Hardcoded URLs

#### For simple base URL replacements:
```dart
// OLD
const String BASE_URL = 'http://192.168.100.37:3000';

// NEW
String get BASE_URL => ApiConfig.baseUrl;
```

#### For API endpoints:
```dart
// OLD
Uri.parse('http://192.168.100.37:3000/get-user-projects')

// NEW
Uri.parse(ApiConfig.getUserProjectsEndpoint())
```

#### For upload URLs:
```dart
// OLD
'http://192.168.100.37:3000/uploads/${filename}'

// NEW
ApiConfig.getUploadFileUrl(filename)
```

### Step 3: Update Helper Methods in ApiConfig

If you find new endpoints that aren't in `ApiConfig`, add them:

```dart
// Add to lib/config/api_config.dart
static String getNotesEndpoint(String companyId, String projectId) => 
    '$baseUrl/get-notes?companyId=$companyId&projectId=$projectId';

static String getAgreementsEndpoint(String companyId, String projectId) => 
    '$baseUrl/get-news?companyId=$companyId&projectId=$projectId';
```

## Quick Update Commands

### For files with simple BASE_URL constants:
```bash
# Find all files with hardcoded URLs
find . -name "*.dart" -exec grep -l "192.168.100.19:3000" {} \;

# Replace pattern
sed -i '' 's/const String BASE_URL = '\''http:\/\/192.168.100.19:3000'\'';/String get BASE_URL => ApiConfig.baseUrl;/g' filename.dart
```

### For files with dotenv fallbacks:
```dart
// OLD
String get BASE_URL => dotenv.env['API_BASE_URL'] ?? 'http://192.168.100.37:3000';

// NEW
String get BASE_URL => ApiConfig.baseUrl;
```

## Benefits of This Approach

1. **Single Source of Truth**: All URLs are managed in one place
2. **Easy Maintenance**: Change IP address once, updates everywhere
3. **Consistency**: All screens use the same base URL
4. **Type Safety**: Helper methods provide better IDE support
5. **Centralized Configuration**: Easy to switch between environments

## Testing

After updating each file:
1. Run `flutter analyze` to check for errors
2. Test the specific functionality in that screen
3. Verify API calls work correctly

## Environment Variables

If you want to keep environment variable support, you can modify `ApiConfig`:

```dart
class ApiConfig {
  static String get baseUrl => 
      dotenv.env['API_BASE_URL'] ?? 'http://192.168.100.37:3000';
  
  // ... rest of the methods
}
```

This way you can still use environment variables but have a fallback to the hardcoded URL. 