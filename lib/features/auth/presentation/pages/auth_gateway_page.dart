import 'package:dobrak_mandiri_app/core/constants/app_constants.dart';
import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/widgets/stelliform_logo.dart';
import 'package:dobrak_mandiri_app/data/models/user_session.dart';
import 'package:dobrak_mandiri_app/features/auth/presentation/pages/welcome_login_page.dart';
import 'package:dobrak_mandiri_app/features/dashboard/presentation/pages/cashier_dashboard_page.dart';
import 'package:dobrak_mandiri_app/features/dashboard/presentation/pages/inventory_dashboard_page.dart';
import 'package:dobrak_mandiri_app/features/dashboard/presentation/pages/owner_dashboard_page.dart';
import 'package:dobrak_mandiri_app/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Gateway autentikasi yang mengarahkan pengguna ke halaman sambutan atau ruang kerja peran.
class AuthGatewayPage extends StatelessWidget {
  const AuthGatewayPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        if (authProvider.isInitializing) {
          return const _SplashLoadingView();
        }

        final session = authProvider.session;
        if (session == null || !authProvider.isAuthenticated) {
          return const WelcomeLoginPage();
        }

        switch (session.role) {
          case UserRole.inventory:
            return const InventoryDashboardPage();
          case UserRole.owner:
            return const OwnerDashboardPage();
          case UserRole.cashier:
            return const CashierDashboardPage();
        }
      },
    );
  }
}

class _SplashLoadingView extends StatelessWidget {
  const _SplashLoadingView();

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const StelliformLogo(
              size: 72,
              semanticLabel: 'Logo STELLIFORM PT Dobrak Mandiri',
            ),
            const SizedBox(height: 18),
            Text(
              AppConstants.companyName,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: c.brandText,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    color: c.brandText,
                    strokeWidth: 2.2,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Memeriksa sesi login...',
                  style: TextStyle(fontSize: 13, color: c.mutedInk),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
