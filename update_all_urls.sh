#!/bin/bash

# Comprehensive script to update ALL hardcoded URLs to use ApiConfig
# Run this script from the assurement directory

echo "🔧 Starting COMPREHENSIVE URL Update Process..."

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
    sed -i '' '/const String baseUrl = '\''http:\/\/192\.168\.100\.19:3000'\'';/d' "$file"
    sed -i '' '/static const String baseUrl = '\''http:\/\/192\.168\.100\.19:3000'\'';/d' "$file"
    sed -i '' '/static const String BASE_URL = '\''http:\/\/192\.168\.100\.19:3000'\'';/d' "$file"
    
    # Replace BASE_URL usage with ApiConfig.baseUrl
    sed -i '' 's/\$BASE_URL/\${ApiConfig.baseUrl}/g' "$file"
    
    # Replace hardcoded URLs with ApiConfig.baseUrl
    sed -i '' 's/http:\/\/192\.168\.100\.19:3000/\${ApiConfig.baseUrl}/g' "$file"
    
    # Handle dotenv fallback cases
    sed -i '' 's/dotenv\.env\['\''API_BASE_URL'\''\] ?? '\''http:\/\/192\.168\.100\.19:3000'\''/ApiConfig.baseUrl/g' "$file"
    
    echo "✅ Updated $file"
}

# Get all Dart files with hardcoded URLs
echo "🔍 Finding all files with hardcoded URLs..."

# Find all Dart files containing the IP address
files_with_urls=$(grep -l "192.168.100" lib/ --include="*.dart" 2>/dev/null)

# Convert to array
file_array=($files_with_urls)

echo "📋 Found ${#file_array[@]} files to update"

# Update each file
for file in "${file_array[@]}"; do
    if [ -f "$file" ]; then
        update_file "$file"
    else
        echo "⚠️  File not found: $file"
    fi
done

echo ""
echo "🎉 COMPREHENSIVE URL Update Process Complete!"
echo ""
echo "📊 Summary:"
echo "   - Files processed: ${#file_array[@]}"
echo "   - All hardcoded URLs should now use ApiConfig.baseUrl"
echo ""
echo "📋 Next Steps:"
echo "1. Review the updated files for any manual fixes needed"
echo "2. Test the app to ensure all API calls work correctly"
echo "3. Run 'flutter analyze' to check for any remaining issues"
echo ""
echo "🔍 To verify no hardcoded URLs remain:"
echo "   grep -r '192.168.100' lib/ --include='*.dart'"
echo ""
echo "🧹 To clean up temporary files:"
echo "   rm update_urls.sh update_all_urls.sh UPDATE_ALL_URLS.md URL_UPDATE_SUMMARY.md" 