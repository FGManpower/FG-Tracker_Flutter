import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/modules/PaymentHistory/models/payment_history_item.dart';
import 'package:fgtracker/app/modules/PaymentHistory/widgets/payment_history_widgets.dart';
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';

class PaymentHistoryRepo {
  static String _moduleKey(PaymentPlanType type) {
    switch (type) {
      case PaymentPlanType.banner:
        return 'banner';
      case PaymentPlanType.attendance:
        return 'attendance';
      case PaymentPlanType.walkieTalkie:
        return 'walkie_talkie';
      case PaymentPlanType.safeZone:
        return 'safe_zone';
      case PaymentPlanType.safeRoute:
        return 'safe_route';
    }
  }

  static String _sortKey(PaymentSortOption sort) {
    switch (sort) {
      case PaymentSortOption.newestFirst:
        return 'newest';
      case PaymentSortOption.oldestFirst:
        return 'oldest';
      case PaymentSortOption.amountHighToLow:
        return 'amount_high';
      case PaymentSortOption.amountLowToHigh:
        return 'amount_low';
    }
  }

  static String? _datePresetKey(PaymentDatePreset? preset) {
    if (preset == null) return null;
    switch (preset) {
      case PaymentDatePreset.last7Days:
        return 'last_7_days';
      case PaymentDatePreset.last30Days:
        return 'last_30_days';
      case PaymentDatePreset.last3Months:
        return 'last_3_months';
      case PaymentDatePreset.thisYear:
        return 'this_year';
      case PaymentDatePreset.customRange:
        return 'custom';
    }
  }

  static Map<String, dynamic> buildFilterQuery({
    PaymentFilterState? filter,
    String? searchQuery,
    PaymentSortOption sort = PaymentSortOption.newestFirst,
  }) {
    final query = <String, dynamic>{
      'sort': _sortKey(sort),
    };

    if (filter != null) {
      if (filter.selectedPlans.isNotEmpty) {
        query['plan'] = filter.selectedPlans.map(_moduleKey).join(',');
      }
      if (filter.status != null) {
        query['status'] = filter.status!.name;
      }
      final presetKey = _datePresetKey(filter.datePreset);
      if (presetKey != null) {
        query['datePreset'] = presetKey;
      }
      if (filter.datePreset == PaymentDatePreset.customRange) {
        if (filter.customStart != null) {
          query['from'] = DateFormat('yyyy-MM-dd').format(filter.customStart!);
        }
        if (filter.customEnd != null) {
          query['to'] = DateFormat('yyyy-MM-dd').format(filter.customEnd!);
        }
      }
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      query['search'] = searchQuery.trim();
    }

    return query;
  }

  static Future<({List<PaymentHistoryItem> items, bool pdfSupported})>
      getPaymentHistory({
    PaymentFilterState? filter,
    String? searchQuery,
    PaymentSortOption sort = PaymentSortOption.newestFirst,
  }) async {
    final query = buildFilterQuery(
      filter: filter,
      searchQuery: searchQuery,
      sort: sort,
    );
    final response = await HttpUtil().get('payments/history', data: query);
    final data = (response['data'] as Map?) ?? const {};
    final rawList = (data['transactions'] as List?) ?? const [];
    final pdfSupported = data['pdfSupported'] != false;

    final items = rawList
        .whereType<Map>()
        .map((m) => PaymentHistoryItem.fromApiJson(Map<String, dynamic>.from(m)))
        .toList();

    return (items: items, pdfSupported: pdfSupported);
  }

  static Future<PaymentHistoryItem> getPaymentDetail(String id) async {
    final response = await HttpUtil().get('payments/history/$id');
    final data = (response['data'] as Map?) ?? const {};
    final paymentMap = (data['payment'] as Map?) ?? const {};
    return PaymentHistoryItem.fromApiJson(Map<String, dynamic>.from(paymentMap));
  }

  static const MethodChannel _fileSaverChannel =
      MethodChannel('com.fgtracker/file_saver');

  /// Builds a clean, unique PDF file name per invoice.
  static String buildInvoiceFileName(
    String id, {
    DateTime? date,
    bool includeTimestamp = false,
  }) {
    final safeId = id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final datePart =
        date != null ? '_${DateFormat('yyyyMMdd').format(date)}' : '';
    final tsPart = includeTimestamp
        ? '_${DateFormat('HHmmss').format(DateTime.now())}'
        : '';
    return 'FG_Tracker_Invoice_$safeId$datePart$tsPart.pdf';
  }

