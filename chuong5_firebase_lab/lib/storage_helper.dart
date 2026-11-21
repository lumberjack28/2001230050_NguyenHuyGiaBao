import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

/// Bật/tắt chế độ dùng Firebase Storage Emulator (miễn phí, không cần gói Blaze)
const bool kUseStorageEmulator = true;
const int kStorageEmulatorPort = 9199;

/// Tự động chọn host phù hợp cho Storage Emulator:
/// - Android Emulator: 10.0.2.2 (trỏ về localhost của máy tính)
/// - Web / Windows / iOS Simulator: localhost
/// (Nếu chạy trên điện thoại Android thật qua Wi-Fi, đổi '10.0.2.2' thành IP LAN của máy tính)
String get storageEmulatorHost {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return '192.168.1.248';
  }
  return 'localhost';
}

/// Lấy đối tượng FirebaseStorage an toàn ngay cả khi project gói Spark
/// chưa có storageBucket trong firebase_options.dart.
FirebaseStorage getAppStorage() {
  final FirebaseApp app = Firebase.app();
  final String? bucket = app.options.storageBucket;
  if (bucket != null && bucket.isNotEmpty) {
    return FirebaseStorage.instance;
  }
  return FirebaseStorage.instanceFor(
    app: app,
    bucket: 'gs://${app.options.projectId}.appspot.com',
  );
}

/// Kết nối FirebaseStorage với Local Storage Emulator nếu kUseStorageEmulator == true
Future<void> configureStorageEmulatorIfNeeded() async {
  if (!kUseStorageEmulator) return;
  await getAppStorage().useStorageEmulator(
    storageEmulatorHost,
    kStorageEmulatorPort,
  );
}
