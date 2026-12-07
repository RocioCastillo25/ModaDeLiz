import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/error_message.dart';
import '../../shared/glass_card.dart';
import '../../shared/primary_button.dart';
import 'cuenta_scaffold.dart';
import 'request_account_view_model.dart';

/// "Solicitar una cuenta": no crea la cuenta, la pide a la administradora.
class RequestAccountView extends StatefulWidget {
  const RequestAccountView({
    super.key,
    required this.viewModel,
    required this.onBack,
  });

  final RequestAccountViewModel viewModel;
  final VoidCallback onBack;

  @override
  State<RequestAccountView> createState() => _RequestAccountViewState();
}

class _RequestAccountViewState extends State<RequestAccountView> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  String? _branch;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  void _submit() => widget.viewModel.submit(_name.text, _email.text, _branch);

  @override
  Widget build(BuildContext context) {
    return CuentaScaffold(
      title: 'Solicitar una cuenta',
      onBack: widget.onBack,
      child: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final vm = widget.viewModel;
          if (vm.status == RequestAccountStatus.sent) return _sent();
          final loading = vm.status == RequestAccountStatus.loading;
          return GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'La administradora revisa cada solicitud y crea la cuenta. '
                  'Todavía no podrás entrar hasta que ella la apruebe.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _name,
                  enabled: !loading,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Nombre completo',
                    prefixIcon: const Icon(Icons.person_outline),
                    errorText: vm.nameMissing ? 'Escribe tu nombre' : null,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _email,
                  enabled: !loading,
                  autocorrect: false,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: 'Correo electrónico',
                    prefixIcon: const Icon(Icons.mail_outline),
                    errorText: vm.emailInvalid ? 'Escribe un correo válido' : null,
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _branch,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Sucursal donde trabajas',
                    prefixIcon: const Icon(Icons.storefront_outlined),
                    errorText: vm.branchMissing ? 'Elige tu sucursal' : null,
                  ),
                  items: [
                    for (final name in RequestAccountViewModel.branchNames)
                      DropdownMenuItem(value: name, child: Text(name)),
                  ],
                  onChanged: loading ? null : (value) => setState(() => _branch = value),
                ),
                if (vm.error == RequestAccountError.noConnection ||
                    vm.error == RequestAccountError.serviceUnavailable) ...[
                  const SizedBox(height: 16),
                  ErrorMessage(
                    message: vm.error == RequestAccountError.noConnection
                        ? 'Sin conexión a internet. Revisa tu conexión e inténtalo de nuevo.'
                        : 'No pudimos enviar la solicitud en este momento. Inténtalo de nuevo en unos minutos.',
                    onRetry: _submit,
                  ),
                ],
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Enviar solicitud',
                  isLoading: loading,
                  onPressed: vm.canSubmit ? _submit : null,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _sent() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.check_circle_outline, size: 48, color: AppColors.pinkText),
          const SizedBox(height: 12),
          const Text(
            'Solicitud enviada',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'La administradora revisará tu solicitud y te avisará cuando tu '
            'cuenta esté lista.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Volver al inicio de sesión',
            onPressed: widget.onBack,
          ),
        ],
      ),
    );
  }
}
