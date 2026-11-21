import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../main.dart';
import '../services/wallet_service.dart';
import 'zhippay_main_shell.dart';
import 'zhippay_onboarding_screen.dart';

/// Điểm vào Bài tập về nhà: Ví điện tử Zhippay
class ZhippayEntryScreen extends StatelessWidget {
  const ZhippayEntryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!isFirebaseConnected) {
      return const ZhippayOnboardingScreen();
    }

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = snapshot.data;
        if (user == null) {
          return const ZhippayOnboardingScreen();
        }
        // Đảm bảo profile Firestore tồn tại nếu user vừa đăng nhập từ Bài 1
        WalletService().ensureProfileExists(user);
        return ZhippayMainShell(uid: user.uid);
      },
    );
  }
}
