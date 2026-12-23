import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loophole_app/app/app_language.dart';
import 'package:loophole_app/core/services/contract_repository.dart';
import 'package:loophole_app/features/home/history_page.dart';

void main() {
  testWidgets('history shows the current processing state for each contract', (
    tester,
  ) async {
    final statuses = <String, String>{
      'ready': 'Ready for questions',
      'uploaded': 'Saved',
      'queued': 'Queued',
      'processing': 'Analyzing',
      'failed': 'Needs retry',
    };
    final contracts = statuses.keys
        .map(
          (status) => ContractRecord(
            id: status,
            title: status,
            category: 'employment',
            status: status,
            sourceType: 'file',
            createdAt: null,
            riskScore: null,
            analysis: const {},
          ),
        )
        .toList(growable: false);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HistoryPage(
            language: AppLanguage.english,
            contracts: contracts,
            isLoading: false,
            error: null,
            onRetry: () {},
            onOpenContract: (_) {},
            onUpload: () {},
          ),
        ),
      ),
    );

    for (final label in statuses.values) {
      expect(find.textContaining(label), findsOneWidget);
    }
  });
}
