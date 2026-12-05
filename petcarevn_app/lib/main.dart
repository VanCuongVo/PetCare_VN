import 'package:material_ui/material_ui.dart';

import 'screens/app_shell.dart';
import 'state/petcare_store.dart';
import 'theme/petcare_theme.dart';

void main() {
  runApp(PetCareVnApp());
}

class PetCareVnApp extends StatelessWidget {
  PetCareVnApp({super.key, PetCareStore? store})
    : store = store ?? PetCareStore();

  final PetCareStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return MaterialApp(
          title: 'PetCare VN',
          debugShowCheckedModeBanner: false,
          themeMode: store.themeMode,
          theme: PetCareTheme.light(),
          darkTheme: PetCareTheme.dark(),
          home: PetCareAppShell(store: store),
        );
      },
    );
  }
}
