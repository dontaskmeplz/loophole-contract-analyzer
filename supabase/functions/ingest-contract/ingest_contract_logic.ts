const claimableStatuses = ['uploaded', 'queued', 'failed']

const minimumRiskScoreByRule: Record<string, number> = {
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

export function mergeKeyPoints<T, U>(
  ruleKeyPoints: T[],
  geminiKeyPoints: U[],
  limit = 10,
): Array<T | U> {
  const bothSourcesHavePoints = ruleKeyPoints.length > 0 && geminiKeyPoints.length > 0
  const ruleLimit = bothSourcesHavePoints ? Math.ceil(limit / 2) : limit
  const geminiLimit = bothSourcesHavePoints ? Math.floor(limit / 2) : limit
  const selectedRules = ruleKeyPoints.slice(0, ruleLimit)
  const selectedGemini = geminiKeyPoints.slice(0, geminiLimit)
  const merged: Array<T | U> = [...selectedRules, ...selectedGemini]

  if (merged.length < limit) {
    const remaining: Array<T | U> = [
      ...ruleKeyPoints.slice(selectedRules.length),
      ...geminiKeyPoints.slice(selectedGemini.length),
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
