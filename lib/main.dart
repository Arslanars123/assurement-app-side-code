import 'package:assurement/anyreports/screens/admin/professions/add_professions.dart';
import 'package:assurement/anyreports/screens/admin/professions/professions_management.dart';
import 'package:assurement/anyreports/screens/admin/projects/project_list_screen.dart';
import 'package:assurement/anyreports/screens/admin/users/users_management.dart';
import 'package:assurement/anyreports/screens/project_professions/project_professions.dart';
import 'package:assurement/views/professions_project.dart';
import 'package:assurement/views/splash_view.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:assurement/views/registration_view.dart';
import 'package:assurement/anyreports/providers/auth_provider.dart';
import 'package:assurement/anyreports/providers/data_provider.dart';
import 'package:assurement/config/api_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => RegistrationProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => DataProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double deviceWidth = constraints.maxWidth;
        final double deviceHeight = constraints.maxHeight;

        return ScreenUtilInit(
          designSize: Size(deviceWidth, deviceHeight), // 👈 now dynamic!
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (_, __) => MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Assurement App',
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
              useMaterial3: true,
            ),
            home: const SplashView(),
          ),
        );
      },
    );
  }
}
