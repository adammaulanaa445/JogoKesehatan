import 'package:flutter_test/flutter_test.dart';
import 'package:jogo_kesehatan/main.dart';

void main() {
  testWidgets('Layar login tampil saat belum login', (WidgetTester tester) async {
    await tester.pumpWidget(const JogoApp(loggedIn: false));

    expect(find.text('Selamat Datang'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });
}