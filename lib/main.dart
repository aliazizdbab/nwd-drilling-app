import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'package:nwd_drilling_app/core/services/firebase_service.dart';
import 'package:nwd_drilling_app/core/services/updater_service.dart';
import 'package:nwd_drilling_app/core/state/app_state.dart';
import 'package:nwd_drilling_app/firebase_options.dart';
import 'package:nwd_drilling_app/ui/shell/app_shell.dart';
import 'package:nwd_drilling_app/ui/theme/nwd_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final appState = AppState(
    firebaseService: FirebaseService(),
    updaterService: UpdaterService(),
  );
  await appState.initialize(
    firebaseOptions: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    ChangeNotifierProvider.value(
      value: appState,
      child: const NwdDrillingApp(),
    ),
  );
}

class NwdDrillingApp extends StatelessWidget {
  const NwdDrillingApp({super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic = context.select<AppState, bool>((s) => s.isArabic);
    return MaterialApp(
      title: 'NWD Drilling Suite',
      debugShowCheckedModeBanner: false,
      theme: buildNwdTheme(),
      locale: isArabic ? const Locale('ar') : const Locale('en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const AppShell(),
    );
  }
}
