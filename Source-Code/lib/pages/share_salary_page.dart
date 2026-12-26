import 'package:material_ui/material_ui.dart';

class ShareSalaryPage extends StatelessWidget {
  const ShareSalaryPage({super.key, this.onNavigate});

  final ValueChanged<String>? onNavigate;

  @override
  Widget build(BuildContext context) =>
      const Center(child: Text('Share salary coming soon'));
}
