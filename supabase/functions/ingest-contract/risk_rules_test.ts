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
