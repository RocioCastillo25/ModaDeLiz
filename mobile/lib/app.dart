import 'dart:async';

import 'package:flutter/material.dart';

import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/motion.dart';
import 'features/auth/admin_notice_view.dart';
import 'features/auth/login_view.dart';
import 'features/auth/login_view_model.dart';
import 'features/auth/session_view_model.dart';
import 'features/busqueda/busqueda_view.dart';
import 'features/cuenta/change_password_view.dart';
import 'features/cuenta/change_password_view_model.dart';
import 'features/cuenta/forgot_password_view.dart';
import 'features/cuenta/forgot_password_view_model.dart';
import 'features/cuenta/request_account_view.dart';
import 'features/cuenta/request_account_view_model.dart';
import 'features/busqueda/busqueda_view_model.dart';
import 'features/ficha_prenda/ficha_view.dart';
import 'features/ficha_prenda/ficha_view_model.dart';
import 'data/models/prenda_ficha.dart';
import 'data/models/stock_item.dart';
import 'data/services/barcode_scanner_service.dart';
import 'features/escaner/escaner_view.dart';
import 'features/escaner/escaner_view_model.dart';
import 'data/models/transfer.dart';
import 'features/notificaciones/notificaciones_view.dart';
import 'features/ayuda/ayuda_view.dart';
import 'features/ayuda/ayuda_view_model.dart';
import 'features/notificaciones/notificaciones_view_model.dart';
import 'features/notificaciones/push_view_model.dart';
import 'features/traspasos/mis_solicitudes_view.dart';
import 'features/traspasos/mis_solicitudes_view_model.dart';
import 'features/traspasos/solicitud_sheet.dart';
import 'features/traspasos/solicitud_view_model.dart';
import 'features/traspasos/traspaso_detalle_view.dart';
import 'features/traspasos/traspaso_detalle_view_model.dart';
import 'features/venta/venta_sheet.dart';
import 'features/venta/venta_view_model.dart';
import 'features/home/home_view.dart';
import 'features/home/home_view_model.dart';
import 'shared/brand_logo.dart';
import 'shared/gradient_background.dart';

/// Fábricas de los ViewModels de las pantallas del catálogo. Cada pantalla
/// abierta recibe el suyo y lo descarta al salir.
class FeatureFactory {
  const FeatureFactory({
    required this.createSearch,
    required this.createFicha,
    required this.createSale,
    required this.createScannerService,
    required this.createScanner,
    required this.createRequest,
    required this.createTransferList,
    required this.createTransferDetail,
    required this.createHelp,
    this.createChangePassword,
    this.createForgotPassword,
    this.createRequestAccount,
  });

  /// Crean los ViewModels de cuenta: cambio de contraseña, "Olvidé mi
  /// contraseña" y "Solicitar una cuenta". Si faltan, esas opciones no se ofrecen.
  final ChangePasswordViewModel Function()? createChangePassword;
  final ForgotPasswordViewModel Function()? createForgotPassword;
  final RequestAccountViewModel Function()? createRequestAccount;

  /// Crea el ViewModel de la ayuda.
  final AyudaViewModel Function() createHelp;

  /// Crea el ViewModel de la solicitud de traspaso de la ficha abierta.
  final SolicitudViewModel Function(PrendaFicha ficha, String? ownBranchId)
  createRequest;

  /// Crea el ViewModel de la lista de traspasos (propios o de la sucursal).
  final MisSolicitudesViewModel Function(TransferListMode mode)
  createTransferList;

  /// Crea el ViewModel del detalle de un traspaso.
  final TraspasoDetalleViewModel Function(int id, Transfer? initial)
  createTransferDetail;

  final BusquedaViewModel Function() createSearch;
  final FichaViewModel Function() createFicha;

  /// Crea el escáner (adaptador de la cámara) y su ViewModel.
  final BarcodeScannerService Function() createScannerService;
  final EscanerViewModel Function(BarcodeScannerService scanner) createScanner;

  /// Crea el ViewModel de la venta con las existencias que se pueden vender.
  final VentaViewModel Function(int prendaId, List<StockItem> options)
  createSale;
}

