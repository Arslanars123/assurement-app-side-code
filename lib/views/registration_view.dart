import 'dart:io';
import 'package:assurement/main.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:assurement/config/api_config.dart';

import 'package:google_fonts/google_fonts.dart';

import 'package:assurement/widgets/app_text_field.dart';
import 'package:assurement/widgets/app_image_picker_field.dart';
import 'package:assurement/widgets/app_primart_button.dart';
import 'package:provider/provider.dart';

class RegistrationProvider with ChangeNotifier {
  Future<String?> registerCompany({
    required String name,
    required String address,
    required String email,
    required String phone,
    required String city,
    required String cvr,
    required String postalCode,
    required String companyPhone,
    required File? picture,
  }) async {
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      return 'No internet connection';
    }

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/store-company'); // Replace with actual URL
      final request = http.MultipartRequest('POST', uri);

      request.fields['name'] = name;
      request.fields['address'] = address;
      request.fields['email'] = email;
      request.fields['phone'] = phone;
      request.fields['city'] = city;
      request.fields['cvr'] = cvr;
      request.fields['postalCode'] = postalCode;
      request.fields['companyPhone'] = companyPhone;

      if (picture != null) {
        request.files.add(await http.MultipartFile.fromPath('picture', picture.path));
      }

      final response = await request.send();

      if (response.statusCode == 201) return null;

      final body = await response.stream.bytesToString();
      return 'Failed to register: $body';
    } catch (e) {
      return 'Error: ${e.toString()}';
    }
  }
}

class RegistrationView extends StatefulWidget {
  const RegistrationView({super.key});

  @override
  State<RegistrationView> createState() => _RegistrationViewState();
}

class _RegistrationViewState extends State<RegistrationView> {
  bool _obscurePassword = true;
  File? _selectedImage;

  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  final _cnicController = TextEditingController();
  final _postalCodeController = TextEditingController();
  final _companyPhoneController = TextEditingController();
  final _passwordController = TextEditingController();

  void _handleImageSelected(File image) {
    setState(() {
      _selectedImage = image;
    });
  }

  void _handleRegistration() async {
    if (_nameController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please fill in all required fields', style: GoogleFonts.lato()),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!_emailController.text.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please enter a valid email address', style: GoogleFonts.lato()),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_passwordController.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Password must be at least 6 characters long', style: GoogleFonts.lato()),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final provider = Provider.of<RegistrationProvider>(context, listen: false);
    final error = await provider.registerCompany(
      name: _nameController.text,
      address: _addressController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      city: _cityController.text,
      cvr: _cnicController.text,
      postalCode: _postalCodeController.text,
      companyPhone: _companyPhoneController.text,
      picture: _selectedImage,
    );

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Registration successful!', style: GoogleFonts.lato()), backgroundColor: Colors.green),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error, style: GoogleFonts.lato()), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final height = media.size.height;
    final width = media.size.width;
    final scale = media.textScaleFactor;
    final isTablet = width >= 600;

    return Scaffold(
      backgroundColor: const Color(0xFF001F54),
      body: Column(
        children: [
          if (!isTablet) SizedBox(height: height / 30),
          Container(
            width: width,
            height: isTablet ? height * 0.22 : height * 0.15,
            alignment: Alignment.center,
            child: Image.asset('assets/images/logo.png', height: isTablet ? 150 : 80),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
              ),
              child: ListView(
                children: [
                  Text('Registration', textScaleFactor: scale, style: GoogleFonts.lato(fontSize: isTablet ? 36 : 30, fontWeight: FontWeight.bold, color: const Color(0xFF001F54))),
                  const SizedBox(height: 20),
                  AppTextField(hint: "Name", controller: _nameController, scale: scale, isTablet: isTablet),
                  AppTextField(hint: "Address", controller: _addressController, scale: scale, isTablet: isTablet),
                  AppTextField(hint: "Email", controller: _emailController, scale: scale, isTablet: isTablet, keyboardType: TextInputType.emailAddress),
                  AppTextField(hint: "Phone", controller: _phoneController, scale: scale, isTablet: isTablet, keyboardType: TextInputType.phone),
                  AppTextField(hint: "City", controller: _cityController, scale: scale, isTablet: isTablet),
                  AppTextField(hint: "CNIC", controller: _cnicController, scale: scale, isTablet: isTablet),
                  AppTextField(hint: "Postal Code", controller: _postalCodeController, scale: scale, isTablet: isTablet, keyboardType: TextInputType.number),
                  AppTextField(hint: "Company Phone", controller: _companyPhoneController, scale: scale, isTablet: isTablet, keyboardType: TextInputType.phone),
                  const SizedBox(height: 12),
                  AppTextField(
                    hint: "Password",
                    controller: _passwordController,
                    scale: scale,
                    isTablet: isTablet,
                    obscureText: _obscurePassword,
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  const SizedBox(height: 20),
                  AppImagePickerField(
                    title: 'Profile Picture',
                    onImageSelected: _handleImageSelected,
                    initialImagePath: _selectedImage?.path,
                    scale: scale,
                    isTablet: isTablet,
                  ),
                  const SizedBox(height: 30),
                  AppPrimaryButton(text: "Registration", onPressed: _handleRegistration, isTablet: isTablet)
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
