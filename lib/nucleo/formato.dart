import 'package:intl/intl.dart';

class Formato {
  static String fechaHora(DateTime fecha) {
    return DateFormat("EEE d MMM, HH:mm", 'es').format(fecha);
  }

  static String fechaLarga(DateTime fecha) {
    return DateFormat("EEEE d 'de' MMMM, yyyy", 'es').format(fecha);
  }

  static String hora(DateTime fecha) {
    return DateFormat('HH:mm', 'es').format(fecha);
  }

  static String primerNombre(String nombre) {
    final partes = nombre.trim().split(' ');
    return partes.first;
  }
}
