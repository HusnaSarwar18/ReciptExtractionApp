import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';

import '../models/saved_receipt_model.dart';
import '../models/receipt_models.dart';
import '../services/receipt_database_service.dart';
import '../services/preferences_service.dart';
import '../services/currency_service.dart';
import 'edit_receipt_page.dart';
import 'insights_page.dart';

class SavedReceiptsPage extends StatefulWidget {
  const SavedReceiptsPage({super.key});
  @override
  State<SavedReceiptsPage> createState() => _SavedReceiptsPageState();
}

class _SavedReceiptsPageState extends State<SavedReceiptsPage> {
  // ---- State ----
  DateTime? _fromDate;
  DateTime? _toDate;
  String _categoryFilter = 'all';

  final TextEditingController _searchCtrl = TextEditingController();
  String _search = '';
  String _displayCurrency = 'PKR';

  // Advanced filters
  final Set<String> _selectedCategories = <String>{};
  final Set<String> _selectedMerchants = <String>{};
  double? _minAmount;
  double? _maxAmount;
  double? _categoryThreshold; // highlight categories above this
  double? _amountEquals; // exact amount search target
  double? _amountTolerance; // ± tolerance
  String _sortBy = 'date_desc'; // date_desc, amount_desc, amount_asc, merchant_asc

  // ---- Data layer ----
  late final ReceiptDatabaseService _db;
  late final Stream<List<SavedReceipt>> _receiptsStream;

  @override
  void initState() {
    super.initState();
    _db = ReceiptDatabaseService();
    _receiptsStream = _db.getSavedReceipts();
    _loadCurrency();
    _searchCtrl.addListener(() {
      final v = _searchCtrl.text.trim();
      if (v != _search) setState(() => _search = v);
    });
  }

