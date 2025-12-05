class SavedReceipt {
  final String? id; // Firestore document ID
  final String userId;
  final int? serverId; // backend receipt id (Postgres)
  final String file;
  final String text;
  final String? date;
  final String? merchant;
  final String? merchantLc; // lowercase for indexed search
  final double? totalAmount;
  final String? currency;
  final String category;
  final DateTime savedAt;
  final DateTime? updatedAt;
  final bool hasMissing; // computed flag for attention

  SavedReceipt({
    this.id,
    required this.userId,
    this.serverId,
    required this.file,
    required this.text,
    this.date,
    this.merchant,
    this.merchantLc,
    this.totalAmount,
    this.currency,
    required this.category,
    required this.savedAt,
    this.updatedAt,
    this.hasMissing = false,
  });

  factory SavedReceipt.fromJson(Map<String, dynamic> json, String docId) {
    return SavedReceipt(
      id: docId,
      userId: json['userId'] ?? '',
      serverId: json['serverId'] as int?,
      file: json['file'] ?? '',
      text: json['text'] ?? '',
      date: json['date'],
      merchant: json['merchant'],
      merchantLc: json['merchant_lc'],
      totalAmount: json['totalAmount'] != null 
          ? (json['totalAmount'] is int 
              ? (json['totalAmount'] as int).toDouble()
              : (json['totalAmount'] as num).toDouble())
          : null,
      currency: json['currency'],
      category: json['category'] ?? 'other',
      savedAt: json['savedAt'] != null 
          ? (json['savedAt'] as dynamic).toDate()
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null 
          ? (json['updatedAt'] as dynamic).toDate()
          : null,
      hasMissing: json['hasMissing'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'serverId': serverId,
      'file': file,
      'text': text,
      'date': date,
      'merchant': merchant,
      'merchant_lc': merchantLc,
      'totalAmount': totalAmount,
      'currency': currency,
      'category': category,
      'savedAt': savedAt,
      if (updatedAt != null) 'updatedAt': updatedAt,
      'hasMissing': hasMissing,
    };
  }

  SavedReceipt copyWith({
    String? id,
    String? userId,
    int? serverId,
    String? file,
    String? text,
    String? date,
    String? merchant,
    String? merchantLc,
    double? totalAmount,
    String? currency,
    String? category,
    DateTime? savedAt,
    DateTime? updatedAt,
    bool? hasMissing,
  }) {
    return SavedReceipt(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      serverId: serverId ?? this.serverId,
      file: file ?? this.file,
      text: text ?? this.text,
      date: date ?? this.date,
      merchant: merchant ?? this.merchant,
      merchantLc: merchantLc ?? this.merchantLc,
      totalAmount: totalAmount ?? this.totalAmount,
      currency: currency ?? this.currency,
      category: category ?? this.category,
      savedAt: savedAt ?? this.savedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      hasMissing: hasMissing ?? this.hasMissing,
    );
  }
}
