import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tecnicita/datos/repositorio_cola.dart';

import 'soporte/falsos.dart';

void main() {
  group('Regla de fusión de la cola', () {
    test('crear + actualizar sigue siendo crear', () {
      expect(
        RepositorioCola.fusionar(AccionCola.crear, AccionCola.actualizar),
        AccionCola.crear,
      );
    });

    test('crear + eliminar se cancela (nunca llegó al servidor)', () {
      expect(
        RepositorioCola.fusionar(AccionCola.crear, AccionCola.eliminar),
        isNull,
      );
    });

    test('actualizar + eliminar pasa a eliminar', () {
      expect(
        RepositorioCola.fusionar(AccionCola.actualizar, AccionCola.eliminar),
        AccionCola.eliminar,
      );
    });

    test('actualizar + actualizar sigue siendo actualizar', () {
      expect(
        RepositorioCola.fusionar(AccionCola.actualizar, AccionCola.actualizar),
        AccionCola.actualizar,
      );
    });

    test('eliminar domina cualquier operación posterior', () {
      expect(
        RepositorioCola.fusionar(AccionCola.eliminar, AccionCola.actualizar),
        AccionCola.eliminar,
      );
    });
  });

  group('RepositorioCola en SQLite', () {
    late Database db;
    late RepositorioCola cola;

    setUp(() async {
      db = await abrirBaseEnMemoria();
      cola = RepositorioCola(() async => db);
    });

    tearDown(() => db.close());

    test('guarda una sola entrada por cita', () async {
      await cola.encolar('a', AccionCola.crear);
      await cola.encolar('a', AccionCola.actualizar);
      await cola.encolar('b', AccionCola.eliminar);
      final pendientes = await cola.pendientes();
      expect(pendientes.length, 2);
      expect(
        pendientes.firstWhere((o) => o.citaId == 'a').accion,
        AccionCola.crear,
      );
    });

    test('crear y eliminar sin conexión no deja nada en la cola', () async {
      await cola.encolar('a', AccionCola.crear);
      await cola.encolar('a', AccionCola.eliminar);
      expect(await cola.contar(), 0);
    });
  });
}
