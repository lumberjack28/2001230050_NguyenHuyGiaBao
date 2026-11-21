import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:logger/logger.dart';

import 'bai1_auth/bai1_auth_screen.dart';
import 'bai2_storage/bai2_storage_screen.dart';
import 'bai3_products/bai3_products_screen.dart';
import 'btvn_zhippay/screens/zhippay_entry_screen.dart';
import 'firebase_options.dart';
import 'storage_helper.dart';

final Logger _logger = Logger();

/// Trạng thái kết nối Firebase toàn ứng dụng
bool isFirebaseConnected = false;
String? firebaseInitError;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await configureStorageEmulatorIfNeeded();
    await checkFirebaseConnected();
  } catch (e) {
    isFirebaseConnected = false;
    firebaseInitError = e.toString();
    _logger.w('Firebase chưa được cấu hình hoặc khởi tạo thất bại: $e');
  }
  runApp(const MyApp());
}

/// 1.4. Kiểm tra tình trạng kết nối đến Firebase (Trang 4 tài liệu)
Future<void> checkFirebaseConnected() async {
  final bool isConnected = Firebase.apps.isNotEmpty;
  isFirebaseConnected = isConnected;
  _logger.i('Firebase connected: $isConnected');
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chương 5 - Firebase Lab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF5B4FE9)),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const LabHomeScreen(),
    );
  }
}

class LabHomeScreen extends StatelessWidget {
  const LabHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: const Text(
          'Chương 5: Firebase Lab',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF5B4FE9),
        centerTitle: true,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildFirebaseStatusCard(),
          const SizedBox(height: 16),
          const Text(
            'Bài tập tại lớp',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 10),
          _LabMenuCard(
            badge: 'Bài 1',
            title: 'Firebase Authentication',
            subtitle: 'Đăng ký, Đăng nhập Basic Auth (Email/Pass) & Google Sign-In',
            icon: Icons.lock_person_rounded,
            color: const Color(0xFFF02E65),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const Bai1AuthScreen()),
            ),
          ),
          const SizedBox(height: 12),
          _LabMenuCard(
            badge: 'Bài 2',
            title: 'Firebase Storage Upload',
            subtitle: 'Upload file, hiển thị tiến trình (%), Pause / Resume / Stop',
            icon: Icons.cloud_upload_rounded,
            color: const Color(0xFF42B5F4),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const Bai2StorageScreen()),
            ),
          ),
          const SizedBox(height: 12),
          _LabMenuCard(
            badge: 'Bài 3',
            title: 'Quản lý Sản phẩm (Products)',
            subtitle: 'Danh sách, thêm sản phẩm kèm ảnh, xóa (Storage & Firestore)',
            icon: Icons.shopping_bag_rounded,
            color: const Color(0xFF6200EE),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const Bai3ProductsScreen()),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Bài tập về nhà',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 10),
          _LabMenuCard(
            badge: 'BTVN',
            title: 'Ví điện tử Zhippay',
            subtitle:
                'Auth (Đăng nhập/Đăng ký/Quên MK), Profile, Nạp/Rút/Chuyển tiền & Thống kê dòng tiền',
            icon: Icons.account_balance_wallet_rounded,
            color: const Color(0xFF5B4FE9),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ZhippayEntryScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFirebaseStatusCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isFirebaseConnected
            ? const Color(0xFFE8F5E9)
            : const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isFirebaseConnected
              ? const Color(0xFF66BB6A)
              : const Color(0xFFFFB74D),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isFirebaseConnected ? Icons.check_circle : Icons.warning_amber_rounded,
            color: isFirebaseConnected
                ? const Color(0xFF2E7D32)
                : const Color(0xFFE65100),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isFirebaseConnected
                      ? 'Firebase đã kết nối thành công'
                      : 'Chưa cấu hình Firebase (flutterfire configure)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isFirebaseConnected
                        ? const Color(0xFF1B5E20)
                        : const Color(0xFFE65100),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isFirebaseConnected
                      ? (kUseStorageEmulator
                          ? 'Auth & Firestore: Cloud | Storage: Local Emulator ($storageEmulatorHost:$kStorageEmulatorPort)'
                          : 'Sẵn sàng thực hiện các bài lab Authentication, Storage & Firestore.')
                      : 'Xem file HUONG_DAN_CHAY.txt để chạy "flutterfire configure" trước khi dùng chức năng Firebase.',
                  style: const TextStyle(fontSize: 12.5, color: Colors.black87),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LabMenuCard extends StatelessWidget {
  final String badge;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _LabMenuCard({
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      elevation: 1.5,
      shadowColor: Colors.black12,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badge,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
