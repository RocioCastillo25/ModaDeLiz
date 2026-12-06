import 'package:checklizz/data/dto/notificacion_dto.dart';
import 'package:checklizz/data/dto/traspaso_dto.dart';
import 'package:checklizz/data/models/app_notification.dart';
import 'package:checklizz/data/models/transfer.dart';
import 'package:checklizz/data/repositories/transfer_failure.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json({String estado = 'SOLICITADO', Object? aprobador}) => {
  'id': 7,
  'id_sucursal_origen': 1,
  'sucursal_origen': 'Huauchinango',
  'id_sucursal_destino': 2,
  'sucursal_destino': 'Zacatlán',
  'usuario_solicita': 9,
  'solicitante': 'Ana',
  'usuario_aprueba': null,
  'aprobador': aprobador,
  'estado': estado,
  'fecha_solicitud': '2026-12-01T10:00:00.000Z',
  'fecha_actualizacion': '2026-12-02T11:00:00.000Z',
  'detalle': [
    {
      'id_prenda': 3,
      'codigo_barras': '7501',
      'descripcion': 'Blusa floral',
      'talla': 'M',
      'color': 'Rosa',
      'cantidad': 2,
    },
    {
      'id_prenda': 3,
      'codigo_barras': '7501',
      'descripcion': 'Blusa floral',
      'talla': 'G',
      'color': 'Rosa',
      'cantidad': 1,
    },
  ],
};

void main() {
  realApiContractTests();
  group('TransferStatus', () {
    test('convierte los nombres de la API a los estados de la app', () {
      expect(TransferStatus.tryParse('SOLICITADO'), TransferStatus.requested);
      expect(TransferStatus.tryParse('APROBADO'), TransferStatus.approved);
      expect(TransferStatus.tryParse('RECHAZADO'), TransferStatus.rejected);
      expect(TransferStatus.tryParse('EN_CAMINO'), TransferStatus.inTransit);
      expect(TransferStatus.tryParse('RECIBIDO'), TransferStatus.received);
    });

    test('un estado desconocido o vacío no se inventa', () {
      expect(TransferStatus.tryParse('CANCELADO'), isNull);
      expect(TransferStatus.tryParse(null), isNull);
    });

    test('cada estado tiene su texto en español', () {
      expect(TransferStatus.requested.label, 'Solicitado');
      expect(TransferStatus.inTransit.label, 'En camino');
      expect(TransferStatus.values.map((s) => s.label).toSet(), hasLength(5));
    });

    test('el nombre de la API es el mismo que se envía en el filtro', () {
      expect(TransferStatus.inTransit.apiName, 'EN_CAMINO');
    });
  });

  group('Transfer y su DTO', () {
    test('convierte un traspaso completo con sus líneas', () {
      final transfer = TransferDto.fromJson(_json()).toModel();
      expect(transfer.id, 7);
      expect(transfer.originBranchId, '1');
      expect(transfer.destinationBranchName, 'Zacatlán');
      expect(transfer.requesterId, '9');
      expect(transfer.status, TransferStatus.requested);
      expect(transfer.lines, hasLength(2));
      expect(transfer.totalPieces, 3);
    });

    test('sin aprobar no hay nombre de aprobador', () {
      expect(TransferDto.fromJson(_json()).toModel().approverName, isNull);
      expect(
        TransferDto.fromJson(_json(aprobador: 'Luis')).toModel().approverName,
        'Luis',
      );
    });

    test('identifica al usuario que hizo la solicitud', () {
      final transfer = TransferDto.fromJson(_json()).toModel();
      expect(transfer.isRequestedBy('9'), isTrue);
      expect(transfer.isRequestedBy('10'), isFalse);
    });

    test('no trae motivo de rechazo ni historial: solo estado y fechas', () {
      final transfer = TransferDto.fromJson(_json(estado: 'RECHAZADO')).toModel();
      expect(transfer.status, TransferStatus.rejected);
      expect(transfer.updatedAt.isAfter(transfer.requestedAt), isTrue);
    });

    test('un estado desconocido falla como error del servicio', () {
      expect(
        () => TransferDto.fromJson(_json(estado: 'PERDIDO')),
        throwsA(
          isA<TransferFailure>().having((f) => f.type, 'tipo', TransferFailureType.server),
        ),
      );
    });

    test('falla si falta un dato obligatorio o una línea está incompleta', () {
      expect(
        () => TransferDto.fromJson({..._json()}..remove('sucursal_origen')),
        throwsA(isA<TransferFailure>()),
      );
      final broken = _json();
      (broken['detalle'] as List<Object?>).add({'id_prenda': 1});
      expect(() => TransferDto.fromJson(broken), throwsA(isA<TransferFailure>()));
    });

    test('un resumen de una o varias líneas', () {
      final transfer = TransferDto.fromJson(_json()).toModel();
      expect(transfer.summary, 'Blusa floral (2 líneas)');
    });
  });

  group('AppNotification y su DTO', () {
    const base = {
      'id': 4,
      'id_traspaso': 7,
      'tipo': 'TRASPASO_APROBADO',
      'mensaje': 'Tu traspaso fue aprobado.',
      'leida': false,
      'creada_en': '2026-12-02T10:00:00.000Z',
    };

    test('convierte un aviso con su traspaso', () {
      final n = NotificationDto.fromJson(base).toModel();
      expect(n.id, 4);
      expect(n.transferId, 7);
      expect(n.type, NotificationType.approved);
      expect(n.read, isFalse);
    });

    test('el traspaso relacionado puede faltar', () {
      final n = NotificationDto.fromJson({...base, 'id_traspaso': null}).toModel();
      expect(n.transferId, isNull);
    });

    test('un tipo desconocido se conserva con su mensaje', () {
      final n = NotificationDto.fromJson({...base, 'tipo': 'OTRO'}).toModel();
      expect(n.type, NotificationType.unknown);
      expect(n.message, 'Tu traspaso fue aprobado.');
    });

    test('falla si faltan datos obligatorios', () {
      expect(
        () => NotificationDto.fromJson({...base}..remove('mensaje')),
        throwsA(isA<TransferFailure>()),
      );
    });

    test('marcar leído conserva el resto de los datos', () {
      final n = NotificationDto.fromJson(base).toModel().copyWith(read: true);
      expect(n.read, isTrue);
      expect(n.transferId, 7);
    });
  });

  test('una solicitud acepta como máximo 50 líneas', () {
    expect(TransferRequest.maxLines, 50);
  });
}

void realApiContractTests() {
  group('Contrato real de la API (respuestas observadas en Docker, 2026-12-04)', () {
    test('un aviso con el id como texto se lee bien', () {
      final dto = NotificationDto.fromJson({
        'id': '1',
        'id_traspaso': 1,
        'tipo': 'TRASPASO_APROBADO',
        'mensaje': 'Tu solicitud de traspaso #1 fue aprobada',
        'leida': false,
        'creada_en': '2026-12-04T04:09:07.296Z',
      });
      expect(dto.id, 1);
      expect(dto.transferId, 1);
      expect(dto.type, NotificationType.approved);
      expect(dto.read, isFalse);
    });

    test('un aviso con un id que no es número falla sin detalles técnicos', () {
      expect(
        () => NotificationDto.fromJson({
          'id': 'abc',
          'mensaje': 'x',
          'creada_en': '2026-12-04T04:09:07.296Z',
        }),
        throwsA(isA<TransferFailure>()),
      );
    });
  });
}
