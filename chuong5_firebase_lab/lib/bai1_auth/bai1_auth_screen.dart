import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:logger/logger.dart';

import '../main.dart';

/// Bài tập 1 (Mục 5.1): Firebase Authentication
/// - Giao diện giống hình mẫu trang 9
/// - Đăng ký (Create Account)
/// - Đăng nhập: Basic Auth (Email/Password), Google Sign-In, Guest (Anonymous)
class Bai1AuthScreen extends StatefulWidget {
  const Bai1AuthScreen({super.key});

  @override
  State<Bai1AuthScreen> createState() => _Bai1AuthScreenState();
}

class _Bai1AuthScreenState extends State<Bai1AuthScreen> {
  static const Color _primaryPink = Color(0xFFF02E65);

  final Logger _logger = Logger();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final GoogleSignIn _ggSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
  );

  bool _isLoading = false;
  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  User? _currentUser;

  @override
  void initState() {
    super.initState();
    if (isFirebaseConnected) {
      _currentUser = FirebaseAuth.instance.currentUser;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  bool _ensureFirebaseReady() {
    if (!isFirebaseConnected) {
      _showSnackBar(
        'Chưa cấu hình Firebase. Hãy chạy "flutterfire configure" theo hướng dẫn.',
        isError: true,
      );
      return false;
    }
    return true;
  }

  /// Basic Auth - Đăng nhập bằng Email & Password
  Future<void> _signIn() async {
    if (!_ensureFirebaseReady()) return;
    final String email = _emailController.text.trim();
    final String password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showSnackBar('Vui lòng nhập đầy đủ Email và Password', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final UserCredential userCredential =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      _logger.i('User logged in: ${userCredential.user?.email}');
      setState(() => _currentUser = userCredential.user);
      _showSnackBar('Đăng nhập thành công: ${userCredential.user?.email}');
    } on FirebaseAuthException catch (e) {
      _logger.e('Error: ${e.message}');
      _showSnackBar('Lỗi đăng nhập: ${e.message ?? e.code}', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Đăng ký tài khoản mới bằng Email & Password
  Future<void> _createAccount() async {
    if (!_ensureFirebaseReady()) return;
    final String email = _emailController.text.trim();
    final String password = _passwordController.text.trim();

    if (email.isEmpty || password.length < 6) {
      _showSnackBar(
        'Vui lòng nhập Email hợp lệ và mật khẩu tối thiểu 6 ký tự',
        isError: true,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final UserCredential userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      _logger.i('Account created: ${userCredential.user?.email}');
      setState(() {
        _currentUser = userCredential.user;
        _isRegisterMode = false;
      });
      _showSnackBar('Đăng ký thành công: ${userCredential.user?.email}');
    } on FirebaseAuthException catch (e) {
      _logger.e('Error creating account: ${e.message}');
      _showSnackBar('Lỗi đăng ký: ${e.message ?? e.code}', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Đăng nhập Google Sign-In (Mục 2.2 - Trang 5-6)
  Future<void> _googleSignIn() async {
    if (!_ensureFirebaseReady()) return;
    setState(() => _isLoading = true);
    try {
      final GoogleSignInAccount? googleUser = await _ggSignIn.signIn();
      if (googleUser == null) {
        _logger.i('Huy dang nhap roi');
        _showSnackBar('Bạn đã hủy đăng nhập Google');
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      _logger.i('Access token: ${googleAuth.accessToken}');
      _logger.i('ID token: ${googleAuth.idToken}');

      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);

      _logger.i('User signed in: ${userCredential.user?.displayName}');
      _logger.i('Email: ${userCredential.user?.email}');
      setState(() => _currentUser = userCredential.user);
      _showSnackBar(
        'Đăng nhập Google thành công: ${userCredential.user?.displayName ?? userCredential.user?.email}',
      );
    } catch (e) {
      _logger.e('Error during Google Sign-In: $e');
      _showSnackBar('Lỗi Google Sign-In: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Đăng nhập khách (Read Messages as Guest - Anonymous Auth)
  Future<void> _signInAsGuest() async {
    if (!_ensureFirebaseReady()) return;
    setState(() => _isLoading = true);
    try {
      final UserCredential userCredential =
          await FirebaseAuth.instance.signInAnonymously();
      setState(() => _currentUser = userCredential.user);
      _showSnackBar('Đã đăng nhập với tư cách Khách (Anonymous)');
    } on FirebaseAuthException catch (e) {
      _showSnackBar(
        'Hãy bật Anonymous provider trong Firebase Auth: ${e.message}',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signOut() async {
    if (!_ensureFirebaseReady()) return;
    await _ggSignIn.signOut();
    await FirebaseAuth.instance.signOut();
    setState(() => _currentUser = null);
    _showSnackBar('Đã đăng xuất');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: _primaryPink,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        title: const Text(
          'Appwrite App',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: _currentUser != null
                ? _buildSignedInView()
                : _buildAuthForm(),
          ),
        ),
      ),
    );
  }

  Widget _buildSignedInView() {
    final user = _currentUser!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 42,
          backgroundColor: _primaryPink.withValues(alpha: 0.15),
          backgroundImage:
              user.photoURL != null ? NetworkImage(user.photoURL!) : null,
          child: user.photoURL == null
              ? const Icon(Icons.person, size: 44, color: _primaryPink)
              : null,
        ),
        const SizedBox(height: 16),
        Text(
          user.isAnonymous
              ? 'Khách (Guest)'
              : (user.displayName?.isNotEmpty == true
                  ? user.displayName!
                  : 'Người dùng đã đăng nhập'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          user.email ?? 'UID: ${user.uid}',
          style: const TextStyle(color: Colors.black54, fontSize: 14),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'UID: ${user.uid}',
            style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton.icon(
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryPink,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAuthForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        // Email TextField
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            hintText: 'Email',
            hintStyle: const TextStyle(color: Colors.black45),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Colors.black26),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Colors.black26),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: _primaryPink, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 14),
        // Password TextField
        TextField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          decoration: InputDecoration(
            hintText: 'Password',
            hintStyle: const TextStyle(color: Colors.black45),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                color: Colors.black45,
                size: 20,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Colors.black26),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Colors.black26),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: _primaryPink, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Nút chính: Sign in / Create Account
        SizedBox(
          height: 46,
          child: ElevatedButton.icon(
            onPressed: _isLoading
                ? null
                : (_isRegisterMode ? _createAccount : _signIn),
            icon: _isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    _isRegisterMode ? Icons.person_add_alt_1 : Icons.login,
                    size: 18,
                  ),
            label: Text(
              _isRegisterMode ? 'Create Account' : 'Sign in',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryPink,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Chuyển đổi giữa Sign in và Create Account
        TextButton(
          onPressed: () => setState(() => _isRegisterMode = !_isRegisterMode),
          child: Text(
            _isRegisterMode ? 'Back to Sign in' : 'Create Account',
            style: const TextStyle(
              color: _primaryPink,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),

        // Read Messages as Guest
        TextButton(
          onPressed: _isLoading ? null : _signInAsGuest,
          child: const Text(
            'Read Messages as Guest',
            style: TextStyle(
              color: _primaryPink,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Hàng nút đăng nhập mạng xã hội (Google, Apple, GitHub, Twitter)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _SocialLoginButton(
              label: 'G',
              textColor: const Color(0xFFDB4437),
              onTap: _isLoading ? null : _googleSignIn,
            ),
            _SocialLoginButton(
              icon: Icons.apple,
              iconColor: Colors.black,
              onTap: () => _showSnackBar(
                'Bài lab yêu cầu tích hợp Basic Auth & Google Sign-In',
              ),
            ),
            _SocialLoginButton(
              icon: Icons.code,
              iconColor: Colors.black87,
              onTap: () => _showSnackBar(
                'Bài lab yêu cầu tích hợp Basic Auth & Google Sign-In',
              ),
            ),
            _SocialLoginButton(
              icon: Icons.alternate_email,
              iconColor: const Color(0xFF1DA1F2),
              onTap: () => _showSnackBar(
                'Bài lab yêu cầu tích hợp Basic Auth & Google Sign-In',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SocialLoginButton extends StatelessWidget {
  final String? label;
  final Color? textColor;
  final IconData? icon;
  final Color? iconColor;
  final VoidCallback? onTap;

  const _SocialLoginButton({
    this.label,
    this.textColor,
    this.icon,
    this.iconColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: Colors.black12,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 62,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: label != null
              ? Text(
                  label!,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                )
              : Icon(icon, color: iconColor, size: 22),
        ),
      ),
    );
  }
}
