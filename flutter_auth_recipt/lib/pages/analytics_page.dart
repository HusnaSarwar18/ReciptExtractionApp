import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/saved_receipt_model.dart';
import '../services/receipt_database_service.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  String _selectedPeriod = 'This Month';
  final ReceiptDatabaseService _dbService = ReceiptDatabaseService();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = _txt(context);

    return Scaffold(
      backgroundColor:
      isDark ? const Color(0xFF050712) : const Color(0xFFF3F4FB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: textColor),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Analytics & Insights',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            initialValue: _selectedPeriod,
            icon: Icon(Icons.calendar_month, color: textColor),
            onSelected: (value) => setState(() => _selectedPeriod = value),
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'This Week', child: Text('This Week')),
              PopupMenuItem(value: 'This Month', child: Text('This Month')),
              PopupMenuItem(
                  value: 'Last 3 Months', child: Text('Last 3 Months')),
              PopupMenuItem(value: 'This Year', child: Text('This Year')),
            ],
          ),
        ],
      ),
      body: StreamBuilder<List<SavedReceipt>>(
        stream: _dbService.getSavedReceipts(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyState();
          }

          final receipts =
          _filterReceiptsByPeriod(snapshot.data!, _selectedPeriod);

          if (receipts.isEmpty) {
            return _buildEmptyState();
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ======= HEADER CARD (PERIOD + TOTAL) =======
                Padding(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: _GlassCard(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: Theme.of(context).brightness ==
                              Brightness.dark
                              ? const [
                            Color(0xFF1D2438),
                            Color(0xFF111827),
                            Color(0xFF0B1220),
                          ]
                              : const [
                            Color(0xFF4F46E5),
                            Color(0xFF6366F1),
                            Color(0xFF22C55E),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedPeriod,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.85),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'PKR ${_calculateTotal(receipts).toStringAsFixed(0)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.receipt_long,
                                  size: 16,
                                  color: Colors.white.withOpacity(0.85)),
                              const SizedBox(width: 4),
                              Text(
                                '${receipts.length} receipts',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white.withOpacity(0.85),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                // ======= QUICK STATS =======
                _buildSectionTitle('Snapshot'),
                _buildQuickStats(receipts),

                const SizedBox(height: 20),

                // ======= PIE CHART =======
                _buildSectionTitle('Spending by Category'),
                _buildPieChart(receipts),

                const SizedBox(height: 20),

                // ======= LINE CHART =======
                _buildSectionTitle('Daily Spending Trend'),
                _buildLineChart(receipts),

                const SizedBox(height: 20),

                // ======= TOP MERCHANTS =======
                _buildSectionTitle('Top Merchants'),
                _buildTopMerchants(receipts),

                const SizedBox(height: 20),

                // ======= CATEGORY BREAKDOWN LIST =======
                _buildSectionTitle('Category Breakdown'),
                _buildCategoryBreakdown(receipts),
              ],
            ),
          );
        },
      ),
    );
  }

  // ================== EMPTY STATE ==================
  Widget _buildEmptyState() {
    final textColor = _txt(context);
    final muted = _muted(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _GlassCard(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _focusBorder(context).withOpacity(0.18),
                      _focusBorder(context).withOpacity(0.08),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(
                  Icons.analytics_outlined,
                  size: 52,
                  color: Colors.white.withOpacity(0.96),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'No analytics yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Upload and save some receipts to see spending insights for your selected period.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ================== SECTION TITLE ==================
  Widget _buildSectionTitle(String title) {
    final textColor = _txt(context);
    final muted = _muted(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.circle, size: 4, color: muted),
        ],
      ),
    );
  }

  // ================== QUICK STATS ==================
  Widget _buildQuickStats(List<SavedReceipt> receipts) {
    final total = _calculateTotal(receipts);
    final avgAmount = receipts.isEmpty ? 0 : total / receipts.length;
    final maxReceipt = receipts.reduce(
            (a, b) => (a.totalAmount ?? 0) > (b.totalAmount ?? 0) ? a : b);
    final categories = receipts.map((r) => r.category).toSet().length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              label: 'Average',
              value: 'PKR ${avgAmount.toStringAsFixed(0)}',
              icon: Icons.trending_flat,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildStatCard(
              label: 'Highest',
              value: 'PKR ${(maxReceipt.totalAmount ?? 0).toStringAsFixed(0)}',
              icon: Icons.trending_up,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildStatCard(
              label: 'Categories',
              value: categories.toString(),
              icon: Icons.category_outlined,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
  }) {
    final textColor = _txt(context);
    final muted = _muted(context);
    final accent = _focusBorder(context);

    return _GlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: accent.withOpacity(0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: accent, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================== PIE CHART (DONUT) ==================
  Widget _buildPieChart(List<SavedReceipt> receipts) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = _txt(context);
    final muted = _muted(context);

    final categoryTotals = <String, double>{};
    for (var receipt in receipts) {
      double amount = receipt.totalAmount ?? 0;
      if (receipt.currency != null && receipt.currency != 'PKR') {
        amount = _convertToPKR(amount, receipt.currency!);
      }
      final key = receipt.category.isEmpty ? 'other' : receipt.category;
      categoryTotals[key] = (categoryTotals[key] ?? 0) + amount;
    }

    if (categoryTotals.isEmpty) {
      return const SizedBox.shrink();
    }

    final total = _calculateTotal(receipts);
    final sections = <PieChartSectionData>[];
    categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value))
      ..forEach((entry) {
        final pct = total == 0 ? 0 : (entry.value / total) * 100;
        sections.add(
          PieChartSectionData(
            value: entry.value,
            color: _getCategoryColor(entry.key),
            radius: 70,
            showTitle: pct >= 7, // only show label if slice is big enough
            title: '${pct.toStringAsFixed(0)}%',
            titleStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        );
      });

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: _GlassCard(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 260,
          child: Row(
            children: [
              // Donut chart with centered text
              Expanded(
                flex: 3,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sections: sections,
                        sectionsSpace: 2,
                        centerSpaceRadius: 48,
                        borderData: FlBorderData(show: false),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Total',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: muted,
                          ),
                        ),
                        Text(
                          'PKR ${total.toStringAsFixed(0)}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: textColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              // Clean legend on right
              Expanded(
                flex: 4,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: categoryTotals.entries
                        .toList()
                        .map((entry) {
                      final pct =
                      total == 0 ? 0 : (entry.value / total) * 100;
                      final color = _getCategoryColor(entry.key);
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                entry.key.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: textColor,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${pct.toStringAsFixed(0)}%',
                              style: TextStyle(
                                fontSize: 11,
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                      );
                    })
                        .toList()
                        .cast<Widget>(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ================== LINE CHART ==================
  Widget _buildLineChart(List<SavedReceipt> receipts) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = _txt(context);
    final muted = _muted(context);

    final dailyTotals = <DateTime, double>{};
    for (var receipt in receipts) {
      final date = receipt.date != null && receipt.date!.trim().isNotEmpty
          ? DateTime.tryParse(receipt.date!)?.copyWith(
        hour: 0,
        minute: 0,
        second: 0,
        millisecond: 0,
        microsecond: 0,
      )
          : receipt.savedAt.copyWith(
        hour: 0,
        minute: 0,
        second: 0,
        millisecond: 0,
        microsecond: 0,
      );
      if (date != null) {
        double amount = receipt.totalAmount ?? 0;
        if (receipt.currency != null && receipt.currency != 'PKR') {
          amount = _convertToPKR(amount, receipt.currency!);
        }
        dailyTotals[date] = (dailyTotals[date] ?? 0) + amount;
      }
    }

    final sortedDates = dailyTotals.keys.toList()..sort();
    if (sortedDates.isEmpty) return const SizedBox.shrink();

    final spots = sortedDates.asMap().entries.map((entry) {
      return FlSpot(
        entry.key.toDouble(),
        dailyTotals[entry.value]!,
      );
    }).toList();

    final accent = _focusBorder(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: _GlassCard(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 260,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: spots.length > 1 ? null : 1,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: muted.withOpacity(0.20),
                  strokeWidth: 0.7,
                ),
              ),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (value, meta) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Text(
                          value.toInt().toString(),
                          style: TextStyle(
                            fontSize: 9.5,
                            color: muted,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 26,
                    interval: (spots.length / 4).clamp(1, 999).toDouble(),
                    getTitlesWidget: (value, meta) {
                      if (value.toInt() < 0 ||
                          value.toInt() >= sortedDates.length) {
                        return const SizedBox.shrink();
                      }
                      final date = sortedDates[value.toInt()];
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          DateFormat('MMM d').format(date),
                          style: TextStyle(
                            fontSize: 9.5,
                            color: muted,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  color: accent,
                  barWidth: 2.6,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (spot, percent, bar, index) {
                      return FlDotCirclePainter(
                        radius: 2.5,
                        color: Colors.white,
                        strokeWidth: 1.4,
                        strokeColor: accent,
                      );
                    },
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    color: accent.withOpacity(0.10),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ================== TOP MERCHANTS ==================
  Widget _buildTopMerchants(List<SavedReceipt> receipts) {
    final merchantTotals = <String, double>{};
    for (var receipt in receipts) {
      double amount = receipt.totalAmount ?? 0;
      if (receipt.currency != null && receipt.currency != 'PKR') {
        amount = _convertToPKR(amount, receipt.currency!);
      }
      final merchant =
      (receipt.merchant == null || receipt.merchant!.trim().isEmpty)
          ? 'Unknown'
          : receipt.merchant!.trim();
      merchantTotals[merchant] = (merchantTotals[merchant] ?? 0) + amount;
    }

    final sorted = merchantTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top5 = sorted.take(5).toList();

    final textColor = _txt(context);
    final muted = _muted(context);
    final accent = _focusBorder(context);

    if (top5.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: _GlassCard(
        padding: EdgeInsets.zero,
        child: ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: top5.length,
          separatorBuilder: (_, __) => Divider(
            height: 1,
            color: _hairline(context),
          ),
          itemBuilder: (context, index) {
            final entry = top5[index];
            final rank = index + 1;
            return ListTile(
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '#$rank',
                  style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5,
                  ),
                ),
              ),
              title: Text(
                entry.key,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                'PKR ${entry.value.toStringAsFixed(0)}',
                style: TextStyle(fontSize: 12, color: muted),
              ),
            );
          },
        ),
      ),
    );
  }

  // ================== CATEGORY BREAKDOWN LIST ==================
  Widget _buildCategoryBreakdown(List<SavedReceipt> receipts) {
    final categoryTotals = <String, double>{};
    final categoryCounts = <String, int>{};

    for (var receipt in receipts) {
      double amount = receipt.totalAmount ?? 0;
      if (receipt.currency != null && receipt.currency != 'PKR') {
        amount = _convertToPKR(amount, receipt.currency!);
      }
      final key = receipt.category.isEmpty ? 'other' : receipt.category;
      categoryTotals[key] = (categoryTotals[key] ?? 0) + amount;
      categoryCounts[key] = (categoryCounts[key] ?? 0) + 1;
    }

    final sorted = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final textColor = _txt(context);
    final muted = _muted(context);
    final total = _calculateTotal(receipts);

    if (sorted.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: _GlassCard(
        padding: EdgeInsets.zero,
        child: ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: sorted.length,
          separatorBuilder: (_, __) =>
              Divider(height: 1, color: _hairline(context)),
          itemBuilder: (context, index) {
            final entry = sorted[index];
            final count = categoryCounts[entry.key] ?? 0;
            final pct = total == 0 ? 0 : (entry.value / total) * 100;
            final color = _getCategoryColor(entry.key);

            return ListTile(
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getCategoryIcon(entry.key),
                  color: color,
                  size: 20,
                ),
              ),
              title: Text(
                entry.key.toUpperCase(),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '$count receipts • ${pct.toStringAsFixed(1)}%',
                style: TextStyle(fontSize: 11.5, color: muted),
              ),
              trailing: Text(
                'PKR ${entry.value.toStringAsFixed(0)}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: textColor,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ================== FILTER BY PERIOD ==================
  List<SavedReceipt> _filterReceiptsByPeriod(
      List<SavedReceipt> receipts, String period) {
    final now = DateTime.now();
    DateTime startDate;

    switch (period) {
      case 'This Week':
        startDate = now.subtract(Duration(days: now.weekday - 1));
        break;
      case 'This Month':
        startDate = DateTime(now.year, now.month, 1);
        break;
      case 'Last 3 Months':
        startDate = DateTime(now.year, now.month - 3, 1);
        break;
      case 'This Year':
        startDate = DateTime(now.year, 1, 1);
        break;
      default:
        startDate = DateTime(now.year, now.month, 1);
    }

    return receipts.where((r) {
      final date =
      r.date != null && r.date!.trim().isNotEmpty
          ? (DateTime.tryParse(r.date!) ?? r.savedAt)
          : r.savedAt;
      return date.isAfter(startDate.subtract(const Duration(days: 1)));
    }).toList();
  }

  // ================== TOTAL + CONVERSION ==================
  double _calculateTotal(List<SavedReceipt> receipts) {
    return receipts.fold(0.0, (sum, r) {
      double amount = r.totalAmount ?? 0;
      if (r.currency != null && r.currency != 'PKR') {
        amount = _convertToPKR(amount, r.currency!);
      }
      return sum + amount;
    });
  }

  double _convertToPKR(double amount, String currency) {
    final rates = {
      'EUR': 305.0,
      'USD': 278.0,
      'GBP': 352.0,
      'AED': 76.0,
      'SAR': 74.0,
      'INR': 3.3,
      'CAD': 200.0,
      'AUD': 181.0,
      'JPY': 1.85,
      'CNY': 38.5,
    };
    return amount * (rates[currency.toUpperCase()] ?? 1.0);
  }

  // ================== CATEGORY COLORS / ICONS ==================
  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return const Color(0xFFF59E0B);
      case 'restaurant':
        return const Color(0xFFFB6A3D);
      case 'grocery':
        return const Color(0xFF22C55E);
      case 'transport':
        return const Color(0xFF3B82F6);
      case 'shopping':
        return const Color(0xFFEC4899);
      case 'bills':
        return const Color(0xFFEF4444);
      case 'fuel':
        return const Color(0xFFFBBF24);
      case 'pharmacy':
        return const Color(0xFF14B8A6);
      case 'electronics':
        return const Color(0xFF06B6D4);
      case 'clothing':
        return const Color(0xFF6366F1);
      default:
        return const Color(0xFF9CA3AF);
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return Icons.fastfood;
      case 'restaurant':
        return Icons.restaurant;
      case 'grocery':
        return Icons.shopping_cart;
      case 'transport':
        return Icons.directions_car;
      case 'shopping':
        return Icons.shopping_bag;
      case 'bills':
        return Icons.receipt_long;
      case 'fuel':
        return Icons.local_gas_station;
      case 'pharmacy':
        return Icons.local_pharmacy;
      case 'electronics':
        return Icons.devices;
      case 'clothing':
        return Icons.checkroom;
      default:
        return Icons.receipt;
    }
  }
}

// ================== GLASS CARD ==================
class _GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  const _GlassCard({required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    final bg = _cardFill(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: padding ?? const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _hairline(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(
                  Theme.of(context).brightness == Brightness.dark ? 0.24 : 0.06),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

// ================== THEME HELPERS ==================
Color _txt(BuildContext ctx) =>
    Theme.of(ctx).brightness == Brightness.dark
        ? const Color(0xFFDDE3EB)
        : const Color(0xFF0E1328);

Color _muted(BuildContext ctx) =>
    Theme.of(ctx).brightness == Brightness.dark
        ? const Color(0xFFB7C0CE)
        : const Color(0xFF6B7280);

Color _hairline(BuildContext ctx) =>
    Theme.of(ctx).brightness == Brightness.dark
        ? const Color(0x26FFFFFF)
        : const Color(0x1A0E1328);

Color _focusBorder(BuildContext ctx) =>
    Theme.of(ctx).brightness == Brightness.dark
        ? const Color(0xFF3D8BFF)

        : const Color(0xFF6A5AE0);

Color _cardFill(BuildContext ctx) =>
    Theme.of(ctx).brightness == Brightness.dark
        ? const Color(0x1FFFFFFF)
        : Colors.white;
