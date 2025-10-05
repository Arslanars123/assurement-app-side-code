# Static Reports Flutter Module

This module provides a complete Flutter implementation for Static Reports functionality, including data table display and submission forms.

## Features

### ✅ Static Reports Data Table
- **Display all static reports** from the project
- **Search functionality** by DS Group ID, Subject, or Control Of
- **Profession filtering** to show reports by specific professions
- **Status indicators** showing Submitted, Approved, or Not Submitted
- **View details** modal for each report
- **Submit button** for unsubmitted reports
- **Real-time status updates** from backend

### ✅ Static Report Submit Form
- **Complete form** with all required fields
- **Profession selection** with automatic worker loading
- **Worker selection** (only workers, no project managers)
- **Independent controller selection**
- **Control plan options** dropdown
- **Date picker** for submission date
- **Drawing selection** with PDF viewing
- **Separate pictures field** for general submission pictures
- **PDF marking functionality** with multiple pictures per mark
- **Picture descriptions** for each uploaded image
- **Form validation** and error handling

### ✅ PDF Marking System
- **Interactive PDF viewer** with marking capability
- **Multiple marks** on single PDF
- **Picture upload** for each mark
- **Individual descriptions** for mark pictures
- **Visual indicators** (green for marks with pictures, red for empty marks)
- **Mark details dialog** for managing pictures and descriptions

## File Structure

```
static_front/
├── models.dart                    # Data models (StaticReport, StaticReportEntry, etc.)
├── api_service.dart              # API service for backend communication
├── pdf_marking_widget.dart       # PDF marking and annotation widget
├── static_reports_screen.dart    # Main data table screen
├── static_report_submit_screen.dart # Submit form screen
├── main.dart                     # Entry point and integration widget
└── README.md                     # This documentation
```

## Integration

### 1. Add to Main App
```dart
import 'static_front/static_reports_screen.dart';

// In your main app navigation
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => StaticReportsScreen(),
  ),
);
```

### 2. Required Dependencies
Add these to your `pubspec.yaml`:
```yaml
dependencies:
  flutter:
    sdk: flutter
  http: ^1.1.0
  file_picker: ^6.1.1
  path_provider: ^2.1.1
  syncfusion_flutter_pdfviewer: ^23.2.7
```

### 3. Backend Configuration
The module expects these backend endpoints:
- `GET /get-project-detail` - Get static reports
- `GET /get-static-report-entries` - Get submitted entries
- `GET /get-company-professions` - Get professions
- `GET /get-draws` - Get drawings
- `POST /get-filter-users` - Get workers
- `GET /get-independent-controller` - Get independent controllers
- `POST /submit-static-report` - Submit static report
- `POST /check-static-document-checklist-status` - Check submission status

## Usage Examples

### Display Static Reports Table
```dart
class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: StaticReportsScreen(),
    );
  }
}
```

### Navigate to Submit Form
```dart
// From the data table, when a report is selected
void _submitReport(StaticReport report) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => StaticReportSubmitScreen(
        staticReport: report,
      ),
    ),
  );
}
```

### Use PDF Marking Widget
```dart
PDFMarkingWidget(
  pdfUrl: '   192.168.0.102:3000/uploads/file.pdf',
  fileName: 'document.pdf',
  onSave: (File annotatedImage, int markersCount, Map<String, dynamic> markData) {
    // Handle the marked PDF and data
    print('Marked PDF saved with $markersCount markers');
  },
  onClose: () {
    // Handle close action
  },
)
```

## Data Models

### StaticReport
Represents a static report item with all its properties:
- `id`, `dsGroupId`, `subjectMatterId`, `itemId`
- `controlOf`, `subject`, `constructionPart`, `basis`
- `controlMethod`, `extent`, `acceptanceCriteria`
- `time`, `selfControl`, `independentInspection`, `thirdPartyInspection`
- `comment`, `controlPlan`, `isSubmitted`, etc.

### StaticReportEntry
Represents a submitted static report entry:
- `projectId`, `staticReportId`, `professionId`
- `user`, `independentController`, `controlPlan`
- `comment`, `date`, `drawing`
- `mainPictures`, `markPictures`, `annotatedPdfs`
- `isSubmitted`, `createdAt`, `updatedAt`, etc.

### PictureObject
Represents an uploaded picture with metadata:
- `file`, `existingFilename`, `description`
- `createdDate`, `markNumber`

## API Service

The `StaticReportApiService` class provides all necessary methods:
- `getStaticReports()` - Fetch all static reports
- `getStaticReportEntries()` - Fetch submitted entries
- `getProfessions()` - Fetch available professions
- `getDrawings()` - Fetch project drawings
- `getWorkers(professionId)` - Fetch workers for profession
- `getIndependentControllers()` - Fetch independent controllers
- `submitStaticReport(...)` - Submit a static report
- `checkSubmissionStatus()` - Check submission status

## Configuration

### Backend URL
Update the base URL in `api_service.dart`:
```dart
static const String baseUrl = '   192.168.0.102:3000';
```

### Project and Company IDs
Update the IDs in `api_service.dart`:
```dart
static const String companyId = '6818f8963183bce6ec70c141';
static const String projectId = '6818f8ac3183bce6ec70c142';
```

## Features in Detail

### 1. Data Table Features
- **Responsive design** with horizontal scrolling
- **Real-time filtering** by search and profession
- **Status badges** with color coding
- **Action buttons** for view and submit
- **Auto-refresh** capability

### 2. Submit Form Features
- **Multi-step form** with validation
- **Dynamic dropdowns** that update based on selections
- **File upload** with preview and descriptions
- **PDF marking** with interactive annotation
- **Progress indicators** during submission

### 3. PDF Marking Features
- **Touch-based marking** on PDF documents
- **Multiple pictures** per mark with descriptions
- **Visual feedback** for mark status
- **Mark management** with add/remove pictures
- **Export functionality** for marked PDFs

## Error Handling

The module includes comprehensive error handling:
- **Network errors** with user-friendly messages
- **Validation errors** with form field highlighting
- **File upload errors** with retry options
- **PDF loading errors** with fallback options

## Performance Optimizations

- **Parallel data loading** for faster initialization
- **Lazy loading** of images and PDFs
- **Efficient state management** with minimal rebuilds
- **Memory management** for file uploads

## Testing

To test the module:
1. Ensure backend server is running on `localhost:3000`
2. Verify all required endpoints are available
3. Test with sample data in the database
4. Verify file uploads work correctly
5. Test PDF marking functionality

## Troubleshooting

### Common Issues
1. **PDF not loading**: Check backend URL and file permissions
2. **File upload fails**: Verify backend accepts multipart requests
3. **API errors**: Check network connectivity and endpoint availability
4. **State not updating**: Ensure proper setState() calls

### Debug Mode
Enable debug logging by adding print statements in API service methods to track API calls and responses. 