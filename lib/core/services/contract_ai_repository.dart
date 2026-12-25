import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';

class ContractCitation {
  const ContractCitation({
    required this.excerpt,
    required this.sourceType,
    this.sourceTitle,
    this.lawNumber,
    this.articleNumber,
    this.officialSourceUrl,
    this.pageNumber,
    this.clauseReference,
  });

  final String excerpt;
  final String sourceType;
  final String? sourceTitle;
  final String? lawNumber;
  final String? articleNumber;
  final String? officialSourceUrl;
  final int? pageNumber;
  final String? clauseReference;

  factory ContractCitation.fromMap(Map<String, dynamic> map) =>
      ContractCitation(
        excerpt: map['excerpt'] as String? ?? '',
        sourceType: map['source_type'] as String? ?? 'contract',
        sourceTitle: map['source_title'] as String?,
        lawNumber: map['law_number'] as String?,
        articleNumber: map['article_number'] as String?,
        officialSourceUrl: map['official_source_url'] as String?,
        pageNumber: map['page_number'] as int?,
        clauseReference: map['clause_reference'] as String?,
      );
}

class ContractAnswer {
  const ContractAnswer({
    required this.answer,
    required this.citations,
    this.confidence = 'low',
  });

  final String answer;
  final List<ContractCitation> citations;
  final String confidence;

  factory ContractAnswer.fromMap(Map<String, dynamic> map) => ContractAnswer(
    answer: map['answer'] as String? ?? '',
    confidence: map['confidence'] as String? ?? 'low',
    citations: (map['citations'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map(
          (citation) =>
              ContractCitation.fromMap(Map<String, dynamic>.from(citation)),
        )
        .toList(growable: false),
  );
}

class ContractAiRepository {
  ContractAiRepository._();

  static String? errorMessage(Object error) {
    if (error is! FunctionException || error.details is! Map) return null;
    final message = (error.details as Map)['error'];
    return message is String && message.trim().isNotEmpty
        ? message.trim()
        : null;
  }

  static Future<Map<String, dynamic>> analyze(
    String contractId, {
    bool forceReanalysis = false,
  }) async {
    final response = await SupabaseConfig.client.functions.invoke(
      'ingest-contract',
      body: {
        'contract_id': contractId,
        if (forceReanalysis) 'force_reanalysis': true,
      },
    );
    if (response.data is Map) {
      return Map<String, dynamic>.from(response.data as Map);
    }
    return const {};
  }

  static Future<ContractAnswer> ask({
    required String contractId,
    required String question,
  }) async {
    final response = await SupabaseConfig.client.functions.invoke(
      'ask-contract',
      body: {'contract_id': contractId, 'question': question},
    );
    if (response.data is! Map) {
      throw const FormatException('The AI returned an invalid answer.');
    }
    return ContractAnswer.fromMap(
      Map<String, dynamic>.from(response.data as Map),
    );
  }
}
