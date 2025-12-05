import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:dio/dio.dart';

import '../services/receipt_service.dart';
import '../services/receipt_database_service.dart';
import 'insights_page.dart';
import '../models/receipt_models.dart';
import '../models/saved_receipt_model.dart';
import 'edit_receipt_page.dart';
import 'saved_receipts_page.dart';
import '../services/preferences_service.dart';

// ===== Shared palette (same as Login/Signup) =====
const kLightBg1 = Color(0xFFFDFCFB);
const kLightBg2 = Color(0xFFF5FBFF);
const kMint = Color(0xFF47C5AE);
const kLavender = Color(0xFF9C8CF5);
const kPeach = Color(0xFFFFC6A5);
const kInk = Color(0xFF2F2F38);
const kInkSoft = Color(0xFF4A4A55);

class ReceiptPage extends StatefulWidget {
  const ReceiptPage({super.key});

  @override
  State<ReceiptPage> createState() => _ReceiptPageState();
}

class _ReceiptPageState extends State<ReceiptPage>
    with SingleTickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();
  final ReceiptService _service = ReceiptService();
  final ReceiptDatabaseService _dbService = ReceiptDatabaseService();

  List<QueueItem> _queue = [];
  bool _processingQueue = false;
  List<ReceiptItem> _completedResults = [];
  String? _error;
  double _avgProcessSeconds = 4.0; // simple moving ETA
  int _maxConcurrent = 2; // Start with 2 parallel (reduced from 3 to prevent timeouts)
  bool _bannerShown = false; // Track if processing banner is currently shown

  late final AnimationController _bgCtrl;
  late final Animation<double> _bgAnimation;

  // Performance tracking for server capacity detection
  final List<double> _recentProcessingTimes = [];
  final List<bool> _recentSuccesses = [];
  int _consecutiveErrors = 0;
  static const int _maxRecentSamples = 20; // Track last 20 operations

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat(reverse: true);
    _bgAnimation = CurvedAnimation(
      parent: _bgCtrl,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    super.dispose();
  }

  String _cleanText(String input) {
    String s =
    input.replaceAll(RegExp(r'[\u200B-\u200D\uFEFF]'), ''); // zero-width
    s = s.replaceAll(RegExp(r'[\t\r]+'), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ');
    return s.trim();
  }

  String? _cleanMerchant(String? m) {
    if (m == null) return null;
    final s = _cleanText(m);
    return s.isEmpty ? null : s;
  }

  Future<String?> _cleanCurrency(String? c) async {
    if (c == null || c.trim().isEmpty) {
      // If no currency detected, use user's preference
      final prefs = await PreferencesService.getInstance();
      return prefs.defaultCurrency;
    }

    final up = c.toUpperCase().trim();

    // Smart currency detection - check for clear indicators
    if (up.contains('PKR') ||
        up.contains('RS') ||
        up.contains('₨') ||
        up == 'RS' ||
        up == 'PKR') {
      return 'PKR';
    }
    if (up.contains('USD') || (up.contains('\$') && !up.contains('RS'))) {
      return 'USD';
    }
    if (up.contains('EUR') || up.contains('€') || up == 'EURO') {
      return 'EUR';
    }
    if (up.contains('GBP') || up.contains('£') || up == 'POUND') {
      return 'GBP';
    }
    if (up.contains('AED') || up.contains('DIRHAM')) {
      return 'AED';
    }
    if (up.contains('SAR') || up.contains('RIYAL')) {
      return 'SAR';
    }
    if (up.contains('INR') || up.contains('₹') || up.contains('RUPEE')) {
      return 'INR';
    }
    if (up.contains('CAD')) {
      return 'CAD';
    }
    if (up.contains('AUD')) {
      return 'AUD';
    }
    if (up.contains('JPY') || up.contains('¥') || up.contains('YEN')) {
      return 'JPY';
    }
    if (up.contains('CNY') || up.contains('YUAN')) {
      return 'CNY';
    }

    // If unclear or unrecognized, use user's preferred currency
    final prefs = await PreferencesService.getInstance();
    return prefs.defaultCurrency;
  }

  Future<void> _showReviewDialog(ExtractResponse resp) async {
    // Process all results with currency cleaning
    final List<ReceiptItem> items = [];
    for (var e in resp.results) {
      final cleanedCurrency = await _cleanCurrency(e.currency);
      items.add(
        ReceiptItem(
          file: e.file,
          text: _cleanText(e.text),
          date: e.date,
          merchant: _cleanMerchant(e.merchant),
          totalAmount: e.totalAmount,
          currency: cleanedCurrency,
          category: e.category,
        ),
      );
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return Dialog(
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 500, maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.purple.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.receipt_long,
                          color: Colors.purple.shade700,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Receipt Extracted!',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Review details below',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: ListView.separated(
                        padding: const EdgeInsets.all(8),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const Divider(height: 16),
                        itemBuilder: (_, i) {
                          final r = items[i];
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.merchant ?? r.file,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today,
                                      size: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      r.date ?? '-',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.attach_money,
                                      size: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${r.totalAmount?.toStringAsFixed(2) ?? '-'} ${r.currency ?? ''}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey.shade700,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.category,
                                      size: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      r.category.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        icon: const Icon(Icons.edit),
                        label: const Text(
                          'Edit & Save',
                          style: TextStyle(fontSize: 16),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.purple,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          Navigator.pop(context);
                          if (items.isNotEmpty) {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    EditReceiptPage(receiptItem: items.first),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _processQueueItem(QueueItem item, XFile file) async {
    setState(() {
      item.status = QueueItemStatus.processing;
    });

    Future<bool> attempt() async {
      final started = DateTime.now();
      final resp = await _service.uploadSingleReceipt(
        file: file,
        makeExcel: false,
      );

      // Check if response has results
      if (resp.results.isEmpty) {
        // Log the full response for debugging
        debugPrint(
            '[ReceiptPage] Empty results. Response: count=${resp.count}, results=${resp.results.length}');
        throw Exception(
            'No results returned from server. Response count: ${resp.count}');
      }

      final result = resp.results.first;

      // Validate result has required fields
      if (result.file.isEmpty && result.text.isEmpty) {
        debugPrint('[ReceiptPage] Invalid result: file and text both empty');
        throw Exception('Invalid result: missing file and text data');
      }

      // Clean currency with user preference fallback
      final cleanedCurrency = await _cleanCurrency(result.currency);

      final cleanedResult = ReceiptItem(
        id: result.id,
        file: result.file,
        text: _cleanText(result.text),
        date: result.date,
        merchant: _cleanMerchant(result.merchant),
        totalAmount: result.totalAmount,
        currency: cleanedCurrency,
        category: result.category,
      );

      setState(() {
        item.status = QueueItemStatus.completed;
        item.result = cleanedResult;
        _completedResults.add(cleanedResult);
      });

      // Track performance metrics
      final secs =
          DateTime.now().difference(started).inMilliseconds / 1000.0;
      _avgProcessSeconds = (_avgProcessSeconds * 0.7) + (secs * 0.3);

      // Store recent processing time and success
      _recentProcessingTimes.add(secs);
      _recentSuccesses.add(true);
      _consecutiveErrors = 0;

      // Keep only recent samples
      if (_recentProcessingTimes.length > _maxRecentSamples) {
        _recentProcessingTimes.removeAt(0);
        _recentSuccesses.removeAt(0);
      }

      // Auto-adjust concurrency based on performance
      _adjustConcurrencyBasedOnPerformance();

      // Auto-save to Firestore database
      await _autoSaveReceipt(cleanedResult);
      return true;
    }

    try {
      await attempt();
    } catch (e) {
      // Check if it's a timeout error - if so, reduce concurrency immediately
      final isTimeout = e.toString().toLowerCase().contains('timeout') ||
          e.toString().toLowerCase().contains('connection timeout');

      if (isTimeout && _maxConcurrent > 1) {
        setState(() {
          _maxConcurrent = (_maxConcurrent - 1).clamp(1, 10);
        });
        // ignore: avoid_print
        print(
            '[Server Capacity] Reduced concurrency to $_maxConcurrent due to timeout');
      }

      // Retry with exponential backoff for timeout errors
      final retryDelay =
      isTimeout ? const Duration(seconds: 5) : const Duration(seconds: 2);
      await Future.delayed(retryDelay);

      try {
        await attempt();
      } catch (e2) {
        // Track error
        _recentSuccesses.add(false);
        _consecutiveErrors++;
        if (_recentSuccesses.length > _maxRecentSamples) {
          _recentSuccesses.removeAt(0);
        }

        // If too many errors, reduce concurrency further
        if (_consecutiveErrors >= 2 && _maxConcurrent > 1) {
          setState(() {
            _maxConcurrent = (_maxConcurrent - 1).clamp(1, 10);
          });
          // ignore: avoid_print
          print(
              '[Server Capacity] Reduced concurrency to $_maxConcurrent due to errors');
        }

        // Use pretty error message if it's a DioException
        String errorMessage;
        if (e2 is DioException) {
          errorMessage = ReceiptService.prettyError(e2);
        } else {
          errorMessage = e2.toString();
        }

        setState(() {
          item.status = QueueItemStatus.error;
          item.error = errorMessage;
        });
      }
    }
  }

  /// Automatically adjust concurrency based on server performance
  void _adjustConcurrencyBasedOnPerformance() {
    if (_recentProcessingTimes.length < 5) return; // Need at least 5 samples

    final avgTime = _recentProcessingTimes.reduce((a, b) => a + b) /
        _recentProcessingTimes.length;
    final successRate =
        _recentSuccesses.where((s) => s).length / _recentSuccesses.length;

    // If processing is fast and success rate is high, we can increase concurrency
    // But be more conservative - only increase if really fast (< 2s) and perfect success
    if (avgTime < 2.0 && successRate >= 1.0 && _maxConcurrent < 4) {
      setState(() {
        _maxConcurrent++;
      });
      // ignore: avoid_print
      print(
          '[Server Capacity] Increased concurrency to $_maxConcurrent (avg: ${avgTime.toStringAsFixed(1)}s, success: ${(successRate * 100).toStringAsFixed(0)}%)');
    }
    // If processing is slow or errors are increasing, reduce concurrency
    // More aggressive reduction - reduce if processing takes > 5s or success rate drops
    else if ((avgTime > 5.0 || successRate < 0.90) && _maxConcurrent > 1) {
      setState(() {
        _maxConcurrent = (_maxConcurrent - 1).clamp(1, 10);
      });
      // ignore: avoid_print
      print(
          '[Server Capacity] Reduced concurrency to $_maxConcurrent (avg: ${avgTime.toStringAsFixed(1)}s, success: ${(successRate * 100).toStringAsFixed(0)}%)');
    }
  }

  Future<void> _autoSaveReceipt(ReceiptItem receipt) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        // User not logged in, skip saving
        return;
      }

      // Get user's preferred currency if receipt currency is missing
      String? finalCurrency = receipt.currency;
      if (finalCurrency == null || finalCurrency.isEmpty) {
        final prefs = await PreferencesService.getInstance();
        finalCurrency = prefs.defaultCurrency;
      }

      // Keep text small to speed up writes
      final String trimmedText = receipt.text.length > 2000
          ? receipt.text.substring(0, 2000)
          : receipt.text;

      final savedReceipt = SavedReceipt(
        userId: user.uid,
        serverId: receipt.id,
        file: receipt.file,
        text: trimmedText,
        date: receipt.date,
        merchant: receipt.merchant,
        merchantLc: receipt.merchant?.toLowerCase(),
        totalAmount: receipt.totalAmount,
        currency: finalCurrency,
        category: receipt.category,
        savedAt: DateTime.now(),
        hasMissing: (receipt.date == null) ||
            (receipt.totalAmount == null) ||
            (finalCurrency == null || finalCurrency.isEmpty),
      );

      await _dbService.saveReceipt(savedReceipt);
    } catch (e) {
      // Silently fail - receipt is still saved to backend, just not Firestore
      // User can manually save later if needed
      // ignore: avoid_print
      print('Auto-save to Firestore failed: $e');
    }
  }

  Future<void> _processQueue() async {
    // If already processing, just return - the existing loop will pick up new items
    if (_processingQueue) return;

    // If no pending items, don't start processing
    if (!_queue.any((q) => q.status == QueueItemStatus.pending)) return;

    setState(() {
      _processingQueue = true;
    });

    // Process all pending items with parallel processing
    while (_queue.any((q) => q.status == QueueItemStatus.pending)) {
      final pendingItems = _queue
          .where((q) => q.status == QueueItemStatus.pending)
          .take(_maxConcurrent)
          .toList();

      if (pendingItems.isEmpty) break;

      // Process multiple items in parallel
      final futures = pendingItems.map((item) async {
        if (item.filePath != null) {
          final file = XFile(item.filePath!);
          await _processQueueItem(item, file);
        } else {
          setState(() {
            item.status = QueueItemStatus.error;
            item.error = 'File path not available';
          });
        }
      }).toList();

      // Wait for all parallel operations to complete
      // Use timeout per future to prevent one slow request from blocking everything
      await Future.wait(
        futures.map(
              (future) => future.timeout(
            const Duration(minutes: 15),
            onTimeout: () {
              // ignore: avoid_print
              print('[Warning] Future timed out after 15 minutes');
              return;
            },
          ),
        ),
      );

      // Longer delay between batches when processing slowly to avoid overwhelming server
      // Increase delay if we're seeing timeouts
      final delayMs = _consecutiveErrors > 0 ? 1000 : 500;
      await Future.delayed(Duration(milliseconds: delayMs));
    }

    setState(() {
      _processingQueue = false;
    });
  }

  Future<void> _pickAndUpload({bool multiple = true}) async {
    setState(() {
      _error = null;
    });

    try {
      List<XFile> files = [];
      if (multiple) {
        files = await _picker.pickMultiImage(imageQuality: 90);
      } else {
        final one = await _picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 90,
        );
        if (one != null) files = [one];
      }

      if (files.isEmpty) return;

      // Add all files to queue
      final newItems = files.map((file) {
        return QueueItem(
          id: '${DateTime.now().millisecondsSinceEpoch}_${file.name}',
          fileName: file.name,
          filePath: file.path,
          status: QueueItemStatus.pending,
        );
      }).toList();

      setState(() {
        _queue.addAll(newItems);
      });

      // Start processing queue if not already processing
      if (!_processingQueue) {
        _processQueue();
      }
      // If already processing, new items will be picked up by the existing loop
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    }
  }

  Future<void> _showImageSourceDialog() async {
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (context) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.blue),
              title: const Text('Take Photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.green),
              title: const Text('Choose from Gallery (Multiple)'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            const Divider(),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    setState(() {
      _error = null;
    });

    try {
      List<XFile> files = [];

      if (source == ImageSource.camera) {
        final captured = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 90,
        );
        if (captured != null) files = [captured];
      } else {
        final multiFiles = await _picker.pickMultiImage(imageQuality: 90);
        if (multiFiles.isNotEmpty) files = multiFiles;
      }

      if (files.isEmpty) return;

      // Add all files to queue
      final newItems = files.map((file) {
        return QueueItem(
          id: '${DateTime.now().millisecondsSinceEpoch}_${file.name}',
          fileName: file.name,
          filePath: file.path,
          status: QueueItemStatus.pending,
        );
      }).toList();

      setState(() {
        _queue.addAll(newItems);
      });

      // Start processing queue if not already processing
      if (!_processingQueue) {
        _processQueue();
      }
      // If already processing, new items will be picked up by the existing loop
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    }
  }

  void _clearQueue() {
    setState(() {
      _queue.clear();
      _completedResults.clear();
    });
  }

  void _retryItem(QueueItem item) {
    setState(() {
      item.status = QueueItemStatus.pending;
      item.error = null;
    });
    if (!_processingQueue) {
      _processQueue();
    }
  }

  Widget _buildQueueItem(QueueItem item, int index) {
    IconData icon;
    Color color;
    String statusText;

    switch (item.status) {
      case QueueItemStatus.pending:
        icon = Icons.hourglass_empty;
        color = Colors.grey;
        statusText = 'Pending';
        break;
      case QueueItemStatus.processing:
        icon = Icons.sync;
        color = Colors.blue;
        statusText = 'Processing...';
        break;
      case QueueItemStatus.completed:
        icon = Icons.check_circle;
        color = Colors.green;
        statusText = 'Completed';
        break;
      case QueueItemStatus.error:
        icon = Icons.error;
        color = Colors.red;
        statusText = 'Error';
        break;
    }

    final bg = Theme.of(context).cardColor;
    // Position among pending items for ETA
    int pendingBefore = 0;
    for (int i = 0; i < index; i++) {
      if (_queue[i].status == QueueItemStatus.pending) pendingBefore++;
    }
    final pendingEtaSec =
    (_avgProcessSeconds * (pendingBefore + (_processingQueue ? 1 : 0)))
        .ceil();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: color.withOpacity(0.25)),
                      ),
                      child: Text(
                        statusText,
                        style: TextStyle(
                          color: color,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (item.status == QueueItemStatus.completed &&
                    item.result != null) ...[
                  Text(
                    '${item.result!.merchant ?? 'Unknown'} • '
                        '${item.result!.totalAmount?.toStringAsFixed(2) ?? '-'} '
                        '${item.result!.currency ?? ''}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
                if (item.status == QueueItemStatus.pending) ...[
                  Text(
                    pendingEtaSec >= 60
                        ? 'ETA ~${(pendingEtaSec / 60).ceil()} min'
                        : 'ETA ~${pendingEtaSec}s',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ] else if (item.status == QueueItemStatus.error &&
                    item.error != null) ...[
                  Text(
                    item.error!,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.red.shade600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (item.status == QueueItemStatus.processing)
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          if (item.status == QueueItemStatus.error)
            TextButton.icon(
              onPressed: () => _retryItem(item),
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<bool> _onWillPop() async {
    // Check if there's active processing or pending items
    final hasActiveProcessing = _processingQueue ||
        _queue.any((q) =>
        q.status == QueueItemStatus.pending ||
            q.status == QueueItemStatus.processing);

    if (!hasActiveProcessing) {
      return true; // Allow navigation
    }

    // Show confirmation dialog
    final shouldLeave = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.orange.shade700,
              size: 28,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Processing in Progress',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You have receipts being processed. If you leave now, the processing will continue in the background, but you won\'t see the results here.',
              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline,
                      color: Colors.blue.shade700, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_queue.where((q) => q.status == QueueItemStatus.pending || q.status == QueueItemStatus.processing).length} receipt(s) in queue',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.blue.shade900,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Stay on Page',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.orange.shade700,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            child: const Text(
              'Leave Anyway',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    return shouldLeave ?? false;
  }

  void _preventNavigationDuringProcessing() {
    final hasActiveProcessing = _processingQueue ||
        _queue.any((q) =>
        q.status == QueueItemStatus.pending ||
            q.status == QueueItemStatus.processing);

    if (hasActiveProcessing && !_bannerShown) {
      // Show a persistent banner
      _bannerShown = true;
      ScaffoldMessenger.of(context).showMaterialBanner(
        MaterialBanner(
          content: Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Processing ${_queue.where((q) => q.status == QueueItemStatus.pending || q.status == QueueItemStatus.processing).length} receipt(s). Please wait...',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.blue.shade700,
          leadingPadding: const EdgeInsets.only(left: 16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          actions: [
            TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
                _bannerShown = false;
              },
              child: const Text(
                'DISMISS',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    } else if (!hasActiveProcessing && _bannerShown) {
      // Hide banner when processing is done
      ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
      _bannerShown = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasQueue = _queue.isNotEmpty;
    final hasResults = _completedResults.isNotEmpty;
    final hasActiveProcessing = _processingQueue ||
        _queue.any((q) =>
        q.status == QueueItemStatus.pending ||
            q.status == QueueItemStatus.processing);

    // Show/hide processing banner
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _preventNavigationDuringProcessing();
      }
    });

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new),
            onPressed: hasActiveProcessing
                ? () async {
              final shouldLeave = await _onWillPop();
              if (shouldLeave && mounted) {
                Navigator.of(context).maybePop();
              }
            }
                : () => Navigator.of(context).maybePop(),
          ),
          title: Row(
            children: [
              Flexible(
                child: Text(
                  'Receipt Parser 📤',
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (hasActiveProcessing) ...[
                const SizedBox(width: 8),
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                  ),
                ),
              ],
            ],
          ),
          // 🔹 Make the nav bar light instead of purple
          backgroundColor: Colors.white.withOpacity(0.92),
          foregroundColor: kInk,
          elevation: 0,
          automaticallyImplyLeading: false,
          surfaceTintColor: Colors.transparent,
          actions: [
            IconButton(
              icon: const Icon(Icons.arrow_forward_ios),
              tooltip: 'Insights',
              onPressed: hasActiveProcessing
                  ? null // Disable during processing
                  : () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const InsightsPage(),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Server Settings',
              onPressed: hasActiveProcessing
                  ? null // Disable during processing
                  : () async {
                final ctrl = TextEditingController(
                  text: ReceiptService.getBaseUrl(),
                );
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Server URL'),
                    content: TextField(
                      controller: ctrl,
                      decoration: const InputDecoration(
                        hintText: 'http://<ip>:8000',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () =>
                            Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () =>
                            Navigator.pop(context, true),
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  ReceiptService.setBaseUrl(ctrl.text.trim());
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: const [
                            Icon(Icons.check_circle,
                                color: Colors.white),
                            SizedBox(width: 12),
                            Text('Server URL updated successfully!'),
                          ],
                        ),
                        backgroundColor: Colors.green,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.history),
              onPressed: hasActiveProcessing
                  ? null // Disable during processing
                  : () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SavedReceiptsPage(),
                  ),
                );
              },
              tooltip: 'Saved Receipts',
            ),
          ],
        ),
        body: Stack(
          children: [
            // Animated background gradient (like login/signup)
            AnimatedBuilder(
              animation: _bgAnimation,
              builder: (_, __) {
                final isDark =
                    Theme.of(context).brightness == Brightness.dark;
                return Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark
                          ? [
                        Color.lerp(
                          const Color(0xFF1F2731),
                          const Color(0xFF263042),
                          _bgAnimation.value,
                        )!,
                        Color.lerp(
                          const Color(0xFF16352F),
                          const Color(0xFF1D3A54),
                          1 - _bgAnimation.value,
                        )!,
                      ]
                          : [
                        Color.lerp(
                          kLightBg1,
                          Colors.white,
                          _bgAnimation.value,
                        )!,
                        Color.lerp(
                          kLightBg2,
                          const Color(0xFFF7FFF9),
                          1 - _bgAnimation.value,
                        )!,
                      ],
                    ),
                  ),
                );
              },
            ),
            // Pastel glow blobs (like login/signup)
            Positioned(
              left: -60,
              top: -40,
              child: _GlowBlob(
                size: 200,
                color: kLavender.withOpacity(.10),
                blur: 60,
                spread: 30,
              ),
            ),
            Positioned(
              right: -50,
              bottom: -50,
              child: _GlowBlob(
                size: 220,
                color: kMint.withOpacity(.10),
                blur: 60,
                spread: 30,
              ),
            ),
            Positioned(
              right: 40,
              top: 80,
              child: _GlowBlob(
                size: 110,
                color: kPeach.withOpacity(.12),
                blur: 40,
                spread: 20,
              ),
            ),
            // Main content
            SafeArea(
              child: Scrollbar(
                thickness: 4.0,
                radius: const Radius.circular(10),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Beautiful header card with elegant gradient
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter:
                          ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [kLavender, kMint],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: kLavender.withOpacity(0.25),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 84,
                                  height: 84,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color:
                                    Colors.white.withOpacity(0.2),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.white
                                            .withOpacity(0.3),
                                        blurRadius: 18,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.document_scanner,
                                    size: 40,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ShaderMask(
                                  shaderCallback: (rect) =>
                                      const LinearGradient(
                                        colors: [Colors.white, Colors.white],
                                      ).createShader(
                                        Rect.fromLTWH(
                                          0,
                                          0,
                                          rect.width,
                                          rect.height,
                                        ),
                                      ),
                                  child: const Text(
                                    'Upload Your Receipt',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: .2,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Scan or upload receipt images for instant data extraction',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    color: Colors.white
                                        .withOpacity(0.95),
                                    height: 1.4,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Action button with elegant gradient (like login/signup)
                      SizedBox(
                        height: 56,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [kLavender, kMint],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: kMint.withOpacity(0.25),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: ElevatedButton.icon(
                            onPressed: _showImageSourceDialog,
                            icon: const Icon(
                              Icons.add_a_photo_outlined,
                              size: 24,
                            ),
                            label: Text(
                              _processingQueue
                                  ? 'Add More to Queue (${_queue.where((q) => q.status == QueueItemStatus.pending).length} pending)'
                                  : 'Scan / Upload Receipt',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              elevation: 0,
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                      ),

                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border:
                            Border.all(color: Colors.red.shade200),
                          ),
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],

                      // Queue Status
                      if (hasQueue) ...[
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color:
                            Colors.blue.shade50.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.blue.shade200,
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.queue,
                                        color: Colors.blue.shade700,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Processing Queue',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                          fontWeight:
                                          FontWeight.bold,
                                          color: Colors
                                              .blue.shade900,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding:
                                        const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.blue.shade700,
                                          borderRadius:
                                          BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Text(
                                          '${_queue.length}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight:
                                            FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_processingQueue)
                                    Row(
                                      children: [
                                        const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child:
                                          CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Builder(
                                          builder: (_) {
                                            final pending = _queue
                                                .where(
                                                  (q) =>
                                              q.status ==
                                                  QueueItemStatus
                                                      .pending,
                                            )
                                                .length;
                                            final etaSec =
                                            (_avgProcessSeconds *
                                                (1 + pending))
                                                .ceil();
                                            final text =
                                            etaSec >= 60
                                                ? 'Processing… ~${(etaSec / 60).ceil()} min'
                                                : 'Processing… ~${etaSec}s';
                                            return Text(
                                              text,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors
                                                    .blue.shade700,
                                                fontWeight:
                                                FontWeight.w500,
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  if (!_processingQueue && hasQueue)
                                    TextButton.icon(
                                      icon: const Icon(
                                        Icons.clear,
                                        size: 16,
                                      ),
                                      label: const Text('Clear'),
                                      style: TextButton.styleFrom(
                                        padding:
                                        const EdgeInsets
                                            .symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                      ),
                                      onPressed: _clearQueue,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              // Server Capacity Debug Info (only show if processing)
                              if (_processingQueue &&
                                  _recentProcessingTimes
                                      .isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  margin: const EdgeInsets.only(
                                    bottom: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.shade50,
                                    borderRadius:
                                    BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.amber.shade200,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.speed,
                                        size: 16,
                                        color: Colors.amber.shade700,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment
                                              .start,
                                          children: [
                                            Text(
                                              'Server Capacity: $_maxConcurrent parallel',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight:
                                                FontWeight.bold,
                                                color: Colors.amber
                                                    .shade900,
                                              ),
                                            ),
                                            if (_recentProcessingTimes
                                                .length >=
                                                3) ...[
                                              const SizedBox(
                                                  height: 4),
                                              Text(
                                                'Avg: ${(_recentProcessingTimes.reduce((a, b) => a + b) / _recentProcessingTimes.length).toStringAsFixed(1)}s | '
                                                    'Success: ${(_recentSuccesses.where((s) => s).length / _recentSuccesses.length * 100).toStringAsFixed(0)}%',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors
                                                      .amber.shade800,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              ..._queue
                                  .asMap()
                                  .entries
                                  .map(
                                    (entry) => Padding(
                                  padding:
                                  const EdgeInsets.only(
                                    bottom: 8,
                                  ),
                                  child: _buildQueueItem(
                                    entry.value,
                                    entry.key,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Completed Results
                      if (hasResults) ...[
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color:
                            Colors.green.shade50.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.green.shade200,
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    color: Colors.green.shade700,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Completed Results',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                      fontWeight:
                                      FontWeight.bold,
                                      color: Colors
                                          .green.shade900,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding:
                                    const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade700,
                                      borderRadius:
                                      BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '${_completedResults.length}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ..._completedResults
                                  .asMap()
                                  .entries
                                  .map(
                                    (entry) {
                                  final r = entry.value;
                                  return Padding(
                                    padding:
                                    const EdgeInsets.only(
                                        bottom: 12),
                                    child: Card(
                                      elevation: 2,
                                      shape:
                                      RoundedRectangleBorder(
                                        borderRadius:
                                        BorderRadius.circular(
                                            12),
                                      ),
                                      child: ListTile(
                                        contentPadding:
                                        const EdgeInsets
                                            .symmetric(
                                          horizontal: 16,
                                          vertical: 8,
                                        ),
                                        leading: CircleAvatar(
                                          backgroundColor:
                                          Colors.green
                                              .shade100,
                                          radius: 24,
                                          child: Icon(
                                            Icons.receipt,
                                            color: Colors.green
                                                .shade700,
                                          ),
                                        ),
                                        title: Text(
                                          r.merchant ?? r.file,
                                          maxLines: 1,
                                          overflow: TextOverflow
                                              .ellipsis,
                                          style:
                                          const TextStyle(
                                            fontWeight:
                                            FontWeight.bold,
                                          ),
                                        ),
                                        subtitle: Padding(
                                          padding:
                                          const EdgeInsets
                                              .only(top: 4),
                                          child: Column(
                                            crossAxisAlignment:
                                            CrossAxisAlignment
                                                .start,
                                            children: [
                                              Row(
                                                children: [
                                                  Icon(
                                                    Icons
                                                        .calendar_today,
                                                    size: 14,
                                                    color: Colors
                                                        .grey
                                                        .shade600,
                                                  ),
                                                  const SizedBox(
                                                      width: 4),
                                                  Text(
                                                    '${r.date ?? '-'}',
                                                    style:
                                                    TextStyle(
                                                      fontSize:
                                                      12,
                                                      color: Colors
                                                          .grey
                                                          .shade700,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(
                                                  height: 2),
                                              Row(
                                                children: [
                                                  Icon(
                                                    Icons
                                                        .attach_money,
                                                    size: 14,
                                                    color: Colors
                                                        .grey
                                                        .shade600,
                                                  ),
                                                  const SizedBox(
                                                      width: 4),
                                                  Text(
                                                    '${r.totalAmount?.toStringAsFixed(2) ?? '-'} ${r.currency ?? ''}',
                                                    style:
                                                    TextStyle(
                                                      fontSize:
                                                      12,
                                                      color: Colors
                                                          .grey
                                                          .shade700,
                                                      fontWeight:
                                                      FontWeight
                                                          .w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(
                                                  height: 2),
                                              Row(
                                                children: [
                                                  Icon(
                                                    Icons
                                                        .category,
                                                    size: 14,
                                                    color: Colors
                                                        .grey
                                                        .shade600,
                                                  ),
                                                  const SizedBox(
                                                      width: 4),
                                                  Text(
                                                    r.category
                                                        .toUpperCase(),
                                                    style:
                                                    TextStyle(
                                                      fontSize:
                                                      12,
                                                      color: Colors
                                                          .grey
                                                          .shade700,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        trailing: Row(
                                          mainAxisSize:
                                          MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(
                                                Icons.edit,
                                                size: 20,
                                              ),
                                              onPressed:
                                                  () async {
                                                final result =
                                                await Navigator
                                                    .push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder:
                                                        (_) =>
                                                        EditReceiptPage(
                                                          receiptItem:
                                                          r,
                                                        ),
                                                  ),
                                                );
                                                if (result ==
                                                    true &&
                                                    mounted) {
                                                  ScaffoldMessenger
                                                      .of(
                                                      context)
                                                      .showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                          'Receipt saved successfully!'),
                                                      backgroundColor:
                                                      Colors
                                                          .green,
                                                    ),
                                                  );
                                                }
                                              },
                                              tooltip:
                                              'Edit & Save',
                                              color: Colors.purple,
                                            ),
                                            const Icon(
                                              Icons
                                                  .chevron_right,
                                              color:
                                              Colors.grey,
                                            ),
                                          ],
                                        ),
                                        onTap: () {
                                          Navigator.of(context)
                                              .push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  ReceiptDetailPage(
                                                    item: r,
                                                  ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Empty State with elegant styling
                      if (!hasQueue && !hasResults) ...[
                        const SizedBox(height: 60),
                        Center(
                          child: Column(
                            mainAxisAlignment:
                            MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .brightness ==
                                      Brightness.dark
                                      ? Colors.white
                                      .withOpacity(0.05)
                                      : Colors.white
                                      .withOpacity(0.6),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Theme.of(context)
                                        .brightness ==
                                        Brightness.dark
                                        ? Colors.white
                                        .withOpacity(0.1)
                                        : kLavender
                                        .withOpacity(0.3),
                                    width: 2,
                                  ),
                                ),
                                child: Icon(
                                  Icons.receipt_long,
                                  size: 64,
                                  color: Theme.of(context)
                                      .brightness ==
                                      Brightness.dark
                                      ? Colors.white
                                      .withOpacity(0.6)
                                      : kInkSoft,
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                'No results yet.',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context)
                                      .brightness ==
                                      Brightness.dark
                                      ? Colors.white
                                      .withOpacity(0.9)
                                      : kInk,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Upload receipt images to parse.',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  color: Theme.of(context)
                                      .brightness ==
                                      Brightness.dark
                                      ? Colors.white
                                      .withOpacity(0.7)
                                      : kInkSoft,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 60),
                      ],

                      const SizedBox(height: 20), // Bottom padding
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
}

class ReceiptDetailPage extends StatelessWidget {
  final ReceiptItem item;
  const ReceiptDetailPage({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(item.merchant ?? item.file),
        // 🔹 Make detail page nav bar light as well
        backgroundColor: Colors.white.withOpacity(0.92),
        foregroundColor: kInk,
        elevation: 0,
        automaticallyImplyLeading: false,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EditReceiptPage(receiptItem: item),
                ),
              );
              if (result == true) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Receipt saved successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            tooltip: 'Edit & Save',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Parsed data summary
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '📊 Parsed Data',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow('File', item.file),
                      _buildInfoRow(
                          'Date', item.date ?? 'Not detected'),
                      _buildInfoRow(
                          'Merchant', item.merchant ?? 'Not detected'),
                      _buildInfoRow(
                        'Total Amount',
                        '${item.totalAmount?.toStringAsFixed(2) ?? 'Not detected'} ${item.currency ?? ''}',
                      ),
                      _buildInfoRow('Category', item.category),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Full OCR text
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '📄 Full OCR Text',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SelectableText(
                        item.text.isEmpty
                            ? 'No OCR text available.'
                            : _formatOcrText(item.text),
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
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
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style:
              const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.grey),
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
              buffer.writeln(
                  '... (${merchants.length - 5} more merchants)');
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

// ===== Helper widget for glow blobs (same as Login/Signup) =====
class _GlowBlob extends StatelessWidget {
  final double size;
  final Color color;
  final double blur;
  final double spread;
  const _GlowBlob({
    required this.size,
    required this.color,
    this.blur = 50,
    this.spread = 30,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          boxShadow: [
            BoxShadow(
              color: color,
              blurRadius: blur,
              spreadRadius: spread,
            ),
          ],
        ),
      ),
    );
  }
}
