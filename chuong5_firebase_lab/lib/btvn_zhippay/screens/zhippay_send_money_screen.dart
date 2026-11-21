import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/wallet_models.dart';
import '../services/wallet_service.dart';

/// Màn hình Send Money / Top Up / Withdraw (giống màn hình 3 trang 11)
class ZhippaySendMoneyScreen extends StatefulWidget {
  final String uid;
  final double currentBalance;
  final TransactionType transactionType;
  final String? initialRecipient;

  const ZhippaySendMoneyScreen({
    super.key,
    required this.uid,
    required this.currentBalance,
    required this.transactionType,
    this.initialRecipient,
  });

  @override
  State<ZhippaySendMoneyScreen> createState() => _ZhippaySendMoneyScreenState();
}

class _ZhippaySendMoneyScreenState extends State<ZhippaySendMoneyScreen> {
  static const Color _indigo = Color(0xFF635BFF);

  final WalletService _walletService = WalletService();
  final NumberFormat _currencyFmt = NumberFormat.currency(
    locale: 'en_US',
    symbol: r'$',
    decimalDigits: 2,
  );

  String _rawAmount = '0';
  bool _isProcessing = false;
  late String _selectedTarget;

  final List<Map<String, String>> _transferRecipients = [
    {'name': 'Amazon', 'subtitle': 'New macbook air m2'},
    {'name': 'Skyler', 'subtitle': 'Zhippay Account'},
    {'name': 'Andrew', 'subtitle': 'Zhippay Account'},
    {'name': 'Lavender', 'subtitle': 'Bank Transfer'},
    {'name': 'Greg Stan', 'subtitle': 'Bank Transfer'},
  ];

  final List<Map<String, String>> _bankSources = [
    {'name': 'Vietcombank', 'subtitle': '**** 4829'},
    {'name': 'Techcombank', 'subtitle': '**** 9012'},
    {'name': 'MB Bank', 'subtitle': '**** 3341'},
  ];

  @override
  void initState() {
    super.initState();
    if (widget.transactionType == TransactionType.transfer) {
      _selectedTarget = widget.initialRecipient ?? _transferRecipients.first['name']!;
    } else {
      _selectedTarget = _bankSources.first['name']!;
    }
  }

  List<Map<String, String>> get _activeTargets =>
      widget.transactionType == TransactionType.transfer
          ? _transferRecipients
          : _bankSources;

  String get _selectedSubtitle {
    final found = _activeTargets.firstWhere(
      (e) => e['name'] == _selectedTarget,
      orElse: () => {'name': _selectedTarget, 'subtitle': 'Zhippay Wallet'},
    );
    return found['subtitle'] ?? '';
  }

  String get _screenTitle {
    switch (widget.transactionType) {
      case TransactionType.topUp:
        return 'Top Up (Nạp tiền)';
      case TransactionType.withdraw:
        return 'Withdraw (Rút tiền)';
      case TransactionType.transfer:
        return 'Send Money';
    }
  }

  String get _actionButtonText {
    switch (widget.transactionType) {
      case TransactionType.topUp:
        return 'Top up now';
      case TransactionType.withdraw:
        return 'Withdraw money';
      case TransactionType.transfer:
        return 'Send money';
    }
  }

  void _onKeyTap(String key) {
    setState(() {
      if (key == 'BACK') {
        if (_rawAmount.length <= 1) {
          _rawAmount = '0';
        } else {
          _rawAmount = _rawAmount.substring(0, _rawAmount.length - 1);
        }
        return;
      }

      if (key == '.') {
        if (!_rawAmount.contains('.')) {
          _rawAmount = '$_rawAmount.';
        }
        return;
      }

      // Giới hạn tối đa 2 chữ số thập phân
      if (_rawAmount.contains('.')) {
        final parts = _rawAmount.split('.');
        if (parts.length > 1 && parts[1].length >= 2) return;
      }

      if (_rawAmount == '0') {
        _rawAmount = key;
      } else if (_rawAmount.length < 10) {
        _rawAmount = '$_rawAmount$key';
      }
    });
  }

