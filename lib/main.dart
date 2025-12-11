import 'dart:async';
import 'package:agriconnect1/screens/chat_secreen.dart';
import 'package:agriconnect1/screens/map_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_links/app_links.dart'; // ✅ Plugin recommandé
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/localization_provider.dart';
import 'screens/welcome_screen.dart';
import 'screens/signin_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/home_screen.dart';
import 'screens/reset_password_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final savedLanguageCode = prefs.getString('language_code') ?? 'en';

  final localizationProvider = LocalizationProvider();
  await localizationProvider.load(Locale(savedLanguageCode));

  runApp(
    ChangeNotifierProvider<LocalizationProvider>.value(
      value: localizationProvider,
      child: const AppWrapper(),
    ),
  );
}

class AppWrapper extends StatefulWidget {
  const AppWrapper({super.key});

  @override
  State<AppWrapper> createState() => _AppWrapperState();
}

class _AppWrapperState extends State<AppWrapper> {
  bool? _isLoggedIn;
  String? _deepLinkToken;
  late final AppLinks _appLinks;
  StreamSubscription<Uri?>? _sub;

  @override
  void initState() {
    super.initState();
    _checkLogin();
    _initDeepLinks();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _checkLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    setState(() {
      _isLoggedIn = token != null;
    });
  }

  void _initDeepLinks() {
    _appLinks = AppLinks();

    // 🔄 App démarrée avec un lien
    _appLinks.getInitialLink().then((uri) {
      if (uri != null) _handleUri(uri);
    });

    // 🔄 App déjà ouverte et reçoit un lien
    _sub = _appLinks.uriLinkStream.listen(
          (uri) {
        if (uri != null) _handleUri(uri);
      },
      onError: (err) {
        print("Erreur de deep link : $err");
      },
    );
  }

  void _handleUri(Uri uri) {
    if (uri.scheme == 'myapp' && uri.host == 'reset-password') {
      final token = uri.queryParameters['token'];
      if (token != null && mounted) {
        setState(() => _deepLinkToken = token);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizationProvider = Provider.of<LocalizationProvider>(context);

    if (_isLoggedIn == null) {
      return const MaterialApp(
        home: Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_deepLinkToken != null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: localizationProvider.locale,
        supportedLocales: const [Locale('en'), Locale('fr')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: ResetPasswordScreen(resetToken: _deepLinkToken!),
      );
    }

    return MaterialApp(
      title: 'Flutter Node Auth App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      locale: localizationProvider.locale,
      supportedLocales: const [
        Locale('en'),
        Locale('fr'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: _isLoggedIn! ? const HomeScreen() :  WelcomeScreen(),
      routes: {
        '/welcome': (context) => const WelcomeScreen(),
        '/login': (context) => const SignInScreen(),
        '/signUp': (context) => const SignUpScreen(),
        '/home': (context) => const HomeScreen(),
      },
    );
  }
}
