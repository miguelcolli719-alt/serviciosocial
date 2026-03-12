import 'dart:ffi';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _usersCollection = 'users';

  // crear documento de usuario en firestore
  static Future<bool> createUserDocument({
    required String uid,
    required String email,
    required String name,
  }) async {
    try {
      final userData = {
        'uid': uid,
        'email': email,
        'name': name,
        'DisplayName': name,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'isActive': true,
        'profileImageurl': null,
        'phoneNumber': null,
        'dateOfBirth': null,
        'gender': null,
        'addresses': [],
        'preferences': {
          'notifications': true,
          'emailUpdates': true,
          'darkMode': false,
        },
      };
      await _firestore.collection(_usersCollection).doc(uid).set(userData);
      print("Documento creado");
      return true;
    } catch (e) {
      return false;
    }
  }

  // Get
  static Future<Map<String, dynamic>?> getUserDocument(String uid) async {
    try {
      final doc = await _firestore.collection(_usersCollection).doc(uid).get();

      if (doc.exists) {
        return doc.data();
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  //update
  static Future<bool> updateUserDocument({
    required String uid,
    required Map<String, dynamic> data,
  }) async {
    try {
      data['updatedAt'] = FieldValue.serverTimestamp();

      await _firestore.collection(_usersCollection).doc(uid).update(data);

      return true;
    } catch (e) {
      return false;
    }
  }

  //update perfil de usuario
  static Future<bool> updateUserProfile({
    required String uid,
    String? name,
    String? phoneNumber,
    String? dateOfBirth,
    String? gender,
    String? profileImageUrl,
  }) async {
    try {
      final docExists = await userDocumentExists(uid);

      if (!docExists) {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          final createSuccess = await createUserDocument(
            uid: uid,
            email: user.email ?? '',
            name: name ?? user.displayName ?? 'User',
          );

          if (!createSuccess) {
            print('Fallo al crear el documento del usuario');
            return false;
          }
        } else {
          print('No se encontró ningún usuario autenticado');
          return false;
        }
      }
      final Map<String, dynamic> updateData = {
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (name != null) {
        updateData['name'] = name;
        updateData['displayName'] = name;
      }

      if (phoneNumber != null) updateData['phoneNumber'] = phoneNumber;
      if (dateOfBirth != null) updateData['dateOfBirth'] = dateOfBirth;
      if (gender != null) updateData['gender'] = gender;
      if (profileImageUrl != null) {
        updateData['profileImageUrl'] = profileImageUrl;
      }
      await _firestore
          .collection(_usersCollection)
          .doc(uid)
          .set(updateData, SetOptions(merge: true));
      return true;
    } catch (e) {
      print('Error al actualizar el perfil del usuario $e');
      return false;
    }
  }

  // agregar direccion de usuario
  static Future<bool> addUserAdress({
    required String uid,
    required Map<String, dynamic> address,
  }) async {
    try {
      await _firestore.collection(_usersCollection).doc(uid).update({
        'addresses': FieldValue.arrayUnion([address]),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      return false;
    }
  }

  //actualizar preferencias de usuario
  static Future<bool> updateUserPreferences({
    required String uid,
    required Map<String, dynamic> preferences,
  }) async {
    try {
      await _firestore.collection(_usersCollection).doc(uid).update({
        'preferences': preferences,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> deleteUserDocument(String uid) async {
    try {
      await _firestore.collection(_usersCollection).doc(uid).delete();

      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> userDocumentExists(String uid) async {
    try {
      final doc = await _firestore.collection(_usersCollection).doc(uid).get();

      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  static Stream<DocumentSnapshot<Map<String, dynamic>>> getUserStream(
    String uid,
  ) {
    return _firestore.collection(_usersCollection).doc(uid).snapshots();
  }
}
