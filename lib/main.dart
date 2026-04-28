import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'theme/app_theme.dart';
import 'screens/analisis_citra_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi locale Bahasa Indonesia untuk DateFormat
  await initializeDateFormatting('id_ID', null);

  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor:           Colors.transparent,
      statusBarIconBrightness:  Brightness.light,
      systemNavigationBarColor: AppTheme.background,
    ),
  );

  runApp(const BananaScanApp());
}

class BananaScanApp extends StatelessWidget {
  const BananaScanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title:                      'BananaScan',
      debugShowCheckedModeBanner: false,
      theme:                      AppTheme.dark,
      home:                       const AnalisisCitraScreen(),
    );
  }
}
