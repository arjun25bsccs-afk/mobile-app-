import 'package:material_ui/material_ui.dart';

class BenchmarkPage extends StatelessWidget {
  const BenchmarkPage({super.key, this.onNavigate});

  final ValueChanged<String>? onNavigate;

  @override
  Widget build(BuildContext context) =>
      const Center(child: Text('Salary benchmark coming soon'));
}
