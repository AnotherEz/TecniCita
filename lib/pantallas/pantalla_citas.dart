import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../modelos/cita.dart';
import '../modelos/tipos.dart';
import '../nucleo/responsivo.dart';
import '../proveedores/citas_proveedor.dart';
import '../proveedores/sesion_proveedor.dart';
import '../proveedores/tecnicos_proveedor.dart';
import '../widgets/aparicion_escalonada.dart';
import '../widgets/estado_vacio.dart';
import '../widgets/presionable.dart';
import '../widgets/tarjeta_cita.dart';

enum _AccionCita { ver, editar, eliminar }

class PantallaCitas extends StatefulWidget {
  const PantallaCitas({super.key});

  @override
  State<PantallaCitas> createState() => _PantallaCitasState();
}

class _PantallaCitasState extends State<PantallaCitas> {
  bool _mostrarCalendario = false;
  DateTime _diaEnfocado = DateTime.now();

  Future<void> _confirmarEliminar(Cita cita) async {
    final citas = context.read<CitasProveedor>();
    final mensajero = ScaffoldMessenger.of(context);
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('¿Eliminar esta cita?'),
        content: const Text(
          'Se borrará de este dispositivo y no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(contexto, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(contexto).colorScheme.error,
              foregroundColor: Theme.of(contexto).colorScheme.onError,
              minimumSize: const Size(48, 44),
            ),
            onPressed: () => Navigator.pop(contexto, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmado != true) {
      return;
    }
    await citas.eliminar(cita.id!);
    mensajero.showSnackBar(const SnackBar(content: Text('Cita eliminada')));
  }

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<SesionProveedor>().usuario;
    if (usuario == null) {
      return const SizedBox.shrink();
    }
    final citas = context.watch<CitasProveedor>();
    final tecnicos = context.watch<TecnicosProveedor>();
    final esquema = Theme.of(context).colorScheme;
    final margen = Responsivo.margenHorizontal(context);
    final visibles = citas.visibles;

