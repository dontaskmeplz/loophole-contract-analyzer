import 'package:flutter/material.dart';

import '../../app/app_language.dart';
import '../../core/services/contract_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/language_button.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    required this.language,
    required this.contracts,
    required this.isLoading,
    required this.isSaving,
    required this.error,
    required this.onRetry,
    required this.onOpenContract,
    required this.onUpload,
    required this.onShowHistory,
    required this.onLanguageChanged,
    this.fullName,
    this.email,
    super.key,
  });

  final AppLanguage language;
  final List<ContractRecord> contracts;
  final bool isLoading;
  final bool isSaving;
  final String? error;
  final VoidCallback onRetry;
  final ValueChanged<ContractRecord> onOpenContract;
  final VoidCallback onUpload;
  final VoidCallback onShowHistory;
  final ValueChanged<AppLanguage> onLanguageChanged;
  final String? fullName;
  final String? email;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _searchController = TextEditingController();
  String _search = '';
  String _category = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.language.isArabic;
    final filtered = widget.contracts
        .where((contract) {
          final matchesText =
              _search.isEmpty ||
              '${contract.title} ${contract.category}'.toLowerCase().contains(
                _search.toLowerCase(),
              );
          final matchesCategory =
              _category == 'all' || contract.category == _category;
          return matchesText && matchesCategory;
        })
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: AppColors.softSurface,
              foregroundColor: AppColors.ink,
              child: Text(
                _initials(widget.fullName ?? widget.email, ar),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Spacer(),
            LanguageButton(
              language: widget.language,
              onChanged: widget.onLanguageChanged,
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _search = value.trim()),
          decoration: InputDecoration(
            hintText: ar
                ? 'ابحث عن بند أو عقد...'
                : 'Search clauses or contracts...',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _search.isEmpty
                ? null
                : IconButton(
                    tooltip: ar ? 'مسح البحث' : 'Clear search',
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _search = '');
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        _UploadCard(
          isArabic: ar,
          isSaving: widget.isSaving,
          onUpload: widget.onUpload,
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _CategoryChip(
                label: ar ? 'الكل' : 'All',
                selected: _category == 'all',
                onTap: () => setState(() => _category = 'all'),
              ),
              _CategoryChip(
                label: ar ? 'عمل' : 'Work',
                selected: _category == 'employment',
                onTap: () => setState(() => _category = 'employment'),
              ),
              _CategoryChip(
                label: ar ? 'عدم إفصاح' : 'NDA',
                selected: _category == 'nda',
                onTap: () => setState(() => _category = 'nda'),
              ),
              _CategoryChip(
                label: ar ? 'إيجار' : 'Rental',
                selected: _category == 'rental',
                onTap: () => setState(() => _category = 'rental'),
              ),
              _CategoryChip(
                label: ar ? 'عمل حر' : 'Freelance',
                selected: _category == 'freelance',
                onTap: () => setState(() => _category = 'freelance'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                ar ? 'عقودك' : 'Your contracts',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton(
              onPressed: widget.onShowHistory,
              child: Text(ar ? 'عرض الكل' : 'View all'),
            ),
          ],
        ),
        if (widget.isLoading)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          )
        else if (widget.error != null)
          LoadError(
            message: widget.error!,
            onRetry: widget.onRetry,
            language: widget.language,
          )
        else if (filtered.isEmpty)
          EmptyContractsCard(
            language: widget.language,
            onUpload: widget.onUpload,
            isSearchEmpty: widget.contracts.isEmpty,
          )
        else
          ...filtered
              .take(3)
              .map(
                (contract) => ContractTile(
                  contract: contract,
                  language: widget.language,
                  onTap: () => widget.onOpenContract(contract),
                ),
              ),
      ],
    );
  }

  String _initials(String? nameOrEmail, bool ar) {
    final value = nameOrEmail?.trim() ?? '';
    if (value.isEmpty) return ar ? 'ض' : 'G';
    final words = value.split(RegExp(r'\s+'));
    if (words.length > 1)
      return '${words.first[0]}${words.last[0]}'.toUpperCase();
    return value[0].toUpperCase();
  }
}

class _UploadCard extends StatelessWidget {
  const _UploadCard({
    required this.isArabic,
    required this.isSaving,
    required this.onUpload,
  });

  final bool isArabic;
  final bool isSaving;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _DashedBorderPainter(),
    child: Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.ink,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.document_scanner_outlined,
              color: AppColors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isArabic ? 'ارفع عقدك' : 'Upload a contract',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            isArabic
                ? 'PDF أو DOCX أو صورة مع OCR'
                : 'PDF, DOCX, or image with OCR',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: isSaving ? null : onUpload,
            icon: isSaving
                ? SizedBox.square(
                    dimension: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.white,
                    ),
                  )
                : const Icon(Icons.add_rounded, size: 18),
            label: Text(
              isSaving
                  ? (isArabic ? 'جاري الحفظ' : 'Saving')
                  : (isArabic ? 'تحليل جديد' : 'Analyze new'),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.ink,
              foregroundColor: AppColors.white,
              minimumSize: const Size(130, 38),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1),
          const Radius.circular(16),
        ),
      );
    final paint = Paint()
      ..color = AppColors.mutedInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 6), paint);
        distance += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      labelStyle: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: selected ? AppColors.white : AppColors.secondaryInk,
      ),
      backgroundColor: AppColors.softSurface,
      selectedColor: AppColors.ink,
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  );
}