  // =================== SUMMARY CHIP ===================
  Widget _currentFiltersChip(List<SavedReceipt> receipts) {
    final total = receipts.fold<double>(
      0,
          (s, r) => s + _safeConvert(r.totalAmount ?? 0, r.currency),
    );
    final sym = CurrencyService.symbol(_displayCurrency);
    final maxW = MediaQuery.of(context).size.width - 32;
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _openBreakdown(receipts),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          constraints: BoxConstraints(maxWidth: maxW),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _focusBorder(context).withOpacity(0.10),
                _focusBorder(context).withOpacity(0.02),
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _hairline(context)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _cardFill(context),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.tune, size: 14, color: _focusBorder(context)),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Filters • $sym ${total.toStringAsFixed(0)} • ${receipts.length} items',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _txt(context),
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openBreakdown(List<SavedReceipt> receipts) {
    final sym = CurrencyService.symbol(_displayCurrency);

    // Group by date and category
    final byDay = <String, double>{};
    final byCat = <String, double>{};
    for (final r in receipts) {
      final day = _bestDate(r);
      final key =
          '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      final v = _safeConvert(r.totalAmount ?? 0, r.currency);
      byDay[key] = (byDay[key] ?? 0) + v;
      final cat = _safeCategory(r);
      byCat[cat] = (byCat[cat] ?? 0) + v;
    }
    final days = byDay.entries.toList()..sort((a, b) => b.key.compareTo(a.key));
    final cats = byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text(
                    'Spending Breakdown',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: 'Close',
                  ),
                ]),
                const SizedBox(height: 12),
                Text('By Day', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                ...days.map(
                      (e) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            e.key,
                            style: TextStyle(
                              color: _txt(context),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _cardFill(context),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: _hairline(context)),
                          ),
                          child: Text(
                            '$sym ${e.value.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _txt(context),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('By Category', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: cats
                      .map(
                        (e) => _legendChip(
                      _getCategoryColor(e.key),
                      '${e.key.toUpperCase()} • $sym ${e.value.toStringAsFixed(0)}',
                    ),
                  )
                      .toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =================== NO RESULTS MESSAGE ===================
  Widget _noResultsMessage() {
    final chips = <Widget>[];
    if (_fromDate != null || _toDate != null) {
      chips.add(_actionChip('Clear dates', () {
        setState(() {
          _fromDate = null;
          _toDate = null;
        });
      }));
    }
    if (_categoryFilter != 'all' || _selectedCategories.isNotEmpty) {
      chips.add(_actionChip('All categories', () {
        setState(() {
          _categoryFilter = 'all';
          _selectedCategories.clear();
        });
      }));
    }
    if (_search.isNotEmpty) {
      chips.add(_actionChip('Clear search', () {
        setState(() {
          _searchCtrl.clear();
          _search = '';
        });
      }));
    }
    if (_amountEquals != null) {
      chips.add(_actionChip('Clear amount', () {
        setState(() {
          _amountEquals = null;
          _amountTolerance = null;
        });
      }));
    }
    if (_categoryThreshold != null) {
      chips.add(_actionChip('Clear threshold', () {
        setState(() {
          _categoryThreshold = null;
        });
      }));
    }
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'No results for current filters',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: _txt(context)),
          ),
          const SizedBox(height: 6),
          Text(
            'Try adjusting filters below to see more receipts.',
            style: TextStyle(color: _muted(context), fontSize: 13),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: chips),
        ],
      ),
    );
  }

  Widget _actionChip(String text, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: _chipBg(context),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: _hairline(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.close, size: 12),
            const SizedBox(width: 4),
            Text(
              text,
              style: TextStyle(color: _txt(context), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // =================== BUILD ===================
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF050712) : const Color(0xFFF3F4FB),
      body: StreamBuilder<List<SavedReceipt>>(
        stream: _receiptsStream,
        builder: (context, snapshot) {
          final waiting = snapshot.connectionState == ConnectionState.waiting;
          final hasError = snapshot.hasError;
          final items = snapshot.data ?? const <SavedReceipt>[];

          return CustomScrollView(
            slivers: [
              _buildAppBar(context),
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              SliverToBoxAdapter(
                child: _sectionPadding(
                  _GlassCard(
                    padding: const EdgeInsets.all(14),
                    child: _searchBar(),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
              if (waiting) ...[
                SliverToBoxAdapter(
                  child: _sectionPadding(_loadingHeader()),
                ),
              ] else if (hasError) ...[
                SliverToBoxAdapter(
                  child: _sectionPadding(_errorHeader(snapshot.error)),
                ),
              ] else if (items.isEmpty) ...[
                SliverToBoxAdapter(
                  child: _sectionPadding(_emptyState(context)),
                ),
              ] else ...[
                SliverToBoxAdapter(
                  child: _sectionPadding(_headerStats(items)),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 10)),
                SliverToBoxAdapter(
                  child: _sectionPadding(_chipControls()),
                ),
                SliverToBoxAdapter(
                  child: _sectionPadding(
                    Builder(
                      builder: (_) {
                        final filtered = _applyFiltersPreview(items);
                        return _currentFiltersChip(filtered);
                      },
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 10)),
                Builder(
                  builder: (_) {
                    final filtered = _applyFiltersPreview(items);
                    if (filtered.isEmpty) {
                      return SliverToBoxAdapter(
                        child: _sectionPadding(_noResultsMessage()),
                      );
                    }
                    return _buildList(items);
                  },
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          );
        },
      ),
    );
  }

  // =========================  APP BAR  =========================
  Widget _appTitle(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(
                    Theme.of(context).brightness == Brightness.dark ? 0.16 : 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.receipt_long,
                size: 18,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'My Saved Receipts',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Track, search, and analyse your spending at a glance.',
          style: TextStyle(
            fontSize: 12.5,
            color: Colors.white.withOpacity(0.86),
          ),
        ),
      ],
    );
  }

  SliverAppBar _buildAppBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SliverAppBar(
      pinned: true,
      expandedHeight: 190,
      elevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: _txt(context),
      automaticallyImplyLeading: false,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_ios_new, color: _txt(context)),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      actions: [
        IconButton(
          tooltip: 'Insights',
          icon: Icon(Icons.auto_graph_outlined, color: _txt(context)),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const InsightsPage()),
          ),
        ),
        IconButton(
          tooltip: 'Filters',
          icon: Icon(Icons.tune, color: _txt(context)),
          onPressed: _openFilters,
        ),
      ],
      flexibleSpace: LayoutBuilder(
        builder: (_, c) {
          final t =
          ((c.biggest.height - kToolbarHeight) / (190 - kToolbarHeight))
              .clamp(0.0, 1.0);
          return Stack(
            fit: StackFit.expand,
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? const [
                      Color(0xFF151827),
                      Color(0xFF141B31),
                      Color(0xFF101620),
                    ]
                        : const [
                      Color(0xFF4F46E5),
                      Color(0xFF6366F1),
                      Color(0xFF22C55E),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
              Positioned(
                top: -40,
                left: -30,
                child: _blob(140, Colors.white.withOpacity(0.06)),
              ),
              Positioned(
                bottom: -50,
                right: -40,
                child: _blob(180, Colors.white.withOpacity(0.04)),
              ),
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: Container(),
              ),
              Positioned(
                left: 16,
                bottom: 20 + 14 * t,
                right: 110,
                child: Opacity(
                  opacity: 0.98,
                  child: _appTitle(context),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _blob(double size, Color color) =>
      Container(width: size, height: size, decoration: BoxDecoration(color: color, shape: BoxShape.circle));

  // ======================  TOP SECTIONS  =======================
  Widget _sectionPadding(Widget child) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child);

  Widget _searchBar() {
    return TextField(
      controller: _searchCtrl,
      style: TextStyle(color: _txt(context)),
      decoration: InputDecoration(
        hintText: 'Search by merchant, file name, or category…',
        hintStyle: TextStyle(color: _muted(context)),
        prefixIcon: Icon(Icons.search, color: _muted(context)),
        suffixIcon: _search.isEmpty
            ? null
            : IconButton(
          icon: Icon(Icons.clear, color: _muted(context)),
          onPressed: () => setState(() {
            _searchCtrl.clear();
            _search = '';
          }),
        ),
        filled: true,
        fillColor: _cardFill(context),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: _hairline(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: _hairline(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: _focusBorder(context), width: 1.6),
        ),
      ),
    );
  }

  Widget _loadingHeader() {
    return _GlassCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: const [
          Expanded(child: _ShimmerBox(height: 74)),
          SizedBox(width: 12),
          Expanded(child: _ShimmerBox(height: 74)),
        ],
      ),
    );
  }

  Widget _errorHeader(Object? error) {
    return _GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Icon(Icons.error_outline, size: 38, color: Color(0xFFFF7A6E)),
          const SizedBox(height: 10),
          Text(
            'Could not load your receipts',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: _txt(context)),
          ),
          const SizedBox(height: 6),
          Text(
            '$error',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: _muted(context)),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => setState(() {}),
            icon: Icon(Icons.refresh, color: _txt(context)),
            label: Text('Retry', style: TextStyle(color: _txt(context))),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    return _GlassCard(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 26),
      child: Column(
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
            child: Icon(Icons.receipt_long,
                size: 64, color: Colors.white.withOpacity(0.96)),
          ),
          const SizedBox(height: 18),
          Text(
            'No saved receipts yet',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: _txt(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Upload and save receipts to see them here and unlock insights.',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: _muted(context)),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.add_a_photo_outlined),
            label: const Text('Add your first receipt'),
            onPressed: () => Navigator.of(context).pushNamed('/home'),
          ),
        ],
      ),
    );
  }

  /// ====== HEADER STATS WITH COUNT CARD ======
  Widget _headerStats(List<SavedReceipt> all) {
    final filtered = _applyFiltersPreview(all);
    final totalCount = filtered.length;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final today = _sumFor(filtered, days: 1, useSavedAt: true);
    final month = _sumFor(filtered, month: true, useSavedAt: true);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (totalCount > 0)
          _GlassCard(
            padding: const EdgeInsets.all(0),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? const [Color(0xFF6366F1), Color(0xFF22C55E)]
                      : const [Color(0xFF4F46E5), Color(0xFF10B981)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              padding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(isDark ? 0.18 : 0.20),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.receipt_long,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Receipts in view',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              '$totalCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.16),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                totalCount == 1
                                    ? 'receipt'
                                    : 'receipts',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Matching your current filters',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (totalCount > 0) const SizedBox(height: 12),
        _GlassCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(child: _statTile('Today', today, Icons.today)),
              const SizedBox(width: 14),
              Expanded(child: _statTile('This Month', month, Icons.calendar_month)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          child: _statsWrap(filtered),
        ),
      ],
    );
  }

  Widget _statTile(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _cardFill(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _hairline(context)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _focusBorder(context).withOpacity(0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _focusBorder(context)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: _muted(context),
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _txt(context),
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

  // =========================  CONTROLS ROW  ============================
  Widget _chipControls() {
    final chipStyle = OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
      ),
      side: BorderSide(color: _hairline(context)),
      foregroundColor: _txt(context),
    );

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        PopupMenuButton<String>(
          tooltip: 'Sort',
          onSelected: (v) => setState(() => _sortBy = v),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'date_desc', child: Text('Newest first')),
            PopupMenuItem(value: 'amount_desc', child: Text('Amount high → low')),
            PopupMenuItem(value: 'amount_asc', child: Text('Amount low → high')),
            PopupMenuItem(value: 'merchant_asc', child: Text('Merchant A→Z')),
          ],
          color: _popupBg(context),
          child: SizedBox(
            height: 40,
            child: OutlinedButton.icon(
              onPressed: null,
              style: chipStyle,
              icon: Icon(Icons.sort, size: 18, color: _txt(context)),
              label: Text(
                _sortBy == 'date_desc'
                    ? 'Newest'
                    : _sortBy == 'amount_desc'
                    ? 'Amount ↓'
                    : _sortBy == 'amount_asc'
                    ? 'Amount ↑'
                    : 'Merchant A→Z',
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: TextStyle(color: _txt(context)),
              ),
            ),
          ),
        ),
        PopupMenuButton<String>(
          tooltip: 'Category Filter',
          onSelected: (v) => setState(() => _categoryFilter = v),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'all', child: Text('All Categories')),
            PopupMenuItem(value: 'food', child: Text('Food')),
            PopupMenuItem(value: 'restaurant', child: Text('Restaurant')),
            PopupMenuItem(value: 'grocery', child: Text('Grocery')),
            PopupMenuItem(value: 'transport', child: Text('Transport')),
            PopupMenuItem(value: 'shopping', child: Text('Shopping')),
            PopupMenuItem(value: 'bills', child: Text('Bills')),
            PopupMenuItem(value: 'fuel', child: Text('Fuel')),
            PopupMenuItem(value: 'pharmacy', child: Text('Pharmacy')),
            PopupMenuItem(value: 'electronics', child: Text('Electronics')),
            PopupMenuItem(value: 'clothing', child: Text('Clothing')),
            PopupMenuItem(value: 'health', child: Text('Health')),
            PopupMenuItem(value: 'education', child: Text('Education')),
            PopupMenuItem(value: 'entertainment', child: Text('Entertainment')),
            PopupMenuItem(value: 'services', child: Text('Services')),
            PopupMenuItem(value: 'utilities', child: Text('Utilities')),
            PopupMenuItem(value: 'insurance', child: Text('Insurance')),
            PopupMenuItem(value: 'banking', child: Text('Banking')),
            PopupMenuItem(value: 'other', child: Text('Other')),
          ],
          color: _popupBg(context),
          child: SizedBox(
            height: 40,
            child: OutlinedButton.icon(
              onPressed: null,
              style: chipStyle,
              icon: Icon(
                _categoryFilter == 'all'
                    ? Icons.category_outlined
                    : Icons.category,
                size: 18,
                color: _txt(context),
              ),
              label: Text(
                _categoryFilter == 'all'
                    ? 'All Categories'
                    : _categoryFilter.substring(0, 1).toUpperCase() +
                    _categoryFilter.substring(1),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: TextStyle(color: _txt(context)),
              ),
            ),
          ),
        ),
        TextButton.icon(
          onPressed: () {
            setState(() {
              _fromDate = null;
              _toDate = null;
              _categoryFilter = 'all';
              _selectedCategories.clear();
              _selectedMerchants.clear();
              _minAmount = null;
              _maxAmount = null;
              _categoryThreshold = null;
              _amountEquals = null;
              _amountTolerance = null;
              _searchCtrl.clear();
              _search = '';
            });
          },
          icon: Icon(Icons.filter_alt_off_outlined, size: 18, color: _txt(context)),
          label: Text('Clear all', style: TextStyle(color: _txt(context))),
        ),
      ],
    );
  }

  // =========================  LIST  ============================
  SliverList _buildList(List<SavedReceipt> raw) {
    final receipts = _applyFiltersPreview(raw);
    final itemCount = receipts.isEmpty ? 0 : receipts.length * 2 - 1;

    return SliverList(
      delegate: SliverChildBuilderDelegate(
            (context, index) {
          if (index.isOdd) {
            return const SizedBox(height: 12);
          }
          final itemIndex = index ~/ 2;
          final r = receipts[itemIndex];
          return _AnimatedFadeSlide(child: _receiptCard(r));
        },
        childCount: itemCount,
      ),
    );
  }

  List<SavedReceipt> _applyFiltersPreview(List<SavedReceipt> data) {
    List<SavedReceipt> receipts = List.of(data);

    if (_search.isNotEmpty) {
      final q = _search.toLowerCase();
      receipts = receipts.where((r) {
        final s = '${_safeMerchant(r)} ${r.file} ${_safeCategory(r)}'.toLowerCase();
        final amountMatch = (r.totalAmount != null) && double.tryParse(q) != null
            ? (r.totalAmount!.toStringAsFixed(0).contains(q) ||
            r.totalAmount!.toString().contains(q))
            : false;
        return s.contains(q) || amountMatch;
      }).toList();
    }

    if (_categoryFilter != 'all') {
      receipts = receipts.where((r) => _safeCategory(r) == _categoryFilter).toList();
    }

    if (_selectedCategories.isNotEmpty) {
      final lc = _selectedCategories.map((e) => e.toLowerCase()).toSet();
      receipts = receipts.where((r) => lc.contains(_safeCategory(r))).toList();
    }

    if (_fromDate != null) {
      receipts = receipts
          .where((r) =>
          _bestDate(r).isAfter(_fromDate!.subtract(const Duration(days: 1))))
          .toList();
    }
    if (_toDate != null) {
      receipts = receipts
          .where((r) =>
          _bestDate(r).isBefore(_toDate!.add(const Duration(days: 1))))
          .toList();
    }

    if (_minAmount != null || _maxAmount != null) {
      receipts = receipts.where((r) {
        final amt = _safeConvert(r.totalAmount ?? 0, r.currency);
        if (_minAmount != null && amt < _minAmount!) return false;
        if (_maxAmount != null && amt > _maxAmount!) return false;
        return true;
      }).toList();
    }

    if (_amountEquals != null) {
      final tol = _amountTolerance ?? 0;
      receipts = receipts.where((r) {
        final v = _safeConvert(r.totalAmount ?? 0, r.currency);
        return (v - _amountEquals!).abs() <= tol;
      }).toList();
    }

    if (_categoryThreshold != null) {
      receipts = receipts.where((r) {
        final amt = _safeConvert(r.totalAmount ?? 0, r.currency);
        return amt >= _categoryThreshold!;
      }).toList();
    }

    if (_selectedMerchants.isNotEmpty) {
      final setLc = _selectedMerchants.map((e) => e.toLowerCase()).toSet();
      receipts =
          receipts.where((r) => setLc.contains(_safeMerchant(r).toLowerCase())).toList();
    }

    receipts.sort((a, b) {
      switch (_sortBy) {
        case 'amount_desc':
          return _safeConvert(b.totalAmount ?? 0, b.currency)
              .compareTo(_safeConvert(a.totalAmount ?? 0, a.currency));
        case 'amount_asc':
          return _safeConvert(a.totalAmount ?? 0, a.currency)
              .compareTo(_safeConvert(b.totalAmount ?? 0, b.currency));
        case 'merchant_asc':
          return _safeMerchant(a)
              .toLowerCase()
              .compareTo(_safeMerchant(b).toLowerCase());
        case 'date_desc':
        default:
          return _bestDate(b).compareTo(_bestDate(a));
      }
    });

    return receipts;
  }

  Widget _receiptCard(SavedReceipt r) {
    final cat = _safeCategory(r);
    final color = _getCategoryColor(cat);
    final sym = CurrencyService.symbol(_displayCurrency);
    final amountValue = _safeConvert(r.totalAmount ?? 0, r.currency);

    final String title =
    _safeMerchant(r).isNotEmpty ? _safeMerchant(r) : r.file;
    final String subtitle =
    _safeMerchant(r).isNotEmpty ? r.file : (r.merchant ?? '').trim();

    final bool hasSubtitle = subtitle.trim().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: _GlassCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Leading avatar / category icon
            Container(
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    color.withOpacity(0.18),
                    color.withOpacity(0.08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: color.withOpacity(0.35), width: 1.3),
              ),
              child: Icon(_getCategoryIcon(cat), color: color, size: 26),
            ),
            const SizedBox(width: 14),
            // Middle column
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: _txt(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              cat.toUpperCase(),
                              style: TextStyle(
                                fontSize: 9.5,
                                color: color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (hasSubtitle) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: _muted(context),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _infoChip(Icons.event,
                          r.date == null || r.date!.trim().isEmpty
                              ? '-'
                              : r.date!,
                          dense: true),
                      _infoChip(Icons.save_alt, _formatDate(_bestDate(r)),
                          dense: true),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            // Right column (amount + actions)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _focusBorder(context).withOpacity(0.22),
                        _focusBorder(context).withOpacity(0.06),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$sym ${amountValue.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14.5,
                          color: Colors.white,
                        ),
                      ),
                      if (r.currency != null &&
                          r.currency!.isNotEmpty &&
                          r.currency != _displayCurrency) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Source: ${r.currency}',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _roundIconButton(
                      tooltip: 'Edit',
                      icon: Icons.edit_outlined,
                      color: const Color(0xFF6A5AE0),
                      onTap: () async {
                        final asItem = ReceiptItem(
                          id: r.serverId,
                          file: r.file,
                          text: r.text,
                          date: r.date,
                          merchant: r.merchant,
                          totalAmount: r.totalAmount,
                          currency: r.currency,
                          category: r.category,
                        );
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EditReceiptPage(
                              receiptItem: asItem,
                              existingSavedReceiptId: r.id,
                            ),
                          ),
                        );
                        if (mounted && result == true) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Receipt updated')),
                          );
                        }
                      },
                    ),
                    const SizedBox(width: 8),
                    _roundIconButton(
                      tooltip: 'Delete',
                      icon: Icons.delete_outline,
                      color: const Color(0xFFFF7A6E),
                      onTap: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Delete Receipt'),
                            content: const Text(
                                'Are you sure you want to delete this receipt?'),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.pop(context, false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () =>
                                    Navigator.pop(context, true),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true && r.id != null) {
                          await _db.deleteReceipt(r.id!);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _roundIconButton({
    required String tooltip,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withOpacity(0.10),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.28)),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
      ),
    );
  }

  // =====================  FILTERS & HELPERS  ====================
  String _sumFor(
      List<SavedReceipt> list, {
        int? days,
        bool month = false,
        String? category,
        bool useSavedAt = false,
      }) {
    final now = DateTime.now();
    double sum = 0;
    for (final r in list) {
      if (category != null && _safeCategory(r) != category.toLowerCase()) {
        continue;
      }
      final d = useSavedAt ? r.savedAt : _bestDate(r);
      if (days != null && d.isBefore(now.subtract(Duration(days: days)))) {
        continue;
      }
      if (month && (d.year != now.year || d.month != now.month)) {
        continue;
      }
      sum += _safeConvert(r.totalAmount ?? 0, r.currency);
    }
    final sym = CurrencyService.symbol(_displayCurrency);
    return sum == 0 ? '-' : '$sym ${sum.toStringAsFixed(2)}';
  }

  Future<void> _loadCurrency() async {
    final prefs = await PreferencesService.getInstance();
    setState(() => _displayCurrency = prefs.defaultCurrency);
  }

  String _formatAmount(double? amount, String? currency) {
    if (amount == null) return '-';
    final value = _safeConvert(amount, currency);
    return value.toStringAsFixed(2);
  }

  double _safeConvert(double amount, String? currency) {
    try {
      final from =
      (currency == null || currency.isEmpty) ? _displayCurrency : currency;
      return CurrencyService.convert(amount, from, _displayCurrency);
    } catch (_) {
      return amount;
    }
  }

  DateTime _bestDate(SavedReceipt r) {
    if (r.date != null && r.date!.trim().isNotEmpty) {
      final parsed = DateTime.tryParse(r.date!.trim());
      if (parsed != null) return parsed;
    }
    return r.savedAt;
  }

  String _safeCategory(SavedReceipt r) =>
      (r.category.isEmpty ? 'other' : r.category).toLowerCase();
  String _safeMerchant(SavedReceipt r) => (r.merchant ?? '').trim();

  void _openFilters() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => _FiltersSheet(
        displayCurrency: _displayCurrency,
        selectedCategories: _selectedCategories,
        selectedMerchants: _selectedMerchants,
        minAmount: _minAmount,
        maxAmount: _maxAmount,
        threshold: _categoryThreshold,
        fromDate: _fromDate,
        toDate: _toDate,
        amountEquals: _amountEquals,
        amountTolerance: _amountTolerance,
        onApply: (from, to, minAmt, maxAmt, thr, amtEq, tol) {
          setState(() {
            _fromDate = from;
            _toDate = to;
            _minAmount = minAmt;
            _maxAmount = maxAmt;
            _categoryThreshold = thr;
            _amountEquals = amtEq;
            _amountTolerance = tol;
          });
        },
      ),
    );
  }

  // ======= inline stats WRAP (no horizontal scroll) =======
  Widget _statsWrap(List<SavedReceipt> receipts) {
    if (receipts.isEmpty) return const SizedBox.shrink();

    final Map<String, double> catTotals = {};
    final Map<String, int> merchantCounts = {};
    for (final r in receipts) {
      final amt = _safeConvert(r.totalAmount ?? 0, r.currency);
      final cat = _safeCategory(r);
      catTotals[cat] = (catTotals[cat] ?? 0) + amt;
      final m = _safeMerchant(r).isEmpty ? 'Unknown' : _safeMerchant(r);
      merchantCounts[m] = (merchantCounts[m] ?? 0) + 1;
    }

    String topCat = '-';
    double topVal = 0;
    catTotals.forEach((k, v) {
      if (v > topVal) {
        topVal = v;
        topCat = k;
      }
    });

    String mv = '-';
    int mvCount = 0;
    merchantCounts.forEach((k, v) {
      if (v > mvCount) {
        mvCount = v;
        mv = k;
      }
    });

    final sym = CurrencyService.symbol(_displayCurrency);

    final List<Widget> thresholdChips = [];
    if (_categoryThreshold != null) {
      catTotals.forEach((k, v) {
        if (v >= _categoryThreshold!) {
          thresholdChips.add(_categoryChip(k, _getCategoryColor(k)));
        }
      });
    }

    double overall = 0;
    for (final r in receipts) {
      overall += _safeConvert(r.totalAmount ?? 0, r.currency);
    }

    final String rangeLabel = (_fromDate != null && _toDate != null)
        ? '${_fromDate!.year}-${_two(_fromDate!.month)}-${_two(_fromDate!.day)} → '
        '${_toDate!.year}-${_two(_toDate!.month)}-${_two(_toDate!.day)}'
        : 'Current filters';

    final maxW = MediaQuery.of(context).size.width - 32;

    return Wrap(
      alignment: WrapAlignment.start,
      spacing: 8,
      runSpacing: 8,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxW),
          child: _infoChip(
            Icons.summarize,
            '$rangeLabel • $sym ${overall.toStringAsFixed(0)}',
          ),
        ),
        _infoChip(Icons.category,
            'Top: ${topCat.toUpperCase()} • $sym ${topVal.toStringAsFixed(0)}'),
        _infoChip(Icons.store, 'Frequent: $mv ($mvCount)'),
        ...thresholdChips,
      ],
    );
  }

  // ======= small UI utilities =======
  Widget _infoChip(IconData icon, String text, {bool dense = false}) {
    final maxW = MediaQuery.of(context).size.width - 32;
    return Container(
      padding:
      EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 5 : 6),
      constraints: BoxConstraints(maxWidth: maxW),
      decoration: BoxDecoration(
        color: _chipBg(context),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _hairline(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: dense ? 14 : 16, color: _muted(context)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: dense ? 11.5 : 12.5,
                color: _txt(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendChip(Color color, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 12.5,
              color: _txt(context),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoryChip(String cat, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.28)),
      ),
      child: Text(
        cat.toUpperCase(),
        style: TextStyle(
          fontSize: 11.5,
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  // colors/icons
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
      case 'health':
        return Icons.health_and_safety;
      case 'education':
        return Icons.school;
      case 'entertainment':
        return Icons.movie;
      case 'services':
        return Icons.build;
      case 'utilities':
        return Icons.home;
      case 'insurance':
        return Icons.security;
      case 'banking':
        return Icons.account_balance;
      default:
        return Icons.receipt;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    if (difference.inDays == 0) return 'Today';
    if (difference.inDays == 1) return 'Yesterday';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    return '${date.day}/${date.month}/${date.year}';
  }
}

// ====================  Reusable “Glass” Card  ====================
class _GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  const _GlassCard({required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0x1AFFFFFF)
                : Colors.white.withOpacity(0.70),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _hairline(context)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.14 : 0.06),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

// ====================  Micro Animations  =======================
class _AnimatedFadeSlide extends StatelessWidget {
  final Widget child;
  const _AnimatedFadeSlide({required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 10), child: c),
      ),
      child: child,
    );
  }
}

