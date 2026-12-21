import 'package:flutter_test/flutter_test.dart';
import 'package:snapanswer/services/log_service.dart';

void main() {
  setUp(() {
    LogService.testMode = true;
    LogService.clear();
  });

  test('records entries with level and error', () {
    LogService.info('started');
    LogService.error('failed', StateError('boom'));

    expect(LogService.entries, hasLength(2));
    expect(LogService.entries.last.level, LogLevel.error);
    expect(LogService.entries.last.toString(), contains('boom'));
  });

  test('keeps only the newest maxEntries', () {
    for (var i = 0; i < LogService.maxEntries + 5; i++) {
      LogService.info('line $i');
    }
    expect(LogService.entries, hasLength(LogService.maxEntries));
    expect(LogService.entries.first.message, 'line 5');
  });
}
