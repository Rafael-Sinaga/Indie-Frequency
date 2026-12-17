import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indie_frequency/shared/widgets/app_feedback_popup.dart';

void main() {
  testWidgets('AppFeedbackPopup renders centered modal for success and error without SnackBar', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                TextButton(
                  onPressed: () => AppFeedbackPopup.success(
                    context,
                    title: 'Berhasil Disimpan',
                    message: 'Profil Anda telah diperbarui.',
                  ),
                  child: const Text('show-success'),
                ),
                TextButton(
                  onPressed: () => AppFeedbackPopup.error(
                    context,
                    title: 'Gagal Memuat',
                    message: 'Koneksi ke server gagal.',
                  ),
                  child: const Text('show-error'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Success popup
    await tester.tap(find.text('show-success'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('app-feedback-popup-success')), findsOneWidget);
    expect(find.text('Berhasil Disimpan'), findsOneWidget);
    expect(find.text('Profil Anda telah diperbarui.'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    final popupRect = tester.getRect(find.byKey(const ValueKey('app-feedback-popup-success')));
    final screenCenter = tester.getCenter(find.byType(Scaffold));
    expect((popupRect.center.dy - screenCenter.dy).abs(), lessThan(40));

    await tester.tap(find.byKey(const ValueKey('app-feedback-popup-confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('app-feedback-popup-success')), findsNothing);

    // Error popup
    await tester.tap(find.text('show-error'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('app-feedback-popup-error')), findsOneWidget);
    expect(find.text('Gagal Memuat'), findsOneWidget);
    expect(find.text('Koneksi ke server gagal.'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    await tester.tap(find.byKey(const ValueKey('app-feedback-popup-confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('app-feedback-popup-error')), findsNothing);
  });

  testWidgets('AppFeedbackPopup supports warning, info, and auto-dismiss', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => AppFeedbackPopup.info(
                context,
                title: 'Mengikuti',
                message: 'Sekarang mengikuti @indie',
                autoDismissAfter: const Duration(seconds: 2),
              ),
              child: const Text('show-info'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('show-info'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('app-feedback-popup-info')), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('app-feedback-popup-info')), findsNothing);
  });

  testWidgets('AppFeedbackPopup uses the root navigator above a modal sheet', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (sheetContext) => TextButton(
                  onPressed: () => AppFeedbackPopup.success(
                    sheetContext,
                    title: 'Profil berhasil disimpan',
                    message: 'Profil tersimpan di perangkat ini.',
                  ),
                  child: const Text('save-in-sheet'),
                ),
              ),
              child: const Text('open-sheet'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open-sheet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('save-in-sheet'));
    await tester.pumpAndSettle();

    expect(find.text('save-in-sheet'), findsOneWidget);
    expect(find.byKey(const ValueKey('app-feedback-popup-success')), findsOneWidget);
    expect(find.text('Profil berhasil disimpan'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });
}
