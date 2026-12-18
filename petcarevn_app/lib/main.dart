import 'package:material_ui/material_ui.dart';

import 'screens/app_shell.dart';
import 'screens/auth/auth_screen.dart';
import 'state/auth_store.dart';
import 'state/petcare_store.dart';
import 'theme/petcare_theme.dart';

void main() {
  runApp(PetCareVnApp());
}

class PetCareVnApp extends StatelessWidget {
  factory PetCareVnApp({
    Key? key,
    PetCareStore? store,
    AuthStore? authStore,
  }) {
    final resolvedAuth = authStore ?? AuthStore();
    final resolvedStore = store ?? PetCareStore(authStore: resolvedAuth);
    return PetCareVnApp._internal(
      key: key,
      store: resolvedStore,
      authStore: resolvedAuth,
    );
  }

  const PetCareVnApp._internal({
    super.key,
    required this.store,
    required this.authStore,
  });

  final PetCareStore store;
  final AuthStore authStore;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([store, authStore]),
      builder: (context, _) {
        return MaterialApp(
          title: 'PetCare VN',
          debugShowCheckedModeBanner: false,
          themeMode: store.themeMode,
          theme: PetCareTheme.light(),
          darkTheme: PetCareTheme.dark(),
          home: authStore.isAuthenticated
              ? PetCareAppShell(store: store, authStore: authStore)
              : AuthScreen(authStore: authStore),
        );
      },
    );
  }
}
