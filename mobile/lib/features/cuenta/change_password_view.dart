import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/error_message.dart';
import '../../shared/glass_card.dart';
import '../../shared/primary_button.dart';
import 'change_password_view_model.dart';
import 'cuenta_scaffold.dart';
import 'password_rules.dart';

/// Cambio de contraseña. Con [forced] (contraseña temporal) no se puede salir
/// sin cambiarla, solo cerrar sesión. Solo muestra estado y envía acciones.
class ChangePasswordView extends StatefulWidget {
  const ChangePasswordView({
    super.key,
    required this.viewModel,
    this.forced = false,
    this.onBack,
    this.onLogout,
  });

  final ChangePasswordViewModel viewModel;
  final bool forced;

  /// Volver a la pantalla anterior (solo cuando no es obligatorio).
  final VoidCallback? onBack;

  /// Cerrar sesión (en el cambio obligatorio).
  final VoidCallback? onLogout;

  @override
  State<ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<ChangePasswordView> {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() =>
      widget.viewModel.submit(_current.text, _new.text, _confirm.text);

  @override
  Widget build(BuildContext context) {
    return CuentaScaffold(
      title: 'Cambiar contraseña',
      onBack: widget.forced ? null : widget.onBack,
      child: ListenableBuilder(
        listenable: Listenable.merge([widget.viewModel, _new]),
        builder: (context, _) {
          final vm = widget.viewModel;
          final loading = vm.status == ChangePasswordStatus.loading;
          final error = vm.error;
          final rules = PasswordRules(_new.text);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassCard(
                // Las contraseñas nunca se guardan en el dispositivo.
                child: AutofillGroup(
                  onDisposeAction: AutofillContextAction.cancel,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.forced) ...[
                        const ErrorMessage(
                          message: 'Tu contraseña es temporal. Elige una nueva '
                              'para poder usar la app.',
                          icon: Icons.info_outline,
                          color: AppColors.amber,
                        ),
                        const SizedBox(height: 16),
                      ],
                      _field(
                        controller: _current,
                        label: widget.forced
                            ? 'Contraseña temporal'
                            : 'Contraseña actual',
                        loading: loading,
                        error: error == ChangePasswordError.currentInvalid
                            ? 'La contraseña no es correcta'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      _field(
                        controller: _new,
                        label: 'Contraseña nueva',
                        loading: loading,
                      ),
                      const SizedBox(height: 12),
                      _Requirement(
                        label: 'Mínimo 8 caracteres',
                        met: rules.hasMinLength,
                      ),
                      _Requirement(label: 'Una mayúscula', met: rules.hasUppercase),
                      _Requirement(label: 'Un número', met: rules.hasNumber),
                      const SizedBox(height: 12),
                      _field(
                        controller: _confirm,
                        label: 'Confirma la contraseña nueva',
                        loading: loading,
                        error: error == ChangePasswordError.mismatch
                            ? 'Las contraseñas no coinciden'
                            : null,
                        last: true,
                      ),
                      if (_messageFor(error) != null) ...[
                        const SizedBox(height: 16),
                        ErrorMessage(
                          message: _messageFor(error)!,
                          onRetry: error == ChangePasswordError.noConnection ||
                                  error == ChangePasswordError.serviceUnavailable
                              ? _submit
                              : null,
                        ),
                      ],
                      const SizedBox(height: 20),
                      PrimaryButton(
                        label: 'Cambiar contraseña',
                        isLoading: loading,
                        onPressed: vm.canSubmit ? _submit : null,
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.forced && widget.onLogout != null) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: loading ? null : widget.onLogout,
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: AppColors.pinkText,
                  ),
                  child: const Text('Cerrar sesión'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required bool loading,
    String? error,
    bool last = false,
  }) {
    return TextField(
      controller: controller,
      enabled: !loading,
      obscureText: _obscure,
      enableSuggestions: false,
      autocorrect: false,
      textInputAction: last ? TextInputAction.done : TextInputAction.next,
      onSubmitted: last ? (_) => _submit() : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline),
        errorText: error,
        suffixIcon: IconButton(
          tooltip: _obscure ? 'Mostrar contraseñas' : 'Ocultar contraseñas',
          icon: Icon(
            _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
    );
  }

  String? _messageFor(ChangePasswordError? error) {
    switch (error) {
      case null:
      case ChangePasswordError.currentInvalid:
      case ChangePasswordError.mismatch:
        return null;
      case ChangePasswordError.emptyFields:
        return 'Escribe tu contraseña actual, la nueva y su confirmación.';
      case ChangePasswordError.weakPassword:
        return 'La contraseña nueva no cumple los requisitos de la lista.';
      case ChangePasswordError.sameAsCurrent:
        return 'La contraseña nueva debe ser distinta de la actual.';
      case ChangePasswordError.notAllowed:
        return 'No tienes permiso para cambiar la contraseña desde la app. Habla con la administradora.';
      case ChangePasswordError.noConnection:
        return 'Sin conexión a internet. Revisa tu conexión e inténtalo de nuevo.';
      case ChangePasswordError.serviceUnavailable:
        return 'No pudimos cambiar la contraseña en este momento. Inténtalo de nuevo en unos minutos.';
    }
  }
}

/// Requisito de la contraseña: usa un ícono además del color.
class _Requirement extends StatelessWidget {
  const _Requirement({required this.label, required this.met});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label, ${met ? 'cumplido' : 'pendiente'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Icon(
              met ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 20,
              color: met ? AppColors.cyan : AppColors.textSecondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: met ? AppColors.textPrimary : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
