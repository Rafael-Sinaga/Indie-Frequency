# Testing guide

Focused Flutter widget coverage is in `test/widget_test.dart`. It includes onboarding/navigation, guest ticket redirect, quantity and total continuity through local checkout and ticket detail, local profile/journal/collection interactions, artist links, and Discover interactions at a 393×852 logical-pixel viewport.

Run `flutter analyze` and `flutter test` after behavior changes. Last verified 2026-11-20: analyzer clean and all 23 widget tests pass. Chrome preview was visually opened at 393×852 and Home, Discover, and Artist Detail were observed; the console showed Flutter startup logs and no visible runtime exception. DevTools Issues listed two entries (one breaking-change item and one improvement); their details were not inspected. Physical-device, smaller-mobile, and desktop matrix: `NEEDS CONFIRMATION`.
