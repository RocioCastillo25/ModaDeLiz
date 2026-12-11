import 'package:checklizz/app.dart';
import 'package:checklizz/core/security/in_memory_token_storage.dart';
import 'package:checklizz/data/repositories/mock_auth_repository.dart';
import 'package:checklizz/data/repositories/mock_catalog_repositories.dart';
import 'package:checklizz/data/repositories/mock_transfer_repositories.dart';
import 'package:checklizz/features/ayuda/ayuda_view_model.dart';
import 'package:checklizz/features/notificaciones/notificaciones_view_model.dart';
import 'package:checklizz/features/notificaciones/push_view_model.dart';
import 'package:checklizz/data/repositories/push_registration_repository.dart';
import 'helpers/fake_push_service.dart';
import 'package:checklizz/shared/notification_badge.dart';
import 'package:checklizz/features/traspasos/mis_solicitudes_view_model.dart';
import 'package:checklizz/features/traspasos/solicitud_sheet.dart';
import 'package:checklizz/features/traspasos/solicitud_view_model.dart';
import 'package:checklizz/features/traspasos/traspaso_detalle_view_model.dart';
import 'package:checklizz/data/services/connectivity_service.dart';
import 'package:checklizz/features/auth/login_view_model.dart';
import 'package:checklizz/features/auth/session_view_model.dart';
import 'package:checklizz/features/busqueda/busqueda_view_model.dart';
import 'package:checklizz/features/ficha_prenda/ficha_view_model.dart';
import 'package:checklizz/data/services/barcode_scanner_service.dart';
import 'package:checklizz/features/escaner/escaner_view_model.dart';
import 'package:checklizz/features/venta/venta_sheet.dart';
import 'package:checklizz/features/venta/venta_view_model.dart';
import 'package:checklizz/features/home/home_view_model.dart';
import 'package:checklizz/shared/brand_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:checklizz/data/repositories/mock_account_repository.dart';
import 'package:checklizz/features/cuenta/change_password_view_model.dart';
import 'package:checklizz/features/cuenta/forgot_password_view_model.dart';
import 'package:checklizz/features/cuenta/request_account_view_model.dart';
import 'helpers/fake_barcode_scanner_service.dart';

class _Online implements ConnectivityService {
  @override
  Future<bool> isOnline() async => true;
}

Widget _buildApp({PushViewModel? push, bool showDemoHint = true}) {
  final storage = InMemoryTokenStorage();
  final repository = MockAuthRepository(storage, delay: Duration.zero);
  final session = SessionViewModel(repository);
  final login = LoginViewModel(repository, _Online(), session);
  session.addCleanup(login.reset);
  final store = MockCatalogStore(delay: Duration.zero);
  final prendas = MockPrendaRepository(store);
  final branches = MockBranchRepository(store);
  final inventario = MockInventarioRepository(store);
  final transferStore = MockTransferStore(delay: Duration.zero, catalog: store);
  final traspasos = MockTraspasoRepository(
    transferStore,
    () => session.session?.user,
  );
  return CheckLizzApp(
    session: session,
    login: login,
    home: HomeViewModel(session),
    push: push,
    notifications: NotificacionesViewModel(
      MockNotificacionRepository(transferStore),
      interval: const Duration(minutes: 10),
    ),
    features: FeatureFactory(
      createSearch: () => BusquedaViewModel(prendas, branches),
      createFicha: () => FichaViewModel(prendas, session),
      createSale: (prendaId, options) => VentaViewModel(
        inventario,
        prendas,
        _Online(),
        prendaId: prendaId,
        options: options,
      ),
      createScannerService: () => _scanner = FakeBarcodeScannerService(),
      createScanner: (scanner) => EscanerViewModel(scanner, prendas),
      createRequest: (ficha, ownBranchId) => SolicitudViewModel(
        traspasos,
        prendas,
        _Online(),
        ficha: ficha,
        ownBranchId: ownBranchId,
      ),
      createTransferList: (mode) => MisSolicitudesViewModel(
        traspasos,
        userId: session.session?.user.id ?? '',
        mode: mode,
      ),
      createTransferDetail: (id, initial) =>
          TraspasoDetalleViewModel(traspasos, id: id, initial: initial),
      createHelp: () => AyudaViewModel(version: '1.0.0'),
      createChangePassword: () => ChangePasswordViewModel(
        MockAccountRepository(delay: Duration.zero),
        _Online(),
        session,
      ),
      createForgotPassword: () => ForgotPasswordViewModel(
        MockAccountRepository(delay: Duration.zero),
        _Online(),
      ),
      createRequestAccount: () => RequestAccountViewModel(
        MockAccountRepository(delay: Duration.zero),
        _Online(),
      ),
    ),
    showDemoHint: showDemoHint,
  );
}

