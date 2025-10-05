import 'package:assurement/anyreports/screens/auth_screens/login_screen.dart';
import 'package:assurement/views/homescree.dart';
import 'package:assurement/utils/user_utils.dart';
import 'package:assurement/anyreports/screens/admin/companies/admin_company_list_screen.dart';
import 'package:flutter/material.dart';
import 'dart:async';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}
class _SplashViewState extends State<SplashView> {

  @override
  void initState() {
    super.initState();
    // Wait for the first frame to be built, then preload images
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _preloadImages();
    });
  }

  Future<void> _preloadImages() async {
    try {
      await Future.wait([
        precacheImage(const AssetImage('assets/images/logo.png'), context),
        precacheImage(const AssetImage('assets/images/buildings.png'), context),
      ]);

      if (mounted) {
        // Check if user is already logged in
        await _checkLoginStatus();
      }
    } catch (e) {
      print('Error preloading images: $e');
      // Fallback navigation
      if (mounted) {
        await _checkLoginStatus();
      }
    }
  }

  Future<void> _checkLoginStatus() async {
    try {
      // Check if user is logged in
      final isLoggedIn = await UserUtils.isLoggedIn();
      final userId = await UserUtils.getUserId();
      final userRole = await UserUtils.getUserRole();
      final isAdminLogin = await UserUtils.isAdminLogin();
      
      print('=== SPLASH VIEW DEBUG ===');
      print('Is Logged In: $isLoggedIn');
      print('User ID: $userId');
      print('User Role: $userRole');
      print('Is Admin Login: $isAdminLogin');
      print('=== END SPLASH VIEW DEBUG ===');
      
      if (mounted) {
        if (isLoggedIn && userId != null && userId.isNotEmpty) {
          // User is logged in, check role and navigate accordingly
          print('User is already logged in, checking role...');
          print('User Role: $userRole, Is Admin Login: $isAdminLogin');
          
          if (isAdminLogin && userRole?.toLowerCase() == 'admin') {
            // User is an admin, navigate to company list screen
            print('User is admin, navigating to company list screen');
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const AdminCompanyListScreen()),
            );
          } else {
            // User is not an admin, navigate to regular home screen
            print('User is not admin, navigating to home screen');
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const HomeScreenWithDrawer()),
            );
          }
        } else {
          // User is not logged in, navigate to login screen
          print('User is not logged in, navigating to login screen');
          Timer(const Duration(seconds: 2), () {
            if (mounted) {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => WorkerLoginScreen()),
              );
            }
          });
        }
      }
    } catch (e) {
      print('Error checking login status: $e');
      // Fallback to login screen
      if (mounted) {
        Timer(const Duration(seconds: 3), () {
          if (mounted) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => WorkerLoginScreen()),
            );
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff1d285f),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double screenHeight = constraints.maxHeight;
          final double screenWidth = constraints.maxWidth;

          // Calculate responsive sizes
          final double logoSize = screenWidth < 600
              ? screenWidth * 0.6
              : screenWidth * 0.4;

          final double progressWidth = screenWidth < 600
              ? screenWidth * 0.7
              : screenWidth * 0.4;

          final double spacing = screenHeight * 0.03;

          return Stack(
            children: [
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // App Logo with error handling
                    SizedBox(
                      width: logoSize,
                      height: logoSize * 0.8,
                      child: Image.asset(
                        'assets/images/logo.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          print('Logo loading error: $error');
                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.business,
                              color: Colors.white,
                              size: 50,
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(height: spacing),

                    // Progress Indicator
                    SizedBox(
                      width: progressWidth,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          minHeight: 3,
                          backgroundColor: Colors.white.withOpacity(0.15),
                          valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Background buildings with error handling
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: SizedBox(
                  height: screenHeight > 600 ? screenHeight * 0.3 : screenHeight * 0.25,
                  child: Image.asset(
                    "assets/images/buildings.png",
                    fit: BoxFit.fill,
                    width: double.infinity,
                    errorBuilder: (context, error, stackTrace) {
                      print('Buildings loading error: $error');
                      return Container(
                        color: Colors.white.withOpacity(0.05),
                        child: const SizedBox.shrink(),
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}