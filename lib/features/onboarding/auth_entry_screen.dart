import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/motion/app_motion.dart';
import '../../app/router/router_names.dart';
import '../../app/theme/app_colors.dart';

/// A scoped destination until the real authentication feature is implemented.
class AuthEntryScreen extends StatelessWidget {
  const AuthEntryScreen({super.key, required this.isRegister});

  final bool isRegister;

  @override
  Widget build(BuildContext context) {
    final title = isRegister ? 'Buat akun' : 'Masuk';
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: AppBar(
        backgroundColor: AppColors.homeBackground,
        foregroundColor: AppColors.homePrimaryText,
        leading: AppPressScale(
          child: IconButton(
            onPressed: () => context.go(RouteNames.welcome),
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Kembali ke Welcome',
          ),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: GoogleFonts.oswald(
                  fontSize: 36,
                  color: AppColors.homePrimaryText,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Fitur akun akan tersedia pada tahap berikutnya.',
                textAlign: TextAlign.center,
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 15,
                  color: AppColors.homeSecondaryText,
                ),
              ),
              const SizedBox(height: 24),
              AppPressScale(
                child: TextButton(
                  onPressed: () => context.go(
                    isRegister ? RouteNames.login : RouteNames.register,
                  ),
                  child: Text(
                    isRegister ? 'Sudah punya akun? Masuk' : 'Buat akun',
                    style: GoogleFonts.spaceGrotesk(
                      color: AppColors.homeAccent,
                    ),
                  ),
                ),
              ),
              AppPressScale(
                child: TextButton(
                  onPressed: () => context.go(RouteNames.home),
                  child: Text(
                    'Lanjut sebagai tamu',
                    style: GoogleFonts.spaceGrotesk(
                      color: AppColors.homeSecondaryText,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
