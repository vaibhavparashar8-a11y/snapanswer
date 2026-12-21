import 'package:flutter_test/flutter_test.dart';
import 'package:snapanswer/app.dart';

void main() {
  testWidgets('app starts on the home screen', (tester) async {
    await tester.pumpWidget(const SnapAnswerApp());
    await tester.pumpAndSettle();
    expect(find.text('SnapAnswer'), findsOneWidget);
  });
}
