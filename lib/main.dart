import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'data/isar_service.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await IsarService.open();
  runApp(const ProviderScope(child: ExpenseApp()));
}

// Theme Colors
class AppColors {
  static const violetPrimary = Color(0xFF6B21A8); // Deep Purple / Violet
  static const violetSecondary = Color(0xFF9333EA); // Modern Vibrant Purple
  static const yellowAccent = Color(0xFFF59E0B); // Warm Amber
  static const yellowLight = Color(0xFFFBBF24); // Light Amber
  static const violetLight = Color(0xFFC084FC); // Light Purple
  static const background = Color(0xFFF8FAFC); // Clean slate background
  static const surface = Colors.white;
  static const textPrimary = Color(0xFF0F172A); // Dark slate
  static const textSecondary = Color(0xFF64748B); // Muted slate

  // Consumption colors (Warm Theme)
  static const consumptionStart = Color(0xFFF59E0B);
  static const consumptionEnd = Color(0xFFFBBF24);

  // Investment colors (Purple Theme)
  static const investmentStart = Color(0xFF6B21A8);
  static const investmentEnd = Color(0xFF9333EA);
}

// Gradient Definitions
class AppGradients {
  static const primary = LinearGradient(
    colors: [AppColors.violetPrimary, AppColors.violetSecondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const accent = LinearGradient(
    colors: [AppColors.yellowAccent, AppColors.yellowLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const consumption = LinearGradient(
    colors: [AppColors.consumptionStart, AppColors.consumptionEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const investment = LinearGradient(
    colors: [AppColors.investmentStart, AppColors.investmentEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const cardBackground = LinearGradient(
    colors: [Colors.white, Color(0xFFFAFAFA)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class ExpenseApp extends StatelessWidget {
  const ExpenseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Expense Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.violetPrimary,
          primary: AppColors.violetPrimary,
          secondary: AppColors.yellowAccent,
          surface: AppColors.surface,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: AppColors.background,
        cardTheme: const CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(18)),
            side: BorderSide(color: Color(0xFFF1F5F9)),
          ),
          color: Colors.white,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 2,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            backgroundColor: AppColors.violetPrimary,
            foregroundColor: Colors.white,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),

          focusedBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: AppColors.violetPrimary, width: 2),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          iconColor: AppColors.violetPrimary,
          prefixIconColor: AppColors.violetPrimary,
        ),
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: true,
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          titleTextStyle: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            letterSpacing: 0.3,
            color: Colors.white,
          ),
          iconTheme: IconThemeData(color: Colors.white, size: 24),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          elevation: 4,
          backgroundColor: AppColors.violetPrimary,
          foregroundColor: Colors.white,
          extendedPadding: EdgeInsets.symmetric(horizontal: 18),
          extendedTextStyle: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(
          color: AppColors.violetPrimary,
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: AppColors.violetPrimary,
        ),
        fontFamily: 'Roboto',
        textTheme: const TextTheme(
          headlineLarge: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
          headlineMedium: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.violetPrimary),
          bodyLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
          bodyMedium: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
