import 'dart:core';

import 'package:meta/meta.dart';
import 'package:tonik_util/src/decoding/decoding_exception.dart';

/// A DateTime implementation that supports fixed timezone offsets.
///
/// This class provides timezone-aware DateTime functionality with a fixed
/// offset from UTC.
/// It implements the DateTime interface by delegating to an internal UTC
/// DateTime object and applying offset adjustments for local time operations.
@immutable
class const OffsetDateTime._fromUtc(
  /// The canonical UTC representation of this datetime.
  ///
  /// This represents the same moment in time as this [OffsetDateTime],
  /// but in UTC time zone.
  final DateTime _utcDateTime, {

  /// The timezone offset from UTC.
  ///
  /// Positive values are east of UTC, negative values are west of UTC.
  /// For example, an offset of +5 hours would be Duration(hours: 5).
  required final Duration offset,

  @override required final String timeZoneName,
}) implements DateTime {
  /// The [dateTime] is interpreted as being in the timezone specified
  /// by [offset]. The resulting [OffsetDateTime] will represent the same
  /// moment in time, but with the specified offset.
  factory from(
    DateTime dateTime, {
    required Duration offset,
    String? timeZoneName,
  }) => OffsetDateTime._fromUtc(
    dateTime.isUtc ? dateTime : _toUtcDateTime(dateTime, offset),
    offset: offset,
    timeZoneName: timeZoneName ?? _generateTimeZoneName(offset),
  );

  /// Parses a datetime string with timezone offset.
  factory _parseWithTimezoneOffset(
    String input,
    RegExpMatch timezoneMatch, {
    required String originalInput,
  }) {
    final offsetString = timezoneMatch.group(0)!;
    final offset = _parseTimezoneOffset(offsetString);

    try {
      final localInput = input.substring(0, timezoneMatch.start);
      DateTime parseWithOffset(Duration parseOffset) {
        final suffix = parseOffset == Duration.zero
            ? 'Z'
            : _generateTimeZoneName(parseOffset).substring(3);
        return DateTime.parse('$localInput$suffix');
      }

      var parseOffset = Duration(minutes: offset.inMinutes);
      DateTime parsed;
      try {
        parsed = parseWithOffset(parseOffset);
      } on FormatException {
        if (offset == parseOffset) rethrow;
        // The intermediate instant can exceed DateTime's range even when
        // applying the offset seconds produces a representable instant.
        parseOffset += Duration(minutes: offset.isNegative ? -1 : 1);
        parsed = parseWithOffset(parseOffset);
      }
      final utcMicroseconds =
          parsed.microsecondsSinceEpoch - (offset - parseOffset).inMicroseconds;
      // DateTime supports 100,000,000 days on either side of the Unix epoch.
      if (utcMicroseconds.abs() > 8640000000000000000) {
        throw const FormatException('Datetime offset is out of range');
      }
      final utcDateTime = DateTime.fromMicrosecondsSinceEpoch(
        utcMicroseconds,
        isUtc: true,
      );
      return OffsetDateTime._fromUtc(
        utcDateTime,
        offset: offset,
        timeZoneName: _generateTimeZoneName(offset),
      );
    } on FormatException {
      throw InvalidFormatException(
        value: originalInput,
        format: 'ISO8601 datetime format',
      );
    }
  }

  /// Parses an ISO8601 datetime string with timezone support.
  ///
  /// Always returns an [OffsetDateTime] object:
  /// - For strings ending with 'Z': OffsetDateTime with zero offset (UTC)
  /// - For strings without timezone: OffsetDateTime with system timezone offset
  /// - For strings with timezone offset: OffsetDateTime with the specified
  ///   offset
  ///
  /// Throws [DecodingException] if the string is not a valid ISO8601 format.
  ///
  /// Examples:
  /// ```dart
  /// OffsetDateTime.parse('2023-12-25T15:30:45Z'); // OffsetDateTime (UTC)
  /// OffsetDateTime.parse('2023-12-25T15:30:45'); // OffsetDateTime (system timezone)
  /// OffsetDateTime.parse('2023-12-25T15:30:45+05:30'); // OffsetDateTime (+05:30)
  /// ```
  static OffsetDateTime parse(String input) {
    if (input.isEmpty) {
      throw const InvalidFormatException(
        value: '',
        format: 'ISO8601 datetime string',
      );
    }

    // DateTime.parse rejects the RFC 3339 lowercase 't' separator. Only a 't'
    // sitting between two digits is the genuine date/time separator; matching
    // bare 't' would clobber non-separator characters in malformed input.
    final normalizedInput = input.replaceFirst(RegExp(r'(?<=\d)t(?=\d)'), 'T');

    final timezoneRegex = RegExp(
      r'[+-]\d{2}(?::\d{2}(?::\d{2}(?:[.,]\d+)?)?|\d{2}(?:\d{2}(?:[.,]\d+)?)?)?$',
    );
    final timezoneMatch = normalizedInput.contains(RegExp('[T ]'))
        ? timezoneRegex.firstMatch(normalizedInput)
        : null;

    if (timezoneMatch != null) {
      return OffsetDateTime._parseWithTimezoneOffset(
        normalizedInput,
        timezoneMatch,
        originalInput: input,
      );
    }

    try {
      final dateTime = DateTime.parse(normalizedInput);

      if (dateTime.isUtc) {
        return OffsetDateTime.from(dateTime, offset: Duration.zero);
      } else {
        return OffsetDateTime.from(dateTime, offset: dateTime.timeZoneOffset);
      }
    } on FormatException {
      throw InvalidFormatException(
        value: input,
        format: 'ISO8601 datetime format',
      );
    }
  }

  static Duration _parseTimezoneOffset(String offsetString) {
    final normalized = offsetString
        .split(RegExp('[.,]'))
        .first
        .replaceAll(':', '');

    if (normalized.length != 3 &&
        normalized.length != 5 &&
        normalized.length != 7) {
      throw InvalidFormatException(
        value: offsetString,
        format: '±HH, ±HHMM, ±HH:MM, ±HHMMSS, or ±HH:MM:SS timezone offset',
      );
    }

    final sign = normalized[0] == '+' ? 1 : -1;
    final hoursStr = normalized.substring(1, 3);
    final minutesStr = normalized.length == 3
        ? '00'
        : normalized.substring(3, 5);

    final hours = int.parse(hoursStr);
    final minutes = int.parse(minutesStr);
    final seconds = normalized.length == 7
        ? int.parse(normalized.substring(5, 7))
        : 0;

    if (hours < 0 || hours > 23) {
      throw InvalidFormatException(
        value: offsetString,
        format: 'timezone offset hours must be between 00 and 23',
      );
    }

    if (minutes < 0 || minutes > 59) {
      throw InvalidFormatException(
        value: offsetString,
        format: 'timezone offset minutes must be between 00 and 59',
      );
    }

    if (seconds > 59) {
      throw InvalidFormatException(
        value: offsetString,
        format: 'timezone offset seconds must be between 00 and 59',
      );
    }

    return Duration(
      hours: sign * hours,
      minutes: sign * minutes,
      seconds: sign * seconds,
    );
  }

  /// Converts a local DateTime with an offset to UTC DateTime.
  static DateTime _toUtcDateTime(DateTime localDateTime, Duration offset) {
    final localFieldsAsUtc = DateTime.utc(
      localDateTime.year,
      localDateTime.month,
      localDateTime.day,
      localDateTime.hour,
      localDateTime.minute,
      localDateTime.second,
      localDateTime.millisecond,
      localDateTime.microsecond,
    );
    return localFieldsAsUtc.subtract(offset);
  }

  /// Generates a timezone name from an offset.
  ///
  /// Returns 'UTC' for zero offset, otherwise returns a UTC-based formatted
  /// offset like 'UTC+05:30' or 'UTC-08:00'.
  static String _generateTimeZoneName(Duration offset) {
    if (offset == Duration.zero) {
      return 'UTC';
    }

    final hours = offset.inHours;
    final minutes = offset.inMinutes.abs() % 60;
    final sign = hours < 0 || (hours == 0 && offset.isNegative) ? '-' : '+';
    final absHours = hours.abs();

    final hourPart = absHours.toString().padLeft(2, '0');
    final minutePart = minutes.toString().padLeft(2, '0');
    final seconds = offset.inSeconds.abs() % 60;
    final secondsSuffix = seconds == 0 ? '' : ':${_twoDigits(seconds)}';
    return 'UTC$sign$hourPart:$minutePart$secondsSuffix';
  }

  @override
  OffsetDateTime toUtc() {
    if (offset == Duration.zero) {
      return this;
    }
    return OffsetDateTime._fromUtc(
      _utcDateTime,
      offset: Duration.zero,
      timeZoneName: 'UTC',
    );
  }

  @override
  DateTime toLocal() =>
      DateTime.fromMicrosecondsSinceEpoch(microsecondsSinceEpoch);

  @override
  int get millisecondsSinceEpoch => _utcDateTime.millisecondsSinceEpoch;

  @override
  int get microsecondsSinceEpoch => _utcDateTime.microsecondsSinceEpoch;

  @override
  bool get isUtc => offset == Duration.zero;

  @override
  OffsetDateTime add(Duration duration) {
    final newUtcDateTime = _utcDateTime.add(duration);
    return OffsetDateTime._fromUtc(
      newUtcDateTime,
      offset: offset,
      timeZoneName: timeZoneName,
    );
  }

  @override
  OffsetDateTime subtract(Duration duration) {
    final newUtcDateTime = _utcDateTime.subtract(duration);
    return OffsetDateTime._fromUtc(
      newUtcDateTime,
      offset: offset,
      timeZoneName: timeZoneName,
    );
  }

  @override
  Duration difference(DateTime other) =>
      _utcDateTime.difference(_toNative(other));

  @override
  bool isBefore(DateTime other) => _utcDateTime.isBefore(_toNative(other));

  @override
  bool isAfter(DateTime other) => _utcDateTime.isAfter(_toNative(other));

  @override
  bool isAtSameMomentAs(DateTime other) =>
      _utcDateTime.isAtSameMomentAs(_toNative(other));

  @override
  int compareTo(DateTime other) => _utcDateTime.compareTo(_toNative(other));

  /// Whether [other] is the same instant and has the same [isUtc] value.
  ///
  /// Use [isAtSameMomentAs] to compare only the instant.
  // Native DateTime also compares isUtc; ignoring it makes == asymmetric.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DateTime && isUtc == other.isUtc && isAtSameMomentAs(other);

  @override
  int get hashCode => _utcDateTime.hashCode;

  @override
  Duration get timeZoneOffset => offset;

  DateTime get _localDateTime => _utcDateTime.add(offset);

  @override
  int get year => _localDateTime.year;

  @override
  int get month => _localDateTime.month;

  @override
  int get day => _localDateTime.day;

  @override
  int get hour => _localDateTime.hour;

  @override
  int get minute => _localDateTime.minute;

  @override
  int get second => _localDateTime.second;

  @override
  int get millisecond => _localDateTime.millisecond;

  @override
  int get microsecond => _localDateTime.microsecond;

  @override
  int get weekday => _localDateTime.weekday;

  @override
  String toString() => _toString(iso8601: false);

  @override
  String toIso8601String() => _toString();

  String _toString({bool iso8601 = true}) {
    final local = _localDateTime;
    final y = _fourDigits(local.year);
    final m = _twoDigits(local.month);
    final d = _twoDigits(local.day);
    final sep = iso8601 ? 'T' : ' ';
    final h = _twoDigits(local.hour);
    final min = _twoDigits(local.minute);
    final sec = _twoDigits(local.second);
    final ms = _threeDigits(local.millisecond);
    final us = local.microsecond == 0 ? '' : _threeDigits(local.microsecond);

    if (isUtc || offset == Duration.zero) {
      return '$y-$m-$d$sep$h:$min:$sec.$ms${us}Z';
    } else {
      final offsetSign = offset.isNegative ? '-' : '+';
      final offsetAbs = offset.abs();
      final offsetHours = offsetAbs.inHours;
      final offsetMinutes = offsetAbs.inMinutes % 60;
      final offH = _twoDigits(offsetHours);
      final offM = _twoDigits(offsetMinutes);
      final offsetSeconds = offsetAbs.inSeconds % 60;
      final secondsSuffix = offsetSeconds == 0
          ? ''
          : ':${_twoDigits(offsetSeconds)}';

      return '$y-$m-$d$sep$h:$min:$sec.$ms$us$offsetSign$offH:$offM'
          '$secondsSuffix';
    }
  }

  static String _fourDigits(int n) {
    final absN = n.abs();
    final sign = n < 0 ? '-' : '';
    if (absN >= 1000) return '$n';
    if (absN >= 100) return '${sign}0$absN';
    if (absN >= 10) return '${sign}00$absN';
    return '${sign}000$absN';
  }

  static String _threeDigits(int n) {
    if (n >= 100) return '$n';
    if (n >= 10) return '0$n';
    return '00$n';
  }

  static String _twoDigits(int n) {
    if (n >= 10) return '$n';
    return '0$n';
  }

  /// Returns the native [DateTime] object.
  static DateTime _toNative(DateTime t) =>
      t is OffsetDateTime ? t._utcDateTime : t;
}
