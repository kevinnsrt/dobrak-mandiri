import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/providers/auth_provider.dart';
import 'package:dobrak_mandiri_app/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Menu profil, pengalih tema, & logout bersama untuk semua ruang kerja peran.
class DashboardProfileMenu extends StatelessWidget {
  const DashboardProfileMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final auth = context.watch<AuthProvider>();
    final themeProvider = Provider.of<ThemeProvider?>(context);
    final session = auth.session;

    return PopupMenuButton<String>(
      tooltip: 'Menu Akun',
      icon: CircleAvatar(
        backgroundColor: c.brandTint,
        child: Icon(Icons.person_outline, color: c.brandText),
      ),
      onSelected: (value) async {
        if (value == 'toggle_theme' && themeProvider != null) {
          await themeProvider.toggleTheme();
        } else if (value == 'logout') {
          await context.read<AuthProvider>().logout();
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                session?.name ?? 'Karyawan',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              if (session?.email.isNotEmpty ?? false)
                Text(
                  session!.email,
                  style: TextStyle(
                    fontSize: 12,
                    color: c.mutedInk,
                  ),
                ),
              const SizedBox(height: 4),
              Text(
                'Peran: ${session?.role.displayLabel ?? 'KASIR'}'
                '${(session?.isLocalDemo ?? false) ? ' (Lokal)' : ''}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: c.brandText,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        if (themeProvider != null)
          PopupMenuItem<String>(
            value: 'toggle_theme',
            child: Row(
              children: [
                Icon(
                  themeProvider.isDarkMode
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  color: c.ink,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Text(
                  themeProvider.isDarkMode ? 'Mode Terang' : 'Mode Gelap',
                  style: TextStyle(color: c.ink),
                ),
              ],
            ),
          ),
        PopupMenuItem<String>(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout, color: c.danger, size: 20),
              const SizedBox(width: 10),
              Text(
                'Keluar (Logout)',
                style: TextStyle(
                  color: c.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
