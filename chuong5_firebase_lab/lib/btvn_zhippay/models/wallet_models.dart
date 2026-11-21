import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionType { topUp, withdraw, transfer }

extension TransactionTypeExt on TransactionType {
  String get value {
    switch (this) {
      case TransactionType.topUp:
        return 'topup';
      case TransactionType.withdraw:
        return 'withdraw';
      case TransactionType.transfer:
        return 'transfer';
    }
  }

  String get displayLabel {
    switch (this) {
      case TransactionType.topUp:
        return 'Deposit';
      case TransactionType.withdraw:
        return 'Withdraw';
      case TransactionType.transfer:
        return 'Bank transfer';
    }
  }

  bool get isIncome => this == TransactionType.topUp;

  static TransactionType fromString(String? raw) {
    switch (raw) {
      case 'topup':
        return TransactionType.topUp;
      case 'withdraw':
        return TransactionType.withdraw;
      case 'transfer':
      default:
        return TransactionType.transfer;
    }
  }
}

class WalletProfile {
  final String uid;
  final String fullName;
  final String email;
  final String phone;
  final double balance;
  final int points;
  final String avatarUrl;

  WalletProfile({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.balance,
    required this.points,
    required this.avatarUrl,
  });

  factory WalletProfile.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    return WalletProfile(
      uid: doc.id,
      fullName: (data['fullName'] ?? 'Zhippay User') as String,
      email: (data['email'] ?? '') as String,
      phone: (data['phone'] ?? '') as String,
      balance:
          (data['balance'] is num) ? (data['balance'] as num).toDouble() : 0.0,
      points: (data['points'] is num) ? (data['points'] as num).toInt() : 0,
      avatarUrl: (data['avatarUrl'] ?? '') as String,
    );
  }
}

class WalletTransaction {
  final String id;
  final TransactionType type;
  final double amount;
  final String title;
  final String subtitle;
  final String? recipientName;
  final DateTime createdAt;

  WalletTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.title,
    required this.subtitle,
    this.recipientName,
    required this.createdAt,
  });

  factory WalletTransaction.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final Timestamp? ts = data['createdAt'] as Timestamp?;
    return WalletTransaction(
      id: doc.id,
      type: TransactionTypeExt.fromString(data['type'] as String?),
      amount:
          (data['amount'] is num) ? (data['amount'] as num).toDouble() : 0.0,
      title: (data['title'] ?? '') as String,
      subtitle: (data['subtitle'] ?? '') as String,
      recipientName: data['recipientName'] as String?,
      createdAt: ts?.toDate() ?? DateTime.now(),
    );
  }
}
