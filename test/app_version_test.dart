import 'package:app_pulse_kit/app_pulse_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppVersion', () {
    test('parses standard, v-prefixed, short, pre-release and build versions',
        () {
      expect(
        AppVersion.tryParse('1.2.3'),
        const AppVersion(major: 1, minor: 2, patch: 3),
      );
      expect(
        AppVersion.tryParse('v2.4.0+18'),
        const AppVersion(major: 2, minor: 4, patch: 0, buildNumber: 18),
      );
      expect(
        AppVersion.tryParse('3.1'),
        const AppVersion(major: 3, minor: 1, patch: 0),
      );
      expect(
        AppVersion.tryParse('1.0.0-beta.2+5'),
        const AppVersion(
          major: 1,
          minor: 0,
          patch: 0,
          preRelease: 'beta.2',
          buildNumber: 5,
        ),
      );
      expect(AppVersion.tryParse(''), isNull);
      expect(AppVersion.tryParse('abc.def'), isNull);
      expect(AppVersion.tryParse('1.2.3.4'), isNull);
    });

    test('compares semantic versions and pre-releases accurately', () {
      final v100Beta = AppVersion.parse('1.0.0-beta.1');
      final v100Beta2 = AppVersion.parse('1.0.0-beta.2');
      final v100 = AppVersion.parse('1.0.0');
      final v101 = AppVersion.parse('1.0.1');
      final v120 = AppVersion.parse('1.2.0');
      final v200 = AppVersion.parse('2.0.0');

      expect(v100Beta < v100Beta2, isTrue);
      expect(v100Beta2 < v100, isTrue);
      expect(v100 < v101, isTrue);
      expect(v101 < v120, isTrue);
      expect(v120 < v200, isTrue);
      expect(v200 > v100, isTrue);
    });

    test('compareWithBuild checks buildNumber when SemVer is equal', () {
      final a = AppVersion.parse('1.2.0+10');
      final b = AppVersion.parse('1.2.0+15');
      expect(a.compareTo(b), 0);
      expect(a.compareWithBuild(b), lessThan(0));
      expect(b.compareWithBuild(a), greaterThan(0));
    });
  });
}
