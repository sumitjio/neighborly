import 'package:flutter_test/flutter_test.dart';
import 'package:neighborly_admin/main.dart';

void main() {
  testWidgets('an unconfigured admin build explains how to connect Firebase', (
    tester,
  ) async {
    await tester.pumpWidget(const NeighborlyAdmin());
    await tester.pumpAndSettle();
    expect(find.text('Administration could not start'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
