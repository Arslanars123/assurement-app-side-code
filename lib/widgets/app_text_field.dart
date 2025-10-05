import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// A reusable text field widget that provides consistent styling across the app.
/// 
/// Features:
/// - Responsive font sizes (25 for tablet, 16 for mobile)
/// - Support for prefix and suffix icons
/// - Password visibility toggle
/// - Custom keyboard types
/// - Read-only mode
/// - Tap callbacks
/// 
/// Example usage:
/// ```dart
/// AppTextField(
///   hint: "Email",
///   controller: emailController,
///   scale: scale,
///   isTablet: isTablet,
///   keyboardType: TextInputType.emailAddress,
///   prefixIcon: Icon(Icons.email),
/// )
/// 
/// AppTextField(
///   hint: "Password",
///   controller: passwordController,
///   scale: scale,
///   isTablet: isTablet,
///   obscureText: true,
///   prefixIcon: Icon(Icons.lock),
///   suffixIcon: IconButton(
///     icon: Icon(Icons.visibility),
///     onPressed: () => setState(() {}),
///   ),
/// )
/// ```
class AppTextField extends StatelessWidget {
  final String hint;
  final TextEditingController controller;
  final double scale;
  final bool isTablet;
  final bool obscureText;
  final TextInputType? keyboardType;
  final Widget? suffixIcon;
  final Widget? prefixIcon;
  final bool readOnly;
  final VoidCallback? onTap;
  final String? Function(String?)? validator;

  const AppTextField({
    super.key,
    required this.hint,
    required this.controller,
    required this.scale,
    required this.isTablet,
    this.obscureText = false,
    this.keyboardType,
    this.suffixIcon,
    this.prefixIcon,
    this.readOnly = false,
    this.onTap,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
   
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        readOnly: readOnly,
        onTap: onTap,
        style: GoogleFonts.lato(fontSize: isTablet ? 25 : 16),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.lato(fontSize: isTablet ? 25 : 16),
          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          suffixIcon: suffixIcon,
          prefixIcon: prefixIcon,
        ),
      ),
    );
  }
} 