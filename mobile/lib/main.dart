import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/config/config_error_app.dart';
import 'core/di/service_locator.dart';
import 'features/auth/login_view_model.dart';
import 'features/auth/session_view_model.dart';
import 'features/busqueda/busqueda_view_model.dart';
import 'features/ficha_prenda/ficha_view_model.dart';
import 'data/services/barcode_scanner_service.dart';
import 'features/escaner/escaner_view_model.dart';
import 'features/ayuda/ayuda_view_model.dart';
import 'features/cuenta/change_password_view_model.dart';
import 'features/cuenta/forgot_password_view_model.dart';
import 'features/cuenta/request_account_view_model.dart';
import 'features/notificaciones/notificaciones_view_model.dart';
import 'features/notificaciones/push_view_model.dart';
import 'features/traspasos/mis_solicitudes_view_model.dart';
import 'features/traspasos/solicitud_view_model.dart';
import 'features/traspasos/traspaso_detalle_view_model.dart';
import 'features/venta/venta_view_model.dart';
import 'features/home/home_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Una compilación real sin direcciones válidas no arranca a medias.
  final problem = AppConfig.deliveryProblem(
    useMock: AppConfig.useMock,
    apiBaseUrl: AppConfig.apiBaseUrl,
    keycloakBaseUrl: AppConfig.keycloakBaseUrl,
  );
  if (problem != null) {
    runApp(ConfigErrorApp(message: problem));
    return;
  }

  final getIt = GetIt.instance;
  registerDependencies(getIt);

  runApp(
    CheckLizzApp(
      session: getIt<SessionViewModel>(),
      login: getIt<LoginViewModel>(),
      home: getIt<HomeViewModel>(),
      notifications: getIt<NotificacionesViewModel>(),
      push: getIt<PushViewModel>(),
      features: buildFeatures(getIt, useMock: AppConfig.useMock),
      showDemoHint: AppConfig.useMock,
    ),
  );
}

/// Arma las pantallas que ofrece la app.
///
/// Las opciones de cuenta (cambiar y recuperar contraseña, solicitar cuenta)
/// solo se ofrecen en modo de prueba: la API todavía no tiene esas rutas
/// (ver `docs/propuesta-contrasenas.md`).
FeatureFactory buildFeatures(GetIt getIt, {required bool useMock}) {
  return FeatureFactory(
    createSearch: () => getIt<BusquedaViewModel>(),
    createFicha: () => getIt<FichaViewModel>(),
    createSale: (prendaId, options) =>
        getIt<VentaViewModel>(param1: prendaId, param2: options),
    createScannerService: () => getIt<BarcodeScannerService>(),
    createScanner: (scanner) => getIt<EscanerViewModel>(param1: scanner),
    createRequest: (ficha, ownBranchId) =>
        getIt<SolicitudViewModel>(param1: ficha, param2: ownBranchId),
    createTransferList: (mode) =>
        getIt<MisSolicitudesViewModel>(param1: mode),
    createTransferDetail: (id, initial) =>
        getIt<TraspasoDetalleViewModel>(param1: id, param2: initial),
    createHelp: () => getIt<AyudaViewModel>(),
    createChangePassword: useMock
        ? () => getIt<ChangePasswordViewModel>()
        : null,
    createForgotPassword: useMock
        ? () => getIt<ForgotPasswordViewModel>()
        : null,
    createRequestAccount: useMock
        ? () => getIt<RequestAccountViewModel>()
        : null,
  );
}
