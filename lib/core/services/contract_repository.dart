import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/contracts/add_contract_screen.dart';
import 'supabase_config.dart';

const _maxContractBytes = 25 * 1024 * 1024;

class ContractRecord {
  const ContractRecord({
    required this.id,
    required this.title,
    required this.category,
    required this.status,
    required this.sourceType,
    required this.createdAt,
    required this.riskScore,
    required this.analysis,
    this.storagePath,
    this.originalFilename,
    this.mimeType,
  });

  final String id;
  final String title;
  final String category;
  final String status;
  final String sourceType;
  final DateTime? createdAt;
  final int? riskScore;
  final Map<String, dynamic> analysis;
  final String? storagePath;
  final String? originalFilename;
  final String? mimeType;

  factory ContractRecord.fromMap(Map<String, dynamic> row) => ContractRecord(
    id: row['id'] as String,
    title: row['title'] as String,
    category: row['category'] as String,
    status: row['status'] as String,
    sourceType: row['source_type'] as String,
    createdAt: DateTime.tryParse(row['created_at'] as String? ?? ''),
    riskScore: row['risk_score'] as int?,
    analysis: row['analysis'] is Map
        ? Map<String, dynamic>.from(row['analysis'] as Map)
        : const {},
    storagePath: row['storage_path'] as String?,
    originalFilename: row['original_filename'] as String?,
    mimeType: row['mime_type'] as String?,
  );
}

class ContractRepository {
  ContractRepository._();

  static Future<List<ContractRecord>> listMine() async {
    final rows = await SupabaseConfig.client
        .from('contracts')
        .select(
          'id,title,category,status,source_type,created_at,risk_score,analysis,storage_path,original_filename,mime_type',
        )
        .order('created_at', ascending: false)
        .limit(50);

    return (rows as List<dynamic>)
        .map((row) => ContractRecord.fromMap(row as Map<String, dynamic>))
        .toList(growable: false);
  }

  static Future<ContractRecord> getById(String id) async {
    final row = await SupabaseConfig.client
        .from('contracts')
        .select(
          'id,title,category,status,source_type,created_at,risk_score,analysis,storage_path,original_filename,mime_type',
        )
        .eq('id', id)
        .single();
    return ContractRecord.fromMap(row);
  }

  static Future<void> delete(String contractId) async {
    final response = await SupabaseConfig.client.functions.invoke(
      'delete-contract',
      body: {'contract_id': contractId},
    );
    if (response.data is! Map || (response.data as Map)['deleted'] != true) {
      throw const FormatException('The contract could not be deleted.');
    }
  }

  static Future<String> createPreviewUrl(String storagePath) => SupabaseConfig
      .client
      .storage
      .from('contracts')
      .createSignedUrl(storagePath, 900);

  static Future<void> save(
    ContractDraft draft, {
    required String language,
  }) async {
    final client = SupabaseConfig.client;
    final userId = client.auth.currentUser?.id;
    if (userId == null) throw StateError('Sign in before saving a contract.');
    if (draft.title.trim().isEmpty || draft.title.trim().length > 200) {
      throw const FormatException(
        'Contract title must be between 1 and 200 characters.',
      );
    }

    final contractId = _newUuid();
    final isPastedText = draft.pastedText != null;
    final originalName = isPastedText ? null : draft.file!.name;
    final uploadName = isPastedText
        ? 'contract.txt'
        : _safeFileName(draft.file!.name);
    final mimeType = isPastedText ? 'text/plain' : _mimeTypeFor(uploadName);
    final bytes = isPastedText
        ? Uint8List.fromList(utf8.encode(draft.pastedText!))
        : await _readFile(draft.file!);

    if (bytes.isEmpty) throw const FormatException('The contract is empty.');
    if (bytes.length > _maxContractBytes) {
      throw const FormatException('The maximum contract size is 25 MB.');
    }

    final path = '$userId/$contractId/$uploadName';
    await client.storage
        .from('contracts')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mimeType, upsert: false),
        );

    try {
      await client.from('contracts').insert({
        'id': contractId,
        'title': draft.title.trim(),
        'category': _categoryKey(draft.category),
        'source_type': isPastedText ? 'pasted_text' : 'file',
        'analysis_language': language,
        'storage_path': path,
        'original_filename': originalName,
        'mime_type': mimeType,
      });
    } catch (_) {
      try {
        final savedRow = await client
            .from('contracts')
            .select('id')
            .eq('id', contractId)
            .maybeSingle();
        if (savedRow == null) {
          await client.storage.from('contracts').remove([path]);
        }
      } catch (_) {
        // The insert outcome is unknown; leave the private object in place.
      }
      rethrow;
    }
  }

  static Future<Uint8List> _readFile(ContractDraftFile file) =>
      file.readAsBytes();

  static String _safeFileName(String name) {
    final safe = name
        .replaceAll(RegExp(r'[^A-Za-z0-9._ ()-]'), '_')
        .replaceAll('..', '_')
        .trim();
    return safe.isEmpty ? 'contract.bin' : safe;
  }

  static String _mimeTypeFor(String fileName) {
    switch (fileName.split('.').last.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'txt':
        return 'text/plain';
      case 'md':
        return 'text/markdown';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'webp':
        return 'image/webp';
      default:
        return 'application/octet-stream';
    }
  }

  static String _categoryKey(ContractCategory category) => switch (category) {
    ContractCategory.employment => 'employment',
    ContractCategory.rental => 'rental',
    ContractCategory.freelance => 'freelance',
    ContractCategory.nda => 'nda',
    ContractCategory.partnership => 'partnership',
    ContractCategory.other => 'other',
  };

  static String _newUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }
}