    return Scaffold(
      appBar: AppBar(
        title: Text(_titulo(usuario.esCliente)),
        actions: [
          IconButton(
            tooltip: 'Calendario',
            isSelected: _mostrarCalendario,
            icon: const Icon(Icons.calendar_month_outlined),
            selectedIcon: const Icon(Icons.calendar_month_rounded),
            onPressed: () {
              setState(() => _mostrarCalendario = !_mostrarCalendario);
              if (!_mostrarCalendario) {
                citas.seleccionarDia(null);
              }
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ContenidoCentrado(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(margen, 4, margen, 8),
              child: TextField(
                onChanged: citas.buscar,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Buscar por servicio, dirección o detalle',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: _calendario(citas, margen, esquema),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: margen),
                children: [
                  _chipFiltro(citas, null, 'Todas'),
                  for (final estado in EstadoCita.values)
                    _chipFiltro(citas, estado, estado.etiqueta),
                ],
              ),
            ),
            Expanded(
              child: _contenido(
                context,
                citas,
                tecnicos,
                visibles,
                usuario.esCliente,
                margen,
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: _botonNueva(context, usuario.esCliente),
    );
  }

  Widget _contenido(
    BuildContext context,
    CitasProveedor citas,
    TecnicosProveedor tecnicos,
    List<Cita> visibles,
    bool esCliente,
    double margen,
  ) {
    if (citas.cargando && citas.todas.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (citas.error != null) {
      return EstadoVacio(
        icono: Icons.error_outline_rounded,
        titulo: 'Algo salió mal',
        mensaje: citas.error!,
        accion: OutlinedButton(
          onPressed: citas.cargar,
          child: const Text('Reintentar'),
        ),
      );
    }
    if (visibles.isEmpty) {
      return EstadoVacio(
        icono: Icons.event_busy_rounded,
        titulo: 'No hay citas aquí',
        mensaje: _mensajeVacio(citas, esCliente),
      );
    }
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(margen, 8, margen, 120),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 480,
        mainAxisExtent: 176,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
      ),
      itemCount: visibles.length,
      itemBuilder: (context, indice) {
        final cita = visibles[indice];
        final tecnico = tecnicos.buscarPorId(cita.tecnicoId);
        String contraparte = cita.clienteNombre;
        if (esCliente) {
          contraparte = tecnico?.nombre ?? 'Técnico';
        }
        return AparicionEscalonada(
          key: ValueKey('cita_${cita.id}'),
          indice: indice,
          child: TarjetaCita(
            cita: cita,
            nombreTecnico: contraparte,
            alTocar: () => context.push('/citas/${cita.id}'),
            menu: _menu(cita, esCliente),
          ),
        );
      },
    );
  }

  Widget? _menu(Cita cita, bool esCliente) {
    if (!esCliente) {
      return null;
    }
    return PopupMenuButton<_AccionCita>(
      tooltip: 'Más opciones',
      onSelected: (accion) {
        switch (accion) {
          case _AccionCita.ver:
            context.push('/citas/${cita.id}');
          case _AccionCita.editar:
            context.push('/citas/${cita.id}/editar');
          case _AccionCita.eliminar:
            _confirmarEliminar(cita);
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(value: _AccionCita.ver, child: Text('Ver detalle')),
        if (cita.estado == EstadoCita.pendiente)
          const PopupMenuItem(value: _AccionCita.editar, child: Text('Editar')),
        const PopupMenuItem(
          value: _AccionCita.eliminar,
          child: Text('Eliminar'),
        ),
      ],
    );
  }

  Widget _calendario(CitasProveedor citas, double margen, ColorScheme esquema) {
    if (!_mostrarCalendario) {
      return const SizedBox(width: double.infinity);
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(margen, 0, margen, 8),
      child: Card(
        child: TableCalendar<int>(
          locale: 'es',
          firstDay: DateTime.now().subtract(const Duration(days: 365)),
          lastDay: DateTime.now().add(const Duration(days: 365 * 2)),
          focusedDay: _diaEnfocado,
          calendarFormat: CalendarFormat.week,
          availableCalendarFormats: const {
            CalendarFormat.week: 'Semana',
            CalendarFormat.month: 'Mes',
          },
          startingDayOfWeek: StartingDayOfWeek.monday,
          selectedDayPredicate: (dia) {
            final elegido = citas.diaSeleccionado;
            return elegido != null && isSameDay(elegido, dia);
          },
          eventLoader: (dia) {
            if (citas.tieneMarca(dia)) {
              return [1];
            }
            return [];
          },
          onDaySelected: (elegido, enfocado) {
            final actual = citas.diaSeleccionado;
            setState(() => _diaEnfocado = enfocado);
            if (actual != null && isSameDay(actual, elegido)) {
              citas.seleccionarDia(null);
            } else {
              citas.seleccionarDia(elegido);
            }
          },
          onPageChanged: (enfocado) => _diaEnfocado = enfocado,
          calendarStyle: CalendarStyle(
            selectedDecoration: BoxDecoration(
              color: esquema.primary,
              shape: BoxShape.circle,
            ),
            todayDecoration: BoxDecoration(
              color: esquema.primary.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            todayTextStyle: TextStyle(
              color: esquema.primary,
              fontWeight: FontWeight.w700,
            ),
            markerDecoration: BoxDecoration(
              color: esquema.tertiary,
              shape: BoxShape.circle,
            ),
          ),
          headerStyle: const HeaderStyle(
            titleCentered: true,
            formatButtonVisible: false,
          ),
        ),
      ),
    );
  }

  Widget _chipFiltro(
    CitasProveedor citas,
    EstadoCita? estado,
    String etiqueta,
  ) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(etiqueta),
        selected: citas.filtroEstado == estado,
        onSelected: (_) => citas.filtrarPorEstado(estado),
      ),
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
        label: const Text('Nueva cita'),
      ),
    );
  }

  String _titulo(bool esCliente) {
    if (esCliente) {
      return 'Mis citas';
    }
    return 'Citas asignadas';
  }

  String _mensajeVacio(CitasProveedor citas, bool esCliente) {
    final hayFiltros =
        citas.filtroEstado != null || citas.diaSeleccionado != null;
    if (hayFiltros) {
      return 'Prueba quitando filtros o eligiendo otro día.';
    }
    if (esCliente) {
      return 'Toca "Nueva cita" para agendar tu primera visita.';
    }
    return 'Aún no tienes citas asignadas.';
  }
}
