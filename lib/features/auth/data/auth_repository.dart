import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/providers.dart';
import '../domain/user_profile.dart';

const _secure = FlutterSecureStorage();
final _auth = FirebaseAuth.instance;

class AuthRepository {
  /// RF01 + RF02: crea la cuenta y guarda el perfil con la fecha de consentimiento.
  Future<void> register({
    required String email,
    required String password,
    required UserProfile profile,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    await cred.user!.updateDisplayName(profile.name);
    fireAndForget(userDoc(cred.user!.uid).set(profile.toMap()));
  }

  Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> resetPassword(String email) => _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _auth.signOut();

  void saveProfile(String uid, UserProfile p) => fireAndForget(userDoc(uid).set(p.toMap(), SetOptions(merge: true)));

  /// RF24: autorización (revocable) para avisar al cuidador.
  void setCaregiverAuthorized(String uid, bool value) =>
      fireAndForget(userDoc(uid).set({'caregiverAuthorized': value}, SetOptions(merge: true)));

  // RF03: el PIN se guarda cifrado solo en este teléfono (Android Keystore).
  Future<String?> readPin(String uid) => _secure.read(key: 'pin_$uid');
  Future<void> savePin(String uid, String pin) => _secure.write(key: 'pin_$uid', value: pin);

  /// RF27: borra la cuenta y toda su información. Necesita internet y la contraseña.
  Future<void> deleteAccount(String password) async {
    final user = _auth.currentUser!;
    await user.reauthenticateWithCredential(EmailAuthProvider.credential(email: user.email!, password: password));
    final doc = userDoc(user.uid);
    for (final name in ['appointments', 'medications', 'doses']) {
      final docs = (await doc.collection(name).get()).docs;
      for (var i = 0; i < docs.length; i += 400) {
        final batch = FirebaseFirestore.instance.batch();
        for (final d in docs.skip(i).take(400)) {
          batch.delete(d.reference);
        }
        await batch.commit();
      }
    }
    await doc.delete();
    await _secure.deleteAll();
    await user.delete();
  }
}

final authRepositoryProvider = Provider((ref) => AuthRepository());

final profileProvider = StreamProvider<UserProfile?>((ref) {
  final uid = ref.watch(uidProvider);
  if (uid == null) return Stream.value(null);
  return userDoc(uid).snapshots().map((d) => d.exists ? UserProfile.fromMap(d.data()!) : null);
});

final storedPinProvider = FutureProvider<String?>((ref) async {
  final uid = ref.watch(uidProvider);
  return uid == null ? null : ref.read(authRepositoryProvider).readPin(uid);
});

/// La app queda bloqueada con PIN cada vez que se abre.
class UnlockNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(uidProvider); // al cambiar de usuario vuelve a bloquear
    return false;
  }

  void unlock() => state = true;
}

final unlockedProvider = NotifierProvider<UnlockNotifier, bool>(UnlockNotifier.new);

/// Mensajes de error de Firebase en lenguaje sencillo (RNF07).
String authErrorMessage(Object e) {
  debugPrint('Error de autenticación: $e');
  final code = e is FirebaseAuthException ? e.code : '';
  return switch (code) {
    'email-already-in-use' => 'Ese correo ya tiene una cuenta. Use "Ya tengo cuenta".',
    'invalid-email' => 'El correo no es válido. Revise que tenga @ y un punto.',
    'weak-password' => 'La contraseña es muy corta. Use al menos 6 letras o números.',
    'invalid-credential' || 'wrong-password' || 'user-not-found' => 'El correo o la contraseña no son correctos.',
    'network-request-failed' => 'No hay conexión a internet. Conéctese e intente de nuevo.',
    'too-many-requests' => 'Demasiados intentos. Espere unos minutos e intente de nuevo.',
    'requires-recent-login' => 'Por seguridad, vuelva a escribir su contraseña.',
    _ => 'Ocurrió un problema. Intente de nuevo.',
  };
}
