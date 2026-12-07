import 'package:get_it/get_it.dart';

import '../../data/repositories/account_repository.dart';
import '../../data/repositories/api_account_repository.dart';
import '../../data/repositories/api_auth_repository.dart';
import '../../data/repositories/api_catalog_repositories.dart';
import '../../data/repositories/api_transfer_repositories.dart';
import '../../data/repositories/mock_transfer_repositories.dart';
import '../../data/repositories/notificacion_repository.dart';
import '../../data/repositories/traspaso_repository.dart';
import '../../data/services/notification_service.dart';
import '../../data/services/transfer_service.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/branch_repository.dart';
import '../../data/repositories/inventario_repository.dart';
import '../../data/repositories/mock_account_repository.dart';
import '../../data/repositories/mock_auth_repository.dart';
import '../../data/repositories/mock_catalog_repositories.dart';
import '../../data/repositories/prenda_repository.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/catalog_service.dart';
import '../../data/services/connectivity_plus_service.dart';
import '../../data/services/connectivity_service.dart';
import '../../features/auth/login_view_model.dart';
import '../../features/auth/session_view_model.dart';
import '../../features/busqueda/busqueda_view_model.dart';
import '../../features/ficha_prenda/ficha_view_model.dart';
import '../../data/services/barcode_scanner_service.dart';
import '../../data/services/mobile_scanner_service.dart';
import '../../features/escaner/escaner_view_model.dart';
import '../../data/models/prenda_ficha.dart';
import '../../data/models/transfer.dart';
import '../../features/ayuda/ayuda_view_model.dart';
import '../../features/cuenta/change_password_view_model.dart';
import '../../features/cuenta/forgot_password_view_model.dart';
import '../../features/cuenta/request_account_view_model.dart';
import '../../features/notificaciones/notificaciones_view_model.dart';
import '../../features/notificaciones/push_view_model.dart';
import '../../data/repositories/push_registration_repository.dart';
import '../../data/services/push_service.dart';
import '../security/secure_push_prompt_store.dart';
import '../../features/traspasos/mis_solicitudes_view_model.dart';
import '../../features/traspasos/solicitud_view_model.dart';
import '../../features/traspasos/traspaso_detalle_view_model.dart';
import '../../features/venta/venta_view_model.dart';
import '../../data/models/stock_item.dart';
import '../../features/home/home_view_model.dart';
import '../config/app_config.dart';
import '../network/api_client.dart';
import '../network/auth_interceptor.dart';
import '../security/secure_token_storage.dart';
import '../security/token_storage.dart';

