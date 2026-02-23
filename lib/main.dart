import 'package:flutter/material.dart';
import 'package:optik_okuyucu_son/screens/answer_key_screen.dart';
import 'package:optik_okuyucu_son/screens/results_screen.dart';
import 'package:optik_okuyucu_son/screens/scan_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:optik_okuyucu_son/screens/onboarding_screen.dart';
import 'package:optik_okuyucu_son/screens/settings_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.system;
  bool _semanticsEnabled = false;
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navKey,
      title: 'Optik Okuyucu',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue, brightness: Brightness.light),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
        scaffoldBackgroundColor: const Color(0xFFF7F9FC),
        cardTheme: CardThemeData(
          elevation: 2,
          clipBehavior: Clip.hardEdge,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          color: Colors.white,
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          surfaceTintColor: Colors.white,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
        chipTheme: ChipThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          side: BorderSide(color: Colors.blue.withOpacity(0.2)),
          selectedColor: Colors.blue.withOpacity(0.15),
          backgroundColor: Colors.white,
          labelStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
        navigationBarTheme: NavigationBarThemeData(
          indicatorColor: Colors.blue.withOpacity(0.15),
          labelTextStyle: WidgetStatePropertyAll(
            TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.w600),
          ),
        ),
        textTheme: GoogleFonts.poppinsTextTheme().copyWith(
          headlineSmall: GoogleFonts.poppins(fontWeight: FontWeight.w700),
          titleMedium: GoogleFonts.poppins(fontWeight: FontWeight.w700),
          bodyMedium: GoogleFonts.poppins(height: 1.35),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
        listTileTheme: const ListTileThemeData(tileColor: Colors.white),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 4,
        ),
        dividerTheme: DividerThemeData(color: Colors.grey.withOpacity(0.15), thickness: 1),
        pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        }),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue, brightness: Brightness.dark),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
        cardTheme: CardThemeData(
          elevation: 0,
          clipBehavior: Clip.hardEdge,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        ),
        chipTheme: ChipThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
        pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        }),
      ),
      themeMode: _themeMode,
      debugShowCheckedModeBanner: false,
      builder: (context, child) => _semanticsEnabled ? child! : ExcludeSemantics(child: child!),
      home: _HomeScreen(onOpenSettings: _openSettings),
    );
  }
  void _openSettings() {
    _navKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          themeMode: _themeMode,
          onThemeModeChanged: (m) => setState(() => _themeMode = m),
          semanticsEnabled: _semanticsEnabled,
          onSemanticsChanged: (v) => setState(() => _semanticsEnabled = v),
        ),
      ),
    );
  }
}

class _HomeScreen extends StatefulWidget {
  const _HomeScreen({this.onOpenSettings});
  final VoidCallback? onOpenSettings;

  @override
  State<_HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<_HomeScreen> {
  int selectedTabIndex = 1; // Start on Scan
  bool _showOnboarding = false;

  final List<Widget> pages = const [
    AnswerKeyScreen(),
    ScanScreen(),
    ResultsScreen(),
  ];

  final List<NavigationDestination> destinations = const [
    NavigationDestination(icon: Icon(Icons.edit_note_outlined), label: 'Anahtar'),
    NavigationDestination(icon: Icon(Icons.document_scanner_outlined), label: 'Tara'),
    NavigationDestination(icon: Icon(Icons.list_alt_outlined), label: 'Sonuçlar'),
  ];

  @override
  Widget build(BuildContext context) {
    if (_showOnboarding) {
      return OnboardingScreen(onFinish: () => setState(() => _showOnboarding = false));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Optik Okuyucu'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF2196F3), Color(0xFF64B5F6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        actions: [
          IconButton(onPressed: widget.onOpenSettings, icon: const Icon(Icons.settings_outlined)),
        ],
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: pages[selectedTabIndex],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedTabIndex,
        destinations: destinations,
        onDestinationSelected: (index) => setState(() => selectedTabIndex = index),
      ),
    );
  }
}
