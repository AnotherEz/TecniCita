import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../modelos/cita.dart';
import '../modelos/tipos.dart';
import '../modelos/usuario.dart';
import '../nucleo/formato.dart';
import '../nucleo/responsivo.dart';
import '../proveedores/citas_proveedor.dart';
import '../proveedores/sesion_proveedor.dart';
import '../proveedores/tecnicos_proveedor.dart';
import '../servicios/sincronizador.dart';
import '../widgets/aparicion_escalonada.dart';
import '../widgets/estado_vacio.dart';
import '../widgets/mapa_tecnicos.dart';
import '../widgets/presionable.dart';
import '../widgets/tarjeta_cita.dart';
import '../widgets/tarjeta_tecnico.dart';

class PantallaInicio extends StatefulWidget {
  const PantallaInicio({super.key});

  @override
  State<PantallaInicio> createState() => _PantallaInicioState();
}

class _PantallaInicioState extends State<PantallaInicio> {
  TipoServicio? _servicio;
  bool _verMapa = false;

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<SesionProveedor>().usuario;
    if (usuario == null) {
      return const SizedBox.shrink();
    }
    final citas = context.watch<CitasProveedor>();
    final tecnicos = context.watch<TecnicosProveedor>();
    final margen = Responsivo.margenHorizontal(context);
    final proximas = citas.proximas;
    final cercanos = tecnicos.cercanos(servicio: _servicio);

