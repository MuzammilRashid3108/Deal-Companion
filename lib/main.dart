import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'theme/app_theme.dart';
import 'screens/main_shell.dart';
import 'screens/upload_screen.dart';
import 'screens/processing_screen.dart';
import 'screens/report_screen.dart';
import 'screens/chat_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Colors.black,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const ProviderScope(child: DealCompanionApp()));
}

class DealCompanionApp extends StatelessWidget {
  const DealCompanionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Deal Companion',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      initialRoute: '/',
      routes: {
        '/': (_) => const MainShell(),
        '/upload': (_) => const UploadScreen(),
        '/processing': (_) => const ProcessingScreen(),
        '/report': (_) => const ReportScreen(),
        '/chat': (_) => const ChatScreen(),
      },
    );
  }
}
