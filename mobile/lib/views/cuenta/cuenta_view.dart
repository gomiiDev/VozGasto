import 'package:material_ui/material_ui.dart';

import '../../controllers/sesion_controller.dart';
import '../../models/usuario.dart';
import '../tema/app_tema.dart';
import 'formulario_contrasena.dart';
import 'formulario_perfil.dart';

/// Perfil, seguridad y cierre de sesión de la cuenta autenticada.
class CuentaView extends StatefulWidget {
  const CuentaView({super.key, required this.sesion});

  final SesionController sesion;

  @override
  State<CuentaView> createState() => _CuentaViewState();
}

class _CuentaViewState extends State<CuentaView> {
  bool _saliendo = false;

  Future<void> _cerrarSesion() async {
    final confirmada = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        icon: const Icon(Icons.logout),
        title: const Text('¿Cerrar sesión?'),
        content: const Text(
          'Tendrás que ingresar de nuevo para ver tus categorías.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(contexto, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
            onPressed: () => Navigator.pop(contexto, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmada != true || !mounted) return;
    setState(() => _saliendo = true);
    // Nunca falla: si no hay conexión, la sesión igual se borra del teléfono.
    await widget.sesion.cerrarSesion();
  }

  @override
  Widget build(BuildContext context) {
    final usuario = widget.sesion.usuario;
    if (usuario == null) return const SizedBox.shrink();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        _Encabezado(usuario: usuario),
        const SizedBox(height: 20),
        _Seccion(
          icono: Icons.badge_outlined,
          titulo: 'Datos personales',
          child: FormularioPerfil(sesion: widget.sesion),
        ),
        const SizedBox(height: 16),
        _Seccion(
          icono: Icons.shield_outlined,
          titulo: 'Seguridad',
          child: FormularioContrasena(sesion: widget.sesion),
        ),
        const SizedBox(height: 16),
        const _Seccion(
          icono: Icons.privacy_tip_outlined,
          titulo: 'Privacidad',
          child: Text(
            'Tus categorías son privadas: ninguna otra cuenta puede verlas ni '
            'modificarlas. Las 8 categorías predefinidas son comunes y están protegidas.',
            style: TextStyle(color: AppColores.tintaSuave),
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColores.error,
            side: const BorderSide(color: AppColores.error),
          ),
          onPressed: _saliendo ? null : _cerrarSesion,
          icon: const Icon(Icons.logout),
          label: Text(_saliendo ? 'Cerrando sesión…' : 'Cerrar sesión'),
        ),
      ],
    );
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.usuario});

  final Usuario usuario;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColores.tinta,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        CircleAvatar(
          radius: 30,
          backgroundColor: AppColores.menta,
          child: Text(
            usuario.iniciales,
            style: const TextStyle(
              color: AppColores.tinta,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                usuario.nombre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 19,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                usuario.correo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColores.textoSobreTinta),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Cuenta personal',
                  style: TextStyle(color: AppColores.menta, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Seccion extends StatelessWidget {
  const _Seccion({
    required this.icono,
    required this.titulo,
    required this.child,
  });

  final IconData icono;
  final String titulo;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icono, color: AppColores.acento),
              const SizedBox(width: 10),
              Text(
                titulo,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  color: AppColores.tinta,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    ),
  );
}
