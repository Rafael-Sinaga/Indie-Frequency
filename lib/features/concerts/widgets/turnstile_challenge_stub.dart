import 'package:flutter/widgets.dart';

class TurnstileChallenge extends StatelessWidget {
  const TurnstileChallenge({
    required this.siteKey,
    required this.onVerified,
    super.key,
  });
  final String siteKey;
  final ValueChanged<String> onVerified;
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
