import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'api/api_client.dart';
import 'api/secure_token_store.dart';
import 'core/theme.dart';
import 'shell.dart';
import 'state/app_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient(store: SecureTokenStore());
  final state = AppState(api: api);
  state.bootstrap();
  runApp(FinancePlannerApp(state: state));
}

class FinancePlannerApp extends StatelessWidget {
  final AppState state;
  const FinancePlannerApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: state,
      child: MaterialApp(
        title: 'Personal Finance',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const RootGate(),
      ),
    );
  }
}
