import 'dart:ui';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/receipt_models.dart';
import '../models/saved_receipt_model.dart';
import '../services/receipt_database_service.dart';
import '../services/receipt_service.dart';
import '../services/preferences_service.dart';
import '../services/currency_service.dart';

class EditReceiptPage extends StatefulWidget {
  final ReceiptItem receiptItem;
  final String? existingSavedReceiptId; // Firestore doc id when editing saved

  const EditReceiptPage({
    super.key,
    required this.receiptItem,
    this.existingSavedReceiptId,
  });

  @override
  State<EditReceiptPage> createState() => _EditReceiptPageState();
}

class _EditReceiptPageState extends State<EditReceiptPage> {
  late TextEditingController _dateController;
  late TextEditingController _merchantController;
  late TextEditingController _totalController;
  late TextEditingController _categoryController;

  String _selectedCategory = 'other';
  late String _selectedCurrency;
  bool _isSaving = false;
  bool _showOcr = false; // 👁 toggle for OCR text

  final List<String> _categories = [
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

  final List<String> _currencies = [
    'PKR',
    'USD',
    'EUR',
    'GBP',
    'AED',
    'SAR',
    'INR',
    'CAD',
    'AUD',
    'JPY',
    'CNY',
  ];

  final ReceiptDatabaseService _dbService = ReceiptDatabaseService();

  @override
  void initState() {
    super.initState();
    _dateController = TextEditingController(text: widget.receiptItem.date);
    _merchantController =
        TextEditingController(text: widget.receiptItem.merchant);
    _totalController = TextEditingController(
      text: widget.receiptItem.totalAmount?.toStringAsFixed(2) ?? '',
    );
    _categoryController =
        TextEditingController(text: widget.receiptItem.category);

    _selectedCategory = widget.receiptItem.category.isNotEmpty
        ? widget.receiptItem.category
        : 'other';

    // Safe initial currency (avoids late-init crash before async finishes)
    _selectedCurrency = widget.receiptItem.currency?.trim().isNotEmpty == true
        ? _detectCurrency(widget.receiptItem.currency!.trim())
        : 'PKR';

    _initializeCurrency();
  }

  Future<void> _initializeCurrency() async {
    final prefs = await PreferencesService.getInstance();
    String defaultCurrency = prefs.defaultCurrency;

    final originalCurrency =
    (widget.receiptItem.currency ?? defaultCurrency).trim();
    final fromCurrency = originalCurrency.isEmpty
        ? defaultCurrency
        : _detectCurrency(originalCurrency);

    _selectedCurrency = defaultCurrency;

    final origAmount = widget.receiptItem.totalAmount;
    if (origAmount != null) {
      try {
        final converted =
        CurrencyService.convert(origAmount, fromCurrency, defaultCurrency);
        _totalController.text = converted.toStringAsFixed(2);
      } catch (_) {
        // keep original if convert fails
      }
    }

    if (mounted) setState(() {});
  }

  String _detectCurrency(String raw) {
    final r = raw.toUpperCase();
    if (r.contains('RS') || r.contains('₨') || r.contains('PKR')) return 'PKR';
    if (r.contains('USD') || r == '\$' || r == 'DOLLAR') return 'USD';
    if (r.contains('EUR') || r == '€' || r == 'EURO') return 'EUR';
    if (r.contains('GBP') || r == '£' || r == 'POUND') return 'GBP';
    if (r.contains('AED') || r.contains('DIRHAM')) return 'AED';
    if (r.contains('SAR') || r.contains('RIYAL')) return 'SAR';
    if (r.contains('INR') || r == '₹' || r.contains('RUPEE')) return 'INR';
    if (r.contains('CAD')) return 'CAD';
    if (r.contains('AUD')) return 'AUD';
    if (r.contains('JPY') || r == '¥' || r.contains('YEN')) return 'JPY';
    if (r.contains('CNY') || r.contains('YUAN')) return 'CNY';

    if (_currencies.contains(raw)) return raw;
    return 'PKR';
  }

  @override
  void dispose() {
    _dateController.dispose();
    _merchantController.dispose();
    _totalController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  // ============== THEME-AWARE COLOR HELPERS ==============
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

  Color _bgColor(BuildContext ctx) =>
      Theme.of(ctx).brightness == Brightness.dark
          ? const Color(0xFF0F1216)
          : const Color(0xFFF8F9FA);

  // ================== REUSABLE FIELD WIDGETS ==================
  Widget _buildStyledTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _cardFill(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _hairline(context), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        style: TextStyle(color: _txt(context), fontSize: 15),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: TextStyle(color: _muted(context), fontSize: 14),
          hintStyle:
          TextStyle(color: _muted(context).withOpacity(0.6), fontSize: 14),
          prefixIcon: Icon(icon, color: _focusBorder(context), size: 22),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: _hairline(context), width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: _focusBorder(context), width: 2),
          ),
          filled: true,
          fillColor: _cardFill(context),
          contentPadding:
          const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        ),
      ),
    );
  }

  Widget _buildDatePickerField() {
    return Container(
      decoration: BoxDecoration(
        color: _cardFill(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _hairline(context), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _dateController,
        readOnly: true,
        style: TextStyle(color: _txt(context), fontSize: 15),
        decoration: InputDecoration(
          labelText: 'Date',
          hintText: 'YYYY-MM-DD',
          labelStyle: TextStyle(color: _muted(context), fontSize: 14),
          hintStyle:
          TextStyle(color: _muted(context).withOpacity(0.6), fontSize: 14),
          prefixIcon:
          Icon(Icons.calendar_today, color: _focusBorder(context), size: 22),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: _hairline(context), width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: _focusBorder(context), width: 2),
          ),
          filled: true,
          fillColor: _cardFill(context),
          contentPadding:
          const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          suffixIcon: IconButton(
            icon: Icon(Icons.edit_calendar,
                color: _focusBorder(context), size: 22),
            onPressed: _pickDate,
          ),
        ),
        onTap: _pickDate,
      ),
    );
  }

  Future<void> _pickDate() async {
    DateTime initial = DateTime.now();
    try {
      if (_dateController.text.trim().isNotEmpty) {
        initial = DateTime.parse(_dateController.text.trim());
      }
    } catch (_) {}

    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      final y = picked.year.toString().padLeft(4, '0');
      final m = picked.month.toString().padLeft(2, '0');
      final d = picked.day.toString().padLeft(2, '0');
      setState(() => _dateController.text = '$y-$m-$d');
    }
  }

  // ---------- NICE BOTTOM-SHEET PICKER (for currency & category) ----------
  Future<T?> _showOptionSheet<T>({
    required String title,
    required List<T> options,
    required T current,
    required String Function(T) label,
    IconData? icon,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.35),
      backgroundColor: _cardFill(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        final media = MediaQuery.of(context);
        final maxHeight = media.size.height * 0.6;

        return SizedBox(
          height: maxHeight,
          child: Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _hairline(context),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    if (icon != null) ...[
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _chipBg(context),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon,
                            size: 20, color: _focusBorder(context)),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: _txt(context),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: _muted(context)),
                      onPressed: () => Navigator.pop(context),
                    )
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.separated(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  itemCount: options.length,
                  separatorBuilder: (_, __) =>
                      Divider(height: 1, color: _hairline(context)),
                  itemBuilder: (_, i) {
                    final opt = options[i];
                    final isSelected = opt == current;
                    return ListTile(
                      onTap: () => Navigator.pop<T>(context, opt),
                      leading: isSelected
                          ? Icon(Icons.check_circle,
                          color: _focusBorder(context))
                          : Icon(Icons.circle_outlined,
                          size: 20, color: _muted(context)),
                      title: Text(
                        label(opt),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                          color:
                          isSelected ? _focusBorder(context) : _txt(context),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCurrencySelector() {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () async {
        final picked = await _showOptionSheet<String>(
          title: 'Choose Currency',
          options: _currencies,
          current: _selectedCurrency,
          label: (c) => c,
          icon: Icons.currency_exchange,
        );
        if (picked == null || picked == _selectedCurrency) return;

        final text = _totalController.text.trim();
        final amt = double.tryParse(text);
        if (amt != null) {
          try {
            final converted =
            CurrencyService.convert(amt, _selectedCurrency, picked);
            _totalController.text = converted.toStringAsFixed(2);
          } catch (_) {}
        }

        setState(() => _selectedCurrency = picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: _cardFill(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _hairline(context), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.currency_exchange,
                color: _focusBorder(context), size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Currency',
                    style: TextStyle(
                      fontSize: 12,
                      color: _muted(context),
                      fontWeight: FontWeight.w500,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _selectedCurrency,
                    style: TextStyle(
                      fontSize: 15,
                      color: _txt(context),
                      fontWeight: FontWeight.w700,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.keyboard_arrow_down_rounded, color: _muted(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySelector() {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () async {
        final picked = await _showOptionSheet<String>(
          title: 'Choose Category',
          options: _categories,
          current: _selectedCategory,
          label: (c) => c.toUpperCase(),
          icon: Icons.category_outlined,
        );
        if (picked == null) return;
        setState(() => _selectedCategory = picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: _cardFill(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _hairline(context), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.category_outlined,
                color: _focusBorder(context), size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Category',
                    style: TextStyle(
                      fontSize: 12,
                      color: _muted(context),
                      fontWeight: FontWeight.w500,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _selectedCategory.toUpperCase(),
                    style: TextStyle(
                      fontSize: 15,
                      color: _txt(context),
                      fontWeight: FontWeight.w700,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.keyboard_arrow_down_rounded, color: _muted(context)),
          ],
        ),
      ),
    );
  }

  // ====================== SAVE RECEIPT ======================
  Future<void> _saveReceipt() async {
    if (_isSaving) return;

    setState(() => _isSaving = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final totalAmount = _totalController.text.isNotEmpty
          ? double.tryParse(_totalController.text)
          : null;

      final String trimmedText = widget.receiptItem.text.length > 2000
          ? widget.receiptItem.text.substring(0, 2000)
          : widget.receiptItem.text;

      String? firestoreReceiptId = widget.existingSavedReceiptId;
      SavedReceipt? existingReceipt;

      if (firestoreReceiptId == null && widget.receiptItem.id != null) {
        firestoreReceiptId =
        await _dbService.findReceiptByServerId(widget.receiptItem.id!);
        if (firestoreReceiptId != null) {
          existingReceipt = await _dbService.getReceiptById(firestoreReceiptId);
        }
      } else if (firestoreReceiptId != null) {
        existingReceipt = await _dbService.getReceiptById(firestoreReceiptId);
      }

      final originalSavedAt =
          existingReceipt?.savedAt ?? DateTime.now(); // preserve

      final savedReceipt = SavedReceipt(
        userId: user.uid,
        serverId: widget.receiptItem.id,
        file: widget.receiptItem.file,
        text: trimmedText,
        date: _dateController.text.isEmpty ? null : _dateController.text,
        merchant:
        _merchantController.text.isEmpty ? null : _merchantController.text,
        merchantLc: _merchantController.text.isEmpty
            ? null
            : _merchantController.text.toLowerCase(),
        totalAmount: totalAmount,
        currency: _selectedCurrency,
        category: _selectedCategory,
        savedAt: originalSavedAt,
        hasMissing: (_dateController.text.isEmpty) ||
            (totalAmount == null) ||
            (_selectedCurrency.isEmpty),
      );

      final serverId = widget.receiptItem.id;
      bool backendUpdated = false;

      if (serverId != null) {
        try {
          backendUpdated = await ReceiptService()
              .updateReceiptOnServer(
            receiptId: serverId,
            date:
            _dateController.text.isEmpty ? null : _dateController.text,
            merchant: _merchantController.text.isEmpty
                ? null
                : _merchantController.text,
            totalAmount: totalAmount,
            currency: _selectedCurrency,
            category: _selectedCategory,
            text: trimmedText,
          )
              .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              print('[EditReceipt] Server update timed out');
              return false;
            },
          );
        } catch (e) {
          print('[EditReceipt] Server update error: $e');
        }
      }

      if (firestoreReceiptId != null) {
        await _dbService.updateReceipt(firestoreReceiptId, savedReceipt);
      } else {
        await _dbService.saveReceipt(savedReceipt);
      }

      if (!mounted) return;

      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  backendUpdated
                      ? 'Receipt updated successfully!'
                      : 'Receipt saved (backend update pending)',
                ),
              ),
            ],
          ),
          backgroundColor: backendUpdated ? Colors.green : Colors.orange,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);

      String errorMessage = 'Failed to save receipt';
      String debugInfo = '';

      final s = e.toString();
      if (s.contains('permission-denied') || s.contains('PERMISSION_DENIED')) {
        errorMessage = 'Firebase Permission Error';
        debugInfo = 'Please update Firestore rules.';
      } else if (s.contains('network') || s.contains('UNAVAILABLE')) {
        errorMessage = 'Network error';
        debugInfo = 'Please check your internet connection.';
      } else if (s.contains('not authenticated') ||
          s.contains('UNAUTHENTICATED')) {
        errorMessage = 'Not logged in';
        debugInfo = 'Please sign in again.';
      } else {
        errorMessage = 'Save failed';
        debugInfo = s.length > 100 ? '${s.substring(0, 100)}...' : s;
      }

      print('=== SAVE ERROR ===');
      print(e);
      print('==================');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(errorMessage,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              if (debugInfo.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(debugInfo, style: const TextStyle(fontSize: 12)),
              ],
            ],
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 7),
          action: SnackBarAction(
            label: 'Dismiss',
            textColor: Colors.white,
            onPressed: () {},
          ),
        ),
      );
    }
  }

  // ========================= BUILD =========================
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final backgroundGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const [
        Color(0xFF020617),
        Color(0xFF0F172A),
        Color(0xFF020617),
      ]
          : const [
        Color(0xFFF6F7FB),
        Color(0xFFE3ECFF),
        Color(0xFFFDFCFB),
      ],
    );

    return Scaffold(
      backgroundColor: _bgColor(context),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: Container(
          margin: const EdgeInsets.only(left: 8),
          child: IconButton(
            icon: Icon(Icons.arrow_back_ios_new, color: _txt(context)),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
        title: Text(
          'Edit Receipt',
          style: TextStyle(
            color: _txt(context),
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(gradient: backgroundGradient),
        child: Stack(
          children: [
            // Glow orbs
            Positioned(
              top: -40,
              left: -30,
              child: _GlowOrb(
                size: 160,
                color: isDark
                    ? const Color(0xFF3D8BFF).withOpacity(0.3)
                    : const Color(0xFF6A5AE0).withOpacity(0.2),
              ),
            ),
            Positioned(
              bottom: -60,
              right: -40,
              child: _GlowOrb(
                size: 220,
                color: isDark
                    ? const Color(0xFF22C55E).withOpacity(0.3)
                    : const Color(0xFF47C5AE).withOpacity(0.2),
              ),
            ),
            Positioned(
              top: 180,
              right: -20,
              child: _GlowOrb(
                size: 120,
                color: isDark
                    ? const Color(0xFFF97316).withOpacity(0.3)
                    : const Color(0xFFFFC857).withOpacity(0.2),
              ),
            ),

            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding:
                  const EdgeInsets.fromLTRB(16, 72, 16, 24), // below appbar
                  child: Column(
                    children: [
                      // Glass header card
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              color: isDark
                                  ? Colors.white.withOpacity(0.05)
                                  : Colors.white.withOpacity(0.92),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withOpacity(0.08)
                                    : Colors.black.withOpacity(0.04),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(
                                      isDark ? 0.35 : 0.08),
                                  blurRadius: 24,
                                  offset: const Offset(0, 16),
                                  spreadRadius: -8,
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        _focusBorder(context),
                                        const Color(0xFF47C5AE),
                                      ],
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.receipt_long_rounded,
                                    size: 34,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Edit Receipt Details',
                                  style: TextStyle(
                                    color: _txt(context),
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  widget.receiptItem.file,
                                  style: TextStyle(
                                    color: _muted(context),
                                    fontSize: 13,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    if (_dateController.text.trim().isNotEmpty)
                                      _miniChip(
                                        context,
                                        icon: Icons.calendar_today_rounded,
                                        label: _dateController.text.trim(),
                                      ),
                                    if (_totalController.text
                                        .trim()
                                        .isNotEmpty)
                                      _miniChip(
                                        context,
                                        icon: Icons.payments_outlined,
                                        label:
                                        '${_totalController.text.trim()} $_selectedCurrency',
                                      ),
                                    if (_selectedCategory.isNotEmpty)
                                      _miniChip(
                                        context,
                                        icon: Icons.category_rounded,
                                        label:
                                        _selectedCategory.toUpperCase(),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Main form glass card
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              color: isDark
                                  ? Colors.black.withOpacity(0.5)
                                  : Colors.white.withOpacity(0.96),
                              border: Border.all(
                                color: _hairline(context),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(
                                      isDark ? 0.35 : 0.10),
                                  blurRadius: 24,
                                  offset: const Offset(0, 16),
                                  spreadRadius: -10,
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Info banner
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: _chipBg(context),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                        color: _hairline(context), width: 1),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.info_outline,
                                          color: _focusBorder(context),
                                          size: 22),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          'Review the extracted fields and fix anything that looks off before saving.',
                                          style: TextStyle(
                                            color: _txt(context),
                                            fontSize: 13,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 22),
                                Text(
                                  'Receipt details',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: _txt(context),
                                  ),
                                ),
                                const SizedBox(height: 10),

                                _buildDatePickerField(),
                                const SizedBox(height: 16),

                                _buildStyledTextField(
                                  controller: _merchantController,
                                  label: 'Merchant / Store',
                                  hint: 'e.g., McDonald\'s, Carrefour',
                                  icon: Icons.store_mall_directory,
                                ),
                                const SizedBox(height: 16),

                                // Amount + currency
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: _cardFill(context),
                                          borderRadius:
                                          BorderRadius.circular(16),
                                          border: Border.all(
                                              color: _hairline(context),
                                              width: 1),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withOpacity(0.03),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: TextField(
                                          controller: _totalController,
                                          style: TextStyle(
                                              color: _txt(context),
                                              fontSize: 15),
                                          decoration: InputDecoration(
                                            labelText: 'Total Amount',
                                            hintText: '0.00',
                                            labelStyle: TextStyle(
                                                color: _muted(context),
                                                fontSize: 14),
                                            hintStyle: TextStyle(
                                                color: _muted(context)
                                                    .withOpacity(0.6),
                                                fontSize: 14),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                              BorderRadius.circular(16),
                                              borderSide: BorderSide.none,
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                              BorderRadius.circular(16),
                                              borderSide: BorderSide(
                                                  color: _hairline(context),
                                                  width: 1),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius:
                                              BorderRadius.circular(16),
                                              borderSide: BorderSide(
                                                  color:
                                                  _focusBorder(context),
                                                  width: 2),
                                            ),
                                            filled: true,
                                            fillColor: _cardFill(context),
                                            contentPadding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 18,
                                                vertical: 18),
                                          ),
                                          keyboardType:
                                          const TextInputType.numberWithOptions(
                                              decimal: true),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 2,
                                      child: _buildCurrencySelector(),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),

                                // Category
                                _buildCategorySelector(),
                                const SizedBox(height: 24),

                                // Save button
                                SizedBox(
                                  width: double.infinity,
                                  height: 56,
                                  child: ElevatedButton.icon(
                                    icon: _isSaving
                                        ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: _cardFill(context),
                                      ),
                                    )
                                        : Icon(Icons.save_outlined,
                                        size: 22,
                                        color: _cardFill(context)),
                                    onPressed: _isSaving ? null : _saveReceipt,
                                    label: Text(
                                      _isSaving
                                          ? 'Saving...'
                                          : 'Save Changes',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: _cardFill(context),
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _isSaving
                                          ? _muted(context)
                                          : _focusBorder(context),
                                      elevation: _isSaving ? 0 : 4,
                                      shadowColor: _focusBorder(context)
                                          .withOpacity(0.3),
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                        BorderRadius.circular(16),
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 28),
                                Text(
                                  'OCR & raw text',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: _txt(context),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // ================= OCR SECTION WITH EYE ICON =================
                                Row(
                                  children: [
                                    Text(
                                      'Full OCR Text',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: _txt(context),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: _chipBg(context),
                                        borderRadius:
                                        BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        'read-only',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: _muted(context),
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      tooltip: _showOcr
                                          ? 'Hide OCR text'
                                          : 'Show OCR text',
                                      icon: Icon(
                                        _showOcr
                                            ? Icons.visibility_off
                                            : Icons.visibility,
                                        color: _muted(context),
                                      ),
                                      onPressed: () =>
                                          setState(() => _showOcr = !_showOcr),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),

                                if (_showOcr)
                                  Container(
                                    constraints: BoxConstraints(
                                      maxHeight: MediaQuery.of(context)
                                          .size
                                          .height *
                                          0.35,
                                    ),
                                    padding: const EdgeInsets.all(18),
                                    decoration: BoxDecoration(
                                      color: _cardFill(context),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                          color: _hairline(context), width: 1),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.03),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: SingleChildScrollView(
                                      child: SelectableText(
                                        _formatOcrText(
                                            widget.receiptItem.text),
                                        style: TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 12,
                                          color:
                                          _txt(context).withOpacity(0.85),
                                          height: 1.5,
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.all(18),
                                    decoration: BoxDecoration(
                                      color: _cardFill(context),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                          color: _hairline(context), width: 1),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.03),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.visibility_off_outlined,
                                            color: _muted(context)),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            'OCR text is hidden. Tap the eye icon to view the full extracted text.',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: _muted(context),
                                              height: 1.4,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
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
          ],
        ),
      ),
    );
  }

  Widget _miniChip(
      BuildContext context, {
        required IconData icon,
        required String label,
      }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _chipBg(context),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _hairline(context), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: _focusBorder(context)),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: _txt(context),
            ),
          ),
        ],
      ),
    );
  }

  /// Format OCR text - if it's JSON, parse and format it nicely
  String _formatOcrText(String text) {
    if (text.isEmpty) return 'No OCR text available.';

    // Try to parse as JSON
    try {
      final jsonData = jsonDecode(text);

      // If it's a JSON object with OCR structure, format it nicely
      if (jsonData is Map<String, dynamic>) {
        final buffer = StringBuffer();

        // Show raw text first
        if (jsonData.containsKey('raw_text')) {
          buffer.writeln('=== RAW TEXT ===');
          buffer.writeln(jsonData['raw_text']);
          buffer.writeln();
        }

        // Show structured data
        if (jsonData.containsKey('lines') && jsonData['lines'] is List) {
          buffer.writeln('=== LINES (${jsonData['lines'].length}) ===');
          final lines = jsonData['lines'] as List;
          for (int i = 0; i < lines.length && i < 50; i++) {
            buffer.writeln('[$i] ${lines[i]}');
          }
          if (lines.length > 50) {
            buffer.writeln('... (${lines.length - 50} more lines)');
          }
          buffer.writeln();
        }

        // Show amounts found
        if (jsonData.containsKey('amounts') && jsonData['amounts'] is List) {
          final amounts = jsonData['amounts'] as List;
          if (amounts.isNotEmpty) {
            buffer.writeln('=== AMOUNTS FOUND (${amounts.length}) ===');
            for (var amt in amounts.take(10)) {
              if (amt is Map) {
                buffer.writeln(
                    '${amt['amount']} ${amt['currency'] ?? '?'} (line ${amt['line_number']})');
              }
            }
            if (amounts.length > 10) {
              buffer.writeln('... (${amounts.length - 10} more amounts)');
            }
            buffer.writeln();
          }
        }

        // Show date candidates
        if (jsonData.containsKey('date_candidates') &&
            jsonData['date_candidates'] is List) {
          final dates = jsonData['date_candidates'] as List;
          if (dates.isNotEmpty) {
            buffer.writeln('=== DATE CANDIDATES (${dates.length}) ===');
            for (var date in dates.take(5)) {
              if (date is Map) {
                buffer.writeln(
                    '${date['date']} (line ${date['line_number']})');
              }
            }
            if (dates.length > 5) {
              buffer.writeln('... (${dates.length - 5} more dates)');
            }
            buffer.writeln();
          }
        }

        // Show merchant candidates
        if (jsonData.containsKey('merchant_candidates') &&
            jsonData['merchant_candidates'] is List) {
          final merchants = jsonData['merchant_candidates'] as List;
          if (merchants.isNotEmpty) {
            buffer.writeln(
                '=== MERCHANT CANDIDATES (${merchants.length}) ===');
            for (var merch in merchants.take(5)) {
              if (merch is Map) {
                buffer.writeln(
                    '${merch['merchant']} (line ${merch['line_number']})');
              }
            }
            if (merchants.length > 5) {
              buffer.writeln('... (${merchants.length - 5} more merchants)');
            }
            buffer.writeln();
          }
        }

        // Show metadata
        if (jsonData.containsKey('metadata') &&
            jsonData['metadata'] is Map) {
          buffer.writeln('=== METADATA ===');
          final meta = jsonData['metadata'] as Map;
          meta.forEach((key, value) {
            buffer.writeln('$key: $value');
          });
          buffer.writeln();
        }

        // Show quick access
        if (jsonData.containsKey('quick_access') &&
            jsonData['quick_access'] is Map) {
          buffer.writeln('=== QUICK ACCESS ===');
          final quick = jsonData['quick_access'] as Map;
          quick.forEach((key, value) {
            if (value != null) {
              if (value is Map) {
                buffer.writeln(
                    '$key: ${value['amount'] ?? value['merchant'] ?? value}');
              } else {
                buffer.writeln('$key: $value');
              }
            }
          });
        }

        return buffer.toString();
      }
    } catch (e) {
      // Not JSON, return as-is
    }

    // If not JSON or parsing failed, return original text
    return text;
  }
}

class _GlowOrb extends StatelessWidget {
  final double size;
  final Color color;

  const _GlowOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color,
              color.withOpacity(0.0),
            ],
          ),
        ),
      ),
    );
  }
}
