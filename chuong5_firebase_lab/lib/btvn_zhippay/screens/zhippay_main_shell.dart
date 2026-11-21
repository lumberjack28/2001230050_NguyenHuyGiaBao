import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../models/wallet_models.dart';
import '../services/wallet_service.dart';
import 'zhippay_send_money_screen.dart';

/// Giao diện chính Ví điện tử Zhippay (4 tab: Dashboard, Wallet, Statistic, Account)
class ZhippayMainShell extends StatefulWidget {
  final String uid;

  const ZhippayMainShell({super.key, required this.uid});

  @override
  State<ZhippayMainShell> createState() => _ZhippayMainShellState();
}

class _ZhippayMainShellState extends State<ZhippayMainShell> {
  static const Color _indigo = Color(0xFF635BFF);
  final WalletService _walletService = WalletService();
  final NumberFormat _currencyFmt = NumberFormat.currency(
    locale: 'en_US',
    symbol: r'$',
    decimalDigits: 2,
  );

  int _currentIndex = 0;

  // Bộ lọc cho tab Wallet
  TransactionType? _walletFilter;

  // Bộ lọc khoảng thời gian cho tab Statistic (1 tháng, 1 quý, 1 năm, Tất cả)
  String _statPeriod = '1 Tháng';

  void _openTransactionFlow(
    double balance,
    TransactionType type, {
    String? recipient,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ZhippaySendMoneyScreen(
          uid: widget.uid,
          currentBalance: balance,
          transactionType: type,
          initialRecipient: recipient,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<WalletProfile>(
      stream: _walletService.watchProfile(widget.uid),
      builder: (context, profileSnap) {
        final profile = profileSnap.data ??
            WalletProfile(
              uid: widget.uid,
              fullName: 'Zhippay User',
              email: _walletService.currentUser?.email ?? '',
              phone: '',
              balance: 0,
              points: 0,
              avatarUrl: '',
            );

        return StreamBuilder<List<WalletTransaction>>(
          stream: _walletService.watchTransactions(widget.uid),
          builder: (context, txSnap) {
            final transactions = txSnap.data ?? [];

            return Scaffold(
              backgroundColor: const Color(0xFFF6F7FB),
              body: SafeArea(
                child: IndexedStack(
                  index: _currentIndex,
                  children: [
                    _buildDashboardTab(profile, transactions),
                    _buildWalletTab(profile, transactions),
                    _buildStatisticTab(transactions),
                    _ProfileTab(
                      profile: profile,
                      walletService: _walletService,
                    ),
                  ],
                ),
              ),
              bottomNavigationBar: BottomNavigationBar(
                currentIndex: _currentIndex,
                onTap: (i) => setState(() => _currentIndex = i),
                type: BottomNavigationBarType.fixed,
                selectedItemColor: _indigo,
                unselectedItemColor: Colors.grey,
                backgroundColor: Colors.white,
                elevation: 8,
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.home_filled),
                    label: 'Dashboard',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.account_balance_wallet_outlined),
                    label: 'Wallet',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.bar_chart_rounded),
                    label: 'Statistic',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.person_outline_rounded),
                    label: 'Account',
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// TAB 1: Dashboard (giống màn hình 2 trang 11)
  Widget _buildDashboardTab(
    WalletProfile profile,
    List<WalletTransaction> transactions,
  ) {
    const quickContacts = [
      {'name': 'Skyler', 'color': 0xFFE57373},
      {'name': 'Andrew', 'color': 0xFF64B5F6},
      {'name': 'Lavender', 'color': 0xFFBA68C8},
      {'name': 'Grace', 'color': 0xFF81C784},
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      children: [
        // Top Bar: zhippay | rewards | bell
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, size: 18),
              tooltip: 'Về menu Lab',
              onPressed: () => Navigator.pop(context),
            ),
            const Text(
              'zhippay',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1F2937),
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.card_giftcard, size: 14, color: _indigo),
                  SizedBox(width: 4),
                  Text(
                    'rewards',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.notifications_none_rounded, size: 24),
          ],
        ),
        const SizedBox(height: 16),

        // Purple Balance Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF6C63FF), Color(0xFF5348E8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: _indigo.withValues(alpha: 0.3),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total balance',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${NumberFormat('#,###').format(profile.points)} points >',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _currencyFmt.format(profile.balance),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),

              // 4 nút chức năng: Top Up, Transfer, Withdraw, History
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _QuickActionButton(
                    icon: Icons.add_box_outlined,
                    label: 'Top Up',
                    onTap: () => _openTransactionFlow(
                      profile.balance,
                      TransactionType.topUp,
                    ),
                  ),
                  _QuickActionButton(
                    icon: Icons.swap_horiz_rounded,
                    label: 'Transfer',
                    onTap: () => _openTransactionFlow(
                      profile.balance,
                      TransactionType.transfer,
                    ),
                  ),
                  _QuickActionButton(
                    icon: Icons.account_balance_outlined,
                    label: 'Withdraw',
                    onTap: () => _openTransactionFlow(
                      profile.balance,
                      TransactionType.withdraw,
                    ),
                  ),
                  _QuickActionButton(
                    icon: Icons.history_rounded,
                    label: 'History',
                    onTap: () => setState(() => _currentIndex = 1),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Banner Upgrade Account
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _indigo.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.verified_user_outlined, color: _indigo),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Upgrade Account',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'Upgrade account for more features',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.black45),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Transfer again
        const Text(
          'Transfer again',
          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 82,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              GestureDetector(
                onTap: () => _openTransactionFlow(
                  profile.balance,
                  TransactionType.transfer,
                ),
                child: Column(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: const Icon(Icons.add, color: _indigo),
                    ),
                    const SizedBox(height: 6),
                    const Text('Add new', style: TextStyle(fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              ...quickContacts.map((c) {
                final name = c['name'] as String;
                final color = Color(c['color'] as int);
                return Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: GestureDetector(
                    onTap: () => _openTransactionFlow(
                      profile.balance,
                      TransactionType.transfer,
                      recipient: name,
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: color.withValues(alpha: 0.2),
                          child: Text(
                            name[0],
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(name, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Latest transaction
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Latest transaction',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
            ),
            TextButton(
              onPressed: () => setState(() => _currentIndex = 1),
              child: const Text('see all', style: TextStyle(color: _indigo)),
            ),
          ],
        ),
        if (transactions.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Center(
              child: Text(
                'Chưa có giao dịch nào. Hãy thử Nạp tiền, Rút tiền hoặc Chuyển khoản!',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54, fontSize: 13),
              ),
            ),
          )
        else
          ...transactions.take(5).map(_buildTransactionTile),
      ],
    );
  }

  /// TAB 2: Wallet (Lịch sử giao dịch đầy đủ + lọc theo loại)
  Widget _buildWalletTab(
    WalletProfile profile,
    List<WalletTransaction> transactions,
  ) {
    final filtered = _walletFilter == null
        ? transactions
        : transactions.where((t) => t.type == _walletFilter).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Ví & Lịch sử giao dịch',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              Text(
                _currencyFmt.format(profile.balance),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _indigo,
                ),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Row(
            children: [
              _filterChip('Tất cả', null),
              const SizedBox(width: 8),
              _filterChip('Nạp tiền', TransactionType.topUp),
              const SizedBox(width: 8),
              _filterChip('Rút tiền', TransactionType.withdraw),
              const SizedBox(width: 8),
              _filterChip('Chuyển khoản', TransactionType.transfer),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text(
                    'Không có giao dịch nào phù hợp',
                    style: TextStyle(color: Colors.black54),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) => _buildTransactionTile(filtered[i]),
                ),
        ),
      ],
    );
  }

  Widget _filterChip(String label, TransactionType? type) {
    final selected = _walletFilter == type;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: _indigo,
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.black87,
        fontWeight: FontWeight.w500,
      ),
      onSelected: (_) => setState(() => _walletFilter = type),
    );
  }

  /// TAB 3: Statistic - Thống kê dòng tiền trong khoảng thời gian (1 tháng, 1 quý, 1 năm, Tất cả)
  Widget _buildStatisticTab(List<WalletTransaction> allTransactions) {
    final now = DateTime.now();
    DateTime? cutoff;
    switch (_statPeriod) {
      case '1 Tháng':
        cutoff = now.subtract(const Duration(days: 30));
        break;
      case '1 Quý':
        cutoff = now.subtract(const Duration(days: 90));
        break;
      case '1 Năm':
        cutoff = now.subtract(const Duration(days: 365));
        break;
      default:
        cutoff = null;
    }

    final filtered = cutoff == null
        ? allTransactions
        : allTransactions.where((t) => t.createdAt.isAfter(cutoff!)).toList();

    double totalIn = 0;
    double totalWithdraw = 0;
    double totalTransfer = 0;
    for (final tx in filtered) {
      if (tx.type == TransactionType.topUp) {
        totalIn += tx.amount;
      } else if (tx.type == TransactionType.withdraw) {
        totalWithdraw += tx.amount;
      } else {
        totalTransfer += tx.amount;
      }
    }
    final double totalOut = totalWithdraw + totalTransfer;
    final double netFlow = totalIn - totalOut;
    final double maxVal = [totalIn, totalWithdraw, totalTransfer, 1.0]
        .reduce((a, b) => a > b ? a : b);

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Thống kê dòng tiền',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        // Chọn khoảng thời gian: 1 Tháng, 1 Quý, 1 Năm, Tất cả
        Wrap(
          spacing: 8,
          children: ['1 Tháng', '1 Quý', '1 Năm', 'Tất cả'].map((period) {
            final selected = _statPeriod == period;
            return ChoiceChip(
              label: Text(period),
              selected: selected,
              selectedColor: _indigo,
              labelStyle: TextStyle(
                color: selected ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w500,
              ),
              onSelected: (_) => setState(() => _statPeriod = period),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        // Tổng quan Thu / Chi / Ròng
        Row(
          children: [
            Expanded(
              child: _StatSummaryCard(
                label: 'Tổng nạp (Thu)',
                value: _currencyFmt.format(totalIn),
                color: const Color(0xFF2E7D32),
                icon: Icons.arrow_downward_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatSummaryCard(
                label: 'Tổng chi (Rút/CK)',
                value: _currencyFmt.format(totalOut),
                color: const Color(0xFFD32F2F),
                icon: Icons.arrow_upward_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Dòng tiền ròng (Net)',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
              Text(
                '${netFlow >= 0 ? '+' : ''}${_currencyFmt.format(netFlow)}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: netFlow >= 0
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFFD32F2F),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Biểu đồ cột so sánh dòng tiền theo loại giao dịch
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Biểu đồ phân bổ ($_statPeriod)',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 150,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _BarColumn(
                      label: 'Nạp tiền',
                      valueText: _currencyFmt.format(totalIn),
                      ratio: totalIn / maxVal,
                      color: const Color(0xFF4CAF50),
                    ),
                    _BarColumn(
                      label: 'Rút tiền',
                      valueText: _currencyFmt.format(totalWithdraw),
                      ratio: totalWithdraw / maxVal,
                      color: const Color(0xFFFF9800),
                    ),
                    _BarColumn(
                      label: 'Chuyển khoản',
                      valueText: _currencyFmt.format(totalTransfer),
                      ratio: totalTransfer / maxVal,
                      color: _indigo,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        Text(
          'Chi tiết giao dịch (${filtered.length})',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: Text(
                'Không có giao dịch trong khoảng thời gian này',
                style: TextStyle(color: Colors.black54),
              ),
            ),
          )
        else
          ...filtered.map(_buildTransactionTile),
      ],
    );
  }

  Widget _buildTransactionTile(WalletTransaction tx) {
    final bool isIncome = tx.type.isIncome;
    final IconData icon;
    switch (tx.type) {
      case TransactionType.topUp:
        icon = Icons.south_west_rounded;
        break;
      case TransactionType.withdraw:
        icon = Icons.north_east_rounded;
        break;
      case TransactionType.transfer:
        icon = Icons.swap_horiz_rounded;
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: (isIncome ? Colors.green : _indigo).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: isIncome ? Colors.green.shade700 : _indigo,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.title.isNotEmpty ? tx.title : tx.type.displayLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tx.subtitle,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIncome ? '+' : '-'}${_currencyFmt.format(tx.amount)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: isIncome ? Colors.green.shade700 : Colors.black87,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                DateFormat('MMM dd, yyyy').format(tx.createdAt),
                style: const TextStyle(fontSize: 11, color: Colors.black45),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// TAB 4: Màn hình quản lý Profile (Account)
class _ProfileTab extends StatefulWidget {
  final WalletProfile profile;
  final WalletService walletService;

  const _ProfileTab({
    required this.profile,
    required this.walletService,
  });

  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab> {
  static const Color _indigo = Color(0xFF635BFF);
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.profile.fullName);
    _phoneCtrl = TextEditingController(text: widget.profile.phone);
  }

  @override
  void didUpdateWidget(covariant _ProfileTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.fullName != widget.profile.fullName && !_isSaving) {
      _nameCtrl.text = widget.profile.fullName;
    }
    if (oldWidget.profile.phone != widget.profile.phone && !_isSaving) {
      _phoneCtrl.text = widget.profile.phone;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _changeAvatar() async {
    final picker = ImagePicker();
    final XFile? file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      imageQuality: 80,
    );
    if (file == null) return;

    setState(() => _isSaving = true);
    try {
      final url = await widget.walletService.uploadAvatar(
        widget.profile.uid,
        file,
      );
      await widget.walletService.updateProfile(
        uid: widget.profile.uid,
        fullName: _nameCtrl.text,
        phone: _phoneCtrl.text,
        avatarUrl: url,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cập nhật ảnh đại diện thành công')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi cập nhật ảnh: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _isSaving = true);
    try {
      await widget.walletService.updateProfile(
        uid: widget.profile.uid,
        fullName: _nameCtrl.text,
        phone: _phoneCtrl.text,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã lưu thông tin cá nhân!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi lưu profile: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Quản lý tài khoản (Profile)',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),

        Center(
          child: Stack(
            children: [
              CircleAvatar(
                radius: 48,
                backgroundColor: _indigo.withValues(alpha: 0.15),
                backgroundImage:
                    p.avatarUrl.isNotEmpty ? NetworkImage(p.avatarUrl) : null,
                child: p.avatarUrl.isEmpty
                    ? Text(
                        p.fullName.isNotEmpty
                            ? p.fullName[0].toUpperCase()
                            : 'Z',
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: _indigo,
                        ),
                      )
                    : null,
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: InkWell(
                  onTap: _isSaving ? null : _changeAvatar,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: _indigo,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Text(
            p.email,
            style: const TextStyle(color: Colors.black54, fontSize: 13.5),
          ),
        ),
        const SizedBox(height: 24),

        TextField(
          controller: _nameCtrl,
          decoration: InputDecoration(
            labelText: 'Họ và tên',
            prefixIcon: const Icon(Icons.person_outline),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: 'Số điện thoại',
            prefixIcon: const Icon(Icons.phone_outlined),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 20),

        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: _isSaving ? null : _saveProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: _indigo,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Lưu thay đổi', style: TextStyle(fontSize: 15)),
          ),
        ),
        const SizedBox(height: 12),

        OutlinedButton.icon(
          onPressed: () async {
            if (p.email.isEmpty) return;
            await widget.walletService.forgotPassword(p.email);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Đã gửi email đổi mật khẩu tới ${p.email}'),
                ),
              );
            }
          },
          icon: const Icon(Icons.lock_reset_rounded),
          label: const Text('Gửi email đổi mật khẩu'),
          style: OutlinedButton.styleFrom(
            foregroundColor: _indigo,
            minimumSize: const Size.fromHeight(46),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 12),

        OutlinedButton.icon(
          onPressed: () => widget.walletService.signOut(),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Đăng xuất'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.redAccent,
            side: const BorderSide(color: Colors.redAccent),
            minimumSize: const Size.fromHeight(46),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _StatSummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _StatSummaryCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _BarColumn extends StatelessWidget {
  final String label;
  final String valueText;
  final double ratio;
  final Color color;

  const _BarColumn({
    required this.label,
    required this.valueText,
    required this.ratio,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final double barHeight = (ratio.clamp(0.0, 1.0) * 95).clamp(8.0, 95.0);
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          valueText,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Container(
          width: 42,
          height: barHeight,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
      ],
    );
  }
}
