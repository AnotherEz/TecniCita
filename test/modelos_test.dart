import 'package:flutter_test/flutter_test.dart';
import 'package:tecnicita/modelos/cita.dart';
import 'package:tecnicita/modelos/tipos.dart';

import 'soporte/falsos.dart';

void main() {
  test('Cita se guarda y se lee de SQLite sin perder datos', () {
    final original = citaDePrueba(fotoRuta: '/tmp/x.jpg');
    final leida = Cita.desdeMapa(original.aMapa());
    expect(leida.id, original.id);
    expect(leida.estado, EstadoCita.pendiente);
    expect(leida.servicio, TipoServicio.electricidad);
    expect(leida.fechaHora, original.fechaHora);
    expect(leida.pendiente, isTrue);
    expect(leida.fotoRuta, '/tmp/x.jpg');
  });

  test('Cita.desdeJson interpreta la respuesta de Supabase', () {
    final cita = Cita.desdeJson({
      'id': 'abc',
      'cliente_id': 'c1',
      'cliente_nombre': 'Ana',
      'tecnico_id': 't1',
      'servicio': 'gasfiteria',
      'descripcion': 'Fuga en el caño',
      'fecha_hora': '2030-05-10T15:00:00+00:00',
      'estado': 'confirmada',
      'foto_url': 'https://x.test/f.jpg',
      'latitud': -5.19,
      'longitud': -80.63,
      'direccion': 'Av. Grau 1',
      'actualizado_en': '2030-05-01T10:00:00+00:00',
    });
    expect(cita.servicio, TipoServicio.gasfiteria);
    expect(cita.estado, EstadoCita.confirmada);
    expect(cita.fotoUrl, 'https://x.test/f.jpg');
    expect(cita.pendiente, isFalse);
  });

  test(
    'El técnico solo envía el estado; el cliente envía todo lo editable',
    () {
      final cita = citaDePrueba();
      expect(cita.aJsonActualizar(esCliente: false).keys, ['estado']);
      expect(
        cita.aJsonActualizar(esCliente: true).keys,
        containsAll(['descripcion', 'fecha_hora', 'tecnico_id']),
      );
    },
  );

  test('Una foto nueva invalida la URL anterior; quitarla borra ambas', () {
    final conUrl = citaDePrueba().copiarCon(fotoUrl: 'https://x.test/a.jpg');
    final nueva = conUrl.copiarCon(fotoRuta: '/tmp/nueva.jpg');
    expect(nueva.fotoUrl, isNull);
    expect(nueva.fotoRuta, '/tmp/nueva.jpg');
    final sinFoto = conUrl.copiarCon(quitarFoto: true);
    expect(sinFoto.tieneFoto, isFalse);
  });

  test('esActiva solo para pendiente y confirmada', () {
    expect(citaDePrueba().esActiva, isTrue);
    expect(citaDePrueba(estado: EstadoCita.completada).esActiva, isFalse);
    expect(citaDePrueba(estado: EstadoCita.cancelada).esActiva, isFalse);
  });
}
