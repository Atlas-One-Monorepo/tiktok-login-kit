/// A TikTok Login Kit scope identifier.
final class TikTokScope {
  const TikTokScope._(this.value);

  /// Creates a scope that a developer has enabled in TikTok Developer Center.
  factory TikTokScope.custom(String value) {
    if (value.isEmpty ||
        value.length > 128 ||
        value != value.trim() ||
        !_validScope.hasMatch(value)) {
      throw ArgumentError.value(value, 'value', 'Invalid TikTok scope.');
    }
    return TikTokScope._(value);
  }

  /// Basic public profile information approved by TikTok.
  static const userInfoBasic = TikTokScope._('user.info.basic');

  static final RegExp _validScope = RegExp(r'^[A-Za-z0-9._:-]+$');

  /// Identifier registered in TikTok Developer Center.
  final String value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is TikTokScope && value == other.value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'TikTokScope($value)';
}
