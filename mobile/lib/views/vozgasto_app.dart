import 'package:material_ui/material_ui.dart';

import '../controllers/app_controller.dart';
import '../models/categoria.dart';
import '../services/api_client.dart';

const ink = Color(0xFF152D3B);
const accent = Color(0xFF087F6A);

class VozGastoApp extends StatefulWidget {
  final AppController? controller;
  final bool initialize;
  const VozGastoApp({super.key, this.controller, this.initialize = true});
  @override
  State<VozGastoApp> createState() => _VozGastoAppState();
}

class _VozGastoAppState extends State<VozGastoApp> {
  late final AppController controller =
      widget.controller ?? AppController(ApiClient());
  @override
  void initState() {
    super.initState();
    if (widget.initialize) controller.initialize();
  }

  @override
  void dispose() {
    if (widget.controller == null) controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => MaterialApp(
      title: 'Voz Gasto',
      debugShowCheckedModeBanner: false,
      locale: const Locale('es', 'EC'),
      supportedLocales: const [Locale('es', 'EC')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: accent),
        scaffoldBackgroundColor: const Color(0xFFF4F7FA),
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
      home: controller.starting
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : controller.restoreFailed
          ? Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.wifi_off_rounded, size: 48),
                      const SizedBox(height: 16),
                      Text(controller.error ?? 'Sin conexión'),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: controller.initialize,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : controller.usuario == null
          ? LoginView(controller: controller)
          : CategoriasView(controller: controller),
    ),
  );
}

