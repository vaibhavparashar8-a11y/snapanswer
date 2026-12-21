import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Severity of a [LogEntry].
enum LogLevel { info, warning, error }

/// One log line kept in memory for debugging.
@immutable
class LogEntry {
  const LogEntry(this.level, this.message, {this.error, required this.time});

  final LogLevel level;
  final String message;
  final Object? error;
  final DateTime time;

  @override
  String toString() =>
      '${time.toIso8601String()} ${level.name.toUpperCase()} $message'
      '${error == null ? '' : ' — $error'}';
}

/// App-wide logger. Every caught exception goes through here — never a silent
/// `catch (_) {}` (see CLAUDE.md).
///
/// Never pass secrets (API keys, tokens) or the user's question text to it.
abstract final class LogService {
  /// Most recent entries, newest last. Capped at [maxEntries].
  static final List<LogEntry> entries = <LogEntry>[];

  static const int maxEntries = 200;

  /// When true nothing is printed to the console (tests).
  static bool testMode = false;

  static void info(String message) => _add(LogLevel.info, message);

  static void warning(String message, [Object? error]) =>
      _add(LogLevel.warning, message, error);

  static void error(String message, [Object? error, StackTrace? stack]) =>
      _add(LogLevel.error, message, error, stack);

  static void clear() => entries.clear();

  static void _add(
    LogLevel level,
    String message, [
    Object? error,
    StackTrace? stack,
  ]) {
    final entry = LogEntry(level, message, error: error, time: DateTime.now());
    entries.add(entry);
    if (entries.length > maxEntries) {
      entries.removeAt(0);
    }
    if (!testMode) {
      developer.log(
        message,
        name: 'SnapAnswer',
        level: switch (level) {
          LogLevel.info => 800,
          LogLevel.warning => 900,
          LogLevel.error => 1000,
        },
        error: error,
        stackTrace: stack,
      );
    }
  }
}
