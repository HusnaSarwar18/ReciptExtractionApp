import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../models/saved_receipt_model.dart';
import '../services/receipt_database_service.dart';
import '../services/preferences_service.dart';
import '../services/currency_service.dart';
import 'receipt_page.dart';

class InsightsPage extends StatefulWidget {
  const InsightsPage({super.key});
  @override
  State<InsightsPage> createState() => _InsightsPageState();
}

class _InsightsPageState extends State<InsightsPage> with TickerProviderStateMixin {
  String _displayCurrency = 'PKR';
  late AnimationController _fadeController;
  late AnimationController _slideController;

  @override
  void initState() {
    super.initState();
    _loadCurrency();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrency() async {
    final prefs = await PreferencesService.getInstance();
    if (!mounted) return;
    setState(() => _displayCurrency = prefs.defaultCurrency);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF050712) : const Color(0xFFF4F5FB),
      body: CustomScrollView(
        slivers: [
          // === BEAUTIFUL GRADIENT APP BAR ===
          SliverAppBar(
            expandedHeight: 180,
            floating: false,
            pinned: true,
            backgroundColor: Colors.transparent,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios_new, color: _txt(context)),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            actions: [
              IconButton(
                tooltip: 'Upload receipt',
                icon: Icon(Icons.add_a_photo_outlined, color: _txt(context)),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ReceiptPage()),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                'Spending Insights',
                style: TextStyle(
                  color: _txt(context),
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              centerTitle: false,
              titlePadding: const EdgeInsets.only(left: 72, bottom: 16),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? [
                            const Color(0xFF1E2430),
                            const Color(0xFF141824),
                            const Color(0xFF0B101A),
                          ]
                        : [
                            const Color(0xFF6A5AE0).withOpacity(0.1),
                            const Color(0xFF36C2CF).withOpacity(0.08),
                            const Color(0xFF2ECC71).withOpacity(0.06),
                          ],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: -50,
                      right: -50,
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              _accent(context).withOpacity(0.15),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // === CONTENT ===
          SliverToBoxAdapter(
            child: StreamBuilder<List<SavedReceipt>>(
              stream: ReceiptDatabaseService().getSavedReceipts(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(48.0),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final receipts = snapshot.data ?? const <SavedReceipt>[];
                if (receipts.isEmpty) {
                  return _buildEmptyState(context);
                }

                return _buildContent(context, receipts);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: _GlassCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    _accent(context).withOpacity(0.2),
                    _accent(context).withOpacity(0.05),
                  ],
                ),
              ),
              child: Icon(Icons.insights, size: 64, color: _accent(context)),
            ),
            const SizedBox(height: 24),
            Text(
              'No insights yet',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: _txt(context),
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Upload a few receipts to unlock trends, categories and merchant analytics.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: _muted(context),
                  ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ReceiptPage()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Add your first receipt'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, List<SavedReceipt> receipts) {
    final now = DateTime.now();
    final last30 = List<DateTime>.generate(
      30,
      (i) => DateTime(now.year, now.month, now.day).subtract(Duration(days: 29 - i)),
    );

    String k(DateTime d) => '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';
    final daily = <String, double>{
      for (final d in last30) k(d): 0.0,
    };

    for (final r in receipts) {
      final d = DateTime(r.savedAt.year, r.savedAt.month, r.savedAt.day);
      if (d.isBefore(last30.first) || d.isAfter(last30.last)) continue;
      final key = k(d);
      daily[key] = (daily[key] ?? 0) +
          CurrencyService.convert(
            r.totalAmount ?? 0,
            r.currency ?? _displayCurrency,
            _displayCurrency,
          );
    }

    final values = last30.map((d) => daily[k(d)] ?? 0.0).toList(growable: false);
    final ma7 = List<double>.generate(values.length, (i) {
      final start = (i - 6).clamp(0, i);
      final slice = values.sublist(start, i + 1);
      return slice.fold<double>(0, (x, y) => x + y) / slice.length;
    });

    final totalLast30 = values.fold<double>(0, (a, b) => a + b);

    // Category totals (this month)
    final catTotals = <String, double>{};
    int countThisMonth = 0;
    for (final r in receipts) {
      if (r.savedAt.year == now.year && r.savedAt.month == now.month) {
        countThisMonth++;
        final amt = CurrencyService.convert(
          r.totalAmount ?? 0,
          r.currency ?? _displayCurrency,
          _displayCurrency,
        );
        final cat = (r.category.isEmpty ? 'other' : r.category).toLowerCase();
        catTotals[cat] = (catTotals[cat] ?? 0) + amt;
      }
    }

    final totalCat = catTotals.values.fold<double>(0, (a, b) => a + b);
    String topCat = '-';
    double topCatVal = 0;
    catTotals.forEach((k, v) {
      if (v > topCatVal) {
        topCatVal = v;
        topCat = k;
      }
    });

    // Top merchants
    final merchTotals = <String, double>{};
    for (final r in receipts) {
      if (r.savedAt.year == now.year && r.savedAt.month == now.month) {
        final merchant = (r.merchant ?? 'Unknown').trim().isEmpty
            ? 'Unknown'
            : (r.merchant ?? 'Unknown').trim();
        final amt = CurrencyService.convert(
          r.totalAmount ?? 0,
          r.currency ?? _displayCurrency,
          _displayCurrency,
        );
        merchTotals[merchant] = (merchTotals[merchant] ?? 0) + amt;
      }
    }

    final topMerch = merchTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top5 = topMerch.take(5).toList();
    final maxTop = top5.isEmpty ? 0.0 : top5.first.value;

    final sym = CurrencyService.symbol(_displayCurrency);
    final avgPerDayThisMonth = now.day == 0 ? 0.0 : (totalCat / now.day);
    final avgPerReceiptThisMonth = countThisMonth == 0 ? 0.0 : (totalCat / countThisMonth);

    // Monthly comparison (last 3 months)
    final monthlyData = <String, double>{};
    for (int i = 0; i < 3; i++) {
      final month = DateTime(now.year, now.month - i, 1);
      final monthKey = '${month.month}/${month.year}';
      double monthTotal = 0;
      for (final r in receipts) {
        if (r.savedAt.year == month.year && r.savedAt.month == month.month) {
          monthTotal += CurrencyService.convert(
            r.totalAmount ?? 0,
            r.currency ?? _displayCurrency,
            _displayCurrency,
          );
        }
      }
      monthlyData[monthKey] = monthTotal;
    }

    return FadeTransition(
      opacity: _fadeController,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.1),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: _slideController,
          curve: Curves.easeOutCubic,
        )),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // === STATISTICS CARDS ===
              _buildStatsCards(context, sym, totalCat, countThisMonth, avgPerDayThisMonth, avgPerReceiptThisMonth),
              const SizedBox(height: 20),

              // === MONTHLY COMPARISON BAR CHART ===
              if (monthlyData.isNotEmpty) ...[
                _buildMonthlyBarChart(context, sym, monthlyData),
                const SizedBox(height: 20),
              ],

              // === LINE CHART: LAST 30 DAYS ===
              _buildLineChart(context, sym, last30, values, ma7, totalLast30),
              const SizedBox(height: 20),

              // === CATEGORY PIE CHART ===
              _buildCategoryChart(context, sym, catTotals, totalCat, topCat),
              const SizedBox(height: 20),

              // === TOP MERCHANTS ===
              _buildTopMerchants(context, sym, top5, maxTop),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsCards(
    BuildContext context,
    String sym,
    double totalCat,
    int countThisMonth,
    double avgPerDay,
    double avgPerReceipt,
  ) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            title: 'This Month',
            value: '$sym ${totalCat.toStringAsFixed(0)}',
            icon: Icons.calendar_today_rounded,
            gradient: [const Color(0xFF6A5AE0), const Color(0xFF8B7FF5)],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            title: 'Receipts',
            value: '$countThisMonth',
            icon: Icons.receipt_long_rounded,
            gradient: [const Color(0xFF36C2CF), const Color(0xFF4DD4E8)],
          ),
        ),
      ],
    );
  }

  Widget _buildMonthlyBarChart(BuildContext context, String sym, Map<String, double> monthlyData) {
    final sortedMonths = monthlyData.entries.toList()
      ..sort((a, b) {
        final aParts = a.key.split('/');
        final bParts = b.key.split('/');
        if (aParts[1] != bParts[1]) return bParts[1].compareTo(aParts[1]);
        return bParts[0].compareTo(aParts[0]);
      });

    final maxValue = sortedMonths.isEmpty ? 1.0 : sortedMonths.map((e) => e.value).reduce((a, b) => a > b ? a : b);

    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6A5AE0).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.bar_chart_rounded, color: Color(0xFF6A5AE0), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Monthly Comparison',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: _txt(context),
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxValue * 1.2,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => _accent(context),
                    tooltipRoundedRadius: 8,
                    tooltipPadding: const EdgeInsets.all(8),
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= sortedMonths.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            sortedMonths[index].key,
                            style: TextStyle(
                              fontSize: 11,
                              color: _muted(context),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 50,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          '$sym ${value.toInt()}',
                          style: TextStyle(
                            fontSize: 10,
                            color: _muted(context),
                          ),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxValue / 4,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: _grid(context),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: sortedMonths.asMap().entries.map((entry) {
                  final index = entry.key;
                  final monthData = entry.value;
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: monthData.value,
                        width: 28,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            const Color(0xFF6A5AE0),
                            const Color(0xFF36C2CF),
                          ],
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLineChart(
    BuildContext context,
    String sym,
    List<DateTime> last30,
    List<double> values,
    List<double> ma7,
    double totalLast30,
  ) {
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF36C2CF).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.show_chart_rounded, color: Color(0xFF36C2CF), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Last 30 Days',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: _txt(context),
                          ),
                    ),
                    Text(
                      '$sym ${totalLast30.toStringAsFixed(0)} total',
                      style: TextStyle(
                        fontSize: 12,
                        color: _muted(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Daily spend with 7-day moving average',
            style: TextStyle(fontSize: 12, color: _muted(context)),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 280,
            child: LineChart(
              LineChartData(
                minY: 0,
                gridData: FlGridData(
                  show: true,
                  horizontalInterval: _niceInterval(values),
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (v) => FlLine(
                    color: _grid(context),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 50,
                      interval: _niceInterval(values),
                      getTitlesWidget: (v, _) => Text(
                        '$sym ${v.toInt()}',
                        style: TextStyle(fontSize: 10, color: _muted(context)),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 5,
                      getTitlesWidget: (v, meta) {
                        final i = v.toInt();
                        if (i < 0 || i >= last30.length || i % 5 != 0) {
                          return const SizedBox.shrink();
                        }
                        final d = last30[i];
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${d.month}/${d.day}',
                            style: TextStyle(fontSize: 10, color: _muted(context)),
                          ),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                lineTouchData: LineTouchData(
                  enabled: true,
                  touchTooltipData: LineTouchTooltipData(
                    tooltipRoundedRadius: 12,
                    tooltipPadding: const EdgeInsets.all(12),
                    getTooltipItems: (spots) => spots.map((s) {
                      final i = s.x.toInt().clamp(0, last30.length - 1);
                      final d = last30[i];
                      return LineTooltipItem(
                        '${d.month}/${d.day}\n$sym ${s.y.toStringAsFixed(0)}',
                        TextStyle(
                          color: _txt(context),
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      );
                    }).toList(),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border.all(color: _grid(context), width: 1),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: _series(values),
                    isCurved: true,
                    curveSmoothness: 0.4,
                    barWidth: 4,
                    isStrokeCapRound: true,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6A5AE0), Color(0xFF36C2CF), Color(0xFF2ECC71)],
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF6A5AE0).withOpacity(0.3),
                          const Color(0xFF6A5AE0).withOpacity(0.05),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    dotData: const FlDotData(show: false),
                  ),
                  LineChartBarData(
                    spots: _series(ma7),
                    isCurved: true,
                    curveSmoothness: 0.4,
                    barWidth: 2.5,
                    dashArray: const [8, 4],
                    color: _accent(context).withOpacity(0.6),
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChart(
    BuildContext context,
    String sym,
    Map<String, double> catTotals,
    double totalCat,
    String topCat,
  ) {
    final sorted = catTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFEC4899).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.pie_chart_rounded, color: Color(0xFFEC4899), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'By Category',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: _txt(context),
                          ),
                    ),
                    if (topCat != '-')
                      Text(
                        'Top: ${topCat.toUpperCase()}',
                        style: TextStyle(fontSize: 12, color: _muted(context)),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 260,
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            sectionsSpace: 4,
                            centerSpaceRadius: 55,
                            startDegreeOffset: -90,
                            sections: sorted.map((e) {
                              final color = _catColor(e.key);
                              final pct = totalCat == 0 ? 0 : (e.value / totalCat * 100);
                              return PieChartSectionData(
                                value: e.value,
                                color: color,
                                radius: 60,
                                title: pct > 5 ? '${pct.toStringAsFixed(0)}%' : '',
                                titleStyle: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$sym ${totalCat.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                                color: _txt(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Total',
                              style: TextStyle(
                                fontSize: 11,
                                color: _muted(context),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: sorted.take(5).map((e) {
                        final pct = totalCat == 0 ? 0 : (e.value / totalCat * 100);
                        final color = _catColor(e.key);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      e.key.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: _txt(context),
                                      ),
                                    ),
                                    Text(
                                      '$sym ${e.value.toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: _muted(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${pct.toStringAsFixed(0)}%',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: color,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopMerchants(BuildContext context, String sym, List<MapEntry<String, double>> top5, double maxTop) {
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.store_rounded, color: Color(0xFFF59E0B), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Top Merchants',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: _txt(context),
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (top5.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No merchant data yet',
                  style: TextStyle(fontSize: 13, color: _muted(context)),
                ),
              ),
            )
          else
            ...top5.asMap().entries.map((entry) {
              final index = entry.key;
              final merchant = entry.value;
              final ratio = maxTop == 0 ? 0.0 : (merchant.value / maxTop);
              final colors = [
                [const Color(0xFF6A5AE0), const Color(0xFF8B7FF5)],
                [const Color(0xFF36C2CF), const Color(0xFF4DD4E8)],
                [const Color(0xFF2ECC71), const Color(0xFF4ADE80)],
                [const Color(0xFFF59E0B), const Color(0xFFFBBF24)],
                [const Color(0xFFEC4899), const Color(0xFFF472B6)],
              ];
              final gradient = colors[index % colors.length];

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      gradient[0].withOpacity(0.1),
                      gradient[1].withOpacity(0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: gradient[0].withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: gradient),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              '${index + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                merchant.key,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: _txt(context),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$sym ${merchant.value.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: gradient[0],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 8,
                        backgroundColor: gradient[0].withOpacity(0.1),
                        valueColor: AlwaysStoppedAnimation<Color>(gradient[0]),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  List<FlSpot> _series(List<double> vals) =>
      List.generate(vals.length, (i) => FlSpot(i.toDouble(), vals[i]));

  double _niceInterval(List<double> vals) {
    final maxV = vals.fold<double>(0, (a, b) => a > b ? a : b);
    if (maxV <= 0) return 1;
    final raw = maxV / 4;
    final steps = [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000, 10000];
    for (final s in steps) {
      if (raw <= s) return s.toDouble();
    }
    return (raw / 1000).ceilToDouble() * 1000;
  }

  Color _catColor(String category) {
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
      case 'health':
        return const Color(0xFFE11D48);
      case 'education':
        return const Color(0xFF38BDF8);
      case 'entertainment':
        return const Color(0xFF8B5CF6);
      case 'services':
        return const Color(0xFF6B7280);
      case 'utilities':
        return const Color(0xFF795548);
      case 'insurance':
        return const Color(0xFF64748B);
      case 'banking':
        return const Color(0xFF16A34A);
      default:
        return const Color(0xFF9CA3AF);
    }
  }
}

// === STAT CARD WIDGET ===
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final List<Color> gradient;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: gradient[0].withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}

// === GLASS CARD ===
class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0x1AFFFFFF)
                : Colors.white.withOpacity(0.75),
            border: Border.all(color: _hairline(context)),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.2 : 0.06),
                blurRadius: 30,
                offset: const Offset(0, 15),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

// === THEME HELPERS ===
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

Color _accent(BuildContext ctx) =>
    Theme.of(ctx).brightness == Brightness.dark
        ? const Color(0xFF3D8BFF)
        : const Color(0xFF6A5AE0);

Color _grid(BuildContext ctx) =>
    Theme.of(ctx).brightness == Brightness.dark
        ? const Color(0x33FFFFFF)
        : const Color(0x220E1328);
