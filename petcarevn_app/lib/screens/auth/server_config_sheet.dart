import 'package:material_ui/material_ui.dart';

import '../../state/auth_store.dart';
import '../../theme/petcare_colors.dart';
import '../../theme/petcare_tokens.dart';
import '../../theme/petcare_typography.dart';
import '../../widgets/pet_buttons.dart';

/// Quick sheet to inspect or change the PetCareVN_BE base URL at runtime.
class ServerConfigSheet extends StatefulWidget {
  const ServerConfigSheet({super.key, required this.authStore});

  final AuthStore authStore;

  @override
  State<ServerConfigSheet> createState() => _ServerConfigSheetState();
}

class _ServerConfigSheetState extends State<ServerConfigSheet> {
  late final TextEditingController _urlCtrl;
  String? _error;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: widget.authStore.baseUrl);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final text = _urlCtrl.text.trim();
    final uri = Uri.tryParse(text);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      setState(
        () => _error = 'Vui lòng nhập URL hợp lệ (ví dụ: http://10.0.2.2:5050)',
      );
      return;
    }
    widget.authStore.updateBaseUrl(text);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: EdgeInsets.only(
        left: PetCareSpacing.pageMargin,
        right: PetCareSpacing.pageMargin,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.outlineVariant,
                  borderRadius: PetCareRadii.fullBorder,
                ),
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterLg),
            Text(
              'Địa chỉ máy chủ PetCareVN_BE',
              style: PetCareTypography.headlineMd.copyWith(
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Dùng 10.0.2.2:5050 cho Android Emulator, localhost:5050 cho Web/Windows/iOS, hoặc IP LAN khi test trên điện thoại thật.',
              style: PetCareTypography.bodySm.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('http://10.0.2.2:5050'),
                  onPressed: () {
                    setState(() {
                      _error = null;
                      _urlCtrl.text = 'http://10.0.2.2:5050';
                    });
                  },
                ),
                ActionChip(
                  label: const Text('http://localhost:5050'),
                  onPressed: () {
                    setState(() {
                      _error = null;
                      _urlCtrl.text = 'http://localhost:5050';
                    });
                  },
                ),
                ActionChip(
                  label: const Text('https://localhost:7050'),
                  onPressed: () {
                    setState(() {
                      _error = null;
                      _urlCtrl.text = 'https://localhost:7050';
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: PetCareSpacing.gutterMd),
            TextField(
              controller: _urlCtrl,
              keyboardType: TextInputType.url,
              style: PetCareTypography.monoSm.copyWith(color: colors.onSurface),
              decoration: InputDecoration(
                labelText: 'Base URL',
                hintText: 'http://192.168.1.10:5050',
                errorText: _error,
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterLg),
            PetPrimaryButton(
              label: 'Lưu địa chỉ API',
              expanded: true,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