/// Registra las dependencias de la app. Es el único lugar que las ensambla.
///
/// Con [useMock] en `true` se usan los datos de ejemplo; con `false`, la API
/// real. Cambiar entre ambos no exige tocar pantallas ni ViewModels.
void registerDependencies(
  GetIt getIt, {
  bool useMock = AppConfig.useMock,
  String apiBaseUrl = AppConfig.apiBaseUrl,
  String keycloakBaseUrl = AppConfig.keycloakBaseUrl,
}) {
  getIt
    // Seguridad y red.
    ..registerLazySingleton<SessionEvents>(SessionEvents.new)
    ..registerLazySingleton<TokenStorage>(SecureTokenStorage.new)
    ..registerLazySingleton<ConnectivityService>(ConnectivityPlusService.new)
    ..registerLazySingleton<ApiClient>(
      () => ApiClient(
        baseUrl: apiBaseUrl,
        interceptor: AuthInterceptor(
          readToken: () async =>
              (await getIt<TokenStorage>().read())?.accessToken,
          events: getIt<SessionEvents>(),
          // Se resuelve al usarse, para no crear una dependencia circular.
          refreshSession: () => getIt<AuthRepository>().refresh(),
        ),
      ),
    )
    // Servicios y repositorios: real o simulado según la configuración.
    ..registerLazySingleton<AuthService>(
      () => AuthService(
        getIt<ApiClient>(),
        tokenUrl: AppConfig.keycloakTokenUrl(keycloakBaseUrl),
      ),
    )
    ..registerLazySingleton<AuthRepository>(
      () => useMock
          ? MockAuthRepository(getIt<TokenStorage>())
          : ApiAuthRepository(getIt<AuthService>(), getIt<TokenStorage>()),
    )
    // Catálogo, inventario y ventas: real o simulado según la configuración.
    ..registerLazySingleton<CatalogService>(
      () => CatalogService(getIt<ApiClient>()),
    )
    ..registerLazySingleton<MockCatalogStore>(MockCatalogStore.new)
    ..registerLazySingleton<PrendaRepository>(
      () => useMock
          ? MockPrendaRepository(getIt<MockCatalogStore>())
          : ApiPrendaRepository(getIt<CatalogService>()),
    )
    ..registerLazySingleton<InventarioRepository>(
      () => useMock
          ? MockInventarioRepository(getIt<MockCatalogStore>())
          : ApiInventarioRepository(getIt<CatalogService>()),
    )
    ..registerLazySingleton<BranchRepository>(
      () => useMock
          ? MockBranchRepository(getIt<MockCatalogStore>())
          : ApiBranchRepository(getIt<CatalogService>()),
    )
    // Traspasos y avisos: real o simulado según la configuración.
    ..registerLazySingleton<TransferService>(
      () => TransferService(getIt<ApiClient>()),
    )
    ..registerLazySingleton<NotificationService>(
      () => NotificationService(getIt<ApiClient>()),
    )
    ..registerLazySingleton<MockTransferStore>(
      () => MockTransferStore(catalog: getIt<MockCatalogStore>()),
    )
    ..registerLazySingleton<TraspasoRepository>(
      () => useMock
          ? MockTraspasoRepository(
              getIt<MockTransferStore>(),
              () => getIt<SessionViewModel>().session?.user,
            )
          : ApiTraspasoRepository(getIt<TransferService>()),
    )
    ..registerLazySingleton<NotificacionRepository>(
      () => useMock
          ? MockNotificacionRepository(getIt<MockTransferStore>())
          : ApiNotificacionRepository(getIt<NotificationService>()),
    )
    ..registerLazySingleton<AccountRepository>(
      () => useMock
          ? MockAccountRepository()
          : ApiAccountRepository(getIt<ApiClient>()),
    )
    // ViewModels.
    ..registerLazySingleton<SessionViewModel>(() {
      final viewModel = SessionViewModel(getIt<AuthRepository>());
      final events = getIt<SessionEvents>();
      events.onUnauthorized = viewModel.onSessionRejected;
      events.onForbidden = viewModel.onForbidden;
      return viewModel;
    })
    ..registerLazySingleton<LoginViewModel>(() {
      final viewModel = LoginViewModel(
        getIt<AuthRepository>(),
        getIt<ConnectivityService>(),
        getIt<SessionViewModel>(),
      );
      // Al cerrar sesión se limpia el estado de este ViewModel.
      getIt<SessionViewModel>().addCleanup(viewModel.reset);
      return viewModel;
    })
    ..registerLazySingleton<HomeViewModel>(
      () => HomeViewModel(getIt<SessionViewModel>()),
    )
    // Uno por pantalla abierta: la pantalla lo descarta al cerrarse.
    ..registerFactory<BusquedaViewModel>(
      () => BusquedaViewModel(
        getIt<PrendaRepository>(),
        getIt<BranchRepository>(),
      ),
    )
    ..registerFactory<FichaViewModel>(
      () => FichaViewModel(getIt<PrendaRepository>(), getIt<SessionViewModel>()),
    )
    // El escáner usa la cámara real también con datos de ejemplo.
    ..registerFactory<BarcodeScannerService>(MobileScannerService.new)
    ..registerFactoryParam<EscanerViewModel, BarcodeScannerService, void>(
      (scanner, _) => EscanerViewModel(scanner, getIt<PrendaRepository>()),
    )
    ..registerLazySingleton<PushService>(() => const NoopPushService())
    ..registerLazySingleton<PushPromptStore>(
      () => useMock ? InMemoryPushPromptStore() : SecurePushPromptStore(),
    )
    ..registerLazySingleton<PushRegistrationRepository>(
      () => useMock
          ? MockPushRegistrationRepository()
          : ApiPushRegistrationRepository(getIt<ApiClient>()),
    )
    ..registerLazySingleton<PushViewModel>(
      () => PushViewModel(
        getIt<PushService>(),
        getIt<PushRegistrationRepository>(),
        getIt<PushPromptStore>(),
      ),
    )
    ..registerFactory<ChangePasswordViewModel>(
      () => ChangePasswordViewModel(
        getIt<AccountRepository>(),
        getIt<ConnectivityService>(),
        getIt<SessionViewModel>(),
      ),
    )
    ..registerFactory<ForgotPasswordViewModel>(
      () => ForgotPasswordViewModel(
        getIt<AccountRepository>(),
        getIt<ConnectivityService>(),
      ),
    )
    ..registerFactory<RequestAccountViewModel>(
      () => RequestAccountViewModel(
        getIt<AccountRepository>(),
        getIt<ConnectivityService>(),
      ),
    )
    ..registerFactory<AyudaViewModel>(
      () => AyudaViewModel(version: AppConfig.appVersion),
    )
    ..registerLazySingleton<NotificacionesViewModel>(
      () => NotificacionesViewModel(getIt<NotificacionRepository>()),
    )
    ..registerFactoryParam<SolicitudViewModel, PrendaFicha, String?>(
      (ficha, ownBranchId) => SolicitudViewModel(
        getIt<TraspasoRepository>(),
        getIt<PrendaRepository>(),
        getIt<ConnectivityService>(),
        ficha: ficha,
        ownBranchId: ownBranchId,
      ),
    )
    ..registerFactoryParam<MisSolicitudesViewModel, TransferListMode, void>(
      (mode, _) => MisSolicitudesViewModel(
        getIt<TraspasoRepository>(),
        userId: getIt<SessionViewModel>().session?.user.id ?? '',
        mode: mode,
      ),
    )
    ..registerFactoryParam<TraspasoDetalleViewModel, int, Transfer?>(
      (id, initial) => TraspasoDetalleViewModel(
        getIt<TraspasoRepository>(),
        id: id,
        initial: initial,
      ),
    )
    ..registerFactoryParam<VentaViewModel, int, List<StockItem>>(
      (prendaId, options) => VentaViewModel(
        getIt<InventarioRepository>(),
        getIt<PrendaRepository>(),
        getIt<ConnectivityService>(),
        prendaId: prendaId,
        options: options,
      ),
    );
}
