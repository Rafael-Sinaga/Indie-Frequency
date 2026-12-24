import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/motion/app_motion.dart';
import '../../app/router/router_names.dart';
import '../../core/supabase/supabase_service.dart';
import '../profile/data/local_profile_store.dart';
import 'onboarding_preferences.dart';
import '../../shared/widgets/app_feedback_popup.dart';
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
  bool _obscurePassword = true;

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
      AppFeedbackPopup.warning(
        context,
        title: 'Mode Offline',
        message:
            'Login / Daftar belum tersedia saat offline. Lanjutkan sebagai Guest.',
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
        final email = _email.text.trim();
        final displayName = _name.text.trim();
        final username = email.split('@').first;
        final response = await client.auth.signUp(
          email: email,
          password: _password.text,
          data: {'display_name': displayName},
        );
        final user = response.user;
        if (user != null) {
          await LocalProfileStore().initializeAccountProfile(
            displayName: displayName,
            username: username,
          );
          try {
            await SupabaseService.initializeProfile(
              userId: user.id,
              username: username,
              displayName: displayName,
            ).timeout(const Duration(seconds: 5));
          } catch (_) {}
        }
      } else {
        await LocalProfileStore().initializeAccountProfile(
          displayName: 'Tamu Indie',
          username: '@guest',
        );
        await client.auth.signInWithPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
        final user = SupabaseService.currentUser;
        if (user != null) {
          final emailPrefix = user.email?.split('@').first ?? 'listener';
          await LocalProfileStore().initializeAccountProfile(
            displayName:
                user.userMetadata?['display_name'] as String? ??
                'Indie Listener',
            username: user.userMetadata?['username'] as String? ?? emailPrefix,
          );
          await LocalProfileStore().syncFromRemote();
        }
      }
      if (SupabaseService.currentUser == null) {
        if (!mounted) return;
        setState(() => _saving = false);
        AppFeedbackPopup.warning(
          context,
          title: 'Sesi Belum Aktif',
          message: 'Belum ada sesi akun aktif. Silakan masuk kembali.',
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
      AppFeedbackPopup.error(
        context,
        title: 'Autentikasi Gagal',
        message: _authErrorMessage(error),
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
      if (message.contains('password'))
        return 'Kata sandi tidak memenuhi syarat.';
      return widget.isRegister
          ? 'Pendaftaran gagal. Periksa data dan coba lagi.'
          : 'Tidak dapat masuk. Periksa koneksi dan data akun.';
    }
    return 'Terjadi gangguan koneksi. Coba lagi.';
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isRegister ? 'Buat akun' : 'Masuk';
    const paper = Color(0xFFF7F3EB);
    const ink = Color(0xFF181615);
    const crimson = Color(0xFFC42537);
    const inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(14)),
      borderSide: BorderSide(color: Color(0x33231D19)),
    );
    return Scaffold(
      backgroundColor: paper,
      appBar: AppBar(
        backgroundColor: paper,
        foregroundColor: ink,
        elevation: 0,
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
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                width: double.infinity,
                height: 190,
                child: Stack(
                  fit: StackFit.passthrough,
                  children: [
                    AppLoadingImage(
                      path: 'assets/images/onboarding-musician.png',
                      fit: BoxFit.cover,
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Color(0xC7000000), Color(0x26000000)],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 18,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'ARSIP MUSIK INDEPENDEN',
                            style: GoogleFonts.spaceGrotesk(
                              color: paper.withValues(alpha: .9),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'INDIE FREQUENCY',
                            style: GoogleFonts.oswald(
                              fontSize: 32,
                              height: 1.1,
                              fontWeight: FontWeight.w700,
                              letterSpacing: .7,
                              color: paper,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFDFBF7),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0x33231D19)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: crimson.withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      widget.isRegister ? 'EDISI PENDENGAR' : 'AKSES KOMUNITAS',
                      style: GoogleFonts.spaceGrotesk(
                        color: crimson,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    style: GoogleFonts.oswald(
                      fontSize: 32,
                      height: 1.08,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    SupabaseService.isAvailable
                        ? 'Masuk atau buat akun Indie Frequency dengan email dan kata sandi.'
                        : 'Lanjutkan sebagai tamu atau gunakan akun lokal di perangkat ini; fitur server autentikasi tidak tersedia.',
                    style: const TextStyle(
                      color: Color(0xFF665D56),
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
                            decoration: _authInputDecoration(
                              label: 'Nama',
                              icon: Icons.person_outline_rounded,
                              border: inputBorder,
                              focusedBorder: inputBorder.copyWith(
                                borderSide: const BorderSide(
                                  color: crimson,
                                  width: 1.5,
                                ),
                              ),
                            ),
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
                          decoration: _authInputDecoration(
                            label: 'Email',
                            icon: Icons.mail_outline_rounded,
                            border: inputBorder,
                            focusedBorder: inputBorder.copyWith(
                              borderSide: const BorderSide(
                                color: crimson,
                                width: 1.5,
                              ),
                            ),
                          ),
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
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          decoration:
                              _authInputDecoration(
                                label: 'Kata sandi',
                                icon: Icons.lock_outline_rounded,
                                border: inputBorder,
                                focusedBorder: inputBorder.copyWith(
                                  borderSide: const BorderSide(
                                    color: crimson,
                                    width: 1.5,
                                  ),
                                ),
                              ).copyWith(
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Tampilkan kata sandi'
                                      : 'Sembunyikan kata sandi',
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: const Color(0xFF746B64),
                                  ),
                                ),
                              ),
                          validator: (value) =>
                              value == null || value.length < 6
                              ? 'Gunakan minimal 6 karakter.'
                              : null,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: crimson,
                              foregroundColor: paper,
                              shape: const StadiumBorder(),
                              textStyle: GoogleFonts.spaceGrotesk(
                                fontWeight: FontWeight.w700,
                                letterSpacing: .8,
                              ),
                            ),
                            onPressed: _saving ? null : _submit,
                            child: _saving
                                ? const CircularProgressIndicator(color: paper)
                                : Text(
                                    _saving
                                        ? 'MENYIMPANâ€¦'
                                        : title.toUpperCase(),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => context.go(
                  widget.isRegister
                      ? RouteNames.loginPath(
                          widget.redirectTo ?? RouteNames.home,
                        )
                      : RouteNames.registerPath(
                          widget.redirectTo ?? RouteNames.home,
                        ),
                ),
                child: Text(
                  widget.isRegister ? 'Sudah punya akun? Masuk' : 'Buat akun',
                  style: GoogleFonts.spaceGrotesk(
                    color: ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  const Expanded(child: Divider(color: Color(0x33231D19))),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'atau',
                      style: GoogleFonts.spaceGrotesk(
                        color: const Color(0xFF756C65),
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const Expanded(child: Divider(color: Color(0x33231D19))),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: ink,
                  side: const BorderSide(color: Color(0x55332923)),
                  shape: const StadiumBorder(),
                  textStyle: GoogleFonts.spaceGrotesk(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: () async {
                  await LocalProfileStore().enterGuestMode();
                  if (context.mounted) context.go(RouteNames.home);
                },
                child: const Text('Lanjut sebagai tamu'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _authInputDecoration({
    required String label,
    required IconData icon,
    required OutlineInputBorder border,
    required OutlineInputBorder focusedBorder,
  }) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: const Color(0xFF756C65), size: 20),
    filled: true,
    fillColor: const Color(0xFFFFFFFF).withValues(alpha: .68),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    border: border,
    enabledBorder: border,
    focusedBorder: focusedBorder,
    errorBorder: border.copyWith(
      borderSide: const BorderSide(color: Color(0xFFC42537)),
    ),
    focusedErrorBorder: border.copyWith(
      borderSide: const BorderSide(color: Color(0xFFC42537), width: 1.5),
    ),
  );
}
