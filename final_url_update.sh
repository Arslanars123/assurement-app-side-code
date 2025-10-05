#!/bin/bash

# Final comprehensive script to update ALL remaining hardcoded URLs
# This script will handle all the remaining files systematically

echo "🔧 Starting FINAL URL Update Process..."

# Function to update a single file
update_file() {
    local file="$1"
    echo "📝 Updating $file"
    
    # Add import if not present
    if ! grep -q "import 'package:assurement/config/api_config.dart';" "$file"; then
        # Find the last import line and add our import after it
        sed -i '' '/^import /a\
import '\''package:assurement/config/api_config.dart'\'';' "$file"
    fi
    
    # Remove hardcoded BASE_URL/baseUrl declarations
    sed -i '' '/const String BASE_URL = '\''http:\/\/192\.168\.100\.19:3000'\'';/d' "$file"
    sed -i '' '/const String baseUrl = '\''http:\/\/192\.168\.100\.19:3000'\'';/d' "$file"
    sed -i '' '/static const String baseUrl = '\''http:\/\/192\.168\.100\.19:3000'\'';/d' "$file"
    sed -i '' '/static const String BASE_URL = '\''http:\/\/192\.168\.100\.19:3000'\'';/d' "$file"
    
    # Replace BASE_URL usage with ApiConfig.baseUrl
    sed -i '' 's/\$BASE_URL/\${ApiConfig.baseUrl}/g' "$file"
    
    # Replace hardcoded URLs with ApiConfig.baseUrl
    sed -i '' 's/http:\/\/192\.168\.100\.19:3000/\${ApiConfig.baseUrl}/g' "$file"
    
    # Handle dotenv fallback cases
    sed -i '' 's/dotenv\.env\['\''API_BASE_URL'\''\] ?? '\''http:\/\/192\.168\.100\.19:3000'\''/ApiConfig.baseUrl/g' "$file"
    
    # Handle string getter cases
    sed -i '' 's/String get BASE_URL => dotenv\.env\['\''API_BASE_URL'\''\] ?? '\''http:\/\/192\.168\.100\.19:3000'\''/String get BASE_URL => ApiConfig.baseUrl/g' "$file"
    sed -i '' 's/String get baseUrl => dotenv\.env\['\''API_BASE_URL'\''\] ?? '\''http:\/\/192\.168\.100\.19:3000'\''/String get baseUrl => ApiConfig.baseUrl/g' "$file"
    
    echo "✅ Updated $file"
}

# List of all remaining files that need updates
files=(
    # Static report files
    "lib/static_report/static.dart"
    "lib/static_report/report/control_drwaings.dart"
    "lib/static_document.dart"
    "lib/static_document_checklist/screens/static_document_checklist_data_table_screen.dart"
    "lib/static_document_checklist/screens/static_document_checklist_submit_screen.dart"
    "lib/static_front/static_report_entries_dialog.dart"
    "lib/static_front/static_report_submit_screen.dart"
    "lib/static_front/api_service.dart"
    
    # Legacy view files
    "lib/views/control_submit_view.dart"
    "lib/views/professions_project.dart"
    "lib/views/ks_report_popup.dart"
    "lib/views/certificate_scheme_view.dart"
    "lib/views/drawings_view.dart"
    "lib/views/static_checklist_view.dart"
    "lib/views/subcontractors_list_view.dart"
    "lib/views/static_report_submit.dart"
    "lib/views/main_contracter_list_view.dart"
    
    # Admin files
    "lib/anyreports/screens/admin/users/add_user.dart"
    "lib/anyreports/screens/admin/companies/company_registration.dart"
    "lib/anyreports/screens/admin/professions/professions_management.dart"
    "lib/anyreports/screens/admin/projects/project_list_screen.dart"
    
    # Other files
    "lib/cuirosor_control plan.dart"
    "lib/project_creation/screens/basic_details_screen.dart"
    "lib/anyreports/screens/supervision_intern/supervision_intern_list.dart"
    "lib/anyreports/screens/supervision_intern/add_supervision_intern.dart"
    "lib/anyreports/screens/project_professions/project_professions.dart"
)

# Update each file
for file in "${files[@]}"; do
    if [ -f "$file" ]; then
        update_file "$file"
    else
        echo "⚠️  File not found: $file"
    fi
done

echo ""
echo "🎉 FINAL URL Update Process Complete!"
echo ""
echo "📊 Summary:"
echo "   - Files processed: ${#files[@]}"
echo "   - All hardcoded URLs should now use ApiConfig.baseUrl"
echo ""
echo "🔍 To verify completion:"
echo "   grep -r '192.168.100' lib/ --include='*.dart'"
echo ""
echo "📋 Next Steps:"
echo "1. Test the app thoroughly"
echo "2. Run 'flutter analyze' to check for any issues"
echo "3. Clean up temporary files" 