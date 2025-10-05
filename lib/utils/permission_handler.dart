import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:google_fonts/google_fonts.dart';

class PermissionHandler {
  static const String _cameraPermissionMessage = 
      'This app needs camera access to take photos for profile pictures and document uploads.';
  static const String _storagePermissionMessage = 
      'This app needs storage access to select images and files from your device.';
  static const String _photoLibraryPermissionMessage = 
      'This app needs photo library access to select images for profile pictures and document uploads.';

  /// Request camera permission with dialog
  static Future<bool> requestCameraPermission(BuildContext context) async {
    if (Platform.isIOS) {
      return await _requestIOSPermission(context, Permission.camera, _cameraPermissionMessage);
    } else {
      return await _requestAndroidPermission(context, Permission.camera, _cameraPermissionMessage);
    }
  }

  /// Request storage permission with dialog
  static Future<bool> requestStoragePermission(BuildContext context) async {
    if (Platform.isIOS) {
      return await _requestIOSPermission(context, Permission.photos, _photoLibraryPermissionMessage);
    } else {
      return await _requestAndroidPermission(context, Permission.storage, _storagePermissionMessage);
    }
  }

  /// Request photo library permission with dialog
  static Future<bool> requestPhotoLibraryPermission(BuildContext context) async {
    if (Platform.isIOS) {
      return await _requestIOSPermission(context, Permission.photos, _photoLibraryPermissionMessage);
    } else {
      return await _requestAndroidPermission(context, Permission.storage, _storagePermissionMessage);
    }
  }

  /// Request multiple permissions
  static Future<Map<Permission, PermissionStatus>> requestMultiplePermissions(
    BuildContext context,
    List<Permission> permissions,
  ) async {
    Map<Permission, PermissionStatus> statuses = {};
    
    for (Permission permission in permissions) {
      String message = _getPermissionMessage(permission);
      bool granted = false;
      
      if (Platform.isIOS) {
        granted = await _requestIOSPermission(context, permission, message);
      } else {
        granted = await _requestAndroidPermission(context, permission, message);
      }
      
      statuses[permission] = granted ? PermissionStatus.granted : PermissionStatus.denied;
    }
    
    return statuses;
  }

  /// Check if permission is granted
  static Future<bool> isPermissionGranted(Permission permission) async {
    PermissionStatus status = await permission.status;
    return status.isGranted;
  }

  /// Show permission dialog
  static Future<bool> _showPermissionDialog(
    BuildContext context,
    String title,
    String message,
    String permissionType,
  ) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                _getPermissionIcon(permissionType),
                color: const Color(0xFF001F54),
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.lato(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF001F54),
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message,
                style: GoogleFonts.lato(
                  fontSize: 14,
                  color: const Color(0xFF374151),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF001F54).withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFF001F54).withOpacity(0.2),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: Color(0xFF001F54),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'You can change this permission later in your device settings.',
                        style: GoogleFonts.lato(
                          fontSize: 12,
                          color: const Color(0xFF001F54),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: GoogleFonts.lato(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF6B7280),
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF001F54),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Allow',
                style: GoogleFonts.lato(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    ) ?? false;
  }

  /// Request iOS permission
  static Future<bool> _requestIOSPermission(
    BuildContext context,
    Permission permission,
    String message,
  ) async {
    PermissionStatus status = await permission.status;
    print('iOS Permission Status: $status for ${permission.toString()}');
    
    if (status.isGranted) {
      print('Permission already granted');
      return true;
    }
    
    if (status.isDenied) {
      print('Permission denied, showing dialog');
      bool shouldRequest = await _showPermissionDialog(
        context,
        'Permission Required',
        message,
        _getPermissionType(permission),
      );
      
      if (shouldRequest) {
        print('User agreed to request permission');
        status = await permission.request();
        print('Permission request result: $status');
        return status.isGranted;
      }
      print('User cancelled permission request');
      return false;
    }
    
    if (status.isPermanentlyDenied) {
      print('Permission permanently denied, showing settings dialog');
      return await _showSettingsDialog(context, permission);
    }
    
    print('Unknown permission status: $status');
    return false;
  }

  /// Request Android permission
  static Future<bool> _requestAndroidPermission(
    BuildContext context,
    Permission permission,
    String message,
  ) async {
    PermissionStatus status = await permission.status;
    print('Android Permission Status: $status for ${permission.toString()}');
    
    if (status.isGranted) {
      print('Permission already granted');
      return true;
    }
    
    if (status.isDenied) {
      print('Permission denied, showing dialog');
      bool shouldRequest = await _showPermissionDialog(
        context,
        'Permission Required',
        message,
        _getPermissionType(permission),
      );
      
      if (shouldRequest) {
        print('User agreed to request permission');
        status = await permission.request();
        print('Permission request result: $status');
        return status.isGranted;
      }
      print('User cancelled permission request');
      return false;
    }
    
    if (status.isPermanentlyDenied) {
      print('Permission permanently denied, showing settings dialog');
      return await _showSettingsDialog(context, permission);
    }
    
    print('Unknown permission status: $status');
    return false;
  }

  /// Show settings dialog
  static Future<bool> _showSettingsDialog(BuildContext context, Permission permission) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.settings,
                color: Color(0xFF001F54),
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                'Permission Required',
                style: GoogleFonts.lato(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF001F54),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This permission has been permanently denied. Please enable it in your device settings to use this feature.',
                style: GoogleFonts.lato(
                  fontSize: 14,
                  color: const Color(0xFF374151),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.orange.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning,
                      color: Colors.orange,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Go to Settings > Apps > Assurement > Permissions',
                        style: GoogleFonts.lato(
                          fontSize: 12,
                          color: Colors.orange.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: GoogleFonts.lato(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF6B7280),
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(true);
                openAppSettings();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF001F54),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Open Settings',
                style: GoogleFonts.lato(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    ) ?? false;
  }

  /// Get permission message
  static String _getPermissionMessage(Permission permission) {
    switch (permission) {
      case Permission.camera:
        return _cameraPermissionMessage;
      case Permission.storage:
        return _storagePermissionMessage;
      case Permission.photos:
        return _photoLibraryPermissionMessage;
      default:
        return 'This app needs this permission to function properly.';
    }
  }

  /// Get permission type string
  static String _getPermissionType(Permission permission) {
    switch (permission) {
      case Permission.camera:
        return 'camera';
      case Permission.storage:
        return 'storage';
      case Permission.photos:
        return 'photos';
      default:
        return 'permission';
    }
  }

  /// Get permission icon
  static IconData _getPermissionIcon(String permissionType) {
    switch (permissionType) {
      case 'camera':
        return Icons.camera_alt;
      case 'storage':
        return Icons.folder;
      case 'photos':
        return Icons.photo_library;
      default:
        return Icons.security;
    }
  }

  /// Show permission denied snackbar
  static void showPermissionDeniedSnackBar(BuildContext context, String permissionType) {
    try {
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
                    '$permissionType permission is required to use this feature.',
                    style: GoogleFonts.lato(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            action: SnackBarAction(
              label: 'Settings',
              textColor: Colors.white,
              onPressed: () => openAppSettings(),
            ),
          ),
        );
      }
    } catch (e) {
      // If ScaffoldMessenger is not available, just print the error
      print('Permission denied: $permissionType permission is required to use this feature.');
    }
  }
} 