/// Escáner falso de la prueba en curso, para emitir códigos a mano.
late FakeBarcodeScannerService _scanner;

/// Teléfono real, para ver las secciones sin desplazar.
void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2200);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
}

/// Abre el menú lateral y toca una sección.
Future<void> _openFromMenu(WidgetTester tester, String title) async {
  await tester.tap(find.byTooltip('Abrir menú'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(title));
}

Future<void> _signIn(
  WidgetTester tester, {
  String user = 'demo.vendedor',
  PushViewModel? push,
}) async {
  await tester.pumpWidget(_buildApp(push: push));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).at(0), user);
  await tester.enterText(find.byType(TextField).at(1), 'demo1234');
  await tester.tap(find.text('Iniciar sesión'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('muestra el inicio de sesión con el logo y el nombre CheckLizz', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    expect(find.byType(BrandLogo), findsOneWidget);
    expect(find.text('CheckLizz · Inventario conectado'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('MODO DE PRUEBA'), findsOneWidget,
        reason: 'los datos de ejemplo deben estar identificados');
  });

  testWidgets('con campos vacíos indica qué falta y no entra', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe tu usuario'), findsOneWidget);
    expect(find.text('Escribe tu contraseña'), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsNothing);
  });

  testWidgets('con credenciales válidas llega a la pantalla principal', (tester) async {
    // Tamaño de un teléfono real, para ver las tres secciones sin desplazar.
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'demo.vendedor');
    await tester.enterText(find.byType(TextField).at(1), 'demo1234');
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Rol: Empleado'), findsOneWidget);
    expect(find.text('Sucursal: Zacatlán'), findsOneWidget);
    expect(find.text('Mis últimas solicitudes'), findsOneWidget);
    await tester.tap(find.byTooltip('Abrir menú'));
    await tester.pumpAndSettle();
    expect(find.text('Buscar prendas'), findsOneWidget);
    expect(find.text('Escanear código'), findsOneWidget);
    expect(find.text('Mis solicitudes'), findsOneWidget);
    expect(find.text('Próximamente'), findsNothing,
        reason: 'todas las secciones de este sprint ya están disponibles');
    expect(find.text('Cerrar sesión'), findsOneWidget);
  });

  testWidgets('desde la pantalla principal se busca y se abre la ficha', (tester) async {
    _phoneSize(tester);
    await _signIn(tester);

    await _openFromMenu(tester, 'Buscar prendas');
    await tester.pumpAndSettle();
    expect(find.text('Blusa floral manga corta'), findsOneWidget);
    expect(find.text('Jeans skinny azul'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'jeans');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Blusa floral manga corta'), findsNothing);

    await tester.tap(find.text('Jeans skinny azul'));
    await tester.pumpAndSettle();
    expect(find.text('Ficha de prenda'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Tu sucursal'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Tu sucursal'), findsOneWidget,
        reason: 'la sucursal del usuario aparece destacada');
    expect(find.text('Zacatlán'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Solicitar traspaso'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Solicitar traspaso'), findsOneWidget);
    expect(find.text('Próximamente'), findsNothing,
        reason: 'el traspaso ya está habilitado');
    await tester.scrollUntilVisible(
      find.text('Tu sucursal'),
      -300,
      scrollable: find.byType(Scrollable).last,
    );

    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    expect(find.text('Buscar prendas'), findsOneWidget);
  });

  /// Abre la ficha de la blusa y la hoja de venta.
  Future<void> openSaleSheet(WidgetTester tester) async {
    _phoneSize(tester);
    await _signIn(tester);
    await _openFromMenu(tester, 'Buscar prendas');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blusa floral manga corta'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Descontar piezas'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Descontar piezas'));
    await tester.pumpAndSettle();
  }

  testWidgets('vende piezas de la sucursal propia y la ficha muestra la existencia nueva', (tester) async {
    await openSaleSheet(tester);
    Finder inSheet(String text) =>
        find.descendant(of: find.byType(VentaSheet), matching: find.text(text));
    expect(inSheet('Talla M · Rosa'), findsOneWidget);
    expect(inSheet('Talla CH · Blanco'), findsOneWidget);
    expect(inSheet('Talla G · Rosa'), findsNothing,
        reason: 'solo se ofrecen las existencias de la sucursal del usuario');

    await tester.enterText(find.byType(TextField).last, '2');
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Confirmas la venta?'), findsOneWidget);
    expect(find.text('Talla M · Rosa · 2 piezas'), findsOneWidget);

    await tester.tap(find.text('Confirmar venta'));
    await tester.pumpAndSettle();
    expect(find.text('Venta registrada'), findsOneWidget);
    expect(find.textContaining('ahora hay 3 piezas en Zacatlán'), findsOneWidget);

    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();
    // La tabla se construye al desplazar: se baja la lista de la ficha.
    await tester.drag(
      find.descendant(
        of: find.byType(RefreshIndicator),
        matching: find.byType(Scrollable),
      ).first,
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 · Disponible'), findsWidgets,
        reason: 'la ficha se actualiza con la existencia que devolvió la API');
  });

  testWidgets('pedir más piezas de las que hay muestra la existencia actual', (tester) async {
    await openSaleSheet(tester);
    await tester.enterText(find.byType(TextField).last, '99');
    await tester.pump();
    expect(find.text('Solo hay 5 piezas.'), findsOneWidget);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar venta'));
    await tester.pumpAndSettle();
    expect(find.text('Solo quedan 5 piezas.'), findsOneWidget);
    expect(find.textContaining('No se descontó nada'), findsOneWidget);

    await tester.tap(find.text('Corregir cantidad'));
    await tester.pumpAndSettle();
    expect(find.text('Cantidad de piezas'), findsOneWidget);
  });

  testWidgets('sin escribir una cantidad no se puede continuar', (tester) async {
    await openSaleSheet(tester);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Confirmas la venta?'), findsNothing);
    expect(find.text('Cantidad de piezas'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '0');
    await tester.pump();
    expect(find.text('La cantidad debe ser mayor que cero.'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Confirmas la venta?'), findsNothing);
  });

  group('Datos de ejemplo', () {
    testWidgets('la compilación de entrega no muestra los usuarios ni la contraseña de ejemplo', (tester) async {
      _phoneSize(tester);
      await tester.pumpWidget(_buildApp(showDemoHint: false));
      await tester.pumpAndSettle();
      expect(find.textContaining('Usuarios de ejemplo'), findsNothing);
      expect(find.textContaining('demo1234'), findsNothing);
    });

    testWidgets('con datos de ejemplo se muestra la pista del modo de prueba', (tester) async {
      _phoneSize(tester);
      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();
      expect(find.textContaining('Usuarios de ejemplo'), findsOneWidget);
    });
  });

  group('Texto ampliado', () {
    for (final scale in [1.5, 2.0]) {
      testWidgets('la búsqueda y la ficha no se desbordan con el texto al ${(scale * 100).round()} %', (tester) async {
        _phoneSize(tester);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        // Cada pantalla se comprueba ya asentada; la excepción pendiente se
        // toma después de cada paso para saber en cuál ocurrió.
        final found = <String>[];
        void check(String screen) {
          final error = tester.takeException();
          if (error != null) found.add('$screen: ${error.toString().split(' ').take(8).join(' ')}');
        }

        await tester.pumpWidget(_buildApp());
        await tester.pumpAndSettle();
        check('inicio de sesión');
        await tester.enterText(find.byType(TextField).at(0), 'demo.vendedor');
        await tester.enterText(find.byType(TextField).at(1), 'demo1234');
        await tester.ensureVisible(find.text('Iniciar sesión'));
        await tester.tap(find.text('Iniciar sesión'));
        await tester.pumpAndSettle();
        check('pantalla principal');
        await _openFromMenu(tester, 'Buscar prendas');
        await tester.pumpAndSettle();
        check('búsqueda');
        await tester.tap(find.text('Blusa floral manga corta'));
        await tester.pumpAndSettle();
        check('ficha');
        await tester.scrollUntilVisible(
          find.text('Descontar piezas'),
          300,
          scrollable: find.byType(Scrollable).last,
        );
        check('matriz de existencias');
        expect(found, isEmpty, reason: found.join(' / '));
      });
    }
  });

  group('Ayuda', () {
    testWidgets('desde el inicio se abre la ayuda con la versión y se puede volver', (tester) async {
      _phoneSize(tester);
      await _signIn(tester);
      await tester.pumpAndSettle();
      await _openFromMenu(tester, 'Ayuda');
      await tester.pumpAndSettle();
      expect(find.text('Buscar una prenda'), findsOneWidget);
      expect(find.text('Versión 1.0.0'), findsOneWidget);

      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Abrir menú'), findsOneWidget);
    });
  });

  group('Traspasos', () {
    Future<void> openRequestSheet(WidgetTester tester) async {
      _phoneSize(tester);
      await _signIn(tester);
      await _openFromMenu(tester, 'Buscar prendas');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Blusa floral manga corta'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Solicitar traspaso'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Solicitar traspaso'));
      await tester.pumpAndSettle();
    }

    Finder inSheet(Finder finder) =>
        find.descendant(of: find.byType(SolicitudSheet), matching: finder);

    testWidgets('se solicita un traspaso con dos líneas y se ve su detalle', (tester) async {
      await openRequestSheet(tester);
      expect(inSheet(find.text('¿A qué sucursal se lo pides?')), findsOneWidget);

      // Elegir el origen.
      await tester.tap(inSheet(find.byType(DropdownButtonFormField<String>)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Huauchinango').last);
      await tester.pumpAndSettle();

      // Agregar dos combinaciones de talla y color.
      await tester.tap(inSheet(find.text('Agregar talla y color')));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Talla M · Rosa').last);
      await tester.pumpAndSettle();
      await tester.tap(inSheet(find.text('Agregar talla y color')));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Talla G · Rosa').last);
      await tester.pumpAndSettle();
      expect(inSheet(find.byType(TextFormField)), findsNWidgets(2));

      // Una cantidad inválida impide continuar.
      await tester.enterText(inSheet(find.byType(TextFormField)).at(0), '0');
      await tester.pump();
      expect(inSheet(find.text('La cantidad debe ser mayor que cero.')), findsOneWidget);

      await tester.enterText(inSheet(find.byType(TextFormField)).at(0), '2');
      await tester.enterText(inSheet(find.byType(TextFormField)).at(1), '1');
      await tester.pump();
      await tester.tap(inSheet(find.text('Continuar')));
      await tester.pumpAndSettle();
      expect(inSheet(find.text('¿Confirmas la solicitud?')), findsOneWidget);
      expect(inSheet(find.text('Talla M · Rosa · 2 piezas')), findsOneWidget);
      expect(inSheet(find.text('Talla G · Rosa · 1 pieza')), findsOneWidget);

      await tester.tap(inSheet(find.text('Confirmar solicitud')));
      await tester.pumpAndSettle();
      expect(inSheet(find.text('Solicitud enviada')), findsOneWidget);
      expect(inSheet(find.text('Solicitado')), findsOneWidget);

      await tester.tap(inSheet(find.text('Ver detalle')));
      await tester.pumpAndSettle();
      expect(find.text('Detalle del traspaso'), findsOneWidget);
      expect(find.text('Traspaso #100'), findsOneWidget);
      expect(find.text('Solicitado'), findsWidgets);
      expect(find.text('Huauchinango'), findsWidgets);
    });

    testWidgets('un traspaso rechazado indica quién lo rechazó, no "Aprobó"', (tester) async {
      _phoneSize(tester);
      await _signIn(tester);
      await tester.pumpAndSettle();
      await _openFromMenu(tester, 'Mis solicitudes');
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Falda plisada rosa'));
      await tester.pumpAndSettle();
      expect(find.text('Rechazó'), findsOneWidget);
      expect(find.text('Aprobó'), findsNothing);
    });

    testWidgets('no se puede continuar sin elegir un origen ni líneas', (tester) async {
      await openRequestSheet(tester);
      await tester.tap(inSheet(find.text('Continuar')));
      await tester.pumpAndSettle();
      expect(inSheet(find.text('¿Confirmas la solicitud?')), findsNothing);
    });

    testWidgets('"Mis solicitudes" muestra las del usuario, filtra y abre el detalle', (tester) async {
      _phoneSize(tester);
      await _signIn(tester);
      await tester.pumpAndSettle();
      await _openFromMenu(tester, 'Mis solicitudes');
      await tester.pumpAndSettle();
      expect(find.text('Mis solicitudes'), findsOneWidget);
      expect(find.text('Blusa floral manga corta'), findsOneWidget);
      expect(find.text('Chamarra de mezclilla'), findsOneWidget);

      final approved = find.widgetWithText(ChoiceChip, 'Aprobado');
      await tester.ensureVisible(approved);
      await tester.pumpAndSettle();
      await tester.tap(approved);
      await tester.pumpAndSettle();
      expect(find.text('Blusa floral manga corta'), findsNothing);
      expect(find.textContaining('Jeans skinny azul'), findsOneWidget);

      await tester.tap(find.textContaining('Jeans skinny azul'));
      await tester.pumpAndSettle();
      expect(find.text('Detalle del traspaso'), findsOneWidget);
      expect(find.text('Traspaso #2'), findsOneWidget);
      expect(find.text('Aprobó'), findsOneWidget);
      expect(find.textContaining('se hacen en la página web'), findsNothing,
          reason: 'la leyenda es solo para el gerente');

      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Mis solicitudes'), findsOneWidget);
    });
  });

  group('Gerente', () {
    testWidgets('ve los traspasos de su sucursal en solo lectura, con la leyenda de la web', (tester) async {
      _phoneSize(tester);
      await _signIn(tester, user: 'demo.encargado');
      await tester.pumpAndSettle();
      await _openFromMenu(tester, 'Traspasos de mi sucursal');
      await tester.pumpAndSettle();
      expect(find.text('Traspasos de mi sucursal'), findsOneWidget);
      expect(find.text('Blusa floral manga corta'), findsWidgets);

      await tester.tap(find.text('Blusa floral manga corta').first);
      await tester.pumpAndSettle();
      expect(find.text('Detalle del traspaso'), findsOneWidget);
      expect(find.textContaining('se hacen en la página web'), findsOneWidget);
      expect(find.text('Aprobar'), findsNothing);
      expect(find.text('Rechazar'), findsNothing);
    });

    testWidgets('el empleado no ve el acceso de la sucursal', (tester) async {
      _phoneSize(tester);
      await _signIn(tester);
      await tester.tap(find.byTooltip('Abrir menú'));
      await tester.pumpAndSettle();
      expect(find.text('Traspasos de mi sucursal'), findsNothing);
    });
  });

  group('Push', () {
    late FakePushService fake;
    late MockPushRegistrationRepository registration;
    late PushViewModel push;

    setUp(() {
      fake = FakePushService();
      registration = MockPushRegistrationRepository();
      push = PushViewModel(fake, registration, InMemoryPushPromptStore());
    });

    testWidgets('la primera vez explica antes de pedir el permiso y al aceptar registra el teléfono', (tester) async {
      _phoneSize(tester);
      await _signIn(tester, push: push);
      expect(find.text('Avisos en tu teléfono'), findsOneWidget);
      expect(fake.permissionRequests, 0,
          reason: 'el permiso solo se pide tras la explicación');

      await tester.tap(find.text('Activar avisos'));
      await tester.pumpAndSettle();
      expect(find.text('Avisos en tu teléfono'), findsNothing);
      expect(fake.permissionRequests, 1);
      expect(registration.tokens, {'token-de-prueba'});
    });

    testWidgets('"Ahora no" oculta la explicación y no pide el permiso', (tester) async {
      _phoneSize(tester);
      await _signIn(tester, push: push);
      await tester.tap(find.text('Ahora no'));
      await tester.pumpAndSettle();
      expect(find.text('Avisos en tu teléfono'), findsNothing);
      expect(fake.permissionRequests, 0);
    });

    testWidgets('al tocar una notificación se abre el detalle de su traspaso', (tester) async {
      _phoneSize(tester);
      await _signIn(tester, push: push);
      await tester.tap(find.text('Activar avisos'));
      await tester.pumpAndSettle();

      fake.tapNotification(2);
      await tester.pumpAndSettle();
      expect(find.text('Detalle del traspaso'), findsOneWidget);
      expect(find.text('Traspaso #2'), findsOneWidget);
    });

    testWidgets('al cerrar sesión se da de baja el teléfono', (tester) async {
      _phoneSize(tester);
      await _signIn(tester, push: push);
      await tester.tap(find.text('Activar avisos'));
      await tester.pumpAndSettle();
      expect(registration.tokens, isNotEmpty);

      await tester.tap(find.byTooltip('Abrir menú'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();
      expect(registration.tokens, isEmpty);
      expect(find.text('Iniciar sesión'), findsOneWidget);
    });

    testWidgets('sin servicio de push no aparece la explicación', (tester) async {
      _phoneSize(tester);
      final noPush = PushViewModel(
        FakePushService(available: false),
        registration,
        InMemoryPushPromptStore(),
      );
      await _signIn(tester, push: noPush);
      expect(find.text('Avisos en tu teléfono'), findsNothing);
      expect(find.byTooltip('Abrir menú'), findsOneWidget);
    });
  });

  group('Avisos', () {
    testWidgets('la campana muestra los no leídos, abre el centro y baja al leer uno', (tester) async {
      _phoneSize(tester);
      await _signIn(tester);
      expect(find.byTooltip('Notificaciones'), findsOneWidget);
      expect(
          find.descendant(of: find.byType(NotificationBadge), matching: find.text('3')),
          findsOneWidget);

      await tester.tap(find.byTooltip('Notificaciones'));
      await tester.pumpAndSettle();
      expect(find.text('Notificaciones'), findsOneWidget);
      expect(find.text('Nuevo'), findsNWidgets(3),
          reason: 'los no leídos se distinguen con texto, no solo con color');

      await tester.tap(find.text('Nuevo').first);
      await tester.pumpAndSettle();
      expect(find.text('Detalle del traspaso'), findsOneWidget);

      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Nuevo'), findsNWidgets(2));

      await tester.tap(find.text('Marcar todo como leído'));
      await tester.pumpAndSettle();
      expect(find.text('Nuevo'), findsNothing);

      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationBadge), findsNothing,
          reason: 'con cero avisos no se muestra número');
    });

    testWidgets('al cerrar sesión se limpia el indicador', (tester) async {
      _phoneSize(tester);
      await _signIn(tester);
      await tester.tap(find.byTooltip('Abrir menú'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();
      expect(find.text('Iniciar sesión'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), 'demo.vendedor');
      await tester.enterText(find.byType(TextField).at(1), 'demo1234');
      await tester.tap(find.text('Iniciar sesión'));
      await tester.pumpAndSettle();
      expect(
          find.descendant(of: find.byType(NotificationBadge), matching: find.text('3')),
          findsOneWidget);
    });
  });

  group('Escáner', () {
    Future<void> openScanner(WidgetTester tester) async {
      _phoneSize(tester);
      await _signIn(tester);
      await tester.pumpAndSettle();
      await _openFromMenu(tester, 'Escanear código');
      await tester.pumpAndSettle();
    }

    testWidgets('antes de pedir la cámara explica para qué se usa', (tester) async {
      await openScanner(tester);
      expect(find.text('Usaremos la cámara'), findsOneWidget);
      expect(find.text('Activar cámara'), findsOneWidget);
      expect(_scanner.startCalls, 0, reason: 'la cámara aún no se activa');
    });

    testWidgets('al leer una etiqueta registrada abre la ficha y al volver sigue escaneando', (tester) async {
      await openScanner(tester);
      await tester.tap(find.text('Activar cámara'));
      await tester.pumpAndSettle();
      expect(_scanner.startCalls, 1);
      expect(find.text('Apunta al código de barras de la etiqueta'), findsOneWidget);

      _scanner.emit('7501000000029');
      await tester.pumpAndSettle();
      expect(find.text('Ficha de prenda'), findsOneWidget);
      expect(find.text('Vestido midi negro'), findsOneWidget);

      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Escanear código'), findsWidgets);
      expect(find.text('Apunta al código de barras de la etiqueta'), findsOneWidget);
    });

    testWidgets('un código desconocido avisa y permite escanear otra vez', (tester) async {
      await openScanner(tester);
      await tester.tap(find.text('Activar cámara'));
      await tester.pumpAndSettle();
      _scanner.emit('0000');
      await tester.pumpAndSettle();
      expect(find.textContaining('Prenda no encontrada'), findsOneWidget);

      await tester.tap(find.text('Escanear otra vez'));
      await tester.pumpAndSettle();
      expect(find.text('Apunta al código de barras de la etiqueta'), findsOneWidget);
    });

    testWidgets('con el permiso negado ofrece buscar el código a mano', (tester) async {
      await openScanner(tester);
      await tester.tap(find.text('Activar cámara'));
      await tester.pumpAndSettle();
      _scanner.emitError(ScannerError.permissionDenied);
      await tester.pumpAndSettle();
      expect(find.textContaining('Sin permiso de cámara'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, '7501000000036');
      await tester.tap(find.text('Buscar por código'));
      await tester.pumpAndSettle();
      expect(find.text('Jeans skinny azul'), findsOneWidget);
    });

    testWidgets('la búsqueda manual con el código vacío pide escribirlo', (tester) async {
      await openScanner(tester);
      await tester.tap(find.text('Escribir el código a mano'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buscar por código'));
      await tester.pumpAndSettle();
      expect(find.text('Escribe el código de la etiqueta.'), findsOneWidget);
    });
  });

  testWidgets('una búsqueda sin resultados muestra un mensaje claro', (tester) async {
    _phoneSize(tester);
    await _signIn(tester);
    await _openFromMenu(tester, 'Buscar prendas');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'abrigo de piel');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('No encontramos prendas con esos datos.'), findsOneWidget);
  });

  testWidgets('un 403 en una pantalla del catálogo avisa sin cerrar la sesión', (tester) async {
    _phoneSize(tester);
    await _signIn(tester);
    await _openFromMenu(tester, 'Buscar prendas');
    await tester.pumpAndSettle();

    final gate = tester.widget<SessionGate>(
      find.byType(SessionGate, skipOffstage: false),
    );
    gate.session.onForbidden();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('No tienes permiso para realizar esta acción.'), findsOneWidget);
    expect(find.text('Blusa floral manga corta'), findsOneWidget,
        reason: 'la sesión y la pantalla siguen abiertas');
  });

  testWidgets('al cerrar sesión se cierran las pantallas abiertas', (tester) async {
    _phoneSize(tester);
    await _signIn(tester);
    await _openFromMenu(tester, 'Buscar prendas');
    await tester.pumpAndSettle();
    expect(find.text('Buscar prendas'), findsWidgets);
    // Simula que la sesión terminó mientras la búsqueda estaba abierta.
    final gate = tester.widget<SessionGate>(
      find.byType(SessionGate, skipOffstage: false),
    );
    await gate.session.logout();
    await tester.pumpAndSettle();
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Buscar prendas'), findsNothing);
  });

  testWidgets('con contraseña incorrecta muestra el mensaje genérico', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'demo.vendedor');
    await tester.enterText(find.byType(TextField).at(1), 'mal');
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(find.textContaining('incorrectos'), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsNothing);
  });
  testWidgets('la pantalla principal muestra los últimos traspasos y los avisos', (tester) async {
    _phoneSize(tester);
    await _signIn(tester);
    expect(find.text('Mis últimas solicitudes'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Avisos recientes'), findsOneWidget);
    expect(find.text('Ver todas'), findsOneWidget);
    expect(find.text('Ver todos'), findsOneWidget);
  });

  group('Cuenta y contraseña', () {
    testWidgets('si olvidó su contraseña, avisa a la administradora y vuelve', (tester) async {
      _phoneSize(tester);
      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('¿Olvidaste tu contraseña?'));
      await tester.tap(find.text('¿Olvidaste tu contraseña?'));
      await tester.pumpAndSettle();
      expect(find.text('Olvidé mi contraseña'), findsOneWidget);

      await tester.tap(find.text('Avisar a la administradora'));
      await tester.pumpAndSettle();
      expect(find.text('Escribe tu usuario'), findsOneWidget,
          reason: 'sin usuario no se envía el aviso');

      await tester.enterText(find.byType(TextField), 'demo.vendedor');
      await tester.tap(find.text('Avisar a la administradora'));
      await tester.pumpAndSettle();
      expect(find.text('Aviso enviado'), findsOneWidget);
      expect(find.textContaining('Si tu usuario existe'), findsOneWidget,
          reason: 'no se revela si el usuario existe');

      await tester.tap(find.text('Volver al inicio de sesión'));
      await tester.pumpAndSettle();
      expect(find.text('Iniciar sesión'), findsOneWidget);
    });

    testWidgets('se puede solicitar una cuenta y la administradora la aprueba después', (tester) async {
      _phoneSize(tester);
      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Solicitar una cuenta'));
      await tester.tap(find.text('Solicitar una cuenta'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Enviar solicitud'));
      await tester.pumpAndSettle();
      expect(find.text('Escribe tu nombre'), findsOneWidget);
      expect(find.text('Escribe un correo válido'), findsOneWidget);
      expect(find.text('Elige tu sucursal'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), 'Rosa Díaz');
      await tester.enterText(find.byType(TextField).at(1), 'rosa@correo.com');
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zacatlán').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enviar solicitud'));
      await tester.pumpAndSettle();
      expect(find.text('Solicitud enviada'), findsOneWidget);
    });

    testWidgets('con contraseña temporal solo se puede cambiarla o cerrar sesión', (tester) async {
      _phoneSize(tester);
      await _signIn(tester, user: 'demo.temporal');
      expect(find.text('Cambiar contraseña'), findsWidgets);
      expect(find.text('Contraseña temporal'), findsOneWidget);
      expect(find.byTooltip('Abrir menú'), findsNothing,
          reason: 'no se abre el inventario hasta cambiarla');
      expect(find.byTooltip('Volver'), findsNothing);

      await tester.enterText(find.byType(TextField).at(0), 'demo1234');
      await tester.enterText(find.byType(TextField).at(1), 'Nueva1234');
      await tester.enterText(find.byType(TextField).at(2), 'Nueva1234');
      await tester.pump();
      await tester.ensureVisible(find.text('Cambiar contraseña').last);
      await tester.tap(find.text('Cambiar contraseña').last);
      await tester.pumpAndSettle();
      expect(find.text('Iniciar sesión'), findsOneWidget);
      expect(find.text('Tu contraseña se actualizó. Inicia sesión con la nueva.'),
          findsOneWidget);
    });

    testWidgets('en el cambio obligatorio se puede cerrar sesión', (tester) async {
      _phoneSize(tester);
      await _signIn(tester, user: 'demo.temporal');
      await tester.ensureVisible(find.text('Cerrar sesión'));
      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();
      expect(find.text('Iniciar sesión'), findsOneWidget);
    });

    testWidgets('desde la pantalla principal se cambia la contraseña', (tester) async {
      _phoneSize(tester);
      await _signIn(tester);
      await tester.tap(find.byTooltip('Abrir menú'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cambiar contraseña'));
      await tester.pumpAndSettle();
      expect(find.text('Contraseña actual'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), 'clave-equivocada');
      await tester.enterText(find.byType(TextField).at(1), 'Nueva1234');
      await tester.enterText(find.byType(TextField).at(2), 'Nueva1234');
      await tester.tap(find.text('Cambiar contraseña').last);
      await tester.pumpAndSettle();
      expect(find.text('La contraseña no es correcta'), findsOneWidget,
          reason: 'sigue con la sesión iniciada para corregirla');

      await tester.enterText(find.byType(TextField).at(0), 'demo1234');
      await tester.tap(find.text('Cambiar contraseña').last);
      await tester.pumpAndSettle();
      expect(find.text('Iniciar sesión'), findsOneWidget);
    });

    testWidgets('los requisitos de la contraseña se marcan mientras se escribe', (tester) async {
      _phoneSize(tester);
      await _signIn(tester);
      await tester.tap(find.byTooltip('Abrir menú'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cambiar contraseña'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check_circle), findsNothing);
      await tester.enterText(find.byType(TextField).at(1), 'Abcdefg1');
      await tester.pump();
      expect(find.byIcon(Icons.check_circle), findsNWidgets(3),
          reason: 'cumple las tres reglas, con ícono además del color');
    });

    testWidgets('las pantallas de cuenta no se desbordan con la letra al 200 %', (tester) async {
      _phoneSize(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'inicio de sesión');

      await tester.ensureVisible(find.text('¿Olvidaste tu contraseña?'));
      await tester.tap(find.text('¿Olvidaste tu contraseña?'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'olvidé mi contraseña');
      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Solicitar una cuenta'));
      await tester.tap(find.text('Solicitar una cuenta'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'solicitar una cuenta');
      await tester.tap(find.byTooltip('Volver'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'demo.temporal');
      await tester.enterText(find.byType(TextField).at(1), 'demo1234');
      await tester.ensureVisible(find.text('Iniciar sesión'));
      await tester.tap(find.text('Iniciar sesión'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'cambio obligatorio');
    });
  });
}
