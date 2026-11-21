import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../main.dart';
import '../services/wallet_service.dart';

enum AuthMode { login, register, forgotPassword }

/// Màn hình Đăng nhập, Đăng ký, Quên mật khẩu cho Ví Zhippay
class ZhippayAuthScreen extends StatefulWidget {
  final AuthMode initialMode;

  const ZhippayAuthScreen({
    super.key,
    this.initialMode = AuthMode.login,
  });

  @override
  State<ZhippayAuthScreen> createState() => _ZhippayAuthScreenState();
}

class _ZhippayAuthScreenState extends State<ZhippayAuthScreen> {
  static const Color _indigo = Color(0xFF635BFF);

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final WalletService _walletService = WalletService();

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();

  late AuthMode _mode;
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  Future<void> _submit() async {
    if (!isFirebaseConnected) {
      _showSnack(
        'Chưa cấu hình Firebase. Hãy chạy "flutterfire configure" trước.',
        isError: true,
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      if (_mode == AuthMode.login) {
        await _walletService.signIn(
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
        if (mounted) Navigator.pop(context);
      } else if (_mode == AuthMode.register) {
        await _walletService.signUp(
          fullName: _nameCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
          phone: _phoneCtrl.text,
        );
        if (mounted) Navigator.pop(context);
      } else {
        await _walletService.forgotPassword(_emailCtrl.text);
        _showSnack(
          'Đã gửi email đặt lại mật khẩu tới ${_emailCtrl.text.trim()}',
        );
        setState(() => _mode = AuthMode.login);
      }
    } on FirebaseAuthException catch (e) {
      _showSnack(e.message ?? e.code, isError: true);
    } catch (e) {
      _showSnack('Đã xảy ra lỗi: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String get _title {
    switch (_mode) {
      case AuthMode.login:
        return 'Đăng nhập Zhippay';
      case AuthMode.register:
        return 'Đăng ký Zhippay';
      case AuthMode.forgotPassword:
        return 'Quên mật khẩu';
    }
  }

  String get _buttonLabel {
    switch (_mode) {
      case AuthMode.login:
        return 'Đăng nhập';
      case AuthMode.register:
        return 'Tạo tài khoản';
      case AuthMode.forgotPassword:
        return 'Gửi link đặt lại mật khẩu';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1F2937),
        elevation: 0,
        title: Text(
          _title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'zhippay',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: _indigo,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _mode == AuthMode.forgotPassword
                      ? 'Nhập email đã đăng ký để nhận hướng dẫn đặt lại mật khẩu.'
                      : 'Quản lý ví điện tử, chuyển khoản và thống kê dòng tiền dễ dàng.',
                  style: const TextStyle(color: Colors.black54, fontSize: 13.5),
                ),
                const SizedBox(height: 28),

                if (_mode == AuthMode.register) ...[
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: _inputDecoration(
                      label: 'Họ và tên',
                      icon: Icons.person_outline,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Vui lòng nhập họ tên'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: _inputDecoration(
                      label: 'Số điện thoại',
                      icon: Icons.phone_outlined,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _inputDecoration(
                    label: 'Email',
                    icon: Icons.email_outlined,
                  ),
                  validator: (v) {
                    if (v == null || !v.contains('@')) {
                      return 'Vui lòng nhập email hợp lệ';
                    }
                    return null;
                  },
                ),

                if (_mode != AuthMode.forgotPassword) ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _passwordCtrl,
                    obscureText: _obscurePassword,
                    decoration: _inputDecoration(
                      label: 'Mật khẩu',
                      icon: Icons.lock_outline,
                      suffix: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.length < 6) {
                        return 'Mật khẩu phải có ít nhất 6 ký tự';
                      }
                      return null;
                    },
                  ),
                ],

                if (_mode == AuthMode.login)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () =>
                          setState(() => _mode = AuthMode.forgotPassword),
                      child: const Text(
                        'Quên mật khẩu?',
                        style: TextStyle(color: _indigo),
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 20),

                const SizedBox(height: 8),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _indigo,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _buttonLabel,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _mode == AuthMode.login
                          ? 'Chưa có tài khoản?'
                          : 'Đã có tài khoản?',
                      style: const TextStyle(color: Colors.black54),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _mode = _mode == AuthMode.login
                              ? AuthMode.register
                              : AuthMode.login;
                        });
                      },
                      child: Text(
                        _mode == AuthMode.login ? 'Đăng ký' : 'Đăng nhập',
                        style: const TextStyle(
                          color: _indigo,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      suffixIcon: suffix,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _indigo, width: 1.5),
      ),
    );
  }
}
