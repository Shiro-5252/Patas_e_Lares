import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import '../models/weekly_schedule.dart';

/// Erro de autenticação com mensagem já pronta para mostrar ao utilizador.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthRepository {
  AuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFor(e.code));
    }
  }

  /// Cria a conta no Firebase Auth e o documento users/{uid} no Firestore.
  /// Se o documento falhar, apaga a conta para não ficar um utilizador sem perfil.
  Future<void> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String bio = '',
    String address = '',
    WeeklySchedule schedule = const WeeklySchedule(),
  }) async {
    assert(role != UserRole.admin, 'Ninguém se regista como admin');

    final UserCredential cred;
    try {
      cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFor(e.code));
    }

    final user = cred.user!;
    try {
      final profile = AppUser(
        uid: user.uid,
        role: role,
        name: name.trim(),
        email: email.trim(),
        bio: bio.trim(),
        address: address.trim(),
        schedule: schedule,
      );
      await _db.collection('users').doc(user.uid).set(profile.toMap());
    } catch (_) {
      try {
        await user.delete();
      } catch (_) {}
      throw const AuthException(
        'Não foi possível criar o perfil. Tenta novamente.',
      );
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFor(e.code));
    }
  }

  /// Antes de terminar a sessão, apaga o token FCM do utilizador para o
  /// telemóvel deixar de receber as notificações dele.
  Future<void> signOut() async {
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      try {
        await _db
            .collection('users')
            .doc(uid)
            .update({'fcmToken': FieldValue.delete()});
      } catch (_) {
        // Não impede o logout.
      }
    }
    await _auth.signOut();
  }

  String _messageFor(String code) {
    switch (code) {
      case 'invalid-credential':
      case 'user-not-found':
      case 'wrong-password':
        return 'Email ou password incorretos.';
      case 'invalid-email':
        return 'Email inválido.';
      case 'user-disabled':
        return 'Esta conta foi desativada.';
      case 'email-already-in-use':
        return 'Já existe uma conta com este email.';
      case 'weak-password':
        return 'A password é demasiado fraca.';
      case 'too-many-requests':
        return 'Demasiadas tentativas. Tenta novamente mais tarde.';
      case 'network-request-failed':
        return 'Sem ligação à rede. Verifica a internet e tenta novamente.';
      default:
        return 'Ocorreu um erro ($code). Tenta novamente.';
    }
  }
}
