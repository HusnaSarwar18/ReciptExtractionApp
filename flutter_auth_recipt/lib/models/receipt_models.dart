class ReceiptItem {
  final int? id; // server receipt id
  final String file;
  final String text;
  final String? date;
  final String? merchant;
  final double? totalAmount;
  final String? currency;
  final String category;

  ReceiptItem({
    this.id,
    required this.file,
    required this.text,
    required this.date,
    required this.merchant,
    required this.totalAmount,
    required this.currency,
    required this.category,
  });

  factory ReceiptItem.fromJson(Map<String, dynamic> j) => ReceiptItem(
        id: j['id'] as int?,
        file: j['file'] ?? '',
        text: j['text'] ?? '',
        date: j['date'],
        merchant: j['merchant'],
        totalAmount: (j['total_amount'] is int)
            ? (j['total_amount'] as int).toDouble()
            : (j['total_amount'] as num?)?.toDouble(),
        currency: j['currency'],
        category: j['category'] ?? 'other',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'file': file,
        'text': text,
        'date': date,
        'merchant': merchant,
        'total_amount': totalAmount,
        'currency': currency,
        'category': category,
      };
}

class ExtractResponse {
  final int count;
  final List<ReceiptItem> results;
  final String? excelUrl;

  ExtractResponse({
    required this.count,
    required this.results,
    this.excelUrl,
  });

  factory ExtractResponse.fromJson(Map<String, dynamic> j) => ExtractResponse(
        count: j['count'] ?? 0,
        results: (j['results'] as List<dynamic>? ?? [])
            .map((e) => ReceiptItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        excelUrl: j['excel_url'],
      );

  Map<String, dynamic> toJson() => {
        'count': count,
        'results': results.map((e) => e.toJson()).toList(),
        'excel_url': excelUrl,
      };
}

enum QueueItemStatus {
  pending,
  processing,
  completed,
  error,
}

class QueueItem {
  final String id;
  final String fileName;
  final String? filePath;
  QueueItemStatus status;
  ReceiptItem? result;
  String? error;

  QueueItem({
    required this.id,
    required this.fileName,
    this.filePath,
    this.status = QueueItemStatus.pending,
    this.result,
    this.error,
  });
}