import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
// ignore: unnecessary_import
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import '../models/receipt_models.dart';
import '../config/api_config.dart';
import 'preferences_service.dart';

class ReceiptService {
  static String _baseUrl = ApiConfig.baseUrl; // overridable at runtime

  static void setBaseUrl(String url) {
    _baseUrl = url;
  }

  static String getBaseUrl() => _baseUrl;

  Dio get _dio {
    final dio = Dio(BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      sendTimeout: ApiConfig.sendTimeout,
      headers: const {},
    ));
    
    // Add logging interceptor for debugging
    if (kDebugMode) {
      dio.interceptors.add(LogInterceptor(
        requestBody: true,
        responseBody: true,
        error: true,
        logPrint: (obj) => debugPrint('[Dio] $obj'),
      ));
    }
    
    return dio;
  }
  
  /// Convert DioException to user-friendly error message
  static String prettyError(DioException e) {
    // Handle connection/timeout errors
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return 'Connection timed out. Please check your internet connection and try again.';
    }
    
    if (e.type == DioExceptionType.connectionError) {
      return 'Cannot connect to server. Please check:\n'
          '• Backend is running\n'
          '• Correct IP address (Android emulator: 10.0.2.2, Physical device: your PC IP)\n'
          '• Firewall allows connections';
    }
    
    // Handle HTTP status codes
    final code = e.response?.statusCode ?? 0;
    final data = e.response?.data;
    
    if (code == 404) {
      return 'Endpoint not found (404). Please check the API URL is correct.';
    }
    if (code == 401) {
      return 'Session expired. Please sign in again.';
    }
    if (code == 413) {
      return 'Image too large. Please try a smaller photo or compress the image.';
    }
    if (code == 422) {
      final detail = data is Map ? data['detail'] : null;
      if (detail != null) {
        return 'Validation error: $detail';
      }
      return 'Invalid request. Please check the file format.';
    }
    if (code >= 500) {
      return 'Server error ($code). Please try again in a moment.';
    }
    if (code >= 400) {
      final detail = data is Map ? data['detail'] : null;
      if (detail != null) {
        return 'Error ($code): $detail';
      }
      return 'Request failed ($code). Please try again.';
    }
    
    // Generic error
    return 'Upload failed: ${e.message ?? e.toString()}';
  }

  /// Poll job status until completion
  Future<ExtractResponse> pollJobStatus({
    required String jobId,
    Duration pollInterval = const Duration(seconds: 2),
    Duration maxWaitTime = const Duration(minutes: 10),
  }) async {
    final startTime = DateTime.now();
    int pollCount = 0;
    
    debugPrint('[ReceiptService] Starting to poll job status for job_id: $jobId');
    
    while (DateTime.now().difference(startTime) < maxWaitTime) {
      pollCount++;
      try {
        final resp = await _dio.get(
          '/api/jobs/$jobId',
          options: Options(
            responseType: ResponseType.json,
            validateStatus: (status) => status != null && status < 600,
          ),
        );

        if (resp.statusCode != 200) {
          throw DioException(
            requestOptions: resp.requestOptions,
            response: resp,
            type: DioExceptionType.badResponse,
            message: 'Failed to check job status: ${resp.statusCode}',
          );
        }

        final data = resp.data as Map<String, dynamic>;
        final status = data['status'] as String?;
        
        debugPrint('[ReceiptService] Poll #$pollCount: Job status = $status');

        if (status == 'completed') {
          // Job completed - extract results
          final receiptItems = <ReceiptItem>[];
          
          if (data.containsKey('results') && data['results'] is List) {
            // Batch processing result - results is a list of result objects
            // Each result has: {"status": "SUCCESS", "receipt": {...}} or {"status": "FAILED", "error": "..."}
            final resultsList = data['results'] as List;
            
            for (var resultItem in resultsList) {
              if (resultItem is Map<String, dynamic>) {
                final itemStatus = resultItem['status'] as String?;
                if (itemStatus == 'SUCCESS' && resultItem.containsKey('receipt')) {
                  // Extract receipt from the result
                  final receiptData = resultItem['receipt'] as Map<String, dynamic>;
                  try {
                    receiptItems.add(ReceiptItem.fromJson(receiptData));
                  } catch (e) {
                    debugPrint('[ReceiptService] Failed to parse receipt item: $e');
                  }
                } else if (itemStatus == 'SUCCESS' && resultItem.containsKey('id')) {
                  // Alternative format: result item is directly a ReceiptItem
                  try {
                    receiptItems.add(ReceiptItem.fromJson(resultItem));
                  } catch (e) {
                    debugPrint('[ReceiptService] Failed to parse receipt item (direct format): $e');
                  }
                }
                // Skip FAILED items - they're logged but not included in results
              } else if (resultItem is Map<String, dynamic> && resultItem.containsKey('id')) {
                // Direct ReceiptItem format (no wrapper)
                try {
                  receiptItems.add(ReceiptItem.fromJson(resultItem));
                } catch (e) {
                  debugPrint('[ReceiptService] Failed to parse receipt item (direct): $e');
                }
              }
            }
          }
          
          // Also check for single 'result' field (non-batch)
          if (receiptItems.isEmpty && data.containsKey('result')) {
            try {
              final resultData = data['result'];
              if (resultData is Map<String, dynamic>) {
                receiptItems.add(ReceiptItem.fromJson(resultData));
              }
            } catch (e) {
              debugPrint('[ReceiptService] Failed to parse single result: $e');
            }
          }
          
          if (receiptItems.isEmpty) {
            debugPrint('[ReceiptService] Job completed but no valid results found. Response data: $data');
            throw Exception('Job completed but no valid receipt results found in response');
          }
          
          debugPrint('[ReceiptService] Job completed: extracted ${receiptItems.length} receipt(s)');
          return ExtractResponse(
            count: receiptItems.length,
            results: receiptItems,
            excelUrl: null,
          );
        } else if (status == 'failed') {
          final errorMsg = data['error'] ?? data['message'] ?? 'Job failed';
          throw Exception(errorMsg);
        } else if (status == 'pending' || status == 'processing') {
          // Still processing - wait and poll again
          final progress = data['progress'] as int?;
          final message = data['message'] as String?;
          if (progress != null || message != null) {
            debugPrint('[ReceiptService] Job $status: $message (progress: ${progress ?? 'N/A'}%)');
          }
          await Future.delayed(pollInterval);
          continue;
        } else {
          // Unknown status
          debugPrint('[ReceiptService] Unknown job status: $status, continuing to poll...');
          await Future.delayed(pollInterval);
          continue;
        }
      } on DioException catch (e) {
        debugPrint('[ReceiptService] Error polling job status: $e');
        rethrow;
      } catch (e) {
        debugPrint('[ReceiptService] Unexpected error polling job: $e');
        rethrow;
      }
    }
    
    throw Exception('Job polling timed out after ${maxWaitTime.inMinutes} minutes');
  }

  /// Upload a single image (XFile from image_picker) to the API.
  /// Returns ExtractResponse with single result.
  /// If server returns 202 (queued), automatically polls until completion.
  Future<ExtractResponse> uploadSingleReceipt({
    required XFile file,
    bool makeExcel = false,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    final formData = FormData();

    // Attach current user's identity for server persistence
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      formData.fields.add(MapEntry('user_email', user.email ?? 'unknown@example.com'));
      formData.fields.add(MapEntry('user_name', user.displayName ?? ''));
      try {
        final token = await user.getIdToken();
        if (token != null && token.isNotEmpty) {
          formData.fields.add(MapEntry('id_token', token));
        }
      } catch (_) {}
    } else {
      formData.fields.add(const MapEntry('user_email', 'guest@example.com'));
      formData.fields.add(const MapEntry('user_name', ''));
    }
    
    // Add preferred currency for 100% accuracy
    final prefs = await PreferencesService.getInstance();
    final preferredCurrency = prefs.defaultCurrency;
    if (preferredCurrency.isNotEmpty) {
      formData.fields.add(MapEntry('preferred_currency', preferredCurrency));
    }

    // Compress image for better performance
    final compressedFile = await _compressImage(file);
    final fileName = file.name;
    final fileExt = fileName.split('.').last.toLowerCase();

    formData.files.add(MapEntry(
      'files',
      await MultipartFile.fromFile(
        compressedFile.path,
        filename: fileName,
        contentType: _guessContentType(fileExt),
      ),
    ));

    try {
      final resp = await _dio.post(
        '/api/receipts/extract',
        queryParameters: {'make_excel': makeExcel},
        data: formData,
        options: Options(
          contentType: 'multipart/form-data',
          responseType: ResponseType.json,
          // Don't throw on 4xx/5xx - return response so we can inspect it
          validateStatus: (status) => status != null && status < 600,
        ),
        onSendProgress: onSendProgress,
      );

      debugPrint('[ReceiptService] Upload response: status=${resp.statusCode}, data=${resp.data}');

      // Handle 202 Accepted (async job queued) - MUST check before general success check
      if (resp.statusCode == 202) {
        final data = resp.data as Map<String, dynamic>;
        final jobId = data['job_id'] as String?;
        if (jobId != null) {
          debugPrint('[ReceiptService] Job queued with ID: $jobId, polling for results...');
          // Poll until job completes
          return await pollJobStatus(jobId: jobId);
        } else {
          throw DioException(
            requestOptions: resp.requestOptions,
            response: resp,
            type: DioExceptionType.badResponse,
            message: 'Server returned 202 but no job_id in response',
          );
        }
      }

      if (resp.statusCode != null && resp.statusCode! >= 200 && resp.statusCode! < 300) {
        return ExtractResponse.fromJson(resp.data as Map<String, dynamic>);
      } else {
        final errorMsg = resp.data is Map 
            ? (resp.data['detail'] ?? resp.data['message'] ?? 'Unknown error')
            : 'Upload failed: ${resp.statusCode} ${resp.statusMessage}';
        debugPrint('[ReceiptService] Upload failed: $errorMsg');
        throw DioException(
          requestOptions: resp.requestOptions,
          response: resp,
          type: DioExceptionType.badResponse,
          message: errorMsg,
        );
      }
    } on DioException catch (e) {
      debugPrint('[ReceiptService] DioException type: ${e.type}');
      debugPrint('[ReceiptService] Status: ${e.response?.statusCode}');
      debugPrint('[ReceiptService] Data: ${e.response?.data}');
      debugPrint('[ReceiptService] Message: ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('[ReceiptService] Unexpected error: $e');
      rethrow;
    }
  }

  /// Upload one or multiple images (XFile from image_picker) to the API.
  /// Set [makeExcel]=true to get an excel_url back.
  Future<ExtractResponse> uploadReceipts({
    required List<XFile> files,
    bool makeExcel = true,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    if (files.isEmpty) {
      throw Exception('No files selected');
    }

    final formData = FormData();

    // Attach current user's identity for server persistence
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      formData.fields.add(MapEntry('user_email', user.email ?? 'unknown@example.com'));
      formData.fields.add(MapEntry('user_name', user.displayName ?? ''));
      try {
        final token = await user.getIdToken();
        if (token != null && token.isNotEmpty) {
          formData.fields.add(MapEntry('id_token', token));
        }
      } catch (_) {}
    } else {
      // Fallback to avoid 422 when not logged in
      formData.fields.add(const MapEntry('user_email', 'guest@example.com'));
      formData.fields.add(const MapEntry('user_name', ''));
    }
    
    // Add preferred currency for 100% accuracy
    final prefs = await PreferencesService.getInstance();
    final preferredCurrency = prefs.defaultCurrency;
    if (preferredCurrency.isNotEmpty) {
      formData.fields.add(MapEntry('preferred_currency', preferredCurrency));
    }

    for (final xf in files) {
      // Compress image for better performance
      final compressedFile = await _compressImage(xf);
      
      final fileName = xf.name;
      final fileExt = fileName.split('.').last.toLowerCase();

      formData.files.add(MapEntry(
        'files',
        await MultipartFile.fromFile(
          compressedFile.path,
          filename: fileName,
          contentType: _guessContentType(fileExt),
        ),
      ));
    }

    try {
      final resp = await _dio.post(
        '/api/receipts/extract',
        queryParameters: {'make_excel': makeExcel},
        data: formData,
        options: Options(
          contentType: 'multipart/form-data',
          responseType: ResponseType.json,
          // Don't throw on 4xx/5xx - return response so we can inspect it
          validateStatus: (status) => status != null && status < 600,
        ),
        onSendProgress: onSendProgress,
      );

      debugPrint('[ReceiptService] Upload response: status=${resp.statusCode}, data=${resp.data}');

      // Handle 202 Accepted (async job queued)
      if (resp.statusCode == 202) {
        final data = resp.data as Map<String, dynamic>;
        final jobId = data['job_id'] as String?;
        if (jobId != null) {
          debugPrint('[ReceiptService] Job queued with ID: $jobId, polling for results...');
          // Poll until job completes
          return await pollJobStatus(jobId: jobId);
        } else {
          throw DioException(
            requestOptions: resp.requestOptions,
            response: resp,
            type: DioExceptionType.badResponse,
            message: 'Server returned 202 but no job_id in response',
          );
        }
      }

      if (resp.statusCode != null && resp.statusCode! >= 200 && resp.statusCode! < 300) {
        return ExtractResponse.fromJson(resp.data as Map<String, dynamic>);
      } else {
        final errorMsg = resp.data is Map 
            ? (resp.data['detail'] ?? resp.data['message'] ?? 'Unknown error')
            : 'Upload failed: ${resp.statusCode} ${resp.statusMessage}';
        debugPrint('[ReceiptService] Upload failed: $errorMsg');
        throw DioException(
          requestOptions: resp.requestOptions,
          response: resp,
          type: DioExceptionType.badResponse,
          message: errorMsg,
        );
      }
    } on DioException catch (e) {
      debugPrint('[ReceiptService] DioException type: ${e.type}');
      debugPrint('[ReceiptService] Status: ${e.response?.statusCode}');
      debugPrint('[ReceiptService] Data: ${e.response?.data}');
      debugPrint('[ReceiptService] Message: ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('[ReceiptService] Unexpected error: $e');
      rethrow;
    }
  }

  /// Download Excel (if returned). On mobile, better to just open in browser via url_launcher.
  String resolveExcelUrl(String apiExcelUrlPath) {
    // api returns: /api/download/filename.xlsx
    return '$_baseUrl$apiExcelUrlPath';
  }

  /// Update an existing receipt on the server (persists to Postgres)
  Future<bool> updateReceiptOnServer({
    required int receiptId,
    String? date,
    String? merchant,
    double? totalAmount,
    String? currency,
    String? category,
    String? text,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    final token = user != null ? await user.getIdToken() : null;
    final payload = {
      if (date != null) 'date': date,
      if (merchant != null) 'merchant': merchant,
      if (totalAmount != null) 'total_amount': totalAmount,
      if (currency != null) 'currency': currency,
      if (category != null) 'category': category,
      if (text != null) 'text': text,
    };
    final resp = await _dio.put(
      '/api/receipts/$receiptId',
      data: payload,
      options: Options(
        headers: {
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );
    return (resp.statusCode == 200) && (resp.data is Map && (resp.data['updated'] == true));
  }

  /// Compress image to reduce upload size
  Future<XFile> _compressImage(XFile file) async {
    try {
      final filePath = file.path;
      final lastIndex = filePath.lastIndexOf(RegExp(r'.jp|.pn'));
      final splitted = filePath.substring(0, (lastIndex));
      final outPath = "${splitted}_compressed.jpg";
      
      final compressedFile = await FlutterImageCompress.compressAndGetFile(
        filePath,
        outPath,
        quality: ApiConfig.imageQuality,
        minWidth: ApiConfig.minWidth,
        minHeight: ApiConfig.minHeight,
      );
      
      if (compressedFile != null) {
        return XFile(compressedFile.path);
      }
      return file; // Return original if compression fails
    } catch (e) {
      return file; // Return original if compression fails
    }
  }

  // Helpers
  DioMediaType? _guessContentType(String ext) {
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return DioMediaType('image', 'jpeg');
      case 'png':
        return DioMediaType('image', 'png');
      case 'bmp':
        return DioMediaType('image', 'bmp');
      case 'tif':
      case 'tiff':
        return DioMediaType('image', 'tiff');
      case 'pdf':
        return DioMediaType('application', 'pdf');
      default:
        return null;
    }
  }
}
