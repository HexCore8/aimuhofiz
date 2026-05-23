/// Trust verdict assigned to an installed application.
///
/// - [trusted]: Confirmed via Play Store (or other trusted alternative store).
/// - [unverified]: Not in the trusted set; we could not confirm. Yellow tier — warn
///   but NEVER label as "illegal" in user copy.
/// - [flagged]: Known-bad. Red tier — explicit malware/fraud warning.
/// - [selfApp]: This application itself. Excluded from audits.
/// - [systemApp]: Pre-installed by the OS / OEM. Excluded from audits.
enum LegitimacyVerdict {
  trusted,
  unverified,
  flagged,
  selfApp,
  systemApp;

  /// Whether this verdict should surface in the user-facing audit modal.
  bool get isConcerning =>
      this == LegitimacyVerdict.unverified || this == LegitimacyVerdict.flagged;

  /// Whether the app should appear at all in audit results.
  bool get isAuditRelevant =>
      this != LegitimacyVerdict.selfApp && this != LegitimacyVerdict.systemApp;

  /// Uzbek user-facing label.
  String get uzbekLabel {
    switch (this) {
      case LegitimacyVerdict.trusted:
        return 'Ishonchli';
      case LegitimacyVerdict.unverified:
        return 'Tasdiqlanmagan';
      case LegitimacyVerdict.flagged:
        return 'Xavfli';
      case LegitimacyVerdict.selfApp:
        return 'Bu ilova';
      case LegitimacyVerdict.systemApp:
        return 'Tizim ilovasi';
    }
  }

  /// Persistence-friendly string for Drift cache.
  String get storageKey => name;

  static LegitimacyVerdict fromStorageKey(String value) {
    return LegitimacyVerdict.values.firstWhere(
      (v) => v.name == value,
      orElse: () => LegitimacyVerdict.unverified,
    );
  }
}
