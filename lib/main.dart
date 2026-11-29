import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/fittrack_provider.dart';
import 'screens/app_shell.dart';
import 'screens/auth_screen.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final fitTrack = FitTrackProvider();
  await fitTrack.load();
  final auth = AuthService(ApiService());
  final loggedIn = await auth.restore();
  if (loggedIn && fitTrack.userName == 'Bạn' && auth.user?['name'] is String) {
    await fitTrack.updateName(auth.user!['name'] as String);
  }
  fitTrack.api.setToken(auth.token);
  if (loggedIn) {
    fitTrack.syncNow();
  }
  runApp(MultiProvider(providers: [
    ChangeNotifierProvider.value(value: fitTrack),
    Provider.value(value: auth)
  ], child: FitTrackApp(initiallyLoggedIn: loggedIn)));
}

class FitTrackApp extends StatefulWidget {
  final bool initiallyLoggedIn;
  const FitTrackApp({super.key, required this.initiallyLoggedIn});
  @override
  State<FitTrackApp> createState() => _FitTrackAppState();
}

class _FitTrackAppState extends State<FitTrackApp> {
  late bool loggedIn = widget.initiallyLoggedIn;
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'FitTrack VN',
        theme: ThemeData(
            useMaterial3: true,
            colorScheme:
                ColorScheme.fromSeed(seedColor: const Color(0xFF16A36A)),
            scaffoldBackgroundColor: const Color(0xFFF6F8F7),
            appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFFF6F8F7), elevation: 0),
            cardTheme: CardThemeData(
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18))),
            inputDecorationTheme: InputDecorationTheme(
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none))),
        home: loggedIn
            ? AppShell(onLogout: () async {
                final authService = context.read<AuthService>();
                final fitTrackProvider = context.read<FitTrackProvider>();
                await authService.signOut();
                fitTrackProvider.api.setToken(null);
                if (!mounted) return;
                setState(() => loggedIn = false);
              })
            : AuthScreen(
                auth: context.read<AuthService>(),
                onSuccess: () {
                  final authService = context.read<AuthService>();
                  final fitTrackProvider = context.read<FitTrackProvider>();
                  final name = authService.user?['name'];
                  if (name is String) {
                    unawaited(fitTrackProvider.updateName(name));
                  }
                  fitTrackProvider.api.setToken(authService.token);
                  setState(() => loggedIn = true);
                  unawaited(fitTrackProvider.syncNow());
                }),
      );
}
