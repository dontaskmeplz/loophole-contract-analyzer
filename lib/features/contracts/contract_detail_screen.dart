import 'package:flutter/material.dart';

import '../../app/app_language.dart';
import '../../core/services/contract_ai_repository.dart';
import '../../core/services/contract_repository.dart';
import '../../core/theme/app_theme.dart';
import 'ask_contract_screen.dart';
import 'clause_breakdown_screen.dart';
import 'contract_document_preview.dart';

class ContractDetailScreen extends StatefulWidget {
  const ContractDetailScreen({
    required this.contract,
    required this.language,
    super.key,
  });

  final ContractRecord contract;
  final AppLanguage language;

  @override
  State<ContractDetailScreen> createState() => _ContractDetailScreenState();
}

class _ContractDetailScreenState extends State<ContractDetailScreen> {
  late ContractRecord _contract;
  bool _isAnalyzing = false;
  bool _isDeleting = false;
  String? _error;
  late Future<String>? _sourceUrl;

  bool get _isArabic => widget.language.isArabic;

  Future<void> _openAsk() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) =>
          AskContractScreen(contract: _contract, language: widget.language),
    ),
  );

  Future<void> _openClauses() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) =>
          ClauseBreakdownScreen(contract: _contract, language: widget.language),
    ),
  );

  @override
  void initState() {
    super.initState();
    _contract = widget.contract;
    _sourceUrl = _contract.storagePath == null
        ? null
        : ContractRepository.createPreviewUrl(_contract.storagePath!);
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _analyze({bool forceReanalysis = false}) async {
    setState(() {
      _isAnalyzing = true;
      _error = null;
    });
    try {
      await ContractAiRepository.analyze(
        _contract.id,
        forceReanalysis: forceReanalysis,
      );
      final updated = await ContractRepository.getById(_contract.id);
      if (mounted) setState(() => _contract = updated);
    } catch (error) {
      String? failureReason = ContractAiRepository.errorMessage(error);
      try {
        final updated = await ContractRepository.getById(_contract.id);
        _contract = updated;
        final savedError = updated.analysis['error'];
        if (savedError is String && savedError.trim().isNotEmpty) {
          failureReason = savedError.trim();
        }
      } catch (_) {
        // Keep the original analysis failure if the status cannot be reloaded.
      }
      if (mounted) {
        setState(() {
          _error =
              failureReason ??
              (_isArabic
                  ? 'تعذر تحليل العقد. راجع اتصال الإنترنت وإعدادات الخادم وحاول مرة أخرى.'
                  : 'Could not analyze this contract. Check the connection and server settings, then try again.');
        });
      }
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_isArabic ? 'مسح العقد؟' : 'Delete contract?'),
        content: Text(
          _isArabic
              ? 'هيتم مسح العقد وملفه ومقاطع البحث المرتبطة بيه نهائيًا.'
              : 'The contract, its file, and its searchable passages will be permanently removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            child: Text(_isArabic ? 'مسح' : 'Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _isDeleting = true;
      _error = null;
    });
    try {
      await ContractRepository.delete(_contract.id);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = _isArabic
              ? 'ماقدرناش نمسح العقد دلوقتي. راجع الاتصال وحاول تاني.'
              : 'Could not delete this contract. Check the connection and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = _isArabic;
    final summary = _contract.analysis['summary'];
    final keyPoints = _contract.analysis['key_points'];
    final isReady = _contract.status == 'ready';

    final points = keyPoints is List
        ? keyPoints
              .whereType<Map>()
              .map((point) => Map<String, dynamic>.from(point))
              .toList()
        : <Map<String, dynamic>>[];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: ar ? 'رجوع' : 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
          style: IconButton.styleFrom(
            shape: const CircleBorder(),
            side: BorderSide(color: AppColors.border),
          ),
        ),
        title: Column(
          children: [
            Text(_contract.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              '${_categoryLabel(_contract.category, ar)} · ${_contract.analysis['chunk_count'] ?? 0} ${ar ? 'مقطع' : 'passages'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          if (isReady)
            IconButton(
              tooltip: ar ? 'اسأل العقد' : 'Ask the contract',
              onPressed: _openAsk,
              icon: const Icon(Icons.chat_bubble_outline_rounded),
              style: IconButton.styleFrom(
                shape: const CircleBorder(),
                side: BorderSide(color: AppColors.border),
              ),
            ),
          PopupMenuButton<String>(
            tooltip: ar ? 'المزيد' : 'More',
            onSelected: (value) {
              if (value == 'delete') _confirmDelete();
              if (value == 'reanalyze') _analyze(forceReanalysis: true);
            },
            itemBuilder: (_) => [
              if (isReady)
                PopupMenuItem(
                  value: 'reanalyze',
                  enabled: !_isAnalyzing,
                  child: Row(
                    children: [
                      const Icon(Icons.refresh_rounded),
                      const SizedBox(width: 9),
                      Text(ar ? 'إعادة التحليل' : 'Analyze again'),
                    ],
                  ),
                ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline_rounded, color: AppColors.red),
                    const SizedBox(width: 9),
                    Text(ar ? 'مسح العقد' : 'Delete contract'),
                  ],
                ),
              ),
            ],
            icon: _isDeleting
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.more_vert_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          children: [
            if (_isAnalyzing) ...[
              const LinearProgressIndicator(minHeight: 2),
              const SizedBox(height: 12),
            ],
            if (_sourceUrl != null &&
                _contract.sourceType == 'file' &&
                (_contract.mimeType == 'application/pdf' ||
                    _contract.mimeType?.startsWith('image/') == true)) ...[
              ContractDocumentPreview(
                sourceUrl: _sourceUrl!,
                fileName: _contract.originalFilename ?? _contract.title,
                mimeType: _contract.mimeType,
                isArabic: ar,
              ),
              const SizedBox(height: 18),
            ],
            if (isReady) ...[
              _RiskOverviewCard(
                contract: _contract,
                points: points,
                isArabic: ar,
              ),
              const SizedBox(height: 20),
              _SectionTitle(title: ar ? 'ملخص واضح' : 'Plain-English summary'),
              const SizedBox(height: 9),
              _InfoCard(
                child: Text(
                  summary is String && summary.isNotEmpty
                      ? summary
                      : (ar
                            ? 'ملخص العقد غير متاح.'
                            : 'The contract summary is unavailable.'),
                ),
              ),
              const SizedBox(height: 20),
              if (points
                  .where(
                    (point) => {
                      'payment',
                      'term',
                      'termination',
                    }.contains(point['kind']),
                  )
                  .isNotEmpty) ...[
                _SectionTitle(
                  title: ar ? 'أرقام ومواعيد مهمة' : 'Key numbers & dates',
                ),
                const SizedBox(height: 9),
                _ImportantTermsGrid(points: points, isArabic: ar),
                const SizedBox(height: 20),
              ],
              _SectionTitle(title: ar ? 'أبرز البنود' : 'Key clauses'),
              const SizedBox(height: 9),
              ...points
                  .take(4)
                  .map((point) => _KeyPointCard(point: point, isArabic: ar)),
            ] else ...[
              _statusCard(context),
              _InfoCard(
                child: Text(
                  ar
                      ? 'هنستخرج النص من الملف، ونجهز مقاطع البحث، وبعدها تقدر تسأل عن البنود مع مراجع من العقد والقوانين المصرية.'
                      : 'We will extract the document text, prepare searchable passages, and answer questions using the contract and Egyptian legal references.',
                ),
              ),
              const SizedBox(height: 12),
              _InfoCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lock_outline_rounded, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        ar
                            ? 'التحليل يرسل نسخة معالجة إلى Gemini. الملف الأصلي يظل في مساحة Supabase الخاصة بحسابك.'
                            : 'Analysis sends a processing copy to Gemini. The original remains in your private Supabase storage.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                ar
                    ? 'الملخص ودرجة المخاطر للمساعدة على فهم العقد، وليسا استشارة قانونية.'
                    : 'The summary and risk score help explain the contract; they are not legal advice.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _isAnalyzing ? null : _analyze,
                icon: _isAnalyzing
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome_rounded),
                label: Text(
                  _isAnalyzing
                      ? (ar ? 'جاري تحليل العقد...' : 'Analyzing contract...')
                      : (ar ? 'حلّل العقد' : 'Analyze contract'),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              _ErrorCard(message: _error!),
            ],
          ],
        ),
      ),
      bottomNavigationBar: isReady
          ? SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isAnalyzing ? null : _openAsk,
                        icon: const Icon(Icons.chat_bubble_outline_rounded),
                        label: Text(ar ? 'اسأل العقد' : 'Ask contract'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _isAnalyzing ? null : _openClauses,
                        icon: const Icon(Icons.fact_check_outlined),
                        label: Text(
                          ar
                              ? 'استعرض البنود (${points.length})'
                              : 'Inspect clauses (${points.length})',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.ink,
                          foregroundColor: AppColors.white,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  Widget _statusCard(BuildContext context) {
    final ar = _isArabic;
    final status = _contract.status;
    final label = switch (status) {
      'ready' => ar ? 'جاهز للأسئلة' : 'Ready for questions',
      'uploaded' => ar ? 'محفوظ' : 'Saved',
      'queued' => ar ? 'في قائمة الانتظار' : 'Queued',
      'processing' => ar ? 'جاري التحليل' : 'Processing',
      'failed' => ar ? 'التحليل محتاج إعادة' : 'Analysis needs retry',
      _ => ar ? 'حالة غير معروفة' : 'Unknown status',
    };
    final statusColor = switch (status) {
      'ready' => AppColors.green,
      'failed' => AppColors.red,
      'processing' || 'queued' => AppColors.amber,
      _ => AppColors.ink,
    };
    final risk = _contract.riskScore;
    final riskColor = risk == null
        ? AppColors.secondaryInk
        : risk >= 70
        ? AppColors.red
        : risk >= 40
        ? AppColors.amber
        : AppColors.green;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(switch (status) {
                  'ready' => Icons.check_circle_outline_rounded,
                  'processing' || 'queued' => Icons.hourglass_top_rounded,
                  'failed' => Icons.error_outline_rounded,
                  _ => Icons.description_outlined,
                }, color: statusColor),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (risk != null)
                  Text(
                    '${ar ? 'المخاطر' : 'Risk'} $risk/100',
                    style: TextStyle(
                      color: riskColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              _contract.sourceType == 'pasted_text'
                  ? (ar ? 'نص ملصوق' : 'Pasted text')
                  : (ar ? 'ملف' : 'File'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

String _categoryLabel(String category, bool isArabic) => switch (category) {
  'employment' => isArabic ? 'عقد عمل' : 'Employment',
  'rental' => isArabic ? 'عقد إيجار' : 'Rental',
  'freelance' => isArabic ? 'عمل حر' : 'Freelance',
  'nda' => isArabic ? 'اتفاقية سرية' : 'Confidentiality',
  'partnership' => isArabic ? 'شراكة' : 'Partnership',
  'other' => isArabic ? 'أخرى' : 'Other',
  _ => category,
};

class _RiskOverviewCard extends StatelessWidget {
  const _RiskOverviewCard({
    required this.contract,
    required this.points,
    required this.isArabic,
  });

  final ContractRecord contract;
  final List<Map<String, dynamic>> points;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final score = contract.riskScore?.clamp(0, 100);
    final color = score == null
        ? AppColors.secondaryInk
        : score >= 70
        ? AppColors.red
        : score >= 40
        ? AppColors.amber
        : AppColors.green;
    final redFlags = points.where((point) => point['kind'] == 'risk').length;
    final reviewCount = points
        .where(
          (point) =>
              const {'payment', 'term', 'termination'}.contains(point['kind']),
        )
        .length;
    final safeCount = (points.length - redFlags - reviewCount).clamp(0, 999);
    final label = score == null
        ? (isArabic ? 'غير متاحة' : 'Not available')
        : score >= 70
        ? (isArabic ? 'مخاطر عالية' : 'High risk')
        : score >= 40
        ? (isArabic ? 'مخاطر متوسطة' : 'Medium risk')
        : (isArabic ? 'مخاطر منخفضة' : 'Low risk');

    return Card(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic ? 'درجة المخاطر العامة' : 'OVERALL RISK SCORE',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.mutedInk,
                          letterSpacing: 0.25,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            score?.toString() ?? '—',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontSize: 28),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: 4,
                              left: 5,
                              right: 5,
                            ),
                            child: Text(
                              '/ 100',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      _RiskPill(label: label, color: color),
                    ],
                  ),
                ),
                SizedBox(
                  width: 68,
                  height: 68,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: score == null ? 0 : score / 100,
                          strokeWidth: 6,
                          strokeCap: StrokeCap.round,
                          backgroundColor: AppColors.border,
                          valueColor: AlwaysStoppedAnimation(color),
                        ),
                      ),
                      Text(
                        score == null ? '—' : '$score%',
                        style: TextStyle(
                          color: color,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 11),
            Row(
              children: [
                Expanded(
                  child: _RiskCount(
                    label: isArabic ? 'علامات حمراء' : 'Red flags',
                    count: redFlags,
                    color: AppColors.red,
                    background: AppColors.errorBackground,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _RiskCount(
                    label: isArabic ? 'راجعها' : 'Needs review',
                    count: reviewCount,
                    color: AppColors.amber,
                    background: AppColors.warningBackground,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _RiskCount(
                    label: isArabic ? 'بنود أخرى' : 'Other clauses',
                    count: safeCount,
                    color: AppColors.secondaryInk,
                    background: AppColors.softSurface,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RiskPill extends StatelessWidget {
  const _RiskPill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 6, color: color),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _RiskCount extends StatelessWidget {
  const _RiskCount({
    required this.label,
    required this.count,
    required this.color,
    required this.background,
  });
  final String label;
  final int count;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(11),
    ),
    child: Column(
      children: [
        Text(
          '$count',
          style: TextStyle(
            color: color,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: color,
            fontSize: 9,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _ImportantTermsGrid extends StatelessWidget {
  const _ImportantTermsGrid({required this.points, required this.isArabic});
  final List<Map<String, dynamic>> points;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final cardHeight = 140 * MediaQuery.textScalerOf(context).scale(1);
    final terms = points
        .where(
          (point) =>
              const {'payment', 'term', 'termination'}.contains(point['kind']),
        )
        .take(4)
        .toList(growable: false);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: terms.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 9,
        mainAxisSpacing: 9,
        mainAxisExtent: cardHeight,
      ),
      itemBuilder: (context, index) {
        final point = terms[index];
        final title = point['title'] as String? ?? '';
        final detail = point['detail'] as String? ?? '';
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _importantTermLabel(point['kind'] as String?, isArabic),
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 5),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 3),
              Text(
                detail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }
}

String _importantTermLabel(String? kind, bool isArabic) => switch (kind) {
  'payment' => isArabic ? 'المدفوعات' : 'Payments',
  'term' => isArabic ? 'المدة' : 'Duration',
  'termination' => isArabic ? 'إنهاء العقد' : 'Termination',
  _ => isArabic ? 'بند مهم' : 'Important term',
};

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) =>
      Text(title, style: Theme.of(context).textTheme.titleLarge);
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: const EdgeInsets.all(15), child: child),
  );
}

class _KeyPointCard extends StatelessWidget {
  const _KeyPointCard({required this.point, required this.isArabic});

  final Map<String, dynamic> point;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final title = point['title'] as String? ?? '';
    final detail = point['detail'] as String? ?? '';
    final evidence = point['evidence'] as String?;
    final page = point['page_number'] as int?;
    final kind = point['kind'] as String? ?? 'other';
    final color = kind == 'risk' ? AppColors.red : AppColors.ink;
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(fontWeight: FontWeight.w700, color: color),
            ),
            if (detail.isNotEmpty) ...[const SizedBox(height: 5), Text(detail)],
            if (evidence != null && evidence.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('“$evidence”', style: Theme.of(context).textTheme.bodySmall),
            ],
            if (page != null && page > 0) ...[
              const SizedBox(height: 6),
              Text(
                '${isArabic ? 'صفحة' : 'Page'} $page',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.errorBackground,
    child: Padding(
      padding: const EdgeInsets.all(13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, color: AppColors.red),
          const SizedBox(width: 9),
          Expanded(
            child: Text(message, style: TextStyle(color: AppColors.red)),
          ),
        ],
      ),
    ),
  );
}
