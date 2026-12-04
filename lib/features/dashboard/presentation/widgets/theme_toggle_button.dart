import 'package:dobrak_mandiri_app/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Tombol pengalih tema terang/gelap yang aman dipanggil di dalam maupun di luar tree test terisolasi.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider?>(context);
    if (themeProvider == null) return const SizedBox.shrink();

    final isDark = themeProvider.isDarkMode;
    return IconButton(
      onPressed: themeProvider.toggleTheme,
      tooltip: isDark ? 'Aktifkan Mode Terang' : 'Aktifkan Mode Gelap',
      icon: Icon(
        isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
      ),
    );
  }
}
