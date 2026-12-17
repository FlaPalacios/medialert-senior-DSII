import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authStateProvider = StreamProvider<User?>((ref) => FirebaseAuth.instance.authStateChanges());

final uidProvider = Provider<String?>((ref) => ref.watch(authStateProvider).value?.uid);

/// Reloj que avanza cada 20 s para que los estados (pendiente, omitida) y las alarmas se actualicen solos.
final nowProvider = StreamProvider<DateTime>(
  (ref) => Stream.periodic(const Duration(seconds: 20), (_) => DateTime.now()),
);

DateTime readNow(Ref ref) => ref.watch(nowProvider).value ?? DateTime.now();

DocumentReference<Map<String, dynamic>> userDoc(String uid) =>
    FirebaseFirestore.instance.collection('users').doc(uid);

/// RF26: Firestore guarda primero en el teléfono y sincroniza al volver la conexión.
/// Las escrituras no se esperan: sin internet el Future no termina hasta sincronizar.
void fireAndForget(Future<void> write) {
  unawaited(write.catchError((Object e) => debugPrint('Error al guardar en Firestore: $e')));
}
