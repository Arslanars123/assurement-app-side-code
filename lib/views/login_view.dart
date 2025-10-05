import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'registration_view.dart';
import 'forgot_password_view.dart';
import '../widgets/app_text_field.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  bool _obscurePassword = true;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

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
                    'Login',
                    textScaleFactor: scale,
                    style: GoogleFonts.lato(
                      fontSize: isTablet ? 36 : 30,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF001F54),
                    ),
                  ),
                  Row(
                    children: [
                      Text(
                        'Don\'t have an account ?',
                        textScaleFactor: scale,
                        style: GoogleFonts.lato(
                          fontSize: isTablet ? 25 : 16,
                          color: Colors.black,
                        ),
                      ),
                      SizedBox(width: width/90,),
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(builder: (_) => const RegistrationView()),
                          );
                        },
                        child: Text(
                          'Register',
                          textScaleFactor: scale,
                          style: GoogleFonts.lato(
                            fontSize: isTablet ? 25 : 16,
                            color: const Color(0xFF001F54),
                            decoration: TextDecoration.underline,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 40),
                  
                  AppTextField(
                    hint: 'Email',
                    controller: _emailController,
                    scale: scale,
                    isTablet: isTablet,
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: const Icon(Icons.email_outlined),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  AppTextField(
                    hint: 'Password',
                    controller: _passwordController,
                    scale: scale,
                    isTablet: isTablet,
                    obscureText: _obscurePassword,
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const ForgotPasswordView()),
                        );
                      },
                      child: Text(
                        'Forgot Password?',
                        style: GoogleFonts.lato(
                          fontSize: isTablet ? 18 : 14,
                          color: const Color(0xFF001F54),
                          decoration: TextDecoration.underline,
                        ),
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
                      onPressed: () {
                        _handleLogin();
                      },
                      child: Text(
                        "Login",
                        style: GoogleFonts.lato(
                          fontSize: 20,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleLogin() {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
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

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Login successful!', style: GoogleFonts.lato()),
        backgroundColor: Colors.green,
      ),
    );
  }
} 