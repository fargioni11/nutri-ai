import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/l10n/l10n.dart';
import '../domain/user.dart';
import 'auth_controller.dart';
import 'password_field.dart';
import 'validators.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  var _adult = false;
  var _terms = false;
  var _submitting = false;
  var _showCheckboxErrors = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final formOk = _formKey.currentState!.validate();
    setState(() => _showCheckboxErrors = true);
    if (_submitting || !formOk || !_adult || !_terms) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .register(
            RegisterInput(
              email: _email.text.trim(),
              password: _password.text,
              displayName: _name.text.trim().isEmpty ? null : _name.text.trim(),
              locale: apiLocaleFor(locale),
              confirmedAdult: _adult,
              acceptedTermsVersion: AppConfig.acceptedTermsVersion,
            ),
          );
    } catch (e) {
      if (mounted) setState(() => _error = failureMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final errorColor = Theme.of(context).colorScheme.error;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.registerTitle)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: AutofillGroup(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                TextFormField(
                  key: const Key('displayName'),
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(labelText: l10n.displayNameLabel),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('email'),
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: InputDecoration(labelText: l10n.emailLabel),
                  validator: (v) => validateEmail(l10n, v),
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _password,
                  validator: (v) => validateNewPassword(l10n, v),
                  autofillHints: const [AutofillHints.newPassword],
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  key: const Key('confirmAdult'),
                  value: _adult,
                  onChanged: (v) => setState(() => _adult = v ?? false),
                  title: Text(l10n.confirmAdultLabel),
                  subtitle: _showCheckboxErrors && !_adult
                      ? Text(
                          l10n.confirmAdultRequired,
                          style: TextStyle(color: errorColor),
                        )
                      : null,
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
                CheckboxListTile(
                  key: const Key('acceptTerms'),
                  value: _terms,
                  onChanged: (v) => setState(() => _terms = v ?? false),
                  title: Text(l10n.acceptTermsLabel),
                  subtitle: _showCheckboxErrors && !_terms
                      ? Text(
                          l10n.acceptTermsRequired,
                          style: TextStyle(color: errorColor),
                        )
                      : null,
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: Text(_error!, style: TextStyle(color: errorColor)),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  key: const Key('registerSubmit'),
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Text(l10n.registerButton),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => context.pushReplacement('/login'),
                  child: Text(l10n.haveAccountCta),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.wellnessDisclaimer,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
