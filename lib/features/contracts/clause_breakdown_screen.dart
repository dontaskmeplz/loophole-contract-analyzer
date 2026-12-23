import 'package:flutter/material.dart';

import '../../app/app_language.dart';
import '../../core/services/contract_repository.dart';
import '../../core/theme/app_theme.dart';

class ClauseBreakdownScreen extends StatefulWidget {
  const ClauseBreakdownScreen({
    required this.contract,
    required this.language,
    super.key,
  });

  final ContractRecord contract;
  final AppLanguage language;

  @override
  State<ClauseBreakdownScreen> createState() => _ClauseBreakdownScreenState();
}

class _ClauseBreakdownScreenState extends State<ClauseBreakdownScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final ar = widget.language.isArabic;
    final rawPoints = widget.contract.analysis['key_points'];
    final points = rawPoints is List
        ? rawPoints
              .whereType<Map>()
              .map((value) => Map<String, dynamic>.from(value))
              .toList(growable: false)
        : const <Map<String, dynamic>>[];
    final risks = points.where((point) => point['kind'] == 'risk').length;
    final filtered = points
        .where((point) {
          final kind = point['kind'] as String? ?? 'other';
          if (_filter == 'risk') return kind == 'risk';
          if (_filter == 'review')
            return const {'payment', 'term', 'termination'}.contains(kind);
          if (_filter == 'other')
            return !{'risk', 'payment', 'term', 'termination'}.contains(kind);
          return true;
        })
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(ar ? 'تفصيل البنود' : 'Clause breakdown'),
            Text(
              '${widget.contract.title} · ${points.length} ${ar ? 'بند' : 'clauses'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: ar ? 'مساعدة الذكاء الاصطناعي' : 'AI help',
            onPressed: () => _showDisclaimer(context, ar),
            icon: const Icon(Icons.auto_awesome_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Divider(height: 1, color: AppColors.border),
          SizedBox(
            height: 58,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
              scrollDirection: Axis.horizontal,
              children: [
                _FilterChip(
                  label: ar ? 'كل البنود' : 'All clauses',
                  selected: _filter == 'all',
                  onTap: () => setState(() => _filter = 'all'),
                ),
                _FilterChip(
                  label: ar ? 'علامات حمراء ($risks)' : 'Red flags ($risks)',
                  selected: _filter == 'risk',
                  onTap: () => setState(() => _filter = 'risk'),
                ),
                _FilterChip(
                  label: ar ? 'تحتاج مراجعة' : 'Needs review',
                  selected: _filter == 'review',
                  onTap: () => setState(() => _filter = 'review'),
                ),
                _FilterChip(
                  label: ar ? 'بنود أخرى' : 'Other clauses',
                  selected: _filter == 'other',
                  onTap: () => setState(() => _filter = 'other'),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: AppColors.border),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(
                        points.isEmpty
                            ? (ar
                                  ? 'مفيش بنود محفوظة في التحليل.'
                                  : 'No analyzed clauses were saved.')
                            : (ar
                                  ? 'مفيش بنود في التصنيف ده.'
                                  : 'There are no clauses in this filter.'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) => _ClauseCard(
                      point: filtered[index],
                      isArabic: ar,
                      initiallyExpanded: index == 0,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  void _showDisclaimer(BuildContext context, bool ar) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(ar ? 'عن التحليل' : 'About this analysis'),
        content: Text(
          ar
              ? 'التصنيفات مؤشرات للمراجعة وليست حكمًا قانونيًا. راجع نص العقد واستشر مختصًا عند الحاجة.'
              : 'These labels are review signals, not legal judgments. Check the contract text and consult a professional when needed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(ar ? 'حسنًا' : 'Got it'),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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
        fontWeight: FontWeight.w700,
        color: selected ? AppColors.white : AppColors.secondaryInk,
      ),
      backgroundColor: AppColors.softSurface,
      selectedColor: AppColors.ink,
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
  );
}

class _ClauseCard extends StatelessWidget {
  const _ClauseCard({
    required this.point,
    required this.isArabic,
    required this.initiallyExpanded,
  });
  final Map<String, dynamic> point;
  final bool isArabic;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final kind = point['kind'] as String? ?? 'other';
    final isRisk = kind == 'risk';
    final title =
        point['title'] as String? ??
        (isArabic ? 'بند بدون عنوان' : 'Untitled clause');
    final detail = point['detail'] as String? ?? '';
    final evidence = point['evidence'] as String?;
    final page = point['page_number'] as int?;
    final ruleId = point['risk_rule_id'] as String?;
    final color = isRisk ? AppColors.red : const Color(0xFFB45309);
    final background = isRisk
        ? const Color(0xFFFEF2F2)
        : const Color(0xFFFFFBEB);
    final label = isRisk
        ? (isArabic ? 'علامة حمراء' : 'Red flag')
        : (isArabic ? 'راجع البند' : 'Needs review');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        tilePadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(15, 0, 15, 15),
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: _ClausePill(
              label: label,
              color: color,
              background: background,
            ),
          ),
        ),
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              isArabic ? 'المعنى ببساطة' : 'What it means',
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: AppColors.mutedInk),
            ),
          ),
          const SizedBox(height: 5),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(detail, style: Theme.of(context).textTheme.bodyMedium),
          ),
          if (isRisk) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: color),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isArabic ? 'سبب التنبيه' : 'Why it was flagged',
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    style: TextStyle(color: color, fontSize: 12, height: 1.45),
                  ),
                ],
              ),
            ),
          ],
          if (evidence != null && evidence.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                '“$evidence”',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.ink),
              ),
            ),
          ],
          if (page != null || ruleId != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                [
                  if (page != null) '${isArabic ? 'صفحة' : 'Page'} $page',
                  if (ruleId != null) ruleId,
                ].join(' · '),
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.mutedInk),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ClausePill extends StatelessWidget {
  const _ClausePill({
    required this.label,
    required this.color,
    required this.background,
  });
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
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
