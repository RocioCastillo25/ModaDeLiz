import 'package:checklizz/core/security/in_memory_token_storage.dart';
import 'package:checklizz/data/repositories/mock_auth_repository.dart';
import 'package:checklizz/features/auth/session_view_model.dart';
import 'package:checklizz/features/home/home_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MockAuthRepository repository;
  late SessionViewModel session;
  late HomeViewModel home;

  setUp(() {
    repository = MockAuthRepository(InMemoryTokenStorage(), delay: Duration.zero);
    session = SessionViewModel(repository);
    home = HomeViewModel(session);
  });

  tearDown(() => home.dispose());

  test('muestra nombre, rol y sucursal de un empleado', () async {
    session.onLoggedIn(
      await repository.login(
        MockAuthRepository.sellerUsername,
        MockAuthRepository.demoPassword,
      ),
    );
    expect(home.userName, contains('Ana'));
    expect(home.roleLabel, 'Empleado');
    expect(home.branchName, 'Zacatlán');
  });

  test('muestra el rol y la sucursal de un gerente', () async {
    session.onLoggedIn(
      await repository.login(
        MockAuthRepository.managerUsername,
        MockAuthRepository.demoPassword,
      ),
    );
    expect(home.roleLabel, 'Gerente de tienda');
    expect(home.branchName, 'Huauchinango');
  });

  test('ofrece buscar, escanear, traspasos y ayuda', () {
    expect(home.sections.map((s) => s.id), [
      HomeSectionId.search,
      HomeSectionId.scanner,
      HomeSectionId.transfers,
      HomeSectionId.help,
    ]);
  });

  test('la ayuda está disponible y se llama "Ayuda"', () {
    final help = home.sections.firstWhere((s) => s.id == HomeSectionId.help);
    expect(help.title, 'Ayuda');
    expect(help.enabled, isTrue);
  });

  test('la búsqueda, el escáner y "Mis solicitudes" están disponibles', () {
    for (final id in [
      HomeSectionId.search,
      HomeSectionId.scanner,
      HomeSectionId.transfers,
    ]) {
      final section = home.sections.firstWhere((s) => s.id == id);
      expect(section.enabled, isTrue, reason: '${section.title} ya existe');
      expect(section.hint, isNull);
    }
  });

  test('"Traspasos de mi sucursal" solo existe para el gerente', () async {
    session.onLoggedIn(
      await repository.login(
        MockAuthRepository.sellerUsername,
        MockAuthRepository.demoPassword,
      ),
    );
    expect(
      home.sections.map((s) => s.id),
      isNot(contains(HomeSectionId.branchTransfers)),
      reason: 'el empleado no ve los traspasos de la sucursal',
    );

    await session.logout();
    session.onLoggedIn(
      await repository.login(
        MockAuthRepository.managerUsername,
        MockAuthRepository.demoPassword,
      ),
    );
    final branch = home.sections.firstWhere(
      (s) => s.id == HomeSectionId.branchTransfers,
    );
    expect(branch.title, 'Traspasos de mi sucursal');
    expect(branch.enabled, isTrue);
  });

  test('el acceso a los traspasos se llama "Mis solicitudes"', () {
    final transfers = home.sections.firstWhere((s) => s.id == HomeSectionId.transfers);
    expect(transfers.title, 'Mis solicitudes');
  });

  test('avisa a la vista cuando cambia la sesión', () async {
    var notifications = 0;
    home.addListener(() => notifications++);
    session.onLoggedIn(
      await repository.login(
        MockAuthRepository.sellerUsername,
        MockAuthRepository.demoPassword,
      ),
    );
    expect(notifications, greaterThan(0));
  });
}
