import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _emailController = TextEditingController();
  bool _isLoading = false;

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
          isTablet == false ? SizedBox(height: height/30,) : SizedBox(),
          Container(
            width: width,
            height: isTablet ? height * 0.22 : height * 0.15,
            alignment: Alignment.center,
            child: Image.asset('assets/images/logo.png',
                height: isTablet ? 150 : 80),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.only(left: 20, right: 20, top: 10, bottom: 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
              ),
              child: ListView(
                children: [
                  Text(
                    'Forgot Password',
                    textScaleFactor: scale,
                    style: GoogleFonts.lato(
                      fontSize: isTablet ? 36 : 30,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF001F54),
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  Text(
                    'Enter your email address and we\'ll send you a link to reset your password.',
                    textScaleFactor: scale,
                    style: GoogleFonts.lato(
                      fontSize: isTablet ? 22 : 16,
                      color: Colors.grey[600],
                      height: 1.5,
                    ),
                  ),
                  
                  const SizedBox(height: 40),
                  
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: GoogleFonts.lato(fontSize: isTablet ? 25 : 16),
                    decoration: InputDecoration(
                      hintText: 'Enter your email',
                      hintStyle: GoogleFonts.lato(fontSize: isTablet ? 25 : 16),
                      prefixIcon: const Icon(Icons.email_outlined),
                      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 30),
                  
                  SizedBox(
                    height: isTablet ? 80 : 55,
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF001F54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      onPressed: _isLoading ? null : () {
                        _handleResetPassword();
                      },
                      child: _isLoading
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Text(
                              "Send Reset Link",
                              style: GoogleFonts.lato(
                                fontSize: 25,
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  
                  const SizedBox(height: 30),
                  
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Remember your password?',
                        textScaleFactor: scale,
                        style: GoogleFonts.lato(
                          fontSize: isTablet ? 22 : 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(width: width/90,),
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).pop();
                        },
                        child: Text(
                          'Back to Login',
                          textScaleFactor: scale,
                          style: GoogleFonts.lato(
                            fontSize: isTablet ? 22 : 14,
                            color: const Color(0xFF001F54),
                            decoration: TextDecoration.underline,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleResetPassword() {
    if (_emailController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please enter your email address', style: GoogleFonts.lato()),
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

    setState(() {
      _isLoading = true;
    });

    // Simulate API call
    Future.delayed(const Duration(seconds: 2), () {
      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Password reset link sent to ${_emailController.text}',
            style: GoogleFonts.lato(),
          ),
          backgroundColor: Colors.green,
        ),
      );

      // Navigate back to login screen
      Navigator.of(context).pop();
    });
  }
} 