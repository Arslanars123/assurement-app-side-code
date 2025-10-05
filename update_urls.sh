#!/bin/bash

# Script to update all hardcoded URLs to use ApiConfig
# Run this script from the assurement directory

echo "🔧 Starting URL Update Process..."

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
    
    # Remove hardcoded BASE_URL declaration
    sed -i '' '/const String BASE_URL = '\''http:\/\/192\.168\.100\.19:3000'\'';/d' "$file"
    
    # Replace BASE_URL usage with ApiConfig.baseUrl
    sed -i '' 's/\$BASE_URL/\${ApiConfig.baseUrl}/g' "$file"
    
    # Replace hardcoded URLs with ApiConfig.baseUrl
    sed -i '' 's/http:\/\/192\.168\.100\.19:3000/\${ApiConfig.baseUrl}/g' "$file"
    
    echo "✅ Updated $file"
}

# List of high priority files to update
files=(
    "lib/anyreports/screens/address_notes/address_notes_screen.dart"
    "lib/anyreports/screens/agreements/agreements_screen.dart"
    "lib/anyreports/screens/agreements/add_agreement_screen.dart"
    "lib/anyreports/screens/deviations/deviations_list_screen.dart"
    "lib/anyreports/screens/deviations/add_deviation_quality.dart"
    "lib/anyreports/screens/safety_mentions/add_safety_mention_screen.dart"
    "lib/anyreports/screens/certificate_scheme/project_certificate_schemes_screen.dart"
    "lib/anyreports/screens/certificate_scheme/add_certificate_scheme.dart"
    "lib/anyreports/screens/documents/project_documents_screen.dart"
    "lib/anyreports/screens/static_control_plan/static_control_plan_data_table_screen.dart"
    "lib/anyreports/screens/static_control_plan/add_static_control_plan_screen.dart"
    "lib/anyreports/screens/project_actors/project_actors_screen.dart"
    "lib/anyreports/screens/project_actors/add_user_to_project_screen.dart"
    "lib/anyreports/screens/special_control/add_special_control.dart"
    "lib/anyreports/screens/special_control/special_control_list.dart"
    "lib/anyreports/screens/technical_requests/add_technical_request_screen.dart"
    "lib/anyreports/screens/drawings/project_drawings_screen.dart"
    "lib/anyreports/screens/drawings/add_drawing.dart"
    "lib/anyreports/screens/name_signature/add_name_signature.dart"
    "lib/anyreports/screens/name_signature/name_signature_list.dart"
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
echo "🎉 URL Update Process Complete!"
echo ""
echo "📋 Next Steps:"
echo "1. Review the updated files for any manual fixes needed"
echo "2. Test the app to ensure all API calls work correctly"
echo "3. Update any remaining files using the pattern in UPDATE_ALL_URLS.md"
echo ""
echo "🔍 To find remaining hardcoded URLs:"
echo "   grep -r '192.168.100' lib/ --include='*.dart'" 