import 'package:chuong5_firebase_lab/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Lab home screen renders all exercises', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Chương 5: Firebase Lab'), findsOneWidget);
    expect(find.text('Firebase Authentication'), findsOneWidget);
    expect(find.text('Firebase Storage Upload'), findsOneWidget);
    expect(find.text('Quản lý Sản phẩm (Products)'), findsOneWidget);
    expect(find.text('Ví điện tử Zhippay'), findsOneWidget);
  });
}
