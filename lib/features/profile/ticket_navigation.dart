import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/router_names.dart';
import '../onboarding/local_auth_store.dart';

Future<void> openMyTickets(BuildContext context) async {
  final signedIn = await LocalAuthStore().isAuthenticated();
  if (!context.mounted) return;
  if (signedIn) {
    context.go(RouteNames.myTickets);
  } else {
    context.push(RouteNames.loginPath(RouteNames.myTickets));
  }
}
