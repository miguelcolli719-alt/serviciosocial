import 'package:firebase_auth/firebase_auth.dart';
import 'package:serviciosocial/services/firestore_service.dart';

class FirebaseAuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static User? get currentUser => _auth.currentUser;

  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  static Future<AuthResult> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      final UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await result.user?.updateDisplayName(name);
      await result.user?.reload();

      if (result.user != null) {
        final firestoreSucess = await FirestoreService.createUserDocument(
          uid: result.user!.uid,
          email: email,
          name: name,
        );
        if (!firestoreSucess) {
          print(
            'Advertencia: no se pudo crear el documento de usuario en Firestore',
          );
        }
      }
      return AuthResult(
        success: true,
        user: result.user,
        message: 'Cuenta creada correctamente',
      );
    } on FirebaseAuthException catch (e) {
      return AuthResult(success: false, message: _getErrorMessage(e.code));
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'ocurrió un error inesperado. Por favor inténtalo de nuevo.',
      );
    }
  }

  static Future<AuthResult> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      return AuthResult(
        success: true,
        user: result.user,
        message: 'Inicio de sesion correctamente',
      );
    } on FirebaseAuthException catch (e) {
      return AuthResult(success: false, message: _getErrorMessage(e.code));
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'ocurrio un error inesperado. Por favor intenta de nuevo',
      );
    }
  }

  static Future<AuthResult> sendPasswordResetEmail({
    required String email,
  }) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return AuthResult(
        success: true,
        message: 'correo y contraseña reestablecido exitosamente',
      );
    } on FirebaseAuthException catch (e) {
      return AuthResult(success: false, message: _getErrorMessage(e.code));
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'ocurrio un error inesperado. Por favor intenta de nuevo',
      );
    }
  }

  static Future<AuthResult> signOut() async {
    try {
      await _auth.signOut();
      return AuthResult(success: true, message: 'sesion cerrado con exito');
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'No se pudo cerrar sesión. Inténtalo de nuevo',
      );
    }
  }

  static bool get isSignedIn => _auth.currentUser != null;

  static String? get userEmail => _auth.currentUser?.email;

  static String? get userDisplayName => _auth.currentUser?.displayName;

  static String? get userId => _auth.currentUser?.uid;

  static String _getErrorMessage(String errorCode) {
    switch (errorCode) {
      case 'usuario-no-encontrado':
        return 'No se encontró ningún usuario con esta dirección de correo electrónico';
      case 'contraseña-incorrecta':
        return 'contraseña incorrecta. por favor intente de nuevo';
      case 'correo-en-uso':
        return 'Ya existe una cuenta con esta dirección de correo electrónico';
      case 'contraseña debil':
        return 'contraseña debil. por favor elija una contraseñas mas fuerte';
      case 'correo-invalida':
        return 'por favor ingresa un correo valido';
      case 'usuario-deshabilitado':
        return 'Esta cuenta ha sido deshabilitada';
      case 'Demasiadas-solicitudes':
        return 'Demasiados intentos fallidos. Inténtalo de nuevo más tarde';
      case 'operación no permitida':
        return 'Las cuentas de correo electrónico/contraseña no están habilitadas.';
      case 'credenciales-invalidas':
        return 'correo o contraseña invalida. por favor checa tus credenciales';
      default:
        return 'Se produjo un error. Inténtalo de nuevo';
    }
  }
}

class AuthResult {
  final bool success;
  final User? user;
  final String message;

  AuthResult({required this.success, this.user, required this.message});
}
