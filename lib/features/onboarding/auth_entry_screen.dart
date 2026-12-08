import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/motion/app_motion.dart';
import '../../app/router/router_names.dart';
import '../../app/theme/app_colors.dart';
import '../../core/supabase/supabase_service.dart';
import '../profile/data/local_profile_store.dart';
import 'onboarding_preferences.dart';
import '../../shared/widgets/app_loading_image.dart';

class AuthEntryScreen extends StatefulWidget {
  const AuthEntryScreen({super.key, required this.isRegister, this.redirectTo});

  final bool isRegister;
  final String? redirectTo;

  @override
  State<AuthEntryScreen> createState() => _AuthEntryScreenState();
}

class _AuthEntryScreenState extends State<AuthEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    if (!SupabaseService.isAvailable) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Login / Daftar belum tersedia saat offline. Lanjutkan sebagai Guest.',
          ),
        ),
      );
      return;
    }
    try {
      if (LocalProfileStore.isGuestSessionActive) {
        await LocalProfileStore().clearGuestMode();
        OnboardingPreferences.resetForNewSession();
      }
      final client = SupabaseService.client!;
      if (widget.isRegister) {
        await client.auth.signUp(
          email: _email.text.trim(),
          password: _password.text,
          data: {'display_name': _name.text.trim()},
        );
      } else {
        await client.auth.signInWithPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
      if (SupabaseService.currentUser == null) {
        if (!mounted) return;
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Belum ada sesi akun aktif. Silakan masuk kembali.'),
          ),
        );
        return;
      }
      if (!mounted) return;
      final destination = widget.redirectTo;
      context.go(
        destination != null && destination.startsWith('/app/')
            ? destination
            : RouteNames.home,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_authErrorMessage(error)),
        ),
      );
    }
  }

  String _authErrorMessage(Object error) {
    if (!SupabaseService.isAvailable) {
      return 'Akun lokal tidak dapat disimpan. Coba lagi.';
    }
    if (error is AuthException) {
      final message = error.message.toLowerCase();
      if (message.contains('invalid login credentials')) {
        return 'Email atau kata sandi salah.';
      }
      if (message.contains('already registered') ||
          message.contains('already been registered')) {
        return 'Email ini sudah terdaftar. Silakan masuk.';
      }
      if (message.contains('password')) return 'Kata sandi tidak memenuhi syarat.';
      return widget.isRegister
          ? 'Pendaftaran gagal. Periksa data dan coba lagi.'
          : 'Tidak dapat masuk. Periksa koneksi dan data akun.';
    }
    return 'Terjadi gangguan koneksi. Coba lagi.';
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isRegister ? 'Buat akun' : 'Masuk';
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: AppBar(
        backgroundColor: AppColors.homeBackground,
        foregroundColor: AppColors.homePrimaryText,
        leading: AppPressScale(
          child: IconButton(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(RouteNames.welcome);
              }
            },
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Kembali',
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            SizedBox(
              height: 178,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppLoadingImage(
                    path: 'assets/images/onboarding-musician.png',
                    fit: BoxFit.cover,
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xE6101012)],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 12,
                    child: Text(
                      'INDIE FREQUENCY',
                      style: GoogleFonts.oswald(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .5,
                        color: AppColors.warm100,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(
              title,
              style: GoogleFonts.oswald(
                fontSize: 36,
                color: AppColors.homePrimaryText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              SupabaseService.isAvailable
                  ? 'Masuk atau buat akun Indie Frequency dengan email dan kata sandi.'
                  : 'Lanjutkan sebagai tamu atau gunakan akun lokal di perangkat ini; fitur server autentikasi tidak tersedia.',
              style: const TextStyle(
                color: AppColors.homeSecondaryText,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  if (widget.isRegister) ...[
                    TextFormField(
                      controller: _name,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Nama'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Nama wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (value) =>
                        value == null ||
                            !RegExp(
                              r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                            ).hasMatch(value.trim())
                        ? 'Masukkan email yang valid.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(labelText: 'Kata sandi'),
                    validator: (value) => value == null || value.length < 6
                        ? 'Gunakan minimal 6 karakter.'
                        : null,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _saving ? null : _submit,
                      child: Text(
                        _saving ? 'MENYIMPANâ€¦' : title.toUpperCase(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => context.go(
                widget.isRegister
                    ? RouteNames.loginPath(widget.redirectTo ?? RouteNames.home)
                    : RouteNames.registerPath(
                        widget.redirectTo ?? RouteNames.home,
                      ),
              ),
              child: Text(
                widget.isRegister ? 'Sudah punya akun? Masuk' : 'Buat akun',
              ),
            ),
            TextButton(
              onPressed: () => context.go(RouteNames.home),
              child: const Text('Lanjut sebagai tamu'),
            ),
          ],
        ),
      ),
    );
  }
}
