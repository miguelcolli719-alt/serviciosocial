import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:serviciosocial/controllers/home_controller.dart';
import 'package:serviciosocial/controllers/notificacion_controller.dart';
import 'package:serviciosocial/services/firebase_auth_service.dart';
import 'package:serviciosocial/services/firestore_service.dart';

class AuthController extends GetxController {
  final _storage = GetStorage();

  final RxBool _isFirstTime = true.obs;
  final RxBool _isLoggedIn = false.obs;
  final Rx<User?> _user = Rx<User?>(null);
  final RxBool _isLoading = false.obs;
  final Rx<Map<String, dynamic>?> _userDocument = Rx<Map<String, dynamic>?>(
    null,
  );
  String? userPassword;

  bool get isFirstTime => _isFirstTime.value;
  bool get isLoggedIn => _isLoggedIn.value;
  User? get user => _user.value;
  bool get isLoading => _isLoading.value;
  String? get userEmail => _user.value?.email;
  String? get userDisplayName => _user.value?.displayName;
  Map<String, dynamic>? get userDocument => _userDocument.value;
  String? get userName =>
      _userDocument.value?['name'] ?? _user.value?.displayName;
  String? get userPhone => _userDocument.value?['phoneNumber'];
  List<dynamic>? get userAdresses => _userDocument.value?['addressses'];
  Map<String, dynamic>? get userPreferences =>
      _userDocument.value?['preferences'];

  @override
  void onInit() {
    super.onInit();
    _loadInitialState();
    _listenToAuthChanges();
  }

  void _loadInitialState() {
    _isFirstTime.value = _storage.read('isFirstTime') ?? true;
    _user.value = FirebaseAuthService.currentUser;
    _isLoggedIn.value = FirebaseAuthService.isSignedIn;

    if (_user.value != null) {
      _loadUserDocument(_user.value!.uid);
    }
  }

  Future<void> _loadUserDocument(String uid) async {
    try {
      final userDoc = await FirestoreService.getUserDocument(uid);
      _userDocument.value = userDoc;
    } catch (e) {
      print('Error al cargar el documento del usuario: $e');
    }
  }

  void _listenToAuthChanges() {
    FirebaseAuthService.authStateChanges.listen((User? user) {
      _user.value = user;
      _isLoggedIn.value = user != null;

      if (user != null) {
        _loadUserDocument(user.uid);
      } else {
        _userDocument.value = null;
      }
    });
  }

  void setFirstTimeDone() {
    _isFirstTime.value = false;
    _storage.write('isFirstTime', false);
  }

  Future<AuthResult> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    _isLoading.value = true;
    try {
      final result = await FirebaseAuthService.signUpWithEmailAndPassword(
        email: email,
        password: password,
        name: name,
      );

      if (result.success && result.user != null) {
        userPassword = password;
        await FirestoreService.createUserDocument(
          uid: result.user!.uid,
          email: email,
          name: name,
        );
        await Future.delayed(const Duration(milliseconds: 500));
        await _loadUserDocument(result.user!.uid);

        await Get.find<NotificationController>().sincronizarToken();
      }

      return result;
    } finally {
      _isLoading.value = false;
    }
  }

  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    _isLoading.value = true;
    try {
      final result = await FirebaseAuthService.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (result.success && result.user != null) {
        userPassword = password;
        await _loadUserDocument(result.user!.uid);

        await Get.find<NotificationController>().sincronizarToken();
      }

      return result;
    } finally {
      _isLoading.value = false;
    }
  }

  Future<AuthResult> sendPasswordResetEmail({required String email}) async {
    _isLoading.value = true;
    try {
      final result = await FirebaseAuthService.sendPasswordResetEmail(
        email: email,
      );
      return result;
    } finally {
      _isLoading.value = false;
    }
  }

  Future<AuthResult> signOut() async {
    _isLoading.value = true;
    try {
      final result = await FirebaseAuthService.signOut();
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().cancelarStreams();
        Get.delete<HomeController>();
      }
      userPassword = null;
      return result;
    } finally {
      _isLoading.value = false;
    }
  }

  Future<bool> updateUserProfile({
    String? name,
    String? phoneNumber,
    String? dateOfBirth,
    String? gender,
    String? profileImageUrl,
  }) async {
    if (_user.value == null) return false;

    _isLoading.value = true;
    try {
      final success = await FirestoreService.updateUserProfile(
        uid: _user.value!.uid,
        name: name,
        phoneNumber: phoneNumber,
        dateOfBirth: dateOfBirth,
        gender: gender,
        profileImageUrl: profileImageUrl,
      );

      if (success) {
        await _loadUserDocument(_user.value!.uid);
      }
      return success;
    } finally {
      _isLoading.value = false;
    }
  }

  Future<bool> addUserAddress(Map<String, dynamic> address) async {
    if (_user.value == null) return false;

    _isLoading.value = true;

    try {
      final success = await FirestoreService.addUserAdress(
        uid: _user.value!.uid,
        address: address,
      );

      if (success) {
        await _loadUserDocument(_user.value!.uid);
      }

      return success;
    } finally {
      _isLoading.value = false;
    }
  }

  Future<bool> updateUserPreferences(Map<String, dynamic> preferences) async {
    if (_user.value == null) return false;

    _isLoading.value = true;

    try {
      final success = await FirestoreService.updateUserPreferences(
        uid: _user.value!.uid,
        preferences: preferences,
      );

      if (success) {
        await _loadUserDocument(_user.value!.uid);
      }

      return success;
    } finally {
      _isLoading.value = false;
    }
  }
}
