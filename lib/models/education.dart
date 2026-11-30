import 'package:json_annotation/json_annotation.dart';

part 'education.g.dart';

/// One education entry, synchronized with the Django REST Framework
/// endpoint `/api/v1/education/` (`EducationSerializer` in Django).
///
/// This is the Assignment 9 section (the tutorial's "Project" is Experience
/// in this app), and it backs the Assignment 8 `EducationFormPage`.
///
/// `FieldRename.snake` maps Dart camelCase fields to DRF snake_case keys,
/// e.g. `startedAt` <-> `started_at`, so no key is typed by hand.
@JsonSerializable(fieldRename: FieldRename.snake)
class Education {
  const Education({
    required this.institution,
    required this.level,
    required this.description,
    required this.startedAt,
    this.program,
    this.logo,
    this.endedAt,
    this.id,
  });

  factory Education.fromJson(Map<String, dynamic> json) =>
      _$EducationFromJson(json);

  /// Level values accepted by Django (`Education.LEVEL_CHOICES`), mapped to
  /// their display labels.
  ///
  /// The JSON always carries the **key** (`high_school`). The Assignment 8
  /// form used to keep the label (`'High School'`), and Django answers 400
  /// ("not a valid choice") to that, so the UI shows labels but stores keys.
  static const Map<String, String> levels = {
    'university': 'University',
    'high_school': 'High School',
    'middle_school': 'Middle School',
  };

  /// UUID assigned by the server. Never sent in a POST/PATCH body: the id
  /// belongs in the URL (`/education/<id>/`), and Django marks it read-only.
  @JsonKey(includeToJson: false)
  final String? id;

  final String institution;

  /// Optional in Django (`null=True`). Kept as `null` (not `""`) so the
  /// database has a single "no program" value and the round trip is exact.
  final String? program;

  /// One of the keys in [levels], e.g. `university`. If a server ever omits
  /// it, Django's model default (`university`) is used.
  @JsonKey(defaultValue: 'university')
  final String level;

  final String description;

  /// Optional logo URL. Sent as `null` when empty: Django would also accept
  /// `""` (`blank=True`), but then "no logo" could be stored two ways, and
  /// every reader (website template, detail screen) would have to check
  /// both before calling `Image.network`.
  final String? logo;

  /// Django `DateField`: a calendar date, no time and no timezone.
  @JsonKey(fromJson: _dateFromJson, toJson: _dateToJson)
  final DateTime startedAt;

  /// `null` means the education is still ongoing ("Present").
  @JsonKey(fromJson: _nullableDateFromJson, toJson: _nullableDateToJson)
  final DateTime? endedAt;

  /// Display label of [level], falling back to the raw value.
  String get levelLabel => levels[level] ?? level;

  /// Whether there is no end date yet.
  bool get isOngoing => endedAt == null;

  /// "2025 – Present" or "2022 – 2025", used on the list cards.
  String get yearRange =>
      '${startedAt.year} – ${isOngoing ? 'Present' : endedAt!.year}';

  Map<String, dynamic> toJson() => _$EducationToJson(this);
}

/// Sends a date as `yyyy-MM-dd`, taken from the **local** calendar date.
///
/// Why not `toUtc().toIso8601String()` like Experience? Experience uses a
/// `DateTimeField`, but Education uses a `DateField`:
/// 1. DRF's `DateField` rejects a datetime string such as
///    `2025-08-17T17:00:00.000Z` with 400 ("Date has wrong format").
/// 2. Even if it accepted it, converting to UTC shifts the day: the date
///    picker returns local midnight, and in Jakarta (UTC+7) 18 Aug 00:00
///    local is 17 Aug 17:00 UTC, which is the *previous day*.
/// Reading year/month/day straight from the local value avoids both.
String _dateToJson(DateTime value) {
  final y = value.year.toString().padLeft(4, '0');
  final m = value.month.toString().padLeft(2, '0');
  final d = value.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String? _nullableDateToJson(DateTime? value) =>
    value == null ? null : _dateToJson(value);

/// Parses Django's `yyyy-MM-dd` into a local date at midnight.
///
/// `DateTime.parse('2025-08-18')` already gives local midnight; rebuilding
/// it from year/month/day also drops any time part, so a value that
/// arrives as a full datetime still becomes the same calendar date.
DateTime _dateFromJson(String value) {
  final parsed = DateTime.parse(value);
  return DateTime(parsed.year, parsed.month, parsed.day);
}

DateTime? _nullableDateFromJson(String? value) =>
    value == null ? null : _dateFromJson(value);
