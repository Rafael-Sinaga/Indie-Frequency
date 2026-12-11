import 'package:flutter_test/flutter_test.dart';
import 'package:indie_frequency/core/supabase/supabase_service.dart';

void main() {
  test('profile text arrays parse Dart lists and PostgreSQL array strings', () {
    expect(SupabaseService.parsePostgresTextArray(['Reality Club', ' Barasuara ']),
        ['Reality Club', 'Barasuara']);
    expect(SupabaseService.parsePostgresTextArray(r'{Reality Club,"Barasuara, Live",Hindia}'),
        ['Reality Club', 'Barasuara, Live', 'Hindia']);
    expect(SupabaseService.normalizeGenres(r'{indie rock,LO-FI,"shoegaze",unsupported}'),
        ['Indie Rock', 'Lo-Fi', 'Shoegaze']);
  });
}
