import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'permission_handler.dart';

class EnhancedFilePicker {
  static final ImagePicker _imagePicker = ImagePicker();

  /// Show file picker dialog with permission handling
  static Future<List<File>?> showFilePickerDialog(
    BuildContext context, {
    required String title,
    required List<FileType> allowedTypes,
    bool allowMultiple = false,
    String? description,
  }) async {
    // Check if context is still valid
    if (!context.mounted) {
      print('Context is not mounted, cannot show file picker dialog');
      return null;
    }
    
    return await showModalBottomSheet<List<File>?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              
              // Header
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Icon(
                      _getIconForTypes(allowedTypes),
                      color: const Color(0xFF001F54),
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: GoogleFonts.lato(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF001F54),
                            ),
                          ),
                          if (description != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              description,
                              style: GoogleFonts.lato(
                                fontSize: 14,
                                color: const Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                      color: const Color(0xFF6B7280),
                    ),
                  ],
                ),
              ),
              
              // Options
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    // Gallery option
                    if (allowedTypes.contains(FileType.image))
                      _buildOptionTile(
                        context,
                        icon: Icons.photo_library,
                        title: 'Photo Library',
                        subtitle: 'Select from your photo gallery',
                        onTap: () async {
                          if (context.mounted) {
                            Navigator.of(context).pop();
                            final files = await _pickFromGallery(context, allowMultiple);
                            if (context.mounted && files != null && files.isNotEmpty) {
                              Navigator.of(context).pop(files);
                            }
                          }
                        },
                      ),
                    
                    // Camera option
                    if (allowedTypes.contains(FileType.image))
                      _buildOptionTile(
                        context,
                        icon: Icons.camera_alt,
                        title: 'Camera',
                        subtitle: 'Take a new photo',
                        onTap: () async {
                          if (context.mounted) {
                            Navigator.of(context).pop();
                            final files = await _pickFromCamera(context);
                            if (context.mounted && files != null && files.isNotEmpty) {
                              Navigator.of(context).pop(files);
                            }
                          }
                        },
                      ),
                    
                    // File picker option
                    _buildOptionTile(
                      context,
                      icon: Icons.folder_open,
                      title: 'Browse Files',
                      subtitle: 'Select files from your device',
                                              onTap: () async {
                          if (context.mounted) {
                            Navigator.of(context).pop();
                            final files = await _pickFiles(context, allowedTypes, allowMultiple);
                            if (context.mounted && files != null && files.isNotEmpty) {
                              Navigator.of(context).pop(files);
                            }
                          }
                        },
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  /// Build option tile
  static Widget _buildOptionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF001F54).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: const Color(0xFF001F54),
            size: 20,
          ),
        ),
        title: Text(
          title,
          style: GoogleFonts.lato(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F2937),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: GoogleFonts.lato(
            fontSize: 14,
            color: const Color(0xFF6B7280),
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          color: Color(0xFF6B7280),
          size: 16,
        ),
        onTap: onTap,
      ),
    );
  }

  /// Pick from gallery with permission handling
  static Future<List<File>?> _pickFromGallery(BuildContext context, bool allowMultiple) async {
    if (!context.mounted) {
      print('Context is not mounted in _pickFromGallery');
      return null;
    }
    
    bool hasPermission = await PermissionHandler.requestPhotoLibraryPermission(context);
    if (!hasPermission) {
      PermissionHandler.showPermissionDeniedSnackBar(context, 'Photo library');
      return null;
    }

    try {
      if (allowMultiple) {
        final List<XFile> images = await _imagePicker.pickMultiImage(
          imageQuality: 80,
          maxWidth: 1024,
          maxHeight: 1024,
        );
        return images.map((xFile) => File(xFile.path)).toList();
      } else {
        final XFile? image = await _imagePicker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 80,
          maxWidth: 1024,
          maxHeight: 1024,
        );
        return image != null ? [File(image.path)] : null;
      }
    } catch (e) {
      _showErrorSnackBar(context, 'Failed to pick images: $e');
      return null;
    }
  }

  /// Pick from camera with permission handling
  static Future<List<File>?> _pickFromCamera(BuildContext context) async {
    if (!context.mounted) {
      print('Context is not mounted in _pickFromCamera');
      return null;
    }
    
    bool hasPermission = await PermissionHandler.requestCameraPermission(context);
    if (!hasPermission) {
      PermissionHandler.showPermissionDeniedSnackBar(context, 'Camera');
      return null;
    }

    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      return image != null ? [File(image.path)] : null;
    } catch (e) {
      _showErrorSnackBar(context, 'Failed to take photo: $e');
      return null;
    }
  }

  /// Pick files with permission handling
  static Future<List<File>?> _pickFiles(
    BuildContext context,
    List<FileType> allowedTypes,
    bool allowMultiple,
  ) async {
    if (!context.mounted) {
      print('Context is not mounted in _pickFiles');
      return null;
    }
    
    bool hasPermission = await PermissionHandler.requestStoragePermission(context);
    if (!hasPermission) {
      PermissionHandler.showPermissionDeniedSnackBar(context, 'Storage');
      return null;
    }

    try {
      final result = await FilePicker.platform.pickFiles(
        type: allowedTypes.first,
        allowMultiple: allowMultiple,
        allowCompression: true,
      );

      if (result != null) {
        return result.files
            .where((file) => file.path != null)
            .map((file) => File(file.path!))
            .toList();
      }
      return null;
    } catch (e) {
      _showErrorSnackBar(context, 'Failed to pick files: $e');
      return null;
    }
  }

  /// Get icon for file types
  static IconData _getIconForTypes(List<FileType> types) {
    if (types.contains(FileType.image)) {
      return Icons.image;
    } else if (types.contains(FileType.any)) {
      return Icons.folder_open;
    } else if (types.contains(FileType.custom)) {
      return Icons.description;
    } else {
      return Icons.file_present;
    }
  }

  /// Show error snackbar
  static void _showErrorSnackBar(BuildContext context, String message) {
    try {
      if (!context.mounted) {
        print('Context is not mounted, cannot show error snackbar: $message');
        return;
      }
      
      final scaffoldMessenger = ScaffoldMessenger.of(context);
      if (scaffoldMessenger != null) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      // If ScaffoldMessenger is not available, just print the error
      print('Error: $message');
    }
  }

  /// Quick pick images with permission handling
  static Future<List<File>?> pickImages(
    BuildContext context, {
    bool allowMultiple = true,
  }) async {
    return await showFilePickerDialog(
      context,
      title: 'Select Images',
      allowedTypes: [FileType.image],
      allowMultiple: allowMultiple,
      description: 'Choose images from gallery, camera, or files',
    );
  }

  /// Quick pick documents with permission handling
  static Future<List<File>?> pickDocuments(
    BuildContext context, {
    bool allowMultiple = false,
  }) async {
    return await showFilePickerDialog(
      context,
      title: 'Select Documents',
      allowedTypes: [FileType.custom],
      allowMultiple: allowMultiple,
      description: 'Choose documents from your device',
    );
  }

  /// Quick pick any files with permission handling
  static Future<List<File>?> pickAnyFiles(
    BuildContext context, {
    bool allowMultiple = false,
  }) async {
    return await showFilePickerDialog(
      context,
      title: 'Select Files',
      allowedTypes: [FileType.any],
      allowMultiple: allowMultiple,
      description: 'Choose any files from your device',
    );
  }
} 