import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'local_storage_service.dart';

class AuthService {
  /// Cumplimiento de directriz Apple App Store (Guideline 5.1.1(v)):
  /// Permite al usuario eliminar su cuenta y restablecer sus datos locales de forma permanente.
  Future<void> eliminarCuenta({String? password}) async {
    // 1. Borrar datos locales garantizados
    await LocalStorageService.instance.restablecerDatos();

    // 2. Si existe un usuario autenticado en Firebase Auth, eliminar sus datos remotos y su cuenta
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        if (password != null && user.email != null) {
          final cred = EmailAuthProvider.credential(
            email: user.email!,
            password: password,
          );
          await user.reauthenticateWithCredential(cred);
        }

        // Borrar datos en backend (Firestore)
        try {
          final firestore = FirebaseFirestore.instance;
          final ciclosSnap = await firestore
              .collection('usuarios')
              .doc(user.uid)
              .collection('ciclos')
              .get();
          for (final doc in ciclosSnap.docs) {
            await doc.reference.delete();
          }
          await firestore.collection('usuarios').doc(user.uid).delete();
        } catch (_) {
          // Ignorar errores de red si opera offline
        }

        // Eliminar usuario en Firebase Authentication
        await user.delete();
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        rethrow;
      }
    } catch (_) {
      // Si Firebase no está configurado o no hay sesión remota activa
    }
  }
}
