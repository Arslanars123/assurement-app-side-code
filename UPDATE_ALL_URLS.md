# Complete URL Update Guide

## Files That Need Immediate Updates

### 1. High Priority Screens (Most Used)
- ✅ `lib/anyreports/screens/checklist/checklist.dart` - UPDATED
- ✅ `lib/anyreports/screens/documents/add_document.dart` - UPDATED  
- 🔄 `lib/anyreports/screens/address_notes/add_address_note_screen.dart` - PARTIALLY UPDATED
- ⏳ `lib/anyreports/screens/address_notes/address_notes_screen.dart`
- ⏳ `lib/anyreports/screens/agreements/agreements_screen.dart`
- ⏳ `lib/anyreports/screens/agreements/add_agreement_screen.dart`
- ⏳ `lib/anyreports/screens/deviations/deviations_list_screen.dart`
- ⏳ `lib/anyreports/screens/deviations/add_deviation_quality.dart`

### 2. Admin Screens
- ⏳ `lib/anyreports/screens/admin/users/users_management.dart`
- ⏳ `lib/anyreports/screens/admin/users/add_user.dart`
- ⏳ `lib/anyreports/screens/admin/companies/company_registration.dart`
- ⏳ `lib/anyreports/screens/admin/professions/professions_management.dart`
- ⏳ `lib/anyreports/screens/admin/projects/project_list_screen.dart`

### 3. Views (Legacy Files)
- ⏳ `lib/views/control_tasks_view.dart`
- ⏳ `lib/views/subcontractors_list_view.dart`
- ⏳ `lib/views/certificate_scheme_view.dart`
- ⏳ `lib/views/drawings_view.dart`
- ⏳ `lib/views/control_submit_view.dart`

### 4. Static Report Files
- ⏳ `lib/static_report/static.dart`
- ⏳ `lib/static_report/report/control_drwaings.dart`
- ⏳ `lib/static_document_checklist/screens/static_document_checklist_data_table_screen.dart`

## Quick Update Pattern

For each file, follow this pattern:

### Step 1: Add Import
```dart
import 'package:assurement/config/api_config.dart';
```

### Step 2: Remove Hardcoded BASE_URL
```dart
// Remove this line:
const String BASE_URL = 'http://192.168.100.37:3000';
```

### Step 3: Replace All URL References
```dart
// Replace:
'$BASE_URL/endpoint'
// With:
'${ApiConfig.baseUrl}/endpoint'

// Replace:
Uri.parse('$BASE_URL/endpoint')
// With:
Uri.parse('${ApiConfig.baseUrl}/endpoint')
```

### Step 4: For Upload URLs
```dart
// Replace:
'http://192.168.100.37:3000/uploads/filename'
// With:
'${ApiConfig.baseUrl}/uploads/filename'
```

## Automated Update Commands

You can use these commands to quickly update multiple files:

### Find all files with hardcoded URLs:
```bash
grep -r "192.168.100" lib/ --include="*.dart"
```

### Find all BASE_URL declarations:
```bash
grep -r "const String BASE_URL" lib/ --include="*.dart"
```

## Files Already Updated ✅
1. `lib/config/api_config.dart` - Enhanced with helper methods
2. `lib/anyreports/screens/project/projects_list.dart` - Uses ApiConfig.baseUrl
3. `lib/services/user_service.dart` - Uses ApiConfig.getUserDetailEndpoint()
4. `lib/anyreports/providers/data_provider.dart` - Uses ApiConfig.baseUrl
5. `lib/anyreports/screens/checklist/checklist.dart` - Uses ApiConfig.baseUrl
6. `lib/anyreports/screens/documents/add_document.dart` - Uses ApiConfig.baseUrl

## Next Steps
1. Update the remaining high-priority screens
2. Update admin screens
3. Update legacy view files
4. Update static report files
5. Test all functionality after updates

## Benefits After Update
- ✅ Single source of truth for all URLs
- ✅ Easy IP address changes
- ✅ Consistent URL management
- ✅ Better maintainability
- ✅ Reduced errors from mismatched URLs 