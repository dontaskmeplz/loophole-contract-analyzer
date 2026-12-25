import 'package:flutter/material.dart';

import '../../app/app_language.dart';
import '../../core/services/contract_repository.dart';
import 'home_page.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({
    required this.language,
    required this.contracts,
    required this.isLoading,
    required this.error,
    required this.onRetry,
    required this.onOpenContract,
    required this.onUpload,
  });

  final AppLanguage language;
  final List<ContractRecord> contracts;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;
  final ValueChanged<ContractRecord> onOpenContract;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    final ar = language.isArabic;
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 30),
      children: [
        Text(
          ar ? 'السجل' : 'History',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          ar ? 'العقود المحفوظة في حسابك.' : 'Contracts saved to your account.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 18),
        if (isLoading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (error != null)
          LoadError(message: error!, onRetry: onRetry, language: language)
        else if (contracts.isEmpty)
          EmptyContractsCard(language: language, onUpload: onUpload)
        else
          ...contracts.map(
            (contract) => ContractTile(
              contract: contract,
              language: language,
              onTap: () => onOpenContract(contract),
            ),
          ),
      ],
    );
  }
}
