import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/router_names.dart';
import '../../core/auth/auth_gate.dart';

Future<void> openMyTickets(BuildContext context) async {
  if (!context.mounted ||
      !requireAuthPrompt(context, redirectTo: RouteNames.myTickets)) {
    return;
  }
  context.go(RouteNames.myTickets);
}