  static String _readableDownloadError(Object error) {
    if (error is DioException) {
      if (error.type == DioExceptionType.connectionError ||
          error.error is SocketException) {
        return 'No internet connection. Please check your network and try again.';
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        return 'Request timed out. Please try again.';
      }
      final code = error.response?.statusCode;
      if (code != null) {
        return 'Failed to download invoice (HTTP $code)';
      }
    }
    return error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '').trim();
  }

  static Future<String> fetchInvoicePdfFile(
    String id, {
    String? fileName,
  }) async {
    final http = HttpUtil();
    final token = Global.storageServices.getaccesstoken() ?? '';
    final Response<List<int>> response;
    try {
      response = await http.api.sendRequest.get<List<int>>(
        'payments/history/$id/invoice',
        options: Options(
          responseType: ResponseType.bytes,
          headers: {
            'authorization': 'Bearer $token',
            'accept': 'application/pdf',
          },
        ),
      );
    } catch (e) {
      throw Exception(_readableDownloadError(e));
    }

    final statusCode = response.statusCode ?? 0;
    if (statusCode < 200 || statusCode >= 300) {
      throw Exception('Failed to download invoice (HTTP $statusCode)');
    }

    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) {
      throw Exception('Empty PDF received from server');
    }

    final isPdfHeader = bytes.length >= 4 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46;
    if (!isPdfHeader) {
      throw Exception('Invalid PDF file received from server');
    }

    final dir = await getTemporaryDirectory();
    final resolvedName = fileName ?? buildInvoiceFileName(id);
    final file = File('${dir.path}/$resolvedName');
    await file.writeAsBytes(bytes, flush: true);
    if (!await file.exists() || await file.length() <= 0) {
      throw Exception('Failed to save invoice PDF');
    }
    return file.path;
  }

  /// Saves the invoice PDF to Android Downloads (via MediaStore on API 29+,
  /// requiring no storage permission) or iOS Documents/Invoices (visible in the
  /// Files app). Returns the local path for "Open", display file name, and
  /// destination label ("Downloads" or "Files").
  static Future<({String filePath, String fileName, String locationLabel})>
      saveInvoiceToDevice(
    String id, {
    DateTime? date,
  }) async {
    final uniqueName = buildInvoiceFileName(
      id,
      date: date,
      includeTimestamp: true,
    );
    final tempPath = await fetchInvoicePdfFile(id, fileName: uniqueName);

    if (Platform.isAndroid) {
      final res = await _fileSaverChannel.invokeMapMethod<String, dynamic>(
        'saveToDownloads',
        <String, dynamic>{
          'filePath': tempPath,
          'fileName': uniqueName,
          'mimeType': 'application/pdf',
        },
      );
      final savedPath = res?['path']?.toString();
      final displayName = res?['displayName']?.toString();
      return (
        filePath: (savedPath != null && savedPath.isNotEmpty)
            ? savedPath
            : tempPath,
        fileName: (displayName != null && displayName.isNotEmpty)
            ? displayName
            : uniqueName,
        locationLabel: 'Downloads',
      );
    }

    if (Platform.isIOS) {
      final docsDir = await getApplicationDocumentsDirectory();
      final invoicesDir = Directory('${docsDir.path}/Invoices');
      if (!await invoicesDir.exists()) {
        await invoicesDir.create(recursive: true);
      }
      final base = uniqueName.replaceFirst(RegExp(r'\.pdf$'), '');
      String finalName = uniqueName;
      File dest = File('${invoicesDir.path}/$finalName');
      int counter = 1;
      while (await dest.exists()) {
        finalName = '${base}_$counter.pdf';
        dest = File('${invoicesDir.path}/$finalName');
        counter++;
      }
      await File(tempPath).copy(dest.path);
      return (
        filePath: dest.path,
        fileName: finalName,
        locationLabel: 'Files',
      );
    }

    return (
      filePath: tempPath,
      fileName: uniqueName,
      locationLabel: 'Device',
    );
  }

  static Future<String> downloadInvoicePdf(String id) async {
    final saved = await saveInvoiceToDevice(id);
    final result = await OpenFile.open(saved.filePath, type: 'application/pdf');
    if (result.type != ResultType.done) {
      throw Exception(
        result.message.isNotEmpty
            ? result.message
            : 'Unable to open invoice PDF',
      );
    }
    return saved.filePath;
  }

  static Future<String> exportPdf({
    required String type, // 'statement' or 'invoices'
    PaymentFilterState? filter,
    String? searchQuery,
    PaymentSortOption sort = PaymentSortOption.newestFirst,
  }) async {
    final http = HttpUtil();
    final token = Global.storageServices.getaccesstoken() ?? '';
    final query = buildFilterQuery(
      filter: filter,
      searchQuery: searchQuery,
      sort: sort,
    );
    query['type'] = type;

    final response = await http.api.sendRequest.get<List<int>>(
      'payments/history/export/pdf',
      queryParameters: query,
      options: Options(
        responseType: ResponseType.bytes,
        headers: {
          'authorization': 'Bearer $token',
          'accept': 'application/pdf',
        },
      ),
    );

    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) {
      throw Exception('Empty PDF received from server');
    }

    final dir = await getTemporaryDirectory();
    final prefix = type == 'invoices' ? 'fg_invoices' : 'fg_statement';
    final file = File(
      '${dir.path}/${prefix}_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    await file.writeAsBytes(bytes, flush: true);
    await OpenFile.open(file.path);
    return file.path;
  }
}
