const claimableStatuses = ['uploaded', 'queued', 'failed']

const minimumRiskScoreByRule: Record<string, number> = {
  extended_probation: 50,
  excessive_hours_or_unpaid_overtime: 70,
  unreviewed_wage_deductions: 50,
  insufficient_annual_leave: 50,
  retention_of_original_documents: 35,
  penalty_or_liquidated_damages: 35,
  automatic_renewal: 35,
  broad_indemnity: 50,
  unilateral_amendment: 70,
  unilateral_price_change: 70,
  uncapped_liability: 70,
  one_sided_termination: 70,
  broad_ip_assignment: 70,
  non_compete_or_exclusivity: 70,
  indefinite_confidentiality: 70,
}

type ClaimQuery<T> = {
  eq(column: string, value: string): T
  in(column: string, values: string[]): T
  lt(column: string, value: string): T
}

export function applyClaimStatusFilter<T extends ClaimQuery<T>>(
  query: T,
  currentStatus: string,
  staleBefore: string,
  forceReanalysis = false,
): T {
  if (currentStatus === 'ready' && forceReanalysis) {
    return query.eq('status', 'ready')
  }
  return currentStatus === 'processing'
    ? query.eq('status', 'processing').lt('updated_at', staleBefore)
    : query.in('status', claimableStatuses)
}

export function statusAfterQuotaLimit(previousStatus: string): string {
  return previousStatus === 'processing' ? 'failed' : previousStatus
}

export function contractFailurePatch(
  previousStatus: string,
  message: string,
): { status: string; analysis?: { error: string } } {
  return previousStatus === 'ready'
    ? { status: 'ready' }
    : { status: 'failed', analysis: { error: message } }
}

export function quotaLimitMessage(language: 'ar' | 'en'): string {
  return language === 'ar'
    ? 'وصلت للحد اليومي لتحليل العقود. حاول تاني بكرة.'
    : 'You have reached today’s contract analysis limit. Try again tomorrow.'
}

export function confineEvidenceToSingleClause(
  contractText: string,
  evidence: string,
): string {
  const headingPattern = /^[ \t\u200b-\u200f\ufeff]*(?:(?:البند|المادة|مادة|الفقرة)[ \t]+[\p{L}\p{N}][\p{L}\p{N}./-]*|(?:clause|section|article)[ \t]+[\p{L}\p{N}][\p{L}\p{N}./-]*)[^\n]{0,120}$/gimu
  const contractHeadings = [...contractText.matchAll(headingPattern)]
    .map((match) => match.index ?? 0)
  const sourceStart = contractText.indexOf(evidence)
  if (sourceStart >= 0) {
    const nextHeading = contractHeadings.find((position) => position > sourceStart)
    if (nextHeading != null && nextHeading < sourceStart + evidence.length) {
      return evidence.slice(0, nextHeading - sourceStart).trim()
    }
    return evidence.trim()
  }

  const evidenceHeadings = [...evidence.matchAll(headingPattern)]
  if (evidenceHeadings.length > 1) {
    return evidence.slice(0, evidenceHeadings[1].index).trim()
  }
  return evidence.trim()
}

export function mergeKeyPoints<T, U>(
  ruleKeyPoints: T[],
  geminiKeyPoints: U[],
  limit = 10,
): Array<T | U> {
  const evidenceOf = (point: unknown): string | null => {
    if (!point || typeof point !== 'object' || !('evidence' in point)) return null
    const evidence = (point as { evidence?: unknown }).evidence
    if (typeof evidence !== 'string') return null
    return evidence
      .normalize('NFKC')
      .toLocaleLowerCase()
      .replace(/[\s\p{P}\p{S}]+/gu, '')
  }
  const ruleEvidence = ruleKeyPoints
    .map(evidenceOf)
    .filter((value): value is string => value != null && value.length >= 28)
  const distinctGeminiKeyPoints = geminiKeyPoints.filter((point) => {
    const evidence = evidenceOf(point)
    return !evidence || evidence.length < 28 || !ruleEvidence.some((rule) =>
      rule.includes(evidence) || evidence.includes(rule)
    )
  })
  const bothSourcesHavePoints = ruleKeyPoints.length > 0 && distinctGeminiKeyPoints.length > 0
  const ruleLimit = bothSourcesHavePoints ? Math.ceil(limit / 2) : limit
  const geminiLimit = bothSourcesHavePoints ? Math.floor(limit / 2) : limit
  const selectedRules = ruleKeyPoints.slice(0, ruleLimit)
  const selectedGemini = distinctGeminiKeyPoints.slice(0, geminiLimit)
  const merged: Array<T | U> = [...selectedRules, ...selectedGemini]

  if (merged.length < limit) {
    const remaining: Array<T | U> = [
      ...ruleKeyPoints.slice(selectedRules.length),
      ...distinctGeminiKeyPoints.slice(selectedGemini.length),
    ]
    merged.push(...remaining.slice(0, limit - merged.length))
  }

  return merged
}

export function riskScoreWithRuleMinimum(
  geminiScore: number,
  rules: ReadonlyArray<{ code: string }>,
): number {
  const ruleMinimum = rules.reduce(
    (maximum, rule) => Math.max(maximum, minimumRiskScoreByRule[rule.code] ?? 0),
    0,
  )
  return Math.max(geminiScore, ruleMinimum)
}
