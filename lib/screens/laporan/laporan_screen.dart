import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';
import '../../models/transaction.dart';
import '../../providers/pos_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../utils/responsive.dart';
import '../../widgets/madura_shared_widgets.dart';
import '../../widgets/product_image.dart';
import '../receipt/receipt_screen.dart';

class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key});

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen> {
  String _selectedPeriod = '30 Hari';
  int _chartDays = 7;

  static const List<String> _periodOptions = [
    'Hari Ini',
    '7 Hari',
    '30 Hari',
    '90 Hari',
    'Semua',
  ];

  static const List<_CategoryMeta> _categoryMeta = [
    _CategoryMeta(key: 'Sembako', color: Color(0xFFE11D2E)),
    _CategoryMeta(key: 'Minuman', color: Color(0xFFFACC15)),
    _CategoryMeta(key: 'Makanan', color: Color(0xFF2563EB)),
    _CategoryMeta(key: 'Perawatan', color: Color(0xFF65A30D)),
    _CategoryMeta(key: 'Lainnya', color: Color(0xFF4F46E5)),
  ];

  String _formatRpSpaced(double amount) {
    final isNeg = amount < 0;
    final formatted = CurrencyFormatter.formatShortNumber(amount.abs().round());
    return '${isNeg ? '-' : ''}Rp $formatted';
  }

  List<PosTransaction> _filterTransactions(List<PosTransaction> all, String period) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    if (period == 'Hari Ini') {
      return all.where((t) => !t.timestamp.isBefore(todayStart)).toList();
    } else if (period == '7 Hari') {
      final start = todayStart.subtract(const Duration(days: 6));
      return all.where((t) => !t.timestamp.isBefore(start)).toList();
    } else if (period == '30 Hari') {
      final start = todayStart.subtract(const Duration(days: 29));
      return all.where((t) => !t.timestamp.isBefore(start)).toList();
    } else if (period == '90 Hari') {
      final start = todayStart.subtract(const Duration(days: 89));
      return all.where((t) => !t.timestamp.isBefore(start)).toList();
    }
    return List<PosTransaction>.from(all);
  }

  List<PosTransaction> _previousPeriodTransactions(
    List<PosTransaction> all,
    String period,
  ) {
    if (period == 'Semua') return const [];
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    late DateTime currentStart;
    late DateTime prevStart;
    if (period == 'Hari Ini') {
      currentStart = todayStart;
      prevStart = todayStart.subtract(const Duration(days: 1));
    } else if (period == '7 Hari') {
      currentStart = todayStart.subtract(const Duration(days: 6));
      prevStart = currentStart.subtract(const Duration(days: 7));
    } else if (period == '30 Hari') {
      currentStart = todayStart.subtract(const Duration(days: 29));
      prevStart = currentStart.subtract(const Duration(days: 30));
    } else {
      currentStart = todayStart.subtract(const Duration(days: 89));
      prevStart = currentStart.subtract(const Duration(days: 90));
    }

    return all
        .where((t) => !t.timestamp.isBefore(prevStart) && t.timestamp.isBefore(currentStart))
        .toList();
  }

  double? _calcGrowthPercent(double current, double previous) {
    if (previous > 0) {
      return ((current - previous) / previous) * 100;
    }
    if (current > 0) return null; // New activity without prior baseline
    return 0.0;
  }

  List<_OmsetPoint> _buildChartPoints(List<PosTransaction> all, int days) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    const weekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    if (days == 7) {
      final points = <_OmsetPoint>[];
      for (int offset = 6; offset >= 0; offset--) {
        final dayStart = todayStart.subtract(Duration(days: offset));
        final dayEnd = dayStart.add(const Duration(days: 1));
        final sum = all
            .where((t) => !t.timestamp.isBefore(dayStart) && t.timestamp.isBefore(dayEnd))
            .fold<double>(0.0, (acc, t) => acc + t.totalAmount);
        points.add(_OmsetPoint(label: weekdays[dayStart.weekday - 1], value: sum));
      }
      return points;
    }

    final bucketCount = 6;
    final bucketDays = days ~/ bucketCount; // 5 for 30d, 15 for 90d
    final points = <_OmsetPoint>[];
    final startBase = todayStart.subtract(Duration(days: days - 1));

    for (int i = 0; i < bucketCount; i++) {
      final bStart = startBase.add(Duration(days: i * bucketDays));
      final bEnd = (i == bucketCount - 1)
          ? todayStart.add(const Duration(days: 1))
          : bStart.add(Duration(days: bucketDays));
      final sum = all
          .where((t) => !t.timestamp.isBefore(bStart) && t.timestamp.isBefore(bEnd))
          .fold<double>(0.0, (acc, t) => acc + t.totalAmount);
      final label = '${bEnd.subtract(const Duration(days: 1)).day}/${bEnd.subtract(const Duration(days: 1)).month}';
      points.add(_OmsetPoint(label: label, value: sum));
    }
    return points;
  }

  List<_CategorySlice> _buildCategoryBreakdown(List<PosTransaction> transactions) {
    final totals = <String, double>{
      'Sembako': 0,
      'Minuman': 0,
      'Makanan': 0,
      'Perawatan': 0,
      'Lainnya': 0,
    };

    for (final trx in transactions) {
      for (final item in trx.items) {
        final rawCat = item.product.category.toLowerCase();
        String bucket = 'Lainnya';
        if (rawCat.contains('sembako') ||
            rawCat.contains('beras') ||
            rawCat.contains('minyak')) {
          bucket = 'Sembako';
        } else if (rawCat.contains('minuman')) {
          bucket = 'Minuman';
        } else if (rawCat.contains('makanan') ||
            rawCat.contains('snack') ||
            rawCat.contains('mie')) {
          bucket = 'Makanan';
        } else if (rawCat.contains('perawatan')) {
          bucket = 'Perawatan';
        }
        totals[bucket] = (totals[bucket] ?? 0) + item.subtotal;
      }
    }

    final grandTotal = totals.values.fold<double>(0.0, (a, b) => a + b);
    return _categoryMeta.map((meta) {
      final val = totals[meta.key] ?? 0.0;
      final pct = grandTotal > 0 ? ((val / grandTotal) * 100).round() : 0;
      return _CategorySlice(
        name: meta.key,
        color: meta.color,
        amount: val,
        percent: pct,
      );
    }).toList();
  }

  String _formatIndoDateShort(DateTime dt) {
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final dName = days[dt.weekday - 1];
    final mName = months[dt.month - 1];
    final hhmm = DateFormat('HH:mm').format(dt);
    return '$dName, ${dt.day} $mName ${dt.year} • $hhmm';
  }

  void _showSalesTableSheet(
    BuildContext context,
    PosProvider pos, {
    int initialTab = 0,
  }) {
    int modalTab = initialTab;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Consumer<PosProvider>(
              builder: (context, provider, _) {
                final transactions = _filterTransactions(
                  provider.transactions,
                  _selectedPeriod,
                );
                final totalOmset = transactions.fold<double>(
                  0.0,
                  (sum, t) => sum + t.totalAmount,
                );
                final totalLaba = transactions.fold<double>(
                  0.0,
                  (sum, t) => sum + t.profit,
                );
                final totalTrx = transactions.length;

                final Map<String, int> qtyMap = {};
                final Map<String, double> revMap = {};
                final Map<String, dynamic> prodMap = {};
                for (final t in transactions) {
                  for (final item in t.items) {
                    qtyMap[item.product.id] =
                        (qtyMap[item.product.id] ?? 0) + item.quantity;
                    revMap[item.product.id] =
                        (revMap[item.product.id] ?? 0) + item.subtotal;
                    prodMap[item.product.id] = item.product;
                  }
                }
                final topSelling = qtyMap.entries
                    .map(
                      (e) => <String, dynamic>{
                        'product': prodMap[e.key],
                        'quantity': e.value,
                        'revenue': revMap[e.key] ?? 0.0,
                      },
                    )
                    .toList()
                  ..sort(
                    (a, b) => (b['quantity'] as int).compareTo(a['quantity'] as int),
                  );

                return Container(
                  height: MediaQuery.of(context).size.height * 0.90,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppColors.maduraRed.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.receipt_long_rounded,
                                      color: AppColors.maduraRed,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Rincian Omset & Riwayat Penjualan',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.onSurface,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          'Periode: $_selectedPeriod • $totalTrx Transaksi',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.onSurfaceVariant,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, size: 20, color: AppColors.textMuted),
                              onPressed: () => Navigator.pop(ctx),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.borderLight),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Total Omset',
                                      style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                                    ),
                                    const SizedBox(height: 2),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        _formatRpSpaced(totalOmset),
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.maduraRed,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(width: 1, height: 28, color: Colors.grey.shade300),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Laba Bersih',
                                        style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                                      ),
                                      const SizedBox(height: 2),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          _formatRpSpaced(totalLaba),
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.secondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Container(width: 1, height: 28, color: Colors.grey.shade300),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Total Nota',
                                        style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                                      ),
                                      const SizedBox(height: 2),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          '$totalTrx Nota',
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.onSurface,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              _buildModalTabButton(
                                icon: Icons.table_chart_outlined,
                                label: 'Tabel Penjualan',
                                active: modalTab == 0,
                                onTap: () => setModalState(() => modalTab = 0),
                              ),
                              _buildModalTabButton(
                                icon: Icons.receipt_long,
                                label: 'Per Nota',
                                active: modalTab == 1,
                                onTap: () => setModalState(() => modalTab = 1),
                              ),
                              _buildModalTabButton(
                                icon: Icons.inventory_2_outlined,
                                label: 'Barang Terjual',
                                active: modalTab == 2,
                                onTap: () => setModalState(() => modalTab = 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Divider(height: 1),
                      Expanded(
                        child: modalTab == 0
                            ? _buildSalesDataTable(transactions)
                            : modalTab == 1
                                ? _buildReceiptHistoryList(context, transactions)
                                : _buildSoldItemsList(topSelling, totalOmset),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLowest,
                          border: Border(top: BorderSide(color: Colors.grey.shade200)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total $totalTrx Transaksi Terdata',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              'Grand Total: ${_formatRpSpaced(totalOmset)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.maduraRed,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildModalTabButton({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: active
                ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)]
                : null,
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: active ? AppColors.maduraRed : AppColors.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: active ? FontWeight.bold : FontWeight.w500,
                    color: active ? AppColors.maduraRed : AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSalesDataTable(List<PosTransaction> transactions) {
    if (transactions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined, size: 48, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            const Text(
              'Belum ada data penjualan pada periode ini.',
              style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(AppColors.surfaceContainerLow),
          headingTextStyle: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: AppColors.onSurface,
          ),
          dataTextStyle: const TextStyle(fontSize: 11.5, color: AppColors.onSurface),
          horizontalMargin: 12,
          columnSpacing: 18,
          columns: const [
            DataColumn(label: Text('No / Jam')),
            DataColumn(label: Text('No. Invoice')),
            DataColumn(label: Text('Barang Terjual')),
            DataColumn(label: Text('Metode')),
            DataColumn(label: Text('Omset')),
            DataColumn(label: Text('Laba')),
            DataColumn(label: Text('Aksi')),
          ],
          rows: transactions.asMap().entries.map((entry) {
            final index = entry.key + 1;
            final trx = entry.value;
            final itemsSummary = trx.items
                .map((it) => '${it.product.name} (x${it.quantity})')
                .join(', ');

            Color payColor = AppColors.maduraRed;
            if (trx.paymentMethod == 'QRIS') payColor = AppColors.secondary;
            if (trx.paymentMethod == 'Transfer') payColor = AppColors.tertiary;

            return DataRow(
              cells: [
                DataCell(
                  Text(
                    '#$index • ${DateFormatter.formatTimeOnly(trx.timestamp)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                DataCell(
                  Text(
                    trx.invoiceNumber,
                    style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.maduraRed),
                  ),
                ),
                DataCell(
                  Container(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: Text(
                      itemsSummary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ),
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: payColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      trx.paymentMethod,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: payColor,
                      ),
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    _formatRpSpaced(trx.totalAmount),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataCell(
                  Text(
                    _formatRpSpaced(trx.profit),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondary),
                  ),
                ),
                DataCell(
                  IconButton(
                    icon: const Icon(Icons.receipt_long, size: 18, color: AppColors.maduraRed),
                    tooltip: 'Buka Struk',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ReceiptScreen(transaction: trx),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildReceiptHistoryList(BuildContext context, List<PosTransaction> transactions) {
    if (transactions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined, size: 40, color: Colors.grey.shade300),
            const SizedBox(height: 8),
            const Text(
              'Belum ada transaksi pada periode ini.',
              style: TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      physics: const BouncingScrollPhysics(),
      itemCount: transactions.length,
      itemBuilder: (context, index) => _buildTransactionCard(context, transactions[index]),
    );
  }

  Widget _buildSoldItemsList(List<Map<String, dynamic>> topSelling, double omset) {
    if (topSelling.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 40, color: Colors.grey.shade300),
            const SizedBox(height: 8),
            const Text(
              'Belum ada barang yang terjual pada periode ini.',
              style: TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      physics: const BouncingScrollPhysics(),
      itemCount: topSelling.length,
      itemBuilder: (context, index) {
        final entry = topSelling[index];
        final product = entry['product'];
        final qty = entry['quantity'] as int;
        final rev = entry['revenue'] as double;
        final pct = omset > 0 ? (rev / omset) * 100 : 0.0;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: ProductImage(
                  imageUrl: product.imageUrl,
                  width: 44,
                  height: 44,
                  fit: BoxFit.contain,
                  iconSize: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${product.category} • Harga: ${_formatRpSpaced(product.sellPrice)}/${product.unit}',
                      style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.secondary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Terjual: $qty ${product.unit}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.secondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '(${pct.toStringAsFixed(1)}% omset)',
                          style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Total Omset',
                    style: TextStyle(fontSize: 10, color: AppColors.textMuted),
                  ),
                  Text(
                    _formatRpSpaced(rev),
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.maduraRed,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTransactionCard(BuildContext context, PosTransaction trx) {
    Color payColor = AppColors.maduraRed;
    if (trx.paymentMethod == 'QRIS') payColor = AppColors.secondary;
    if (trx.paymentMethod == 'Transfer') payColor = AppColors.tertiary;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(Icons.receipt, size: 16, color: AppColors.maduraRed),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          trx.invoiceNumber,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      DateFormatter.formatDateTime(trx.timestamp),
                      style: const TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: payColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        trx.paymentMethod,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: payColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.shopping_bag_outlined, size: 14, color: AppColors.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      'Rincian Pembelian (${trx.totalItemCount} Barang):',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...trx.items.map((it) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: ProductImage(
                            imageUrl: it.product.imageUrl,
                            width: 28,
                            height: 28,
                            fit: BoxFit.contain,
                            iconSize: 14,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                it.product.name,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '${it.quantity} ${it.product.unit} x ${_formatRpSpaced(it.product.sellPrice)}',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _formatRpSpaced(it.subtotal),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  );
                }),
                if (trx.plasticFee > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Row(
                            children: [
                              Icon(Icons.shopping_bag, size: 14, color: AppColors.textMuted),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Kantong Kresek Ramah Lingkungan',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatRpSpaced(trx.plasticFee),
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Total: ${_formatRpSpaced(trx.totalAmount)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.maduraRed,
                          ),
                        ),
                      ),
                      Text(
                        'Kasir: ${trx.cashierName} • Laba: ${_formatRpSpaced(trx.profit)}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReceiptScreen(transaction: trx),
                      ),
                    );
                  },
                  icon: const Icon(Icons.receipt_long, size: 14, color: AppColors.maduraRed),
                  label: const Text(
                    'Buka Struk',
                    style: TextStyle(fontSize: 11.5, color: AppColors.maduraRed),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    backgroundColor: AppColors.maduraRed.withValues(alpha: 0.08),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pos = Provider.of<PosProvider>(context);
    final isSmall = ResponsiveHelper.isSmallScreen(context);
    final topPad = MediaQuery.of(context).padding.top;

    final filtered = _filterTransactions(pos.transactions, _selectedPeriod);
    final prevFiltered = _previousPeriodTransactions(pos.transactions, _selectedPeriod);

    final totalOmset = filtered.fold<double>(0.0, (sum, t) => sum + t.totalAmount);
    final prevOmset = prevFiltered.fold<double>(0.0, (sum, t) => sum + t.totalAmount);

    final trxCount = filtered.length;
    final prevTrxCount = prevFiltered.length;

    final aov = trxCount > 0 ? totalOmset / trxCount : 0.0;
    final prevAov = prevTrxCount > 0 ? prevOmset / prevTrxCount : 0.0;

    final totalItems = filtered.fold<int>(0, (sum, t) => sum + t.totalItemCount);
    final prevItems = prevFiltered.fold<int>(0, (sum, t) => sum + t.totalItemCount);

    final netProfit = filtered.fold<double>(0.0, (sum, t) => sum + t.profit);
    final prevProfit = prevFiltered.fold<double>(0.0, (sum, t) => sum + t.profit);

    final omsetGrowth = _calcGrowthPercent(totalOmset, prevOmset);
    final trxGrowth = _calcGrowthPercent(trxCount.toDouble(), prevTrxCount.toDouble());
    final aovGrowth = _calcGrowthPercent(aov, prevAov);
    final itemGrowth = _calcGrowthPercent(totalItems.toDouble(), prevItems.toDouble());
    final profitGrowth = _calcGrowthPercent(netProfit, prevProfit);

    final chartPoints = _buildChartPoints(pos.transactions, _chartDays);
    final categorySlices = _buildCategoryBreakdown(filtered);
    final recentTrx = filtered.take(3).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F9),
      body: Stack(
        children: [
          // Bottom subtle red-yellow decorative ribbon matching reference
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 44,
            child: IgnorePointer(
              child: CustomPaint(painter: _LaporanBottomRibbonPainter()),
            ),
          ),
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // 1. TOP CURVED TOKO MADURA HEADER + OVERLAPPING TOTAL OMSET HERO CARD
              SliverToBoxAdapter(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Red & Yellow curved background banner
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: topPad + 188,
                      child: CustomPaint(
                        painter: _LaporanHeaderBgPainter(),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, topPad + 8, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Top row: Circular Back + Logo TOKO MADURA + Period Pill
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () => Navigator.maybePop(context),
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.14),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.arrow_back_rounded,
                                    color: Color(0xFFD01119),
                                    size: 20,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        const MaduraSpeedCartLogo(
                                          width: 32,
                                          height: 25,
                                          cartColor: Colors.white,
                                          streakColor: Color(0xFFFFEA00),
                                        ),
                                        const SizedBox(width: 6),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'TOKO',
                                              style: GoogleFonts.poppins(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                                fontStyle: FontStyle.italic,
                                                color: Colors.white,
                                                height: 0.95,
                                              ),
                                            ),
                                            Text(
                                              'MADURA',
                                              style: GoogleFonts.poppins(
                                                fontSize: isSmall ? 15.5 : 17.5,
                                                fontWeight: FontWeight.w900,
                                                fontStyle: FontStyle.italic,
                                                color: const Color(0xFFFFEA00),
                                                height: 0.96,
                                                letterSpacing: 0.3,
                                              ),
                                            ),
                                            SizedBox(
                                              width: isSmall ? 72 : 82,
                                              height: 5,
                                              child: const CustomPaint(
                                                painter: YellowSwooshUnderlinePainter(),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      'Murah • Lengkap • Dekat',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: 8.5,
                                        color: Colors.white.withValues(alpha: 0.95),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (val) {
                                  setState(() {
                                    _selectedPeriod = val;
                                    if (val == '7 Hari') _chartDays = 7;
                                    if (val == '30 Hari') _chartDays = 30;
                                    if (val == '90 Hari') _chartDays = 90;
                                  });
                                },
                                itemBuilder: (_) => _periodOptions
                                    .map(
                                      (p) => PopupMenuItem<String>(
                                        value: p,
                                        child: Text(
                                          p,
                                          style: GoogleFonts.poppins(
                                            fontSize: 12.5,
                                            fontWeight: p == _selectedPeriod
                                                ? FontWeight.bold
                                                : FontWeight.w500,
                                            color: p == _selectedPeriod
                                                ? AppColors.maduraRed
                                                : AppColors.onSurface,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.24),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.45),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.calendar_today_outlined,
                                        size: 13,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        _selectedPeriod,
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 15,
                                        color: Colors.white,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Page Title Row
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.bar_chart_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Laporan Omset Keuangan',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: isSmall ? 16 : 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        height: 1.15,
                                      ),
                                    ),
                                    Text(
                                      'Ringkasan penjualan dan keuangan toko Anda',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: 11.2,
                                        color: Colors.white.withValues(alpha: 0.92),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // 2. TOTAL OMSET HERO CARD
                          InkWell(
                            onTap: () => _showSalesTableSheet(context, pos),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.06),
                                    blurRadius: 14,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Total Omset',
                                          style: GoogleFonts.poppins(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w500,
                                            color: const Color(0xFF475569),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            _formatRpSpaced(totalOmset),
                                            style: GoogleFonts.poppins(
                                              fontSize: isSmall ? 21 : 24,
                                              fontWeight: FontWeight.w800,
                                              color: const Color(0xFF0F172A),
                                              height: 1.15,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Wrap(
                                          crossAxisAlignment: WrapCrossAlignment.center,
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            _buildGrowthPill(omsetGrowth),
                                            Text(
                                              _selectedPeriod == 'Semua'
                                                  ? 'seluruh transaksi'
                                                  : 'vs periode sebelumnya',
                                              style: GoogleFonts.poppins(
                                                fontSize: 10.5,
                                                color: const Color(0xFF64748B),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.asset(
                                      'assets/images/laporan_omset_hero.png',
                                      width: isSmall ? 102 : 120,
                                      height: isSmall ? 70 : 82,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => Container(
                                        width: 80,
                                        height: 70,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFF1F2),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: const Icon(
                                          Icons.point_of_sale_rounded,
                                          color: AppColors.maduraRed,
                                          size: 38,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // 3. 2x2 METRIC CARDS GRID
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildKpiTile(
                              icon: Icons.shopping_cart_rounded,
                              title: 'Jumlah Transaksi',
                              value: '$trxCount Transaksi',
                              growth: trxGrowth,
                              isSmall: isSmall,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildKpiTile(
                              icon: Icons.list_alt_rounded,
                              title: 'Rata-rata Belanja',
                              value: _formatRpSpaced(aov),
                              growth: aovGrowth,
                              isSmall: isSmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _buildKpiTile(
                              icon: Icons.inventory_2_rounded,
                              title: 'Produk Terjual',
                              value: '${CurrencyFormatter.formatShortNumber(totalItems)} Item',
                              growth: itemGrowth,
                              isSmall: isSmall,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildKpiTile(
                              icon: Icons.account_balance_wallet_rounded,
                              title: 'Laba Bersih',
                              value: _formatRpSpaced(netProfit),
                              growth: profitGrowth,
                              isSmall: isSmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // 4. GRAFIK OMSET CARD
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.045),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.bar_chart_rounded,
                              color: Color(0xFFD01119),
                              size: 20,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Grafik Omset',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            _buildChartRangeChip(7, '7 Hari'),
                            const SizedBox(width: 4),
                            _buildChartRangeChip(30, '30 Hari'),
                            const SizedBox(width: 4),
                            _buildChartRangeChip(90, '90 Hari'),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 175,
                          child: _OmsetLineChart(
                            points: chartPoints,
                            badgeText: _formatRpSpaced(
                              chartPoints.fold<double>(0.0, (a, b) => a + b.value),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 5. PENJUALAN PER KATEGORI CARD
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.045),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFD01119),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Icon(
                                Icons.receipt_rounded,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Penjualan per Kategori',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => _showSalesTableSheet(context, pos, initialTab: 2),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Lihat Detail',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFFD01119),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Color(0xFFD01119),
                                    size: 16,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: isSmall ? 96 : 110,
                              height: isSmall ? 96 : 110,
                              child: CustomPaint(
                                painter: _CategoryDonutPainter(
                                  slices: categorySlices,
                                ),
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        totalOmset > 0 ? '100%' : '0%',
                                        style: GoogleFonts.poppins(
                                          fontSize: isSmall ? 14 : 15.5,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF0F172A),
                                          height: 1.05,
                                        ),
                                      ),
                                      Text(
                                        'Total',
                                        style: GoogleFonts.poppins(
                                          fontSize: 10,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                children: categorySlices.map((s) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 3.5),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: s.color,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 7),
                                        Expanded(
                                          flex: 4,
                                          child: Text(
                                            s.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.poppins(
                                              fontSize: 11.2,
                                              color: const Color(0xFF334155),
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        SizedBox(
                                          width: 34,
                                          child: Text(
                                            '${s.percent}%',
                                            textAlign: TextAlign.right,
                                            style: GoogleFonts.poppins(
                                              fontSize: 11.2,
                                              fontWeight: FontWeight.bold,
                                              color: const Color(0xFF0F172A),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          flex: 5,
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerRight,
                                            child: Text(
                                              _formatRpSpaced(s.amount),
                                              style: GoogleFonts.poppins(
                                                fontSize: 11.2,
                                                fontWeight: FontWeight.w600,
                                                color: const Color(0xFF1E293B),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 6. TRANSAKSI TERBARU CARD
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 54),
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFFC80C16), Color(0xFFE52D27)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Transaksi Terbaru',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () => _showSalesTableSheet(context, pos, initialTab: 1),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Lihat Semua',
                                      style: GoogleFonts.poppins(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (recentTrx.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 36,
                                  color: Colors.grey.shade300,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Belum ada transaksi pada periode $_selectedPeriod.',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ...recentTrx.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final trx = entry.value;
                            return Column(
                              children: [
                                if (idx > 0)
                                  Divider(
                                    height: 1,
                                    indent: 14,
                                    endIndent: 14,
                                    color: Colors.grey.shade200,
                                  ),
                                InkWell(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ReceiptScreen(transaction: trx),
                                      ),
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 11,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 34,
                                          height: 34,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFF1F2),
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(
                                              color: const Color(0xFFFECDD3),
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.receipt_long_rounded,
                                            color: Color(0xFFD01119),
                                            size: 18,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Transaksi #${trx.invoiceNumber}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.poppins(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  color: const Color(0xFF0F172A),
                                                ),
                                              ),
                                              Text(
                                                _formatIndoDateShort(trx.timestamp),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.poppins(
                                                  fontSize: 10,
                                                  color: const Color(0xFF64748B),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDCFCE7),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            'Berhasil',
                                            style: GoogleFonts.poppins(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: const Color(0xFF15803D),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _formatRpSpaced(trx.totalAmount),
                                          style: GoogleFonts.poppins(
                                            fontSize: 12.2,
                                            fontWeight: FontWeight.w800,
                                            color: const Color(0xFF0F172A),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGrowthPill(double? growth) {
    final isNegative = growth != null && growth < 0;
    final bgColor = isNegative ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7);
    final fgColor = isNegative ? const Color(0xFFB91C1C) : const Color(0xFF15803D);
    final label = growth == null
        ? 'Baru'
        : '${growth >= 0 ? '+' : ''}${growth.toStringAsFixed(1)}%';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isNegative ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
            size: 11,
            color: fgColor,
          ),
          const SizedBox(width: 2),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiTile({
    required IconData icon,
    required String title,
    required String value,
    required double? growth,
    required bool isSmall,
  }) {
    return Container(
      padding: EdgeInsets.all(isSmall ? 10 : 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: isSmall ? 34 : 38,
            height: isSmall ? 34 : 38,
            decoration: const BoxDecoration(
              color: Color(0xFFD9161E),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: isSmall ? 18 : 20),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 10.2,
                    color: const Color(0xFF475569),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 1),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: GoogleFonts.poppins(
                      fontSize: isSmall ? 13 : 14.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                _buildGrowthPill(growth),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartRangeChip(int days, String label) {
    final active = _chartDays == days;
    return GestureDetector(
      onTap: () => setState(() => _chartDays = days),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFD01119) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: active ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }
}

class _OmsetPoint {
  final String label;
  final double value;
  const _OmsetPoint({required this.label, required this.value});
}

class _CategoryMeta {
  final String key;
  final Color color;
  const _CategoryMeta({required this.key, required this.color});
}

class _CategorySlice {
  final String name;
  final Color color;
  final double amount;
  final int percent;
  const _CategorySlice({
    required this.name,
    required this.color,
    required this.amount,
    required this.percent,
  });
}

class _LaporanHeaderBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Yellow lower edge accent curve
    final yellowPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFD600), Color(0xFFFFEA00)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final yellowPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.72)
      ..quadraticBezierTo(w * 0.55, h * 0.90, 0, h * 0.96)
      ..close();
    canvas.drawPath(yellowPath, yellowPaint);

    // Main red curved gradient over top
    final redPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFBA0C16), Color(0xFFE31B23)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final redPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.65)
      ..quadraticBezierTo(w * 0.52, h * 0.85, 0, h * 0.91)
      ..close();
    canvas.drawPath(redPath, redPaint);

    // Subtle decorative red wave highlight in top right
    final wavePaint = Paint()..color = Colors.white.withValues(alpha: 0.06);
    final wavePath = Path()
      ..moveTo(w * 0.45, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.46)
      ..quadraticBezierTo(w * 0.70, h * 0.36, w * 0.45, 0)
      ..close();
    canvas.drawPath(wavePath, wavePaint);
  }

  @override
  bool shouldRepaint(covariant _LaporanHeaderBgPainter oldDelegate) => false;
}

class _LaporanBottomRibbonPainter extends CustomPainter {
  const _LaporanBottomRibbonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final yellowPaint = Paint()
      ..color = const Color(0xFFFFD600);
    final yellowPath = Path()
      ..moveTo(0, h * 0.35)
      ..quadraticBezierTo(w * 0.35, h * 0.92, w * 0.75, h * 0.45)
      ..quadraticBezierTo(w * 0.90, h * 0.28, w, h * 0.35)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(yellowPath, yellowPaint);

    final redPaint = Paint()
      ..color = const Color(0xFFD01119);
    final redPath = Path()
      ..moveTo(0, h * 0.58)
      ..quadraticBezierTo(w * 0.40, h * 1.02, w * 0.82, h * 0.58)
      ..quadraticBezierTo(w * 0.93, h * 0.46, w, h * 0.55)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(redPath, redPaint);
  }

  @override
  bool shouldRepaint(covariant _LaporanBottomRibbonPainter oldDelegate) => false;
}

class _OmsetLineChart extends StatelessWidget {
  final List<_OmsetPoint> points;
  final String badgeText;

  const _OmsetLineChart({
    required this.points,
    required this.badgeText,
  });

  String _formatAxisLabel(double val) {
    if (val <= 0) return '0';
    if (val >= 1000000) {
      final jt = val / 1000000;
      return jt % 1 == 0 ? '${jt.toInt()} jt' : '${jt.toStringAsFixed(1)} jt';
    }
    if (val >= 1000) {
      return '${(val / 1000).round()} rb';
    }
    return '${val.round()}';
  }

  @override
  Widget build(BuildContext context) {
    final rawMax = points.fold<double>(0.0, (m, p) => math.max(m, p.value));
    final niceMax = _computeNiceCeiling(rawMax);

    return LayoutBuilder(
      builder: (context, constraints) {
        return CustomPaint(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          painter: _OmsetLineChartPainter(
            points: points,
            maxValue: niceMax,
            badgeText: badgeText,
            formatAxis: _formatAxisLabel,
          ),
        );
      },
    );
  }

  double _computeNiceCeiling(double rawMax) {
    if (rawMax <= 0) return 400000;
    final step = rawMax / 4;
    final magnitude = math.pow(10, (math.log(step) / math.ln10).floor()).toDouble();
    final norm = step / magnitude;
    double niceNorm;
    if (norm <= 1) {
      niceNorm = 1;
    } else if (norm <= 2) {
      niceNorm = 2;
    } else if (norm <= 5) {
      niceNorm = 5;
    } else {
      niceNorm = 10;
    }
    return niceNorm * magnitude * 4;
  }
}

class _OmsetLineChartPainter extends CustomPainter {
  final List<_OmsetPoint> points;
  final double maxValue;
  final String badgeText;
  final String Function(double) formatAxis;

  _OmsetLineChartPainter({
    required this.points,
    required this.maxValue,
    required this.badgeText,
    required this.formatAxis,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const leftMargin = 42.0;
    const rightMargin = 14.0;
    const topMargin = 24.0;
    const bottomMargin = 22.0;

    final chartW = size.width - leftMargin - rightMargin;
    final chartH = size.height - topMargin - bottomMargin;
    if (chartW <= 0 || chartH <= 0) return;

    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;

    final labelStyle = GoogleFonts.poppins(
      fontSize: 9.5,
      color: const Color(0xFF475569),
      fontWeight: FontWeight.w500,
    );

    // 4 horizontal intervals (5 ticks: 0..4)
    for (int i = 0; i <= 4; i++) {
      final ratio = i / 4;
      final y = topMargin + chartH * (1 - ratio);
      canvas.drawLine(
        Offset(leftMargin, y),
        Offset(leftMargin + chartW, y),
        gridPaint,
      );
      final tp = TextPainter(
        text: TextSpan(text: formatAxis(maxValue * ratio), style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftMargin - tp.width - 6, y - tp.height / 2));
    }

    // Vertical grid lines & points computation
    final offsets = <Offset>[];
    final count = points.length;
    final innerPad = count > 1 ? 10.0 : chartW / 2;
    final usableW = chartW - innerPad * 2;

    for (int i = 0; i < count; i++) {
      final x = count == 1
          ? leftMargin + chartW / 2
          : leftMargin + innerPad + (usableW * i / (count - 1));
      final normY = maxValue > 0 ? (points[i].value / maxValue).clamp(0.0, 1.0) : 0.0;
      final y = topMargin + chartH * (1 - normY);
      offsets.add(Offset(x, y));

      canvas.drawLine(
        Offset(x, topMargin),
        Offset(x, topMargin + chartH),
        gridPaint,
      );

      final xTp = TextPainter(
        text: TextSpan(text: points[i].label, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      xTp.paint(canvas, Offset(x - xTp.width / 2, topMargin + chartH + 5));
    }

    // Area gradient fill under line
    final areaPath = Path()..moveTo(offsets.first.dx, topMargin + chartH);
    for (final pt in offsets) {
      areaPath.lineTo(pt.dx, pt.dy);
    }
    areaPath.lineTo(offsets.last.dx, topMargin + chartH);
    areaPath.close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFFD01119).withValues(alpha: 0.24),
          const Color(0xFFD01119).withValues(alpha: 0.02),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(leftMargin, topMargin, chartW, chartH));
    canvas.drawPath(areaPath, areaPaint);

    // Line stroke
    final linePath = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (int i = 1; i < offsets.length; i++) {
      linePath.lineTo(offsets[i].dx, offsets[i].dy);
    }
    final linePaint = Paint()
      ..color = const Color(0xFFD01119)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, linePaint);

    // Dots
    final dotFill = Paint()..color = const Color(0xFFD01119);
    final whiteRing = Paint()..color = Colors.white;
    for (int i = 0; i < offsets.length - 1; i++) {
      canvas.drawCircle(offsets[i], 3.4, dotFill);
    }

    // Highlighted final dot + floating red total pill badge
    final lastPt = offsets.last;
    canvas.drawCircle(lastPt, 6.2, dotFill);
    canvas.drawCircle(lastPt, 4.5, whiteRing);
    canvas.drawCircle(lastPt, 2.8, dotFill);

    final badgePainter = TextPainter(
      text: TextSpan(
        text: badgeText,
        style: GoogleFonts.poppins(
          fontSize: 9.5,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final pillW = badgePainter.width + 16;
    final pillH = 20.0;
    final pillLeft = (lastPt.dx - pillW / 2)
        .clamp(leftMargin, size.width - rightMargin - pillW);
    final pillTop = math.max(0.0, lastPt.dy - pillH - 10);

    final pillRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(pillLeft, pillTop, pillW, pillH),
      const Radius.circular(10),
    );
    canvas.drawRRect(pillRect, dotFill);
    badgePainter.paint(
      canvas,
      Offset(pillLeft + 8, pillTop + (pillH - badgePainter.height) / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _OmsetLineChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.maxValue != maxValue ||
      oldDelegate.badgeText != badgeText;
}

class _CategoryDonutPainter extends CustomPainter {
  final List<_CategorySlice> slices;

  _CategoryDonutPainter({required this.slices});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 11;
    final strokeW = 20.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final total = slices.fold<double>(0.0, (sum, s) => sum + s.amount);
    if (total <= 0) {
      final emptyPaint = Paint()
        ..color = const Color(0xFFE2E8F0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW;
      canvas.drawArc(rect, 0, math.pi * 2, false, emptyPaint);
      return;
    }

    double startAngle = -math.pi / 2;
    for (final s in slices) {
      if (s.amount <= 0) continue;
      final sweep = (s.amount / total) * math.pi * 2;
      final paint = Paint()
        ..color = s.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _CategoryDonutPainter oldDelegate) =>
      oldDelegate.slices != slices;
}