    return Scaffold(
      body: SafeArea(
        child: ContenidoCentrado(
          child: RefreshIndicator(
            onRefresh: () async {
              await context.read<Sincronizador>().sincronizar();
              await tecnicos.actualizarUbicacion();
            },
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: _CabeceraInicio(
                    usuario: usuario,
                    subtitulo: _subtitulo(usuario.esCliente),
                    proximas: proximas,
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(margen, 12, margen, 4),
                  sliver: SliverToBoxAdapter(child: _FilaResumen(citas: citas)),
                ),
                _titulo(
                  context,
                  margen,
                  'Próximas citas',
                  () => context.go('/citas'),
                ),
                if (proximas.isEmpty)
                  SliverToBoxAdapter(
                    child: EstadoVacio(
                      icono: Icons.event_available_rounded,
                      titulo: 'Sin citas por ahora',
                      mensaje: _mensajeVacio(usuario.esCliente),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: margen),
                    sliver: SliverGrid.builder(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 480,
                            mainAxisExtent: 176,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                          ),
                      itemCount: proximas.length.clamp(0, 4),
                      itemBuilder: (context, indice) {
                        final cita = proximas[indice];
                        final tecnico = tecnicos.buscarPorId(cita.tecnicoId);
                        return AparicionEscalonada(
                          indice: indice,
                          child: TarjetaCita(
                            cita: cita,
                            nombreTecnico: _nombreContraparte(
                              usuario.esCliente,
                              tecnico?.nombre,
                              cita.clienteNombre,
                            ),
                            alTocar: () => context.push('/citas/${cita.id}'),
                          ),
                        );
                      },
                    ),
                  ),
                if (usuario.esCliente) ...[
                  _titulo(context, margen, 'Técnicos cerca de ti', null),
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: margen),
                    sliver: SliverToBoxAdapter(
                      child: _FiltroServicios(
                        seleccionado: _servicio,
                        alCambiar: (valor) => setState(() => _servicio = valor),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(margen, 12, margen, 4),
                    sliver: SliverToBoxAdapter(
                      child: _AvisoUbicacion(
                        esReal: tecnicos.posicion.esReal,
                        alReintentar: tecnicos.actualizarUbicacion,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(margen, 4, margen, 4),
                    sliver: SliverToBoxAdapter(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SegmentedButton<bool>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: false,
                              icon: Icon(Icons.view_list_rounded),
                              label: Text('Lista'),
                            ),
                            ButtonSegment(
                              value: true,
                              icon: Icon(Icons.map_rounded),
                              label: Text('Mapa'),
                            ),
                          ],
                          selected: {_verMapa},
                          onSelectionChanged: (valor) =>
                              setState(() => _verMapa = valor.first),
                        ),
                      ),
                    ),
                  ),
                  if (_verMapa)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(margen, 8, margen, 120),
                      sliver: SliverToBoxAdapter(
                        child: MapaTecnicos(
                          cercanos: cercanos,
                          latitud: tecnicos.posicion.latitud,
                          longitud: tecnicos.posicion.longitud,
                          alAgendar: (tecnico) => context.push(
                            '/citas/nueva?tecnico=${tecnico.id}',
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(margen, 8, margen, 120),
                      sliver: SliverGrid.builder(
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 420,
                              mainAxisExtent: 104,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                            ),
                        itemCount: cercanos.length,
                        itemBuilder: (context, indice) {
                          final cercano = cercanos[indice];
                          return AparicionEscalonada(
                            indice: indice,
                            child: TarjetaTecnico(
                              cercano: cercano,
                              esElMasCercano: indice == 0,
                              alAgendar: () => context.push(
                                '/citas/nueva?tecnico=${cercano.tecnico.id}',
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ] else
                  const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: _botonNueva(context, usuario.esCliente),
    );
  }

  Widget? _botonNueva(BuildContext context, bool esCliente) {
    if (!esCliente) {
      return null;
    }
    final esquema = Theme.of(context).colorScheme;
    return Presionable(
      child: FloatingActionButton.extended(
        onPressed: () => context.push('/citas/nueva'),
        backgroundColor: esquema.tertiary,
        foregroundColor: esquema.onTertiary,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Agendar cita'),
      ),
    );
  }

  SliverPadding _titulo(
    BuildContext context,
    double margen,
    String titulo,
    VoidCallback? alVerTodo,
  ) {
    final texto = Theme.of(context).textTheme;
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(margen, 24, margen, 8),
      sliver: SliverToBoxAdapter(
        child: Row(
          children: [
            Expanded(
              child: Text(
                titulo,
                style: texto.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            if (alVerTodo != null)
              TextButton(onPressed: alVerTodo, child: const Text('Ver todas')),
          ],
        ),
      ),
    );
  }

  String _subtitulo(bool esCliente) {
    if (esCliente) {
      return '¿Qué necesitas reparar hoy?';
    }
    return 'Estas son las citas asignadas a ti.';
  }

  String _mensajeVacio(bool esCliente) {
    if (esCliente) {
      return 'Elige un técnico cercano y agenda tu primera visita.';
    }
    return 'Cuando un cliente te agende, aparecerá aquí.';
  }

  String _nombreContraparte(bool esCliente, String? tecnico, String cliente) {
    if (esCliente) {
      return tecnico ?? 'Técnico';
    }
    return cliente;
  }
}

class _CabeceraInicio extends StatelessWidget {
  const _CabeceraInicio({
    required this.usuario,
    required this.subtitulo,
    required this.proximas,
  });

  final Usuario usuario;
  final String subtitulo;
  final List<Cita> proximas;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final margen = Responsivo.margenHorizontal(context);
    IconData iconoRol = Icons.build_rounded;
    if (usuario.esCliente) {
      iconoRol = Icons.person_rounded;
    }
    final hijos = <Widget>[
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hola, ${Formato.primerNombre(usuario.nombre)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitulo,
                  style: const TextStyle(color: Colors.white, fontSize: 14.5),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => context.push('/perfil'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(iconoRol, size: 16, color: Colors.white),
                  const SizedBox(width: 6),
                  Text(
                    usuario.rol.etiqueta,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ];
    if (proximas.isNotEmpty) {
      final cita = proximas.first;
      hijos.add(const SizedBox(height: 16));
      hijos.add(
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(cita.servicio.icono, color: cita.servicio.color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tu próxima cita',
                      style: TextStyle(color: Colors.white, fontSize: 12.5),
                    ),
                    Text(
                      '${cita.servicio.etiqueta} · ${Formato.fechaHora(cita.fechaHora)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Container(
      margin: EdgeInsets.fromLTRB(margen, 12, margen, 4),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [esquema.primary, const Color(0xFF2F6FE4)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: hijos,
      ),
    );
  }
}

class _FilaResumen extends StatelessWidget {
  const _FilaResumen({required this.citas});

  final CitasProveedor citas;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _Metrica(
            valor: citas.contar(EstadoCita.pendiente),
            etiqueta: 'Pendientes',
            icono: EstadoCita.pendiente.icono,
            color: const Color(0xFFD97706),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _Metrica(
            valor: citas.contar(EstadoCita.confirmada),
            etiqueta: 'Confirmadas',
            icono: EstadoCita.confirmada.icono,
            color: const Color(0xFF1E40AF),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _Metrica(
            valor: citas.contar(EstadoCita.completada),
            etiqueta: 'Completadas',
            icono: EstadoCita.completada.icono,
            color: const Color(0xFF059669),
          ),
        ),
      ],
    );
  }
}

class _Metrica extends StatelessWidget {
  const _Metrica({
    required this.valor,
    required this.etiqueta,
    required this.icono,
    required this.color,
  });

  final int valor;
  final String etiqueta;
  final IconData icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icono, size: 19, color: color),
            ),
            const SizedBox(height: 8),
            Text(
              '$valor',
              style: texto.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              etiqueta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: texto.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _FiltroServicios extends StatelessWidget {
  const _FiltroServicios({required this.seleccionado, required this.alCambiar});

  final TipoServicio? seleccionado;
  final ValueChanged<TipoServicio?> alCambiar;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('Todos'),
              selected: seleccionado == null,
              onSelected: (_) => alCambiar(null),
            ),
          ),
          for (final servicio in TipoServicio.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(servicio.icono, size: 18, color: servicio.color),
                label: Text(servicio.etiqueta),
                selected: seleccionado == servicio,
                onSelected: (_) => alCambiar(servicio),
              ),
            ),
        ],
      ),
    );
  }
}

class _AvisoUbicacion extends StatelessWidget {
  const _AvisoUbicacion({required this.esReal, required this.alReintentar});

  final bool esReal;
  final Future<void> Function() alReintentar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final texto = Theme.of(context).textTheme;
    String mensaje = 'Ordenados por distancia desde tu ubicación actual.';
    IconData icono = Icons.my_location_rounded;
    if (!esReal) {
      mensaje = 'Sin GPS: usando el centro de Piura como referencia.';
      icono = Icons.location_searching_rounded;
    }
    return Row(
      children: [
        Icon(icono, size: 18, color: esquema.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            mensaje,
            style: texto.bodySmall?.copyWith(color: esquema.onSurfaceVariant),
          ),
        ),
        TextButton(onPressed: alReintentar, child: const Text('Actualizar')),
      ],
    );
  }
}
