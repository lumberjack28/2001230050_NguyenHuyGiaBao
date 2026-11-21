import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:logger/logger.dart';

import '../main.dart';
import '../storage_helper.dart';
import 'add_product_screen.dart';
import 'product_model.dart';

/// Bài tập 3 (Mục 5.3): Quản lý danh sách sản phẩm
/// - Giao diện giống hình mẫu trang 11 (Products)
/// - Thông tin: Tên, giá, hình ảnh
/// - Form nhập sản phẩm mới (AddProductScreen)
/// - Chức năng xóa sản phẩm (xóa Firestore + ảnh trên Firebase Storage)
class Bai3ProductsScreen extends StatefulWidget {
  const Bai3ProductsScreen({super.key});

  @override
  State<Bai3ProductsScreen> createState() => _Bai3ProductsScreenState();
}

class _Bai3ProductsScreenState extends State<Bai3ProductsScreen> {
  static const Color _purple = Color(0xFF6200EE);
  final Logger _logger = Logger();
  final NumberFormat _currencyFmt = NumberFormat.currency(
    locale: 'en_US',
    symbol: r'$',
    decimalDigits: 2,
  );

  Future<void> _deleteProduct(ProductModel product) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa sản phẩm'),
        content: Text('Bạn có chắc muốn xóa "${product.name}" không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      // 1. Xóa ảnh trên Firebase Storage nếu có
      if (product.imagePath != null && product.imagePath!.isNotEmpty) {
        try {
          await getAppStorage().ref(product.imagePath!).delete();
        } catch (storageErr) {
          _logger.w('Không xóa được ảnh trên Storage: $storageErr');
        }
      }

      // 2. Xóa document trong Firestore
      await FirebaseFirestore.instance
          .collection('products')
          .doc(product.id)
          .delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã xóa "${product.name}"')),
        );
      }
    } catch (e) {
      _logger.e('Lỗi xóa sản phẩm: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi khi xóa sản phẩm: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
  }

  Future<void> _openAddProduct() async {
    if (!isFirebaseConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Chưa cấu hình Firebase. Hãy chạy "flutterfire configure" trước.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddProductScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDFDFF),
      appBar: AppBar(
        backgroundColor: _purple,
        foregroundColor: Colors.white,
        elevation: 0,
        leadingWidth: 84,
        leading: InkWell(
          onTap: () => Navigator.pop(context),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.chevron_left, size: 22),
              Text('Back', style: TextStyle(fontSize: 15)),
            ],
          ),
        ),
        centerTitle: true,
        title: const Text(
          'Products',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
        ),
        actions: [
          TextButton.icon(
            onPressed: _openAddProduct,
            icon: const Icon(
              Icons.shopping_cart_outlined,
              color: Colors.white,
              size: 20,
            ),
            label: const Text(
              'Cart',
              style: TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddProduct,
        backgroundColor: _purple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Thêm SP'),
      ),
      body: !isFirebaseConnected
          ? _buildNotConfiguredNotice()
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('products')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Lỗi tải dữ liệu Firestore:\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.pedal_bike_rounded,
                          size: 64,
                          color: _purple.withValues(alpha: 0.35),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Chưa có sản phẩm nào trong Firestore',
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: _openAddProduct,
                          icon: const Icon(Icons.add),
                          label: const Text('Thêm sản phẩm đầu tiên'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _purple,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final products =
                    docs.map((d) => ProductModel.fromFirestore(d)).toList();

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                  itemCount: products.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    color: Colors.grey.shade200,
                  ),
                  itemBuilder: (context, index) {
                    final product = products[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          // Hình ảnh sản phẩm
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F0FA),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: product.imageUrl.isNotEmpty
                                ? Image.network(
                                    product.imageUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.pedal_bike_rounded,
                                      color: _purple,
                                      size: 34,
                                    ),
                                  )
                                : const Icon(
                                    Icons.pedal_bike_rounded,
                                    color: _purple,
                                    size: 34,
                                  ),
                          ),
                          const SizedBox(width: 16),

                          // Tên & giá sản phẩm
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF212121),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _currencyFmt.format(product.price),
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: Color(0xFF7E57C2),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Nút xóa sản phẩm
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.redAccent,
                            ),
                            tooltip: 'Xóa sản phẩm',
                            onPressed: () => _deleteProduct(product),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
    );
  }

  Widget _buildNotConfiguredNotice() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Chưa cấu hình Firebase.\nHãy chạy "flutterfire configure" và bật Firestore Database + Firebase Storage theo file HUONG_DAN_CHAY.txt.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: Colors.black54),
        ),
      ),
    );
  }
}
