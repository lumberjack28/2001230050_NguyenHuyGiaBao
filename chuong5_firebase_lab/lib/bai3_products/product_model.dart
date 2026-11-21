import 'package:cloud_firestore/cloud_firestore.dart';

class ProductModel {
  final String id;
  final String name;
  final double price;
  final String imageUrl;
  final String? imagePath;
  final DateTime? createdAt;

  ProductModel({
    required this.id,
    required this.name,
    required this.price,
    required this.imageUrl,
    this.imagePath,
    this.createdAt,
  });

  factory ProductModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final Timestamp? ts = data['createdAt'] as Timestamp?;
    return ProductModel(
      id: doc.id,
      name: (data['name'] ?? '') as String,
      price: (data['price'] is num) ? (data['price'] as num).toDouble() : 0.0,
      imageUrl: (data['imageUrl'] ?? '') as String,
      imagePath: data['imagePath'] as String?,
      createdAt: ts?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'imageUrl': imageUrl,
      'imagePath': imagePath,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
