import 'package:flutter_test/flutter_test.dart';
import 'package:snapanswer/controllers/scan_controller.dart';
import 'package:snapanswer/models/ocr_models.dart';
import 'package:snapanswer/repositories/ocr_repository.dart';
import 'package:snapanswer/services/log_service.dart';
import 'package:snapanswer/utils/ocr_layout.dart';
import 'package:snapanswer/utils/user_messages.dart';

import '../fakes/fake_ocr.dart';

class _FakeRepo implements OcrRepository {
  _FakeRepo(this.result);

  Object result;
  int calls = 0;

  @override
  Future<OcrLayout> scan(String imagePath) async {
    calls++;
    final r = result;
    if (r is OcrLayout) return r;
    throw r;
  }
}

void main() {
  setUp(() => LogService.testMode = true);

  final layout = buildLayout([
    fakeBlock(const [PageLine('Question?', col: 0, row: 0)]),
  ]);

  test('scan success exposes the layout', () async {
    final c = ScanController(repository: _FakeRepo(layout));
    final states = <ScanStatus>[];
    c.addListener(() => states.add(c.status));
    await c.scan('/x.jpg');
    expect(states, [ScanStatus.scanning, ScanStatus.done]);
    expect(c.layout.text, 'Question?');
  });

  test('no text is a specific error', () async {
    final c = ScanController(repository: _FakeRepo(OcrLayout.empty));
    await c.scan('/x.jpg');
    expect(c.status, ScanStatus.error);
    expect(c.errorMessage, UserMessages.noTextFound);
  });

  test('OCR exception is logged and becomes a user message', () async {
    LogService.clear();
    final repo = _FakeRepo(StateError('ml kit crashed'));
    final c = ScanController(repository: repo);
    await c.scan('/x.jpg');
    expect(c.status, ScanStatus.error);
    expect(c.errorMessage, UserMessages.ocrFailed);
    expect(LogService.entries.last.message, 'OCR failed');

    repo.result = layout;
    await c.retry();
    expect(repo.calls, 2);
    expect(c.status, ScanStatus.done);
  });

  test('a result arriving after dispose is ignored', () async {
    final c = ScanController(repository: _FakeRepo(layout));
    final future = c.scan('/x.jpg');
    c.dispose();
    await future; // must not throw "used after dispose"
  });
}
