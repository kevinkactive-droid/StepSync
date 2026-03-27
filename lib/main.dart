import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'providers/walk_provider.dart';
import 'providers/auth_provider.dart';
import 'screens/tracking_screen.dart';
import 'screens/history_screen.dart';
import 'screens/calendar_screen.dart';

import 'screens/onboarding_screen.dart';
import 'screens/welcome_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/profile_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set your Mapbox access token here
  MapboxOptions.setAccessToken(
'YOUR_MAPBOX_TOKEN_HERE',  );

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  final walkProvider = WalkProvider();
  final authProvider = AuthProvider();

  try {
    await authProvider.init();
    await walkProvider.init();
    if (authProvider.isAuthenticated && authProvider.userEmail != null) {
      await walkProvider.setActiveUser(authProvider.userEmail);
    }
  } catch (e) {
    debugPrint('Error during app initialization: $e');
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: walkProvider),
        ChangeNotifierProvider.value(value: authProvider),
      ],
      child: const StepSyncApp(),
    ),
  );
}

class StepSyncApp extends StatelessWidget {
  const StepSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    final walkProvider = context.watch<WalkProvider>();
    final authProvider = context.watch<AuthProvider>();

    final isAuthenticated = authProvider.isAuthenticated;
    final hasProfile = walkProvider.userProfile != null;

    return MaterialApp(
      title: 'StepSync',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0E1A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFE35205),
          secondary: Color(0xFF2196F3),
          surface: Color(0xFF1A2035),
        ),
      ),
      // NEW FLOW: Always start with Auth if not authenticated.
      // If authenticated, check for profile.
      home: !isAuthenticated
          ? const AuthScreen()
          : (hasProfile ? const WelcomeScreen() : const OnboardingScreen()),
    );
  }
}

class MainNavigation extends StatefulWidget {
  final int initialIndex;
  const MainNavigation({super.key, this.initialIndex = 0});
  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  final List<Widget> _screens = const [
    TrackingScreen(),
    ProfileScreen(),
    HistoryScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF111827),
          border: Border(
            top: BorderSide(color: Colors.white.withOpacity(0.08), width: 1),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (i) => setState(() => _selectedIndex = i),
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor:
              const Color(0xFFE35205), // Updated to match StepSync orange
          unselectedItemColor: Colors.white38,
          selectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w600, fontSize: 12, letterSpacing: 0.5),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.map_outlined),
              activeIcon: Icon(Icons.map),
              label: 'Track',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profile',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history_outlined),
              activeIcon: Icon(Icons.history),
              label: 'History',
            ),
          ],
        ),
      ),
    );
  }
}
