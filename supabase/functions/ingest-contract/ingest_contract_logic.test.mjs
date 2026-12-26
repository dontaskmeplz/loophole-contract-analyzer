import assert from 'node:assert/strict'
import test from 'node:test'
import {
  applyClaimStatusFilter,
  confineEvidenceToSingleClause,
  contractFailurePatch,
  mergeKeyPoints,
  quotaLimitMessage,
  riskScoreWithRuleMinimum,
  statusAfterQuotaLimit,
} from './ingest_contract_logic.ts'

function createClaimQuery(contract) {
  let updateValues
  const filters = []
  const query = {
    update(values) {
      updateValues = values
      return this
    },
    eq(column, value) {
      filters.push((row) => row[column] === value)
      return this
    },
    in(column, values) {
      filters.push((row) => values.includes(row[column]))
      return this
    },
    lt(column, value) {
      filters.push((row) => row[column] < value)
      return this
    },
    select() {
      return this
    },
    async maybeSingle() {
      if (!filters.every((filter) => filter(contract))) return { data: null, error: null }
      Object.assign(contract, updateValues)
      return { data: { id: contract.id }, error: null }
    },
  }
  return query
}

test('queued contracts use an atomic claim filter so concurrent runs cannot both claim', async () => {
  const contract = { id: 'contract-1', status: 'queued' }
  const claim = () => {
    const query = createClaimQuery(contract).update({ status: 'processing' }).eq('id', contract.id)
    return applyClaimStatusFilter(query, 'queued', '2026-01-01T00:00:00.000Z')
      .select('id').maybeSingle()
  }

  const results = await Promise.all([claim(), claim()])

  assert.equal(results.filter((result) => result.data !== null).length, 1)
  assert.equal(contract.status, 'processing')
})

test('ready contracts can be explicitly reanalyzed with one atomic claim', async () => {
  const contract = { id: 'contract-1', status: 'ready' }
  const claim = () => {
    const query = createClaimQuery(contract).update({ status: 'processing' }).eq('id', contract.id)
    return applyClaimStatusFilter(query, 'ready', '2026-01-01T00:00:00.000Z', true)
      .select('id').maybeSingle()
  }

  const results = await Promise.all([claim(), claim()])

  assert.equal(results.filter((result) => result.data !== null).length, 1)
  assert.equal(contract.status, 'processing')
})

test('quota handling restores the exact previous status and returns a clear message', () => {
  assert.equal(statusAfterQuotaLimit('uploaded'), 'uploaded')
  assert.equal(statusAfterQuotaLimit('queued'), 'queued')
  assert.equal(statusAfterQuotaLimit('failed'), 'failed')
  assert.equal(statusAfterQuotaLimit('ready'), 'ready')
  assert.equal(statusAfterQuotaLimit('processing'), 'failed')
  assert.match(quotaLimitMessage('en'), /contract analysis limit/i)
  assert.match(quotaLimitMessage('ar'), /وصلت للحد اليومي لتحليل العقود/)
})

test('failed reanalysis restores ready status and leaves the previous analysis untouched', () => {
  assert.deepEqual(contractFailurePatch('ready', 'Gemini timed out.'), {
    status: 'ready',
  })
  assert.deepEqual(contractFailurePatch('queued', 'Gemini timed out.'), {
    status: 'failed',
    analysis: { error: 'Gemini timed out.' },
  })
})

test('rule points leave up to half of the ten slots for Gemini points', () => {
  const rulePoints = Array.from({ length: 9 }, (_, index) => ({ source: 'rule', index }))
  const geminiPoints = Array.from({ length: 7 }, (_, index) => ({ source: 'gemini', index }))
  const merged = mergeKeyPoints(rulePoints, geminiPoints)

  assert.equal(merged.length, 10)
  assert.equal(merged.filter((point) => point.source === 'rule').length, 5)
  assert.equal(merged.filter((point) => point.source === 'gemini').length, 5)
})

test('unused key point slots are filled without dropping either source', () => {
  const rulePoints = Array.from({ length: 9 }, (_, index) => ({ source: 'rule', index }))
  const geminiPoints = [{ source: 'gemini', index: 0 }]
  const merged = mergeKeyPoints(rulePoints, geminiPoints)

  assert.equal(merged.length, 10)
  assert.equal(merged.filter((point) => point.source === 'gemini').length, 1)
})

test('duplicate Gemini clause evidence does not use a second result slot', () => {
  const rulePoints = [{
    source: 'rule',
    evidence: 'The employer may terminate the contract without notice for any reason.',
  }]
  const geminiPoints = [
    {
      source: 'gemini',
      evidence: 'The employer may terminate the contract without notice for any reason.',
    },
    { source: 'gemini', evidence: 'The employee receives a monthly salary of 12,000 EGP.' },
  ]

  const merged = mergeKeyPoints(rulePoints, geminiPoints)

  assert.equal(merged.length, 2)
  assert.deepEqual(merged.map((point) => point.source), ['rule', 'gemini'])
})

test('risk score floors reflect rule severity and preserve a higher Gemini score', () => {
  assert.equal(riskScoreWithRuleMinimum(12, [{ code: 'penalty_or_liquidated_damages' }]), 35)
  assert.equal(riskScoreWithRuleMinimum(12, [{ code: 'automatic_renewal' }]), 35)
  assert.equal(riskScoreWithRuleMinimum(12, [{ code: 'broad_indemnity' }]), 50)
  assert.equal(riskScoreWithRuleMinimum(12, [{ code: 'extended_probation' }]), 50)
  assert.equal(riskScoreWithRuleMinimum(12, [{ code: 'excessive_hours_or_unpaid_overtime' }]), 70)
  assert.equal(riskScoreWithRuleMinimum(12, [{ code: 'unreviewed_wage_deductions' }]), 50)
  assert.equal(riskScoreWithRuleMinimum(12, [{ code: 'insufficient_annual_leave' }]), 50)
  assert.equal(riskScoreWithRuleMinimum(12, [{ code: 'retention_of_original_documents' }]), 35)
  assert.equal(riskScoreWithRuleMinimum(12, [{ code: 'uncapped_liability' }]), 70)
  assert.equal(riskScoreWithRuleMinimum(86, [{ code: 'automatic_renewal' }]), 86)
})

test('model evidence spanning numbered clauses is clipped to its first clause', () => {
  const evidence = 'البند السادس (القيد):\nيمنع العمل لدى منافس لمدة خمس سنوات.\n\nالبند السابع (الإنهاء):\nيحق لصاحب العمل إنهاء العقد لأي سبب.'

  assert.equal(
    confineEvidenceToSingleClause(`مقدمة\n${evidence}\nالبند الثامن (الاختصاص):\nمحاكم المدينة مختصة.`, evidence),
    'البند السادس (القيد):\nيمنع العمل لدى منافس لمدة خمس سنوات.',
  )
})

globalThis.Deno = { test }
await import('./risk_rules_test.ts')