class LoginView extends StatefulWidget {
  final AppController controller;
  const LoginView({super.key, required this.controller});
  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final form = GlobalKey<FormState>();
  final nombre = TextEditingController();
  final correo = TextEditingController();
  final password = TextEditingController();
  final confirmacion = TextEditingController();
  bool registro = false, busy = false, visible = false;
  String? error;
  @override
  void dispose() {
    nombre.dispose();
    correo.dispose();
    password.dispose();
    confirmacion.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.controller.authenticate(
        correo.text,
        password.text,
        nombre: registro ? nombre.text : null,
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted)
        setState(
          () => error = 'No pudimos completar el ingreso. Inténtalo de nuevo.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: ink,
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.graphic_eq_rounded,
                  color: Color(0xFF7EE0B9),
                  size: 52,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Voz Gasto',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Text(
                  'Tu dinero, mejor organizado.',
                  style: TextStyle(color: Color(0xFFBDD5D8), fontSize: 17),
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F7FA),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Form(
                    key: form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          registro ? 'Crea tu cuenta' : 'Bienvenido de nuevo',
                          style: const TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          registro
                              ? 'Un espacio personal para organizar tus categorías.'
                              : 'Ingresa a tu espacio personal.',
                        ),
                        const SizedBox(height: 24),
                        if (registro) ...[
                          TextFormField(
                            controller: nombre,
                            textCapitalization: TextCapitalization.words,
                            maxLength: 80,
                            decoration: const InputDecoration(
                              labelText: 'Nombre',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: (v) => (v?.trim().length ?? 0) < 2
                                ? 'Escribe al menos 2 caracteres.'
                                : null,
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextFormField(
                          controller: correo,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          autocorrect: false,
                          decoration: const InputDecoration(
                            labelText: 'Correo electrónico',
                            prefixIcon: Icon(Icons.alternate_email),
                          ),
                          validator: (v) =>
                              RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                  .hasMatch(v?.trim() ?? '')
                              ? null
                              : 'Escribe un correo válido.',
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: password,
                          obscureText: !visible,
                          maxLength: 128,
                          autofillHints: [
                            registro
                                ? AutofillHints.newPassword
                                : AutofillHints.password,
                          ],
                          decoration: InputDecoration(
                            labelText: 'Contraseña',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: visible
                                  ? 'Ocultar contraseña'
                                  : 'Mostrar contraseña',
                              onPressed: () =>
                                  setState(() => visible = !visible),
                              icon: Icon(
                                visible
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),
                          validator: (v) =>
                              (v?.length ?? 0) < (registro ? 8 : 1)
                              ? (registro
                                    ? 'Usa al menos 8 caracteres.'
                                    : 'Escribe tu contraseña.')
                              : null,
                          onFieldSubmitted: (_) {
                            if (!registro && !busy) submit();
                          },
                        ),
                        if (registro) ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: confirmacion,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Confirmar contraseña',
                            ),
                            validator: (v) => v != password.text
                                ? 'Las contraseñas no coinciden.'
                                : null,
                          ),
                        ],
                        if (error != null) ...[
                          const SizedBox(height: 12),
                          ErrorNotice(error!),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: busy ? null : submit,
                          child: busy
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  registro ? 'Crear cuenta' : 'Iniciar sesión',
                                ),
                        ),
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => setState(() {
                                  registro = !registro;
                                  error = null;
                                  form.currentState?.reset();
                                }),
                          child: Text(
                            registro
                                ? 'Ya tengo cuenta · Ingresar'
                                : '¿Primera vez? Crea tu cuenta',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Row(
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 18,
                      color: Color(0xFFBDD5D8),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Tus categorías son privadas y solo tú puedes gestionarlas.',
                        style: TextStyle(
                          color: Color(0xFFBDD5D8),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class CategoriasView extends StatefulWidget {
  final AppController controller;
  const CategoriasView({super.key, required this.controller});
  @override
  State<CategoriasView> createState() => _CategoriasViewState();
}

class _CategoriasViewState extends State<CategoriasView> {
  String filter = 'Todas', query = '';
  bool accountBusy = false;
  AppController get controller => widget.controller;
  void message(String text) {
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> edit([Categoria? categoria]) async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => EditDialog(controller: controller, categoria: categoria),
    );
    if (value != null) message(value);
  }

  Future<void> remove(Categoria categoria) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Dar de baja esta categoría?'),
        content: Text(
          '“${categoria.nombre}” pasará a Eliminadas. Su registro se conservará.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Dar de baja'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await controller.remove(categoria.id);
      message('Categoría dada de baja.');
    } on ApiException catch (e) {
      message(e.message);
    }
  }

  Future<void> account() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AccountSheet(controller: controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = controller.categorias
        .where(
          (c) =>
              (filter == 'Eliminadas' ? !c.activa : c.activa) &&
              (filter != 'Mías' || !c.predefinida) &&
              (filter != 'Predefinidas' || c.predefinida) &&
              c.nombre.toLowerCase().contains(query.toLowerCase()),
        )
        .toList();
    final propias = controller.categorias
        .where((c) => c.activa && !c.predefinida)
        .length;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Voz Gasto',
          style: TextStyle(fontWeight: FontWeight.w800, color: ink),
        ),
        backgroundColor: const Color(0xFFF4F7FA),
        actions: [
          IconButton(
            tooltip: 'Mi cuenta',
            onPressed: account,
            icon: const Icon(Icons.account_circle_outlined),
          ),
          const SizedBox(width: 12),
        ],
      ),
      floatingActionButton: controller.puede('categorias:escribir')
          ? FloatingActionButton.extended(
              onPressed: () => edit(),
              backgroundColor: accent,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Nueva categoría'),
            )
          : null,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: RefreshIndicator(
            onRefresh: controller.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
              children: [
                Text(
                  'Hola, ${controller.usuario?['nombre'] ?? ''}',
                  style: const TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Mis categorías',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text('Organiza a tu manera. Mantén todo en su lugar.'),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: ink,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.folder_special_outlined,
                        color: Color(0xFF7EE0B9),
                        size: 36,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$propias categorías personales activas',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Más las 8 categorías base de Voz Gasto',
                              style: TextStyle(color: Color(0xFFBDD5D8)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Buscar una categoría',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) => setState(() => query = value),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final item in [
                        'Todas',
                        'Mías',
                        'Predefinidas',
                        'Eliminadas',
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(item),
                            selected: filter == item,
                            onSelected: (_) => setState(() => filter = item),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (controller.loading) const LinearProgressIndicator(),
                if (controller.error != null) ...[
                  ErrorNotice(controller.error!),
                  TextButton.icon(
                    onPressed: controller.load,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                ],
                if (!controller.loading &&
                    categories.isEmpty &&
                    controller.error == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.folder_open_rounded,
                          size: 54,
                          color: accent,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          query.isNotEmpty
                              ? 'No encontramos esa categoría.'
                              : 'Aún no hay categorías en esta vista.',
                        ),
                        if (filter == 'Mías')
                          const Text('Crea la primera con “Nueva categoría”.'),
                      ],
                    ),
                  ),
                for (final category in categories)
                  Card(
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    color: Colors.white,
                    elevation: 0,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: category.activa
                            ? const Color(0xFFE3F4ED)
                            : const Color(0xFFEDF0F4),
                        child: Icon(
                          category.predefinida
                              ? Icons.lock_outline
                              : category.activa
                              ? Icons.label_outline
                              : Icons.archive_outlined,
                          color: category.activa ? accent : Colors.blueGrey,
                        ),
                      ),
                      title: Text(
                        category.nombre,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        !category.activa
                            ? 'Eliminada · registro conservado'
                            : category.predefinida
                            ? 'Predefinida · protegida'
                            : 'Personal · solo tuya',
                      ),
                      trailing:
                          category.editable &&
                              controller.puede('categorias:escribir')
                          ? PopupMenuButton<String>(
                              tooltip: 'Opciones de ${category.nombre}',
                              onSelected: (value) => value == 'edit'
                                  ? edit(category)
                                  : remove(category),
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Cambiar nombre'),
                                ),
                                const PopupMenuItem(
                                  value: 'remove',
                                  child: Text('Dar de baja'),
                                ),
                              ],
                            )
                          : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ErrorNotice extends StatelessWidget {
  final String text;
  const ErrorNotice(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEDEB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: const TextStyle(color: Color(0xFF9D2828))),
    ),
  );
}

class EditDialog extends StatefulWidget {
  final AppController controller;
  final Categoria? categoria;
  const EditDialog({super.key, required this.controller, this.categoria});
  @override
  State<EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<EditDialog> {
  final form = GlobalKey<FormState>();
  late final value = TextEditingController(
    text: widget.categoria?.nombre ?? '',
  );
  bool busy = false;
  String? error;
  @override
  void dispose() {
    value.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.controller.save(value.text, id: widget.categoria?.id);
      if (mounted)
        Navigator.pop(
          context,
          widget.categoria == null
              ? 'Categoría creada.'
              : 'Nombre actualizado.',
        );
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: Text(
        widget.categoria == null ? 'Nueva categoría' : 'Cambiar nombre',
      ),
      content: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: value,
              autofocus: true,
              maxLength: 40,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                helperText: 'De 2 a 40 caracteres. Letras y espacios.',
              ),
              validator: (v) => (v?.trim().length ?? 0) < 2
                  ? 'Escribe al menos 2 caracteres.'
                  : !RegExp(
                      r'^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+(?: [A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$',
                    ).hasMatch(v!.trim())
                  ? 'Usa letras y un espacio entre palabras.'
                  : null,
              onFieldSubmitted: (_) {
                if (!busy) save();
              },
            ),
            if (error != null) ErrorNotice(error!),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: busy ? null : save,
          child: Text(busy ? 'Guardando…' : 'Guardar'),
        ),
      ],
    ),
  );
}