class ContractTile extends StatelessWidget {
  const ContractTile({
    required this.contract,
    required this.language,
    required this.onTap,
  });

  final ContractRecord contract;
  final AppLanguage language;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ar = language.isArabic;
    final (statusLabel, statusColor, statusBackground) = _status(contract, ar);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  contract.sourceType == 'pasted_text'
                      ? Icons.notes_rounded
                      : Icons.description_outlined,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      contract.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_categoryLabel(contract.category, ar)} · ${_dateLabel(contract.createdAt, ar)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusPill(
                label: statusLabel,
                color: statusColor,
                background: statusBackground,
              ),
            ],
          ),
        ),
      ),
    );
  }

  (String, Color, Color) _status(ContractRecord contract, bool ar) {
    final redBg = AppColors.errorBackground;
    final amberBg = AppColors.warningBackground;
    final greenBg = AppColors.successBackground;
    final score = contract.riskScore;

    return switch (contract.status) {
      'failed' => (ar ? 'إعادة المحاولة' : 'Needs retry', AppColors.red, redBg),
      'queued' => (ar ? 'في الانتظار' : 'Queued', AppColors.amber, amberBg),
      'processing' => (
        ar ? 'جاري التحليل' : 'Analyzing',
        AppColors.amber,
        amberBg,
      ),
      'ready' when score == null => (
        ar ? 'جاهز للأسئلة' : 'Ready for questions',
        AppColors.green,
        greenBg,
      ),
      'ready' when score != null && score >= 70 => (
        ar ? 'مخاطر عالية' : 'High risk',
        AppColors.red,
        redBg,
      ),
      'ready' when score != null && score >= 40 => (
        ar ? 'يحتاج مراجعة' : 'Needs review',
        AppColors.amber,
        amberBg,
      ),
      'ready' => (ar ? 'مخاطر منخفضة' : 'Low risk', AppColors.green, greenBg),
      _ => (
        ar ? 'محفوظ' : 'Saved',
        AppColors.secondaryInk,
        AppColors.softSurface,
      ),
    };
  }

  String _categoryLabel(String category, bool ar) => switch (category) {
    'employment' => ar ? 'عمل' : 'Employment',
    'rental' => ar ? 'إيجار' : 'Rental',
    'freelance' => ar ? 'عمل حر' : 'Freelance',
    'nda' => ar ? 'عدم إفصاح' : 'NDA',
    'partnership' => ar ? 'شراكة' : 'Partnership',
    _ => ar ? 'أخرى' : 'Other',
  };

  String _dateLabel(DateTime? date, bool ar) {
    if (date == null) return ar ? 'تاريخ غير محدد' : 'Date unavailable';
    return ar
        ? '${date.day}/${date.month}/${date.year}'
        : '${date.month}/${date.day}/${date.year}';
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    required this.background,
  });

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: background,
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

class LoadError extends StatelessWidget {
  const LoadError({
    required this.message,
    required this.onRetry,
    required this.language,
  });

  final String message;
  final VoidCallback onRetry;
  final AppLanguage language;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(Icons.cloud_off_outlined, color: AppColors.red),
      title: Text(message),
      trailing: IconButton(
        tooltip: language.isArabic ? 'إعادة المحاولة' : 'Retry',
        onPressed: onRetry,
        icon: const Icon(Icons.refresh_rounded),
      ),
    ),
  );
}

class EmptyContractsCard extends StatelessWidget {
  const EmptyContractsCard({
    required this.language,
    required this.onUpload,
    this.isSearchEmpty = true,
  });

  final AppLanguage language;
  final VoidCallback onUpload;
  final bool isSearchEmpty;

  @override
  Widget build(BuildContext context) {
    final ar = language.isArabic;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.description_outlined, size: 28, color: AppColors.ink),
            const SizedBox(height: 10),
            Text(
              isSearchEmpty
                  ? (ar ? 'لسه مفيش عقود' : 'No contracts yet')
                  : (ar ? 'مفيش نتائج للبحث ده' : 'No matching contracts'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 5),
            Text(
              isSearchEmpty
                  ? (ar
                        ? 'ارفع عقدك عشان تراجع البنود المهمة.'
                        : 'Upload a contract to review the clauses that matter.')
                  : (ar
                        ? 'جرّب كلمة أو نوع عقد مختلف.'
                        : 'Try a different keyword or contract type.'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (isSearchEmpty) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: onUpload,
                child: Text(ar ? 'إضافة عقد' : 'Add a contract'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
