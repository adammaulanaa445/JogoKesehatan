import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'services/api_client.dart';
import 'theme.dart';
import 'views/login_view.dart';
import 'views/pasien_shell.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await AppConfig.load();
  final loggedIn = await Session.load();

  // Token kedaluwarsa / ditolak server -> kembali ke login.
  ApiClient.onUnauthorized = () {
    navigatorKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginView()), (r) => false);
  };

  runApp(JogoApp(loggedIn: loggedIn));
}

class JogoApp extends StatelessWidget {
  final bool loggedIn;
  const JogoApp({super.key, required this.loggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jogo Kesehatan',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: buildAppTheme(),
      home: loggedIn ? const PasienShell() : const LoginView(),
    );
  }
}