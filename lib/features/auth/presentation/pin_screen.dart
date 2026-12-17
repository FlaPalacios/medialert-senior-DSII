import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../../../core/providers.dart';
import '../../../core/settings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets.dart';
import '../data/auth_repository.dart';

/// Pantalla 02 (RF03): ingreso con PIN de 4 números en teclado grande; huella opcional.
/// Con [create] sirve para crear el PIN la primera vez.
class PinScreen extends ConsumerStatefulWidget {
  const PinScreen({super.key, this.create = false});
  final bool create;

  @override
  ConsumerState<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends ConsumerState<PinScreen> {
  String _entered = '';
  String? _first;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (!widget.create && ref.read(settingsProvider).biometric) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _biometric());
    }
  }

  Future<void> _biometric() async {
    try {
      final ok = await LocalAuthentication().authenticate(localizedReason: 'Ingrese a MediAlert Senior');
      if (ok) ref.read(unlockedProvider.notifier).unlock();
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo usar la huella. Use su PIN.');
    }
  }

  void _digit(String d) {
    if (_entered.length >= 4) return;
    setState(() {
      _entered += d;
      _error = null;
    });
    if (_entered.length == 4) _complete();
  }

  Future<void> _complete() async {
    final uid = ref.read(uidProvider)!;
    final repo = ref.read(authRepositoryProvider);
    if (widget.create) {
      if (_first == null) {
        setState(() {
          _first = _entered;
          _entered = '';
        });
      } else if (_first == _entered) {
        await repo.savePin(uid, _entered);
        ref.invalidate(storedPinProvider);
        ref.read(unlockedProvider.notifier).unlock();
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          _first = null;
          _entered = '';
          _error = 'Los PIN no son iguales. Empecemos de nuevo.';
        });
      }
      return;
    }
    if (await repo.readPin(uid) == _entered) {
      ref.read(unlockedProvider.notifier).unlock();
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _entered = '';
        _error = 'PIN incorrecto. Intente de nuevo.';
      });
    }
  }

  Future<void> _forgot() async {
    final ok = await confirmAction(
      context,
      title: '¿Olvidó su PIN?',
      message: 'Vuelva a ingresar con su correo y su contraseña. Después podrá crear un PIN nuevo. Sus datos no se borran.',
      confirmLabel: 'Ingresar con correo',
    );
    if (ok) await ref.read(authRepositoryProvider).signOut();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final name = ref.watch(profileProvider).value?.firstName ?? ref.watch(authStateProvider).value?.displayName;
    final biometric = !widget.create && ref.watch(settingsProvider).biometric;
    final title = widget.create
        ? (_first == null ? 'Cree un PIN de 4 números' : 'Escriba el mismo PIN otra vez')
        : 'Ingrese su PIN';

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight - 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      Image.asset('assets/logo.png', height: 64, excludeFromSemantics: true),
                      const SizedBox(height: 8),
                      if (name != null && name.isNotEmpty) Text('Hola, $name', style: t.headlineSmall),
                      const SizedBox(height: 8),
                      Text(title, style: t.titleLarge, textAlign: TextAlign.center),
                      if (widget.create)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('Lo usará cada vez que abra la app.', style: t.bodySmall),
                        ),
                      const SizedBox(height: 20),
                      _Dots(filled: _entered.length),
                      SizedBox(
                        height: 52,
                        child: _error == null
                            ? null
                            : Center(
                                child: Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: AppColors.danger, fontSize: 17, fontWeight: FontWeight.w700),
                                ),
                              ),
                      ),
                    ],
                  ),
                  _Keypad(
                    onDigit: _digit,
                    onDelete: () => setState(() {
                      if (_entered.isNotEmpty) _entered = _entered.substring(0, _entered.length - 1);
                    }),
                    onBiometric: biometric ? _biometric : null,
                  ),
                  if (!widget.create) TextButton(onPressed: _forgot, child: const Text('Olvidé mi PIN')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.filled});
  final int filled;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Semantics(
      label: '$filled de 4 números escritos',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < 4; i++)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 10),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < filled ? primary : Colors.transparent,
                border: Border.all(color: primary, width: 3),
              ),
            ),
        ],
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.onDigit, required this.onDelete, this.onBiometric});
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final VoidCallback? onBiometric;

  @override
  Widget build(BuildContext context) {
    Widget key(Widget child, VoidCallback? onTap, {String? label}) => Padding(
          padding: const EdgeInsets.all(6),
          child: Semantics(
            label: label,
            button: true,
            child: SizedBox(
              height: 72,
              child: onTap == null
                  ? null
                  : OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 72),
                      ),
                      onPressed: onTap,
                      child: child,
                    ),
            ),
          ),
        );
    const digitStyle = TextStyle(fontSize: 32, fontWeight: FontWeight.w800);
    Widget digit(String d) => key(Text(d, style: digitStyle), () => onDigit(d));

    return Column(
      children: [
        for (final row in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9']])
          Row(children: [for (final d in row) Expanded(child: digit(d))]),
        Row(
          children: [
            Expanded(
              child: key(
                const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [Icon(Icons.fingerprint, size: 30), Text('Huella', style: TextStyle(fontSize: 14))],
                ),
                onBiometric,
                label: 'Ingresar con huella',
              ),
            ),
            Expanded(child: digit('0')),
            Expanded(
              child: key(
                const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [Icon(Icons.backspace_outlined, size: 28), Text('Borrar', style: TextStyle(fontSize: 14))],
                ),
                onDelete,
                label: 'Borrar',
              ),
            ),
          ],
        ),
      ],
    );
  }
}