class AccountSheet extends StatefulWidget {
  final AppController controller;
  const AccountSheet({super.key, required this.controller});
  @override
  State<AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<AccountSheet> {
  late final nombre = TextEditingController(
    text: widget.controller.usuario?['nombre'] as String?,
  );
  final actual = TextEditingController(), nueva = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    nombre.dispose();
    actual.dispose();
    nueva.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action, {bool close = false}) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
      if (mounted) {
        if (close) {
          Navigator.pop(context);
        } else {
          setState(() => error = 'Nombre actualizado.');
        }
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Mi cuenta',
            style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(widget.controller.usuario?['correo'] as String? ?? ''),
          const SizedBox(height: 6),
          const Text('Usuario registrado · acceso exclusivo a tus categorías'),
          const SizedBox(height: 20),
          TextField(
            controller: nombre,
            maxLength: 80,
            decoration: const InputDecoration(labelText: 'Nombre'),
          ),
          OutlinedButton(
            onPressed: busy
                ? null
                : () {
                    if (nombre.text.trim().length < 2) {
                      setState(
                        () =>
                            error = 'El nombre necesita al menos 2 caracteres.',
                      );
                      return;
                    }
                    run(() => widget.controller.updateName(nombre.text));
                  },
            child: const Text('Guardar nombre'),
          ),
          const Divider(height: 32),
          const Text(
            'Cambiar contraseña',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: actual,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Contraseña actual'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: nueva,
            obscureText: true,
            maxLength: 128,
            decoration: const InputDecoration(
              labelText: 'Nueva contraseña',
              helperText:
                  'Mínimo 8 caracteres. Se cerrarán todas tus sesiones.',
            ),
          ),
          OutlinedButton(
            onPressed: busy
                ? null
                : () {
                    if (actual.text.isEmpty || nueva.text.length < 8) {
                      setState(
                        () => error = 'Completa la contraseña actual y una nueva de al menos 8 caracteres.',
                      );
                      return;
                    }
                    run(
                      () => widget.controller.changePassword(
                        actual.text,
                        nueva.text,
                      ),
                      close: true,
                    );
                  },
            child: const Text('Cambiar contraseña'),
          ),
          if (error != null) ErrorNotice(error!),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: busy
                ? null
                : () => run(widget.controller.logout, close: true),
            icon: const Icon(Icons.logout),
            label: Text(busy ? 'Procesando…' : 'Cerrar sesión'),
          ),
        ],
      ),
    ),
  );
}