/// Aplicación CheckLizz. Recibe sus ViewModels ya construidos (inyección por
/// constructor); no crea ni busca dependencias por sí misma.
class CheckLizzApp extends StatelessWidget {
  const CheckLizzApp({
    super.key,
    required this.session,
    required this.login,
    required this.home,
    this.features,
    this.notifications,
    this.push,
    this.showDemoHint = false,
  });

  final SessionViewModel session;
  final LoginViewModel login;
  final HomeViewModel home;
  final FeatureFactory? features;
  final NotificacionesViewModel? notifications;
  final PushViewModel? push;
  final bool showDemoHint;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CheckLizz',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: SessionGate(
        session: session,
        login: login,
        home: home,
        features: features,
        notifications: notifications,
        push: push,
        showDemoHint: showDemoHint,
      ),
    );
  }
}

/// Compuerta de sesión: decide qué pantalla se muestra según el estado.
class SessionGate extends StatefulWidget {
  const SessionGate({
    super.key,
    required this.session,
    required this.login,
    required this.home,
    this.features,
    this.notifications,
    this.push,
    this.showDemoHint = false,
  });

  final SessionViewModel session;
  final LoginViewModel login;
  final HomeViewModel home;
  final FeatureFactory? features;
  final NotificacionesViewModel? notifications;
  final PushViewModel? push;
  final bool showDemoHint;

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> with WidgetsBindingObserver {
  bool _notificationsRunning = false;

  /// ViewModel del cambio obligatorio de contraseña (cuenta con contraseña temporal).
  ChangePasswordViewModel? _forcedChange;

  /// ViewModel de los últimos traspasos propios de la pantalla principal.
  MisSolicitudesViewModel? _recent;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.session.addListener(_closeScreensWhenSignedOut);
    widget.session.addListener(_syncNotifications);
    widget.session.restore();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.session.removeListener(_closeScreensWhenSignedOut);
    widget.session.removeListener(_syncNotifications);
    widget.notifications?.stop();
    _pushOpenedSubscription?.cancel();
    super.dispose();
  }

  /// Los avisos se consultan solo con la sesión iniciada; al cerrarla se limpian.
  void _syncNotifications() {
    final notifications = widget.notifications;
    if (notifications == null) return;
    final signedIn = widget.session.status == SessionStatus.authenticated;
    if (signedIn && !_notificationsRunning) {
      _notificationsRunning = true;
      notifications.start();
      _startPush();
    } else if (!signedIn &&
        widget.session.status == SessionStatus.unauthenticated &&
        _notificationsRunning) {
      _notificationsRunning = false;
      notifications.reset();
      _pushOpenedSubscription?.cancel();
      _pushOpenedSubscription = null;
      widget.push?.reset();
    }
  }

  StreamSubscription<int>? _pushOpenedSubscription;

  /// Inicia el push y abre el detalle del traspaso al tocar una notificación.
  void _startPush() {
    final push = widget.push;
    final features = widget.features;
    if (push == null) return;
    _pushOpenedSubscription ??= push.transferOpened.listen((id) {
      if (!mounted || features == null) return;
      widget.notifications?.refreshSummary();
      _openTransferById(features, id);
    });
    push.start();
  }

  /// En segundo plano no se consulta; al volver se consulta de inmediato.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final notifications = widget.notifications;
    if (notifications == null) return;
    if (state == AppLifecycleState.resumed) {
      notifications.resume();
    } else if (state == AppLifecycleState.paused) {
      notifications.pause();
    }
  }

  /// Abre el centro de avisos; tocar un aviso abre el detalle de su traspaso.
  Future<void> _openNotifications(FeatureFactory features) async {
    final notifications = widget.notifications;
    if (notifications == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => NotificacionesView(
          viewModel: notifications,
          onOpenTransfer: (id) => _openTransferById(features, id),
        ),
      ),
    );
    await notifications.refreshSummary();
  }

  Future<void> _openTransferById(FeatureFactory features, int id) async {
    final detail = features.createTransferDetail(id, null);
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => TraspasoDetalleView(viewModel: detail),
      ),
    );
    detail.dispose();
  }

  /// Si la sesión termina (cierre o vencimiento), se cierran las pantallas
  /// abiertas encima de la principal para volver al inicio de sesión.
  void _closeScreensWhenSignedOut() {
    if (widget.session.status == SessionStatus.unauthenticated && mounted) {
      _forcedChange = null;
      _recent?.dispose();
      _recent = null;
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  /// Abre "Olvidé mi contraseña" desde el inicio de sesión.
  Future<void> _openForgotPassword(FeatureFactory features) async {
    final vm = features.createForgotPassword!();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => ForgotPasswordView(
          viewModel: vm,
          onBack: () => Navigator.of(context).maybePop(),
        ),
      ),
    );
    vm.dispose();
  }

  /// Abre "Solicitar una cuenta" desde el inicio de sesión.
  Future<void> _openRequestAccount(FeatureFactory features) async {
    final vm = features.createRequestAccount!();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => RequestAccountView(
          viewModel: vm,
          onBack: () => Navigator.of(context).maybePop(),
        ),
      ),
    );
    vm.dispose();
  }

  /// Abre el cambio de contraseña voluntario desde la pantalla principal.
  Future<void> _openChangePassword(FeatureFactory features) async {
    final vm = features.createChangePassword!();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => ChangePasswordView(
          viewModel: vm,
          onBack: () => Navigator.of(context).maybePop(),
        ),
      ),
    );
    vm.dispose();
  }

  void _openSection(HomeSectionId id) {
    final features = widget.features;
    if (features == null) return;
    switch (id) {
      case HomeSectionId.search:
        _openSearch(features);
      case HomeSectionId.scanner:
        _openScanner(features);
      case HomeSectionId.transfers:
        _openTransfers(features, TransferListMode.mine);
      case HomeSectionId.branchTransfers:
        _openTransfers(features, TransferListMode.branch);
      case HomeSectionId.help:
        _openHelp(features);
    }
  }

  /// Abre la ayuda con la versión instalada.
  Future<void> _openHelp(FeatureFactory features) async {
    final help = features.createHelp();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (context) => AyudaView(viewModel: help)),
    );
    help.dispose();
  }

  /// Abre la lista de traspasos (propios o de la sucursal).
  Future<void> _openTransfers(
    FeatureFactory features,
    TransferListMode mode,
  ) async {
    final list = features.createTransferList(mode);
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => MisSolicitudesView(
          viewModel: list,
          title: mode == TransferListMode.mine
              ? 'Mis solicitudes'
              : 'Traspasos de mi sucursal',
          onOpenDetail: (transfer) => _openTransferDetail(
            features,
            transfer,
            showWebHint: mode == TransferListMode.branch,
          ),
        ),
      ),
    );
    list.dispose();
  }

  Future<void> _openTransferDetail(
    FeatureFactory features,
    Transfer transfer, {
    bool showWebHint = false,
  }) async {
    final detail = features.createTransferDetail(transfer.id, transfer);
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) =>
            TraspasoDetalleView(viewModel: detail, showWebHint: showWebHint),
      ),
    );
    detail.dispose();
  }

  /// Abre la hoja de solicitud de traspaso de la ficha.
  Future<void> _openRequest(
    FeatureFactory features,
    BuildContext sheetContext,
    FichaViewModel ficha,
  ) async {
    final current = ficha.ficha;
    if (current == null) return;
    final request = features.createRequest(current, ficha.ownBranchId);
    await showModalBottomSheet<void>(
      context: sheetContext,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.backgroundEnd,
      builder: (_) => SolicitudSheet(
        viewModel: request,
        onOpenDetail: (transfer) => _openTransferDetail(features, transfer),
      ),
    );
    // Si hubo un rechazo por existencia insuficiente, la ficha se actualiza.
    if (request.latestFicha != null) await ficha.refresh();
    request.dispose();
  }

  Future<void> _openScanner(FeatureFactory features) async {
    final scanner = features.createScannerService();
    final viewModel = features.createScanner(scanner);
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => EscanerView(
          viewModel: viewModel,
          scanner: scanner,
          onOpenFicha: (ficha) => _openFicha(features, initial: ficha),
        ),
      ),
    );
    // Libera la cámara al salir del escáner.
    viewModel.dispose();
  }

  Future<void> _openSearch(FeatureFactory features) async {
    final search = features.createSearch();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => BusquedaView(
          viewModel: search,
          onOpenFicha: (prenda) => _openFicha(features, id: prenda.id),
        ),
      ),
    );
    search.dispose();
  }

  Future<void> _openFicha(
    FeatureFactory features, {
    int? id,
    String? barcode,
    PrendaFicha? initial,
  }) async {
    final ficha = features.createFicha();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => FichaView(
          viewModel: ficha,
          prendaId: id,
          barcode: barcode,
          initial: initial,
          onSell: (sheetContext, viewModel) =>
              _openSale(features, sheetContext, viewModel),
          onRequestTransfer: (sheetContext, viewModel) =>
              _openRequest(features, sheetContext, viewModel),
        ),
      ),
    );
    ficha.dispose();
  }

  /// Abre la hoja de venta y, al cerrarla, actualiza la ficha con la
  /// existencia que devolvió la API (o la recarga si hubo un rechazo).
  Future<void> _openSale(
    FeatureFactory features,
    BuildContext context,
    FichaViewModel ficha,
  ) async {
    final current = ficha.ficha;
    if (current == null) return;
    final sale = features.createSale(current.prenda.id, ficha.ownStock);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.backgroundEnd,
      builder: (_) => VentaSheet(
        viewModel: sale,
        prendaName: current.prenda.description,
      ),
    );
    final result = sale.result;
    final latest = sale.latestFicha;
    if (result != null) {
      ficha.applySale(result);
    } else if (latest != null) {
      await ficha.refresh();
    }
    sale.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.session, widget.login]),
      builder: (context, _) {
        final Widget screen;
        switch (widget.session.status) {
          case SessionStatus.restoring:
            screen = const _SplashView(key: ValueKey('splash'));
          case SessionStatus.authenticated:
            final createChange = widget.features?.createChangePassword;
            if (widget.session.session?.user.mustChangePassword == true &&
                createChange != null) {
              // Contraseña temporal: solo se puede cambiarla o cerrar sesión.
              screen = ChangePasswordView(
                key: const ValueKey('forced-change'),
                viewModel: _forcedChange ??= createChange(),
                forced: true,
                onLogout: widget.session.logout,
              );
              break;
            }
            screen = HomeView(
              key: const ValueKey('home'),
              viewModel: widget.home,
              onChangePassword: createChange == null
                  ? null
                  : () => _openChangePassword(widget.features!),
              onOpenSection: _openSection,
              recentTransfers: widget.features == null
                  ? null
                  : (_recent ??= widget.features!.createTransferList(
                      TransferListMode.mine,
                    )),
              onOpenTransfer: widget.features == null
                  ? null
                  : (transfer) =>
                        _openTransferDetail(widget.features!, transfer),
              onOpenTransfers: widget.features == null
                  ? null
                  : () => _openTransfers(
                      widget.features!,
                      TransferListMode.mine,
                    ),
              notifications: widget.notifications,
              push: widget.push,
              onOpenNotifications: widget.features == null
                  ? null
                  : () => _openNotifications(widget.features!),
            );
          case SessionStatus.unauthenticated:
            screen = widget.login.showAdminNotice
                ? AdminNoticeView(
                    key: const ValueKey('admin-notice'),
                    onBack: widget.login.dismissAdminNotice,
                  )
                : LoginView(
                    key: const ValueKey('login'),
                    viewModel: widget.login,
                    notice: widget.session.notice,
                    showDemoHint: widget.showDemoHint,
                    onForgotPassword:
                        widget.features?.createForgotPassword == null
                        ? null
                        : () => _openForgotPassword(widget.features!),
                    onRequestAccount:
                        widget.features?.createRequestAccount == null
                        ? null
                        : () => _openRequestAccount(widget.features!),
                  );
        }
        return AnimatedSwitcher(
          duration: Motion.of(context),
          child: screen,
        );
      },
    );
  }
}

/// Pantalla de espera mientras se restaura la sesión guardada.
class _SplashView extends StatelessWidget {
  const _SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: GradientBackground(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BrandLogo(height: 130),
              SizedBox(height: 24),
              CircularProgressIndicator(color: AppColors.pink),
            ],
          ),
        ),
      ),
    );
  }
}
