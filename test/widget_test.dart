
import 'package:flutter_test/flutter_test.dart';
import 'package:study_flow/main.dart';

void main() {
  testWidgets('StudyFlow app starts', (tester) async {
    await tester.pumpWidget(const StudyFlowApp());

    expect(find.byType(StudyFlowApp), findsOneWidget);
  });
}
