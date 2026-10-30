class Equipo {
  static const String curso = 'Tecnología y Desarrollo Móvil';
  static const String universidad = 'Universidad Nacional de Piura';
  static const String escuela = 'Ingeniería Informática';

  static const List<String> integrantes = [
    'Fernandez Flores Edinson Eduardo',
    'Suyon Ramos Nancy Yanet',
    'Madrid Guerrero Marco Javier',
    'Castillo Garcia Eduardo Francisco',
  ];

  static String iniciales(String nombreCompleto) {
    final partes = nombreCompleto.trim().split(' ');
    String nombre = partes.last;
    if (partes.length > 2) {
      nombre = partes[2];
    }
    return '${nombre.substring(0, 1)}${partes.first.substring(0, 1)}';
  }
}
