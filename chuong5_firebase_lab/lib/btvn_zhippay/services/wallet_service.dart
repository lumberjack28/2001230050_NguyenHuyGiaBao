import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../../storage_helper.dart';
import '../models/wallet_models.dart';

class WalletService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  FirebaseStorage get _storage => getAppStorage();

  User? get currentUser => _auth.currentUser;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _txCol(String uid) =>
      _userDoc(uid).collection('transactions');

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
    if (cred.user != null) {
      await ensureProfileExists(cred.user!);
    }
  }

  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
    String phone = '',
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
    final user = cred.user;
    if (user != null) {
      await user.updateDisplayName(fullName.trim());
      await _userDoc(user.uid).set({
        'fullName': fullName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'balance': 2108.22,
        'points': 6250,
        'avatarUrl': '',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> forgotPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> ensureProfileExists(User user) async {
    final snap = await _userDoc(user.uid).get();
    if (!snap.exists) {
      await _userDoc(user.uid).set({
        'fullName': user.displayName?.isNotEmpty == true
            ? user.displayName!
            : (user.email?.split('@').first ?? 'Zhippay User'),
        'email': user.email ?? '',
        'phone': '',
        'balance': 2108.22,
        'points': 6250,
        'avatarUrl': user.photoURL ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Stream<WalletProfile> watchProfile(String uid) {
    return _userDoc(uid).snapshots().map(WalletProfile.fromFirestore);
  }

  Stream<List<WalletTransaction>> watchTransactions(String uid) {
    return _txCol(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(WalletTransaction.fromFirestore).toList());
  }

  Future<void> updateProfile({
    required String uid,
    required String fullName,
    required String phone,
    String? avatarUrl,
  }) async {
    final Map<String, dynamic> updates = {
      'fullName': fullName.trim(),
      'phone': phone.trim(),
    };
    if (avatarUrl != null) {
      updates['avatarUrl'] = avatarUrl;
    }
    await _userDoc(uid).set(updates, SetOptions(merge: true));
    await _auth.currentUser?.updateDisplayName(fullName.trim());
  }

  Future<String> uploadAvatar(String uid, XFile file) async {
    final ref = _storage.ref().child(
      'avatars/$uid-${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    if (kIsWeb) {
      final bytes = await file.readAsBytes();
      await ref.putData(bytes);
    } else {
      await ref.putFile(File(file.path));
    }
    return ref.getDownloadURL();
  }

  /// Thực hiện giao dịch Nạp tiền (topUp), Rút tiền (withdraw), Chuyển khoản (transfer)
  Future<void> performTransaction({
    required String uid,
    required TransactionType type,
    required double amount,
    required String title,
    required String subtitle,
    String? recipientName,
  }) async {
    if (amount <= 0) {
      throw Exception('Số tiền phải lớn hơn 0');
    }

    await _firestore.runTransaction((tx) async {
      final userRef = _userDoc(uid);
      final userSnap = await tx.get(userRef);
      final double currentBalance = (userSnap.data()?['balance'] is num)
          ? (userSnap.data()!['balance'] as num).toDouble()
          : 0.0;
      final int currentPoints = (userSnap.data()?['points'] is num)
          ? (userSnap.data()!['points'] as num).toInt()
          : 0;

      double newBalance;
      if (type == TransactionType.topUp) {
        newBalance = currentBalance + amount;
      } else {
        if (currentBalance < amount) {
          throw Exception(
            'Số dư không đủ (hiện có \$${currentBalance.toStringAsFixed(2)})',
          );
        }
        newBalance = currentBalance - amount;
      }

      tx.update(userRef, {
        'balance': double.parse(newBalance.toStringAsFixed(2)),
        'points': currentPoints + 10,
      });

      final newTxRef = _txCol(uid).doc();
      tx.set(newTxRef, {
        'type': type.value,
        'amount': double.parse(amount.toStringAsFixed(2)),
        'title': title,
        'subtitle': subtitle,
        'recipientName': recipientName,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
