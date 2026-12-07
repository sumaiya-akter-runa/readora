import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/state/app_state.dart';
import 'data/repositories/book_repository.dart';
import 'core/theme/app_theme.dart';
import 'features/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kReleaseMode) {
    // a broken widget shows a calm blank screen instead of the red error box
    ErrorWidget.builder = (_) => Container(
          color: const Color(0xFFF6F5FA),
          alignment: Alignment.center,
          child: const Icon(Icons.error_outline_rounded,
              size: 40, color: Color(0xFF9A8FD6)),
        );
  }
  await initAppState(); // loads saved theme, language, login and reading progress
  // Backend. --dart-define=SUPABASE_URL / SUPABASE_KEY override the defaults below.
  // The publishable key is meant to be public (data is protected by the RLS rules).
  // NEVER put the sb_secret_... / service_role key in the app.
  const supabaseUrl = String.fromEnvironment('SUPABASE_URL',
      defaultValue: 'https://oxlpaetplwdzyamzvdeo.supabase.co');
  const supabaseKey = String.fromEnvironment('SUPABASE_KEY',
      defaultValue: 'sb_publishable_9WbdMJN5o3jacXkkjd2WgQ_-uv_vsUw');
  if (supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
    debugPrint('Supabase connected');
    appAuth.attachBackend(); // real accounts
  }
  await BookRepository.instance.loadCatalog(); // books: saved copy, then Supabase
  // when the app comes back to the front, ask the server if the subscription changed
  AppLifecycleListener(onResume: () => appAuth.refreshSubscription());
  runApp(const ReadoraApp());
}

class ReadoraApp extends StatelessWidget {
  const ReadoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appSettings,
      builder: (context, _) {
        return MaterialApp(
          title: 'Readora',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(appSettings.lang),
          darkTheme: AppTheme.dark(appSettings.lang),
          themeMode: appSettings.themeMode,
          locale: Locale(appSettings.lang),
          supportedLocales: const [Locale('en'), Locale('bn')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            // keep layouts safe when the phone uses a very large system font
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: mq.textScaler.clamp(
                  minScaleFactor: 0.9,
                  maxScaleFactor: 1.2,
                ),
              ),
              child: child!,
            );
          },
          home: const SplashScreen(),
        );
      },
    );
  }
}
