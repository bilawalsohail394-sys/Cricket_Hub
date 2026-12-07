import 'package:flutter_test/flutter_test.dart';

import 'package:cricket_hub/core/formatting.dart';

void main() {
  group('formatOvers', () {
    test('formats complete overs and remaining legal balls', () {
      expect(formatOvers(0), '0.0');
      expect(formatOvers(6), '1.0');
      expect(formatOvers(22), '3.4');
      expect(formatOvers(125), '20.5');
    });

    test('rejects negative ball counts', () {
      expect(() => formatOvers(-1), throwsArgumentError);
    });
  });
}