class _ShimmerBox extends StatefulWidget {
  final double height;
  const _ShimmerBox({required this.height});
  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final v = (0.7 + 0.3 * _c.value);
        return Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: _cardFill(context).withOpacity(v * 0.9),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _hairline(context)),
          ),
        );
      },
    );
  }
}

// ====================  Filters Bottom Sheet  ====================
class _FiltersSheet extends StatefulWidget {
  final String displayCurrency;
  final Set<String> selectedCategories;
  final Set<String> selectedMerchants;
  final double? minAmount;
  final double? maxAmount;
  final double? threshold;
  final DateTime? fromDate;
  final DateTime? toDate;
  final double? amountEquals;
  final double? amountTolerance;
  final void Function(
      DateTime? from,
      DateTime? to,
      double? min,
      double? max,
      double? threshold,
      double? amountEq,
      double? tolerance,
      ) onApply;

  const _FiltersSheet({
    required this.displayCurrency,
    required this.selectedCategories,
    required this.selectedMerchants,
    required this.minAmount,
    required this.maxAmount,
    required this.threshold,
    required this.fromDate,
    required this.toDate,
    required this.amountEquals,
    required this.amountTolerance,
    required this.onApply,
  });

  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<_FiltersSheet> {
  late final TextEditingController _minCtrl;
  late final TextEditingController _maxCtrl;
  late final TextEditingController _thrCtrl;
  DateTime? _fromDate;
  DateTime? _toDate;
  late final TextEditingController _amountEqCtrl;
  late final TextEditingController _tolCtrl;

  static const cats = [
    'food',
    'restaurant',
    'grocery',
    'transport',
    'shopping',
    'bills',
    'fuel',
    'pharmacy',
    'electronics',
    'clothing',
    'health',
    'education',
    'entertainment',
    'services',
    'utilities',
    'insurance',
    'banking',
    'other',
  ];

  @override
  void initState() {
    super.initState();
    _minCtrl =
        TextEditingController(text: widget.minAmount?.toStringAsFixed(0) ?? '');
    _maxCtrl =
        TextEditingController(text: widget.maxAmount?.toStringAsFixed(0) ?? '');
    _thrCtrl =
        TextEditingController(text: widget.threshold?.toStringAsFixed(0) ?? '');
    _fromDate = widget.fromDate;
    _toDate = widget.toDate;
    _amountEqCtrl =
        TextEditingController(text: widget.amountEquals?.toStringAsFixed(0) ?? '');
    _tolCtrl = TextEditingController(
        text: widget.amountTolerance?.toStringAsFixed(0) ?? '');
  }

  @override
  void dispose() {
    _minCtrl.dispose();
    _maxCtrl.dispose();
    _thrCtrl.dispose();
    _amountEqCtrl.dispose();
    _tolCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sym = CurrencyService.symbol(widget.displayCurrency);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          top: 10,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: _hairline(context),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Advanced Filters',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _txt(context),
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, color: _txt(context)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Categories',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700, color: _txt(context)),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: cats.map((c) {
                final sel = widget.selectedCategories.contains(c);
                return FilterChip(
                  label: Text(
                    c.toUpperCase(),
                    style: TextStyle(color: _txt(context)),
                  ),
                  selected: sel,
                  onSelected: (v) => setState(() {
                    if (v) {
                      widget.selectedCategories.add(c);
                    } else {
                      widget.selectedCategories.remove(c);
                    }
                  }),
                  selectedColor: _focusBorder(context).withOpacity(0.18),
                  checkmarkColor: _txt(context),
                  backgroundColor: _chipBg(context),
                  side: BorderSide(color: _hairline(context)),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _dateButton(
                    label: 'From',
                    date: _fromDate,
                    onPick: (d) => setState(() => _fromDate = d),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _dateButton(
                    label: 'To',
                    date: _toDate,
                    onPick: (d) => setState(() => _toDate = d),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _moneyField(_amountEqCtrl, 'Amount equals ($sym)'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _moneyField(_tolCtrl, 'Tolerance (± $sym)'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _moneyField(_thrCtrl, 'Highlight categories above ($sym)'),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        widget.selectedCategories.clear();
                        widget.selectedMerchants.clear();
                        _minCtrl.clear();
                        _maxCtrl.clear();
                        _thrCtrl.clear();
                        _amountEqCtrl.clear();
                        _tolCtrl.clear();
                        _fromDate = null;
                        _toDate = null;
                      });
                    },
                    icon: Icon(Icons.refresh, color: _txt(context)),
                    label: Text('Reset', style: TextStyle(color: _txt(context))),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      widget.onApply(
                        _fromDate,
                        _toDate,
                        double.tryParse(_minCtrl.text.trim()),
                        double.tryParse(_maxCtrl.text.trim()),
                        double.tryParse(_thrCtrl.text.trim()),
                        double.tryParse(_amountEqCtrl.text.trim()),
                        double.tryParse(_tolCtrl.text.trim()),
                      );
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _moneyField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: TextStyle(color: _txt(context)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: _muted(context)),
        filled: true,
        fillColor: _cardFill(context),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _hairline(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _hairline(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _focusBorder(context), width: 1.4),
        ),
      ),
    );
  }

  Widget _dateButton({
    required String label,
    required DateTime? date,
    required ValueChanged<DateTime?> onPick,
  }) {
    final text = date == null
        ? label
        : '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return OutlinedButton.icon(
      onPressed: () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: date ?? now,
          firstDate: DateTime(now.year - 5),
          lastDate: DateTime(now.year + 5),
        );
        onPick(picked);
      },
      icon: Icon(Icons.event, color: _txt(context)),
      label: Text(text, style: TextStyle(color: _txt(context))),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
        side: BorderSide(color: _hairline(context)),
      ),
    );
  }
}

/// ======== THEME-AWARE COLOR HELPERS ========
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
        : const Color(0xFFFDFDFE);

Color _chipBg(BuildContext ctx) =>
    Theme.of(ctx).brightness == Brightness.dark
        ? const Color(0x1AFFFFFF)
        : const Color(0xFFEEF1F6);

/// Solid surface color for popups (no blur/see-through)
Color _popupBg(BuildContext ctx) =>
    Theme.of(ctx).brightness == Brightness.dark
        ? const Color(0xFF111827) // solid dark
        : Colors.white;           // solid light
