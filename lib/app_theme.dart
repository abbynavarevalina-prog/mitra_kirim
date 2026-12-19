import 'package:flutter/material.dart';

class ThemeController {
  ThemeController._();

  static final ValueNotifier<bool> isDark = ValueNotifier<bool>(false);

  static void toggle() {
    isDark.value = !isDark.value;
  }
}

class AppColors {
  static const teal = Color(0xFF176D66);
  static const darkTeal = Color(0xFF07564F);
  static const mint = Color(0xFFE5F4F0);
  static const cream = Color(0xFFFFF8F1);
  static const orange = Color(0xFFF29B38);
  static const ink = Color(0xFF253330);
  static const muted = Color(0xFF78837F);
  static const line = Color(0xFFECE8E2);
  static const red = Color(0xFFD95454);

  static const darkBackground = Color(0xFF10211F);
  static const darkSurface = Color(0xFF18312E);
  static const darkPrimary = Color(0xFF65BCAF);
  static const darkAccent = Color(0xFF82D0C4);
  static const darkText = Color(0xFFF5F1E8);
  static const darkMuted = Color(0xFFBAC8C3);
  static const darkLine = Color(0xFF31504B);
}

extension AppThemeContext on BuildContext {
  bool get isDarkTheme => Theme.of(this).brightness == Brightness.dark;
  Color get themeSurface => isDarkTheme ? AppColors.darkSurface : Colors.white;
  Color get themeText => isDarkTheme ? AppColors.darkText : AppColors.ink;
  Color get themeMuted => isDarkTheme ? AppColors.darkMuted : AppColors.muted;
  Color get themeLine => isDarkTheme ? AppColors.darkLine : AppColors.line;
  Color get themePrimary =>
      isDarkTheme ? AppColors.darkPrimary : AppColors.teal;
  Color get themeMint => isDarkTheme
      ? AppColors.darkPrimary.withValues(alpha: .16)
      : AppColors.mint;
  Color get themeSubtle =>
      isDarkTheme ? AppColors.darkBackground : AppColors.cream;
}

class AppTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.cream,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      primary: AppColors.teal,
      surface: Colors.white,
    ),
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.cream,
      foregroundColor: AppColors.ink,
      elevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.teal, width: 1.5),
      ),
    ),
  );

  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF17201F),
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      brightness: Brightness.dark,
      primary: const Color(0xFF65BCAF),
      surface: const Color(0xFF24302F),
    ),
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF17201F),
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),
  );
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: context.themeSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.themeLine.withValues(alpha: .8)),
        boxShadow: [
          BoxShadow(
            color: context.themeText.withValues(alpha: .05),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: context.themeText,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.calculate_outlined,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.teal,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }
}

class PageHeading extends StatelessWidget {
  const PageHeading({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: context.themeText,
              fontSize: 25,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(color: context.themeMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
