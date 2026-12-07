import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/error_message.dart';
import '../../shared/glass_card.dart';
import '../../shared/primary_button.dart';
import 'cuenta_scaffold.dart';
import 'forgot_password_view_model.dart';

/// "Olvidé mi contraseña": avisa a la administradora. Solo muestra estado.
class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({
    super.key,
    required this.viewModel,
    required this.onBack,
  });

  final ForgotPasswordViewModel viewModel;
  final VoidCallback onBack;

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _username = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    super.dispose();
  }

  void _submit() => widget.viewModel.submit(_username.text);

  @override
  Widget build(BuildContext context) {
    return CuentaScaffold(
      title: 'Olvidé mi contraseña',
      onBack: widget.onBack,
      child: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final vm = widget.viewModel;
          if (vm.status == ForgotPasswordStatus.sent) return _sent();
          final loading = vm.status == ForgotPasswordStatus.loading;
          return GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Escribe tu usuario y avisaremos a la administradora. Ella te '
                  'dará una contraseña temporal que podrás cambiar desde la app.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _username,
                  enabled: !loading,
                  autocorrect: false,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Usuario',
                    prefixIcon: const Icon(Icons.person_outline),
                    errorText: vm.error == ForgotPasswordError.emptyUsername
                        ? 'Escribe tu usuario'
                        : null,
                  ),
                ),
                if (vm.error == ForgotPasswordError.noConnection ||
                    vm.error == ForgotPasswordError.serviceUnavailable) ...[
                  const SizedBox(height: 16),
                  ErrorMessage(
                    message: vm.error == ForgotPasswordError.noConnection
                        ? 'Sin conexión a internet. Revisa tu conexión e inténtalo de nuevo.'
                        : 'No pudimos enviar el aviso en este momento. Inténtalo de nuevo en unos minutos.',
                    onRetry: _submit,
                  ),
                ],
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Avisar a la administradora',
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
          const Icon(Icons.mark_email_read_outlined, size: 48, color: AppColors.pinkText),
          const SizedBox(height: 12),
          const Text(
            'Aviso enviado',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Si tu usuario existe, la administradora ya recibió tu aviso. Cuando '
            'te dé una contraseña temporal, inicia sesión con ella y elige una nueva.',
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
