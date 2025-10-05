# API Null Handling Example for Static Report Submission

## Backend API Endpoint Example (Node.js/Express)

```javascript
// POST /submit-static-report
app.post('/submit-static-report', upload.fields([
  { name: 'mainPictures', maxCount: 10 },
  { name: 'markPictures', maxCount: 10 },
  { name: 'annotatedPdfs', maxCount: 10 },
  { name: 'annotatedPdfImages', maxCount: 10 }
]), async (req, res) => {
  try {
    // Extract form fields with null handling
    const {
      projectId,
      staticReportId,
      companyId,
      profession,
      selectedWorkers,
      controlPlan,
      comment,
      date,
      drawing,
      independentController,
      staticReportItem,
      submissionCreatedDate
    } = req.body;

    // Handle null values properly - fields are either present or not present
    const formData = {
      projectId: projectId || null,
      staticReportId: staticReportId || null,
      companyId: companyId || null,
      profession: profession ? JSON.parse(profession) : null,
      selectedWorkers: selectedWorkers ? JSON.parse(selectedWorkers) : null,
      controlPlan: controlPlan || null,
      comment: comment || null,
      date: date || null,
      drawing: drawing ? JSON.parse(drawing) : null,
      independentController: independentController ? JSON.parse(independentController) : null,
      staticReportItem: staticReportItem ? JSON.parse(staticReportItem) : null,
      submissionCreatedDate: submissionCreatedDate || new Date().toISOString(),
      
      // Handle file uploads
      mainPictures: req.files['mainPictures'] || [],
      markPictures: req.files['markPictures'] || [],
      annotatedPdfs: req.files['annotatedPdfs'] || [],
      annotatedPdfImages: req.files['annotatedPdfImages'] || []
    };

    // Validate required fields
    const requiredFields = ['projectId', 'staticReportId', 'companyId', 'profession', 'controlPlan', 'comment', 'date', 'drawing'];
    const missingFields = requiredFields.filter(field => !formData[field]);
    
    if (missingFields.length > 0) {
      return res.status(400).json({
        error: 'Missing required fields',
        missingFields: missingFields
      });
    }

    // Optional fields can be null
    const optionalFields = {
      selectedWorkers: formData.selectedWorkers,
      independentController: formData.independentController,
      staticReportItem: formData.staticReportItem
    };

    // Create the static report submission
    const submission = {
      projectId: formData.projectId,
      staticReportId: formData.staticReportId,
      companyId: formData.companyId,
      profession: formData.profession,
      selectedWorkers: formData.selectedWorkers, // Can be null
      controlPlan: formData.controlPlan,
      comment: formData.comment,
      date: formData.date,
      drawing: formData.drawing,
      independentController: formData.independentController, // Can be null
      staticReportItem: formData.staticReportItem, // Can be null
      submissionCreatedDate: formData.submissionCreatedDate,
      
      // File information
      mainPictures: formData.mainPictures.map(file => ({
        filename: file.filename,
        path: file.path,
        size: file.size
      })),
      markPictures: formData.markPictures.map(file => ({
        filename: file.filename,
        path: file.path,
        size: file.size
      })),
      annotatedPdfs: formData.annotatedPdfs.map(file => ({
        filename: file.filename,
        path: file.path,
        size: file.size
      })),
      annotatedPdfImages: formData.annotatedPdfImages.map(file => ({
        filename: file.filename,
        path: file.path,
        size: file.size
      }))
    };

    // Save to database
    const result = await db.collection('staticReportSubmissions').insertOne(submission);

    res.status(200).json({
      success: true,
      message: 'Static report submitted successfully',
      submissionId: result.insertedId,
      submittedData: {
        ...submission,
        // Don't include file paths in response for security
        mainPictures: submission.mainPictures.map(f => ({ filename: f.filename, size: f.size })),
        markPictures: submission.markPictures.map(f => ({ filename: f.filename, size: f.size })),
        annotatedPdfs: submission.annotatedPdfs.map(f => ({ filename: f.filename, size: f.size })),
        annotatedPdfImages: submission.annotatedPdfImages.map(f => ({ filename: f.filename, size: f.size }))
      }
    });

  } catch (error) {
    console.error('Error submitting static report:', error);
    res.status(500).json({
      error: 'Failed to submit static report',
      details: error.message
    });
  }
});
```

## MongoDB Schema Example

```javascript
// Static Report Submission Schema
const staticReportSubmissionSchema = {
  projectId: { type: String, required: true },
  staticReportId: { type: String, required: true },
  companyId: { type: String, required: true },
  profession: { type: Object, required: true },
  selectedWorkers: { type: Array, required: false }, // Can be null/empty
  controlPlan: { type: String, required: true },
  comment: { type: String, required: true },
  date: { type: String, required: true },
  drawing: { type: Object, required: true },
  independentController: { type: Object, required: false }, // Can be null
  staticReportItem: { type: Object, required: false }, // Can be null
  submissionCreatedDate: { type: Date, required: true },
  
  // File information
  mainPictures: [{ 
    filename: String,
    path: String,
    size: Number,
    description: String,
    createdDate: Date
  }],
  markPictures: [{
    filename: String,
    path: String,
    size: Number,
    description: String,
    createdDate: Date,
    markNumber: Number
  }],
  annotatedPdfs: [{
    filename: String,
    path: String,
    size: Number
  }],
  annotatedPdfImages: [{
    filename: String,
    path: String,
    size: Number
  }],
  
  // Metadata
  createdAt: { type: Date, default: Date.now },
  updatedAt: { type: Date, default: Date.now }
};
```

## Key Points for Null Handling:

1. **Frontend sends actual null values** - optional fields are simply not included in the request
2. **Backend checks if field exists** - if field is not present, it's treated as null
3. **Required fields** are validated (projectId, staticReportId, etc.)
4. **Optional fields** can be null (selectedWorkers, independentController, staticReportItem)
5. **File uploads** are handled separately and can be empty arrays
6. **JSON parsing** is done safely with existence checks

## Testing Null Values:

```javascript
// Test cases for null handling
const testCases = [
  {
    name: 'Complete submission with all fields',
    data: { /* all fields populated */ }
  },
  {
    name: 'Independent Controller submission (no workers)',
    data: {
      selectedWorkers: 'null',
      independentController: 'null', // Will be auto-filled with user data
      // ... other required fields
    }
  },
  {
    name: 'Worker submission (no independent controller)',
    data: {
      selectedWorkers: '[{"_id": "123", "name": "John"}]',
      independentController: 'null',
      // ... other required fields
    }
  },
  {
    name: 'Minimal submission (no optional fields)',
    data: {
      selectedWorkers: 'null',
      independentController: 'null',
      staticReportItem: 'null',
      // ... only required fields
    }
  }
];
```

This approach ensures that your API can handle both complete submissions and partial submissions with null values for optional fields. 