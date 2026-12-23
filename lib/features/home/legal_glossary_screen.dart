import 'package:flutter/material.dart';

import '../../app/app_language.dart';
import '../../core/theme/app_theme.dart';

class LegalGlossaryScreen extends StatelessWidget {
  const LegalGlossaryScreen({required this.language, super.key});

  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final ar = language.isArabic;
    final terms = ar
        ? const [
            (
              'القوة القاهرة',
              'حدث خارج عن السيطرة قد يجعل تنفيذ الالتزام مستحيلًا، ويُقيّم أثره حسب القانون والعقد والظروف.',
            ),
            (
              'التعويض',
              'مبلغ قد يُطلب لجبر ضرر ناتج عن عدم تنفيذ التزام أو التأخر فيه، وفق شروط القانون.',
            ),
            (
              'الشرط الجزائي',
              'مبلغ يحدده المتعاقدان مسبقًا للتعويض عن إخلال محتمل، وقد يخضع لتقدير المحكمة.',
            ),
            (
              'الفسخ',
              'إنهاء العقد بسبب عدم تنفيذ التزام، وقد تترتب عليه آثار تختلف حسب نوع العقد وسببه.',
            ),
            (
              'عقد الإذعان',
              'عقد تُعرض شروطه غالبًا مسبقًا من طرف، ويكون قبول الطرف الآخر محدودًا.',
            ),
            (
              'عدم المنافسة',
              'شرط يقيّد نشاطًا أو عملًا لاحقًا؛ نطاقه ومدته وأثره مسائل تعتمد على القانون والظروف.',
            ),
            (
              'مهلة الإخطار',
              'الفترة التي يُبلّغ خلالها أحد الطرفين الآخر بإنهاء العقد عندما يشترط العقد أو القانون ذلك.',
            ),
          ]
        : const [
            (
              'Force majeure',
              'An event outside a party’s control that may make an obligation impossible to perform. Its effect depends on the law, contract, and facts.',
            ),
            (
              'Compensation',
              'A sum that may be claimed for harm caused by non-performance or delay, subject to legal requirements.',
            ),
            (
              'Agreed damages',
              'A sum fixed in advance for a possible breach. A court may have authority to adjust it.',
            ),
            (
              'Termination',
              'Ending a contract because an obligation was not performed. The consequences depend on the contract and applicable law.',
            ),
            (
              'Adhesion contract',
              'A contract whose terms are mostly prepared in advance by one party, leaving limited room for the other party to negotiate.',
            ),
            (
              'Non-compete',
              'A term that limits later work or business activity. Its scope and effect depend on applicable law and the facts.',
            ),
            (
              'Notice period',
              'The period during which one party must tell the other that it plans to end a contract, where required.',
            ),
          ];
    final laws = ar
        ? const [
            (
              'القانون المدني المصري',
              'القانون رقم 131 لسنة 1948',
              'المواد 5، 89، 90، 93، 95، 147–151، 157–160، 203، 215، 217، 221، 223–225',
            ),
            (
              'قانون العمل',
              'القانون رقم 14 لسنة 2025',
              'المواد 89–91 و164–165',
            ),
            (
              'قانون الإيجار القديم',
              'القانون رقم 164 لسنة 2025',
              'المواد 1، 2، 4–7، و10',
            ),
          ]
        : const [
            (
              'Egyptian Civil Code',
              'Law No. 131 of 1948',
              'Articles 5, 89, 90, 93, 95, 147–151, 157–160, 203, 215, 217, 221, 223–225',
            ),
            ('Labor Law', 'Law No. 14 of 2025', 'Articles 89–91 and 164–165'),
            (
              'Older Rent Law',
              'Law No. 164 of 2025',
              'Articles 1, 2, 4–7, and 10',
            ),
          ];

    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'قاموس قانوني مبسّط' : 'Legal glossary')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Text(
            ar
                ? 'تفسيرات سريعة لبعض المصطلحات التي قد تظهر في العقد.'
                : 'Quick explanations of terms you may see in a contract.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          for (final (term, explanation) in terms) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(term, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 5),
                    Text(
                      explanation,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 9),
          ],
          const SizedBox(height: 10),
          Text(
            ar ? 'القوانين المستخدمة في البحث' : 'Laws used for retrieval',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 9),
          for (final (name, number, articles) in laws) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(number, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 8),
                    Text(
                      ar
                          ? 'المواد المستخدمة: $articles'
                          : 'Articles used: $articles',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 9),
          ],
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              ar
                  ? 'التعريفات للتوضيح العام فقط وليست تفسيرًا لحالتك أو استشارة قانونية.'
                  : 'These general explanations do not interpret your situation or replace legal advice.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
