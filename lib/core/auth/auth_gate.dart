import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/router_names.dart';
import '../supabase/supabase_service.dart';

const authRequiredMessage =
    'Untuk mengakses fitur ini, Anda harus login/daftar terlebih dahulu.';

/// Returns true for an authenticated user; otherwise explains the gate and
/// offers a direct route to the login / registration screen.
bool requireAuthPrompt(BuildContext context, {String? redirectTo}) {
  if (SupabaseService.currentUser != null) return true;

  unawaited(
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFFFFFDF9),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Akses fitur'),
        content: const Text(authRequiredMessage),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              if (!context.mounted) return;
              context.push(
                RouteNames.loginPath(redirectTo ?? RouteNames.home),
              );
            },
            child: const Text('Masuk / Daftar'),
          ),
        ],
      ),
    ),
  );
  return false;
}
