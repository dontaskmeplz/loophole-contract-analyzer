import { detectRiskRules } from './risk_rules.ts'

function assert(condition: unknown, message: string): asserts condition {
  if (!condition) throw new Error(message)
}

Deno.test('detects English one-sided termination and reports its page', () => {
  const hits = detectRiskRules(
    '[Page 4]\nThe company may terminate this agreement at any time without notice.',
    'en',
  )

  assert(hits.length === 1, `Expected one hit, got ${hits.length}.`)
  assert(hits[0].code === 'one_sided_termination', 'Unexpected risk rule code.')
  assert(hits[0].page_number === 4, 'The hit should point to page 4.')
  assert(hits[0].evidence.includes('without notice'), 'Expected supporting evidence.')
})

Deno.test('normalizes Arabic spelling before matching a unilateral change', () => {
  const hits = detectRiskRules(
    '[Page 2]\nيحق للطرف الأول تعديل العقد دون موافقة الطرف الثاني.',
    'ar',
  )

  const hit = hits.find((item) => item.code === 'unilateral_amendment')
  assert(hit, 'The unilateral amendment rule was not detected.')
  assert(hit.page_number === 2, 'The hit should point to page 2.')
})

Deno.test('does not flag neutral contract wording', () => {
  const hits = detectRiskRules(
    '[Page 1]\nThe parties agree to exchange signed copies of this contract.',
    'en',
  )

  assert(hits.length === 0, `Expected no hits, got ${hits.length}.`)
})

Deno.test('does not flag Arabic exclusive jurisdiction clauses', () => {
  const hits = detectRiskRules(
    '[Page 3]\nتخضع المنازعات لاختصاص ولاية قضائية حصرية للمحاكم المصرية.',
    'ar',
  )

  assert(
    !hits.some((item) => item.code === 'non_compete_or_exclusivity'),
    'Exclusive jurisdiction should not trigger non_compete_or_exclusivity.',
  )
})

Deno.test('still flags Arabic exclusivity obligations', () => {
  const hits = detectRiskRules(
    '[Page 2]\nيلتزم الطرف الثاني بحصرية التعامل مع الطرف الأول طوال مدة العقد.',
    'ar',
  )

  assert(
    hits.some((item) => item.code === 'non_compete_or_exclusivity'),
    'Arabic exclusivity obligation should still be flagged.',
  )
})

Deno.test('finds employment risks and keeps evidence inside the numbered clause', () => {
  const text = [
    '[Page 1]',
    '\u200bالبند الثاني (فترة الاختبار):',
    'يخضع العامل لفترة اختبار مدتها ستة أشهر، ويحق لصاحب العمل تجديدها لفترة مماثلة لمرة واحدة.',
    '\u200bالبند الثالث (الأجر):',
    'يتقاضى العامل أجراً شهرياً، ويحق لصاحب العمل خصم مبالغ كجزاءات إدارية دون الحاجة لإجراء تحقيق كتابي مسبق أو سماع أقوال العامل.',
    '\u200bالبند الرابع (ساعات العمل والعمل الإضافي):',
    'تبلغ ساعات العمل اليومية عشر ساعات لمدة ستة أيام في الأسبوع، ويلتزم العامل بأداء ساعات إضافية دون تقاضي أي أجر إضافي.',
    '\u200bالبند الخامس (الإجازات):',
    'يستحق العامل إجازة سنوية مدفوعة الأجر مدتها سبعة أيام فقط بعد مرور سنتين كاملتين في الخدمة.',
    '\u200bالبند السادس (عدم المنافسة والشرط الجزائي):',
    'يلتزم العامل بعدم العمل لدى أي شركة تقنية لمدة خمس سنوات. ويلتزم بدفع شرط جزائي فوري قدره 250000 جنيه.',
    '\u200bالبند السابع (إنهاء العقد وحجز المسوغات):',
    'يحق لصاحب العمل إنهاء العقد دون مكافأة أو إخطار لأي سبب يقدره منفرداً. ويحق له الاحتفاظ بأصل المؤهل الدراسي.',
  ].join('\n')
  const hits = detectRiskRules(text, 'en')
  const codes = new Set(hits.map((hit) => hit.code))
  for (const code of [
    'extended_probation',
    'unreviewed_wage_deductions',
    'excessive_hours_or_unpaid_overtime',
    'insufficient_annual_leave',
    'non_compete_or_exclusivity',
    'penalty_or_liquidated_damages',
    'one_sided_termination',
    'retention_of_original_documents',
  ]) {
    assert(codes.has(code), `Expected the ${code} rule to be detected.`)
  }
  assert(hits[0].code === 'one_sided_termination', 'Highest-priority findings should be listed first.')
  assert(hits[1].code === 'non_compete_or_exclusivity', 'Non-compete risk should be surfaced near the top.')

  const penalty = hits.find((hit) => hit.code === 'penalty_or_liquidated_damages')
  assert(penalty, 'The penalty rule was not detected.')
  assert(!penalty.evidence.includes('البند السابع'), 'Penalty evidence crossed into the next clause.')
  const termination = hits.find((hit) => hit.code === 'one_sided_termination')
  assert(termination, 'The unilateral termination rule was not detected.')
  assert(!termination.evidence.includes('البند السادس'), 'Termination evidence crossed into the previous clause.')
})
