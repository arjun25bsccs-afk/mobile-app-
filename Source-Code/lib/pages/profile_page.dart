import 'package:material_ui/material_ui.dart';

import '../models/salary_models.dart';
import '../models/user_profile.dart';
import '../styles/colors.dart';
import '../styles/components.dart';
import '../styles/spacing.dart';

/// Local profile page. Edits are saved on-device only.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.profile, required this.onSave});

  final UserProfile profile;
  final Future<void> Function(UserProfile) onSave;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _aliasController;
  late String _role;
  late String _city;
  late String _currency;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _aliasController = TextEditingController(text: widget.profile.alias);
    _role = widget.profile.role;
    _city = widget.profile.city;
    _currency = widget.profile.currency;
  }

  @override
  void dispose() {
    _aliasController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await widget.onSave(widget.profile.copyWith(
      alias: _aliasController.text.trim(),
      role: _role,
      city: _city,
      currency: _currency,
    ));
    if (!mounted) return;
    setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = widget.profile;
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.responsivePadding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(
            title: 'Your profile',
            subtitle: 'Local preferences used to personalize benchmark defaults.',
            trailing: PillBadge(
              label: 'Stored on this device',
              icon: Icons.phone_android_outlined,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          LayoutBuilder(builder: (context, constraints) {
            final wide = constraints.maxWidth >= 860;
            final summary = SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.tealSoft,
                        child: Text(profile.initials,
                            style: const TextStyle(
                                color: AppColors.tealDark,
                                fontWeight: FontWeight.w800,
                                fontSize: 18)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(profile.displayName, style: theme.textTheme.headlineSmall),
                            const SizedBox(height: 2),
                            Text('Local demo profile — not a public account',
                                style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Divider(),
                  _row('Preferred role', profile.role),
                  _row('Preferred city', profile.city),
                  _row('Preferred currency', profile.currency),
                  const SizedBox(height: AppSpacing.md),
                  const InfoCallout(
                    icon: Icons.privacy_tip_outlined,
                    tone: InfoTone.success,
                    message:
                        'No email, phone number, employer or real name is required. '
                        'Profile data stays on this device and is not sent to the salary API.',
                  ),
                ],
              ),
            );

            final form = SectionCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Edit preferences', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text('These values can prefill your benchmark filters.',
                        style: theme.textTheme.bodySmall),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _aliasController,
                      decoration: const InputDecoration(
                        labelText: 'Display alias (optional)',
                        hintText: 'e.g. Curious PM',
                        prefixIcon: Icon(Icons.badge_outlined, size: 20),
                      ),
                      maxLength: 30,
                      validator: (v) {
                        final value = (v ?? '').trim();
                        if (value.isEmpty) return null;
                        if (value.length < 2) return 'Alias is too short';
                        if (RegExp(r'[@]').hasMatch(value)) {
                          return 'Do not use an email address or personal identifier';
                        }
                        return null;
                      },
                      onChanged: (_) => setState(() => _saved = false),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      initialValue: _role,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Preferred role',
                        prefixIcon: Icon(Icons.work_outline, size: 20),
                      ),
                      items: [
                        for (final role in SalaryOptions.roles)
                          DropdownMenuItem(value: role, child: Text(role)),
                      ],
                      onChanged: (v) => setState(() {
                        _role = v ?? _role;
                        _saved = false;
                      }),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      initialValue: _city,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Preferred city',
                        prefixIcon: Icon(Icons.location_city_outlined, size: 20),
                      ),
                      items: [
                        for (final city in SalaryOptions.cities)
                          DropdownMenuItem(value: city, child: Text(city)),
                      ],
                      onChanged: (v) => setState(() {
                        _city = v ?? _city;
                        _saved = false;
                      }),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      initialValue: _currency,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Preferred currency',
                        prefixIcon: Icon(Icons.payments_outlined, size: 20),
                      ),
                      items: [
                        for (final c in SalaryOptions.currencies)
                          DropdownMenuItem(value: c, child: Text(c)),
                      ],
                      onChanged: (v) => setState(() {
                        _currency = v ?? _currency;
                        _saved = false;
                      }),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        PrimaryButton(label: 'Save profile', icon: Icons.save_outlined, onPressed: _save),
                        if (_saved)
                          const PillBadge(label: 'Saved on this device', icon: Icons.check_circle_outline),
                      ],
                    ),
                  ],
                ),
              ),
            );

            if (!wide) {
              return Column(children: [summary, const SizedBox(height: AppSpacing.md), form]);
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: summary),
                const SizedBox(width: AppSpacing.md),
                Expanded(flex: 6, child: form),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
          const SizedBox(width: 12),
          Flexible(child: Text(value, textAlign: TextAlign.right, style: Theme.of(context).textTheme.titleSmall)),
        ],
      ),
    );
  }
}
