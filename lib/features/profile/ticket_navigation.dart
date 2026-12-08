import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/router_names.dart';
import '../../core/supabase/supabase_service.dart';

Future<void> openMyTickets(BuildContext context) async {
  if (!context.mounted) return;
  if (SupabaseService.currentUser != null) {
    context.go(RouteNames.myTickets);
  } else {
    context.push(RouteNames.loginPath(RouteNames.myTickets));
  }
}