  Future<void> _selectTargetSheet() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Text(
                widget.transactionType == TransactionType.transfer
                    ? 'Chọn người nhận'
                    : 'Chọn nguồn ngân hàng',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ..._activeTargets.map(
                (t) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFFFF3E0),
                    child: Text(
                      t['name']![0],
                      style: const TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(t['name']!),
                  subtitle: Text(t['subtitle']!),
                  trailing: _selectedTarget == t['name']
                      ? const Icon(Icons.check_circle, color: _indigo)
                      : null,
                  onTap: () => Navigator.pop(ctx, t['name']),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );

    if (chosen != null) {
      setState(() => _selectedTarget = chosen);
    }
  }

  Future<void> _submitTransaction() async {
    final double amount = double.tryParse(_rawAmount) ?? 0.0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập số tiền lớn hơn 0'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);
    try {
      String title;
      String subtitle;
      switch (widget.transactionType) {
        case TransactionType.topUp:
          title = 'Deposit';
          subtitle = 'From $_selectedTarget';
          break;
        case TransactionType.withdraw:
          title = 'Withdraw';
          subtitle = 'To $_selectedTarget';
          break;
        case TransactionType.transfer:
          title = 'Bank transfer';
          subtitle = 'to $_selectedTarget';
          break;
      }

      await _walletService.performTransaction(
        uid: widget.uid,
        type: widget.transactionType,
        amount: amount,
        title: title,
        subtitle: subtitle,
        recipientName: _selectedTarget,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Giao dịch ${_currencyFmt.format(amount)} thành công!',
            ),
            backgroundColor: Colors.green.shade700,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double numericAmount = double.tryParse(_rawAmount) ?? 0.0;
    final String formattedDisplay = _rawAmount.endsWith('.')
        ? '\$$_rawAmount'
        : '\$${numericAmount.toStringAsFixed(2)}';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1F2937),
        elevation: 0,
        centerTitle: true,
        title: Text(
          _screenTitle,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            children: [
              // Card Wallet Balance
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_outlined,
                        color: _indigo,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Wallet balance',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Safe to spend ${_currencyFmt.format(widget.currentBalance)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.sync_rounded, color: Colors.black45, size: 20),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Card Người nhận / Ngân hàng (giống Amazon card trong mẫu)
              InkWell(
                onTap: _selectTargetSheet,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F9FC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFB300),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _selectedTarget.isNotEmpty
                              ? _selectedTarget[0].toUpperCase()
                              : 'A',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _selectedTarget,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _selectedSubtitle,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: Colors.black45),
                    ],
                  ),
                ),
              ),

              const Spacer(),

              // Hiển thị số tiền lớn ($1740.00)
              Text(
                formattedDisplay,
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Giao dịch sẽ được xử lý ngay lập tức (${DateFormat('dd/MM/yyyy').format(DateTime.now())})',
                style: const TextStyle(fontSize: 12, color: Colors.black45),
              ),

              const Spacer(),

              // Bàn phím số giống màn hình 3 trang 11
              _buildNumericKeypad(),
              const SizedBox(height: 16),

              // Nút xác nhận màu tím
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isProcessing ? null : _submitTransaction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _indigo,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isProcessing
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _actionButtonText,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumericKeypad() {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['.', '0', 'BACK'],
    ];

    return Column(
      children: rows.map((row) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: row.map((key) {
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _onKeyTap(key),
                  child: Container(
                    height: 52,
                    alignment: Alignment.center,
                    child: key == 'BACK'
                        ? const Icon(
                            Icons.backspace_outlined,
                            size: 22,
                            color: Color(0xFF1F2937),
                          )
                        : Text(
                            key,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1F2937),
                            ),
                          ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}
