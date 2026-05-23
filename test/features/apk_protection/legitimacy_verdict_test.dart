import 'package:firib_lock/features/apk_protection/data/models/legitimacy_verdict.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LegitimacyVerdict', () {
    test('isConcerning is true only for unverified and flagged', () {
      expect(LegitimacyVerdict.trusted.isConcerning, isFalse);
      expect(LegitimacyVerdict.selfApp.isConcerning, isFalse);
      expect(LegitimacyVerdict.systemApp.isConcerning, isFalse);
      expect(LegitimacyVerdict.unverified.isConcerning, isTrue);
      expect(LegitimacyVerdict.flagged.isConcerning, isTrue);
    });

    test('isAuditRelevant excludes self and system apps only', () {
      expect(LegitimacyVerdict.trusted.isAuditRelevant, isTrue);
      expect(LegitimacyVerdict.unverified.isAuditRelevant, isTrue);
      expect(LegitimacyVerdict.flagged.isAuditRelevant, isTrue);
      expect(LegitimacyVerdict.selfApp.isAuditRelevant, isFalse);
      expect(LegitimacyVerdict.systemApp.isAuditRelevant, isFalse);
    });

    test('uzbekLabel returns a non-empty localized label for every value', () {
      for (final v in LegitimacyVerdict.values) {
        expect(v.uzbekLabel, isNotEmpty);
      }
    });

    test('uzbekLabel never contains the literal "illegal" / "noqonuniy" for unverified', () {
      // Critical from R5: unverified must be soft-worded.
      expect(
        LegitimacyVerdict.unverified.uzbekLabel.toLowerCase(),
        isNot(contains('noqonuniy')),
      );
      expect(
        LegitimacyVerdict.unverified.uzbekLabel.toLowerCase(),
        isNot(contains('illegal')),
      );
    });

    test('storageKey roundtrips through fromStorageKey', () {
      for (final v in LegitimacyVerdict.values) {
        expect(LegitimacyVerdict.fromStorageKey(v.storageKey), v);
      }
    });

    test('fromStorageKey defaults to unverified for unknown input', () {
      expect(LegitimacyVerdict.fromStorageKey('nonsense'), LegitimacyVerdict.unverified);
      expect(LegitimacyVerdict.fromStorageKey(''), LegitimacyVerdict.unverified);
    });
  });
}
