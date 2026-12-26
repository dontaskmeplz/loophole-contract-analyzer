export type RiskRuleHit = {
  code: string
  title: string
  detail: string
  evidence: string
  page_number: number
}

type Rule = {
  code: string
  title: { ar: string; en: string }
  detail: { ar: string; en: string }
  patterns: RegExp[]
}

const rules: Rule[] = [
  {
    code: 'extended_probation',
    title: { ar: 'فترة اختبار طويلة أو قابلة للتجديد', en: 'Extended or renewable probation' },
    detail: {
      ar: 'مدة الاختبار أو تجديدها قد تتجاوز الحد الوارد بالمادة 90 من قانون العمل المصري؛ راجع انطباقها على الحالة.',
      en: 'The probation period or its renewal may exceed Egyptian Labour Law limits; review Article 90.',
    },
    patterns: [
      /(?:فتره الاختبار|فتره تجربه)[\s\S]{0,100}(?:سته|6)\s+اشهر/,
      /(?:فتره الاختبار|فتره تجربه)[\s\S]{0,140}(?:يحق|يجوز)[\s\S]{0,70}تجديد/,
      /\b(?:probation|trial period)[\s\S]{0,70}(?:6|six)\s+months?\b/i,
      /\b(?:probation|trial period)[\s\S]{0,100}\b(?:renewable|renewed|extended)\b/i,
    ],
  },
  {
    code: 'excessive_hours_or_unpaid_overtime',
    title: { ar: 'ساعات عمل طويلة أو إضافي بلا أجر', en: 'Long hours or unpaid overtime' },
    detail: {
      ar: 'راجع ساعات العمل والأجر الإضافي والاستثناءات؛ المواد 117 و121 من قانون العمل تنظم الحدود والأجر الإضافي.',
      en: 'Review working-hour limits, overtime pay, and exceptions under Articles 117 and 121 of Egyptian Labour Law.',
    },
    patterns: [
      /(?:عشر|10)\s+ساعات[\s\S]{0,120}(?:سته|ست|6)\s+ايام[\s\S]{0,50}الاسبوع/,
      /(?:ساعات\s+(?:العمل\s+)?اضافيه|العمل\s+الاضافي|ساعات\s+عمل\s+اضافيه)[\s\S]{0,140}(?:دون|بدون)\s+(?:تقاضي|دفع|اجر)[\s\S]{0,50}(?:اجر|مقابل)\s+اضافي/,
      /\b(?:10|ten)\s+hours?\b[\s\S]{0,100}\b(?:six|6)\s+days?\s+(?:a|per)\s+week\b/i,
      /\b(?:overtime|extra hours)\b[\s\S]{0,140}\bwithout\s+(?:any\s+)?(?:extra|additional)\s+pay\b/i,
    ],
  },
  {
    code: 'unreviewed_wage_deductions',
    title: { ar: 'خصومات من الأجر دون تحقيق واضح', en: 'Wage deductions without clear process' },
    detail: {
      ar: 'النص يسمح بخصومات أو جزاءات دون تحقيق أو سماع أقوال العامل؛ راجع المواد 139 إلى 143 من قانون العمل.',
      en: 'The wording allows wage deductions without an investigation or hearing; review Articles 139–143 of Egyptian Labour Law.',
    },
    patterns: [
      /(?:خصم|اقتطاع)[\s\S]{0,130}(?:دون|بدون)\s+(?:الحاجه|اجراء)[\s\S]{0,100}(?:تحقيق|سماع\s+اقوال)/,
      /\b(?:deduct|withhold|administrative penalty)[\s\S]{0,130}\bwithout\b[\s\S]{0,80}\b(?:investigation|hearing|notice)\b/i,
    ],
  },
  {
    code: 'insufficient_annual_leave',
    title: { ar: 'إجازة سنوية أقل من المقرر', en: 'Annual leave below the stated minimum' },
    detail: {
      ar: 'مدة الإجازة المذكورة تبدو أقل من المدد الواردة بالمواد 124 و125 من قانون العمل المصري؛ راجع انطباقها على الحالة.',
      en: 'The stated leave appears below the periods in Articles 124 and 125 of Egyptian Labour Law; check how the rules apply.',
    },
    patterns: [
      /اجازه\s+سنويه[\s\S]{0,90}(?:سبعه|7)\s+ايام[\s\S]{0,100}(?:بعد|عقب)\s+(?:مرور|اكمال)[\s\S]{0,40}(?:سنتين|عامين)/,
      /\bannual leave\b[\s\S]{0,100}\b(?:7|seven)\s+days?\b[\s\S]{0,90}\b(?:after|once completing)\s+(?:2|two)\s+years?\b/i,
    ],
  },
  {
    code: 'retention_of_original_documents',
    title: { ar: 'الاحتفاظ بأصول مستندات العامل', en: 'Retention of original employee documents' },
    detail: {
      ar: 'النص يسمح بالاحتفاظ بأصل مؤهل أو مستندات العامل؛ راجع حقه في استردادها فور طلبها وفق المادة 175.',
      en: 'The wording allows retention of an employee’s original credential or documents; review the return requirement in Article 175.',
    },
    patterns: [
      /(?:الاحتفاظ|الاحتفاظ\s+ب)[\s\S]{0,80}(?:اصل|اصول)[\s\S]{0,70}(?:المؤهل|المسوغات|الشهادات|المستندات)/,
      /\bretain\b[\s\S]{0,80}\b(?:original|employee)\b[\s\S]{0,60}\b(?:degree|certificate|credentials|documents)\b/i,
    ],
  },
  {
    code: 'unilateral_amendment',
    title: { ar: 'تعديل العقد من طرف واحد', en: 'Unilateral contract changes' },
    detail: {
      ar: 'النص قد يسمح لطرف بتغيير الشروط دون موافقة الطرف الآخر.',
      en: 'The wording may allow one party to change terms without the other party’s consent.',
    },
    patterns: [
      /(?:يحق|يجوز)\s+(?:لل|ل|ال)?(?:طرف الاول|صاحب العمل|مؤجر|شركه|جهه)[\s\S]{0,130}(?:تعديل|تغيير)[\s\S]{0,100}(?:دون|بدون)\s+(?:موافقه|قبول)/,
      /(?:may|reserves the right to)\s+(?:unilaterally\s+)?(?:amend|modify|change)[\s\S]{0,120}\bwithout\b[\s\S]{0,50}\b(?:consent|approval|agreement)\b/i,
    ],
  },
  {
    code: 'unilateral_price_change',
    title: { ar: 'تغيير المقابل المالي من طرف واحد', en: 'Unilateral price changes' },
    detail: {
      ar: 'راجع صلاحية تعديل الأجرة أو السعر أو الرسوم دون اتفاق متبادل.',
      en: 'Review any right to change rent, price, or fees without mutual agreement.',
    },
    patterns: [
      /(?:تعديل|زياده|تغيير|رفع)[\s\S]{0,45}(?:الاجره|السعر|الاسعار|المقابل|الرسوم)[\s\S]{0,100}(?:من طرف واحد|دون موافقه|بدون موافقه)/,
      /(?:increase|change|adjust|revise)[\s\S]{0,60}\b(?:rent|price|fees|charges)\b[\s\S]{0,100}\bwithout\b[\s\S]{0,40}\b(?:consent|agreement)\b/i,
    ],
  },
  {
    code: 'uncapped_liability',
    title: { ar: 'مسؤولية بلا حد واضح', en: 'Uncapped liability' },
    detail: {
      ar: 'النص يشير إلى مسؤولية غير محدودة أو بلا سقف تعاقدي واضح.',
      en: 'The wording refers to unlimited liability or no clear contractual cap.',
    },
    patterns: [
      /(?:مسؤوليه|التزام)[\s\S]{0,70}(?:غير محدوده|دون حد اقصى|بلا سقف|بدون حد اقصى)/,
      /\b(?:unlimited liability|without (?:any )?(?:cap|limit) on liability|no cap on (?:liability|damages))\b/i,
    ],
  },
  {
    code: 'broad_indemnity',
    title: { ar: 'تعويض واسع النطاق', en: 'Broad indemnity' },
    detail: {
      ar: 'راجع نطاق التعويض، والأضرار المشمولة، وما إذا كان له حد أقصى أو استثناءات.',
      en: 'Review the indemnity scope, covered losses, cap, and exceptions.',
    },
    patterns: [
      /(?:يلتزم|يتعهد|يوافق)\s+(?:الطرف\s+)?[\s\S]{0,80}(?:بتعويض|تعويض)[\s\S]{0,100}(?:كافه|جميع|ايه)\s+(?:المطالبات|الخسائر|الاضرار|التكاليف)/,
      /\b(?:indemnify|hold harmless)\b[\s\S]{0,100}\b(?:all|any)\b[\s\S]{0,60}\b(?:claims|losses|damages|costs)\b/i,
    ],
  },
  {
    code: 'one_sided_termination',
    title: { ar: 'إنهاء أحادي دون سبب واضح', en: 'One-sided termination' },
    detail: {
      ar: 'راجع توازن حق الإنهاء ووجود إخطار أو سبب محدد للطرفين.',
      en: 'Review whether termination rights, notice, and grounds are balanced for both parties.',
    },
    patterns: [
      /(?:يحق|يجوز)\s+(?:لل|ل|ال)?(?:طرف الاول|شركه|صاحب العمل|مؤجر)[\s\S]{0,110}(?:انهاء|فسخ)[\s\S]{0,100}(?:دون سبب|دون ابداء سبب|دون اخطار|في اي وقت)/,
      /(?:يحق|يجوز)\s+(?:لل|ل|ال)?(?:طرف الاول|شركه|صاحب العمل)[\s\S]{0,150}(?:فصل|انهاء|فسخ)[\s\S]{0,150}(?:لأي سبب|لاي سبب|منفردا|دون مكافأة|دون مكافاه)/,
      /\b(?:may|can) terminate\b[\s\S]{0,100}\b(?:without cause|without notice|at any time)\b/i,
    ],
  },
  {
    code: 'penalty_or_liquidated_damages',
    title: { ar: 'غرامة أو جزاء تعاقدي', en: 'Penalty or liquidated damages' },
    detail: {
      ar: 'توجد غرامة أو قيمة جزائية؛ راجع طريقة حسابها وحدودها والظروف التي تطبق فيها.',
      en: 'A penalty or liquidated-damages amount appears; review its calculation, cap, and trigger.',
    },
    patterns: [
      /(?:غرامه|جزاء|شرط\s+جزائي)[\s\S]{0,80}(?:تاخير|اخلال|انهاء|الغاء|يوم|شهر|مبلغ)/,
      /شرط\s+جزائي[\s\S]{0,90}(?:قدر(?:ه)?|مبلغ|\d{2,})/,
      /\b(?:penalty|liquidated damages|late fee)\b/i,
    ],
  },
  {
    code: 'automatic_renewal',
    title: { ar: 'تجديد تلقائي', en: 'Automatic renewal' },
    detail: {
      ar: 'راجع مدة التجديد التلقائي والمهلة المطلوبة لإيقافه وطريقة الإخطار.',
      en: 'Review the renewal term, cancellation window, and required notice method.',
    },
    patterns: [
      /(?:يتجدد تلقائيا|التجديد التلقائي|تجديد تلقائي)[\s\S]{0,160}(?:اخطار|إخطار|مهله|الغاء|عدم التجديد)/,
      /\b(?:automatically renew|automatic renewal|auto-renew)\b[\s\S]{0,160}\b(?:notice|cancel|non-renewal)\b/i,
    ],
  },
  {
    code: 'broad_ip_assignment',
    title: { ar: 'تنازل واسع عن الملكية الفكرية', en: 'Broad intellectual-property assignment' },
    detail: {
      ar: 'راجع هل التنازل يشمل أعمالاً أو حقوقاً سابقة أو مستقبلية خارج نطاق العقد.',
      en: 'Review whether the assignment reaches pre-existing or future work outside this contract.',
    },
    patterns: [
      /(?:التنازل|تؤول|نقل)[\s\S]{0,100}(?:جميع|كافه)[\s\S]{0,70}(?:حقوق الملكيه الفكريه|حقوق المؤلف|الابتكارات)/,
      /\bassign(?:s|ed)?\b[\s\S]{0,100}\b(?:all|entire)\b[\s\S]{0,60}\b(?:intellectual property|copyright|inventions)\b/i,
    ],
  },
  {
    code: 'non_compete_or_exclusivity',
    title: { ar: 'قيد منافسة أو حصرية', en: 'Non-compete or exclusivity restriction' },
    detail: {
      ar: 'راجع نطاق القيد ومدته ومجاله الجغرافي والأنشطة التي يمنعها.',
      en: 'Review the restriction’s duration, geographic reach, and covered activities.',
    },
    patterns: [
      /(?:عدم المنافسه|حظر المنافسه|يمتنع عن المنافسه|لا يجوز له التعامل مع منافسين|(?<!(?:اختصاص|ولايه|قضائيه|سلطه|صلاحيه)(?:\s+\S+){0,2}\s(?:ال|و|ب)?)حصريه)/,
      /\b(?:non-compete|non compete|exclusive(?:ly)?(?!\s+jurisdiction)|exclusivity)\b/i,
    ],
  },
  {
    code: 'indefinite_confidentiality',
    title: { ar: 'سرية غير محددة المدة أو النطاق', en: 'Indefinite confidentiality' },
    detail: {
      ar: 'راجع تعريف المعلومات السرية والاستثناءات ومدة الالتزام بعد انتهاء العقد.',
      en: 'Review the confidential-information definition, exceptions, and post-contract duration.',
    },
    patterns: [
      /(?:سريه|معلومات سريه)[\s\S]{0,100}(?:الى الابد|مدى الحياه|دون حد زمني|غير محدده المده)/,
      /\b(?:in perpetuity|perpetual confidentiality|confidentiality indefinitely)\b/i,
    ],
  },
]

const highPriorityRuleOrder = [
  'one_sided_termination',
  'non_compete_or_exclusivity',
  'excessive_hours_or_unpaid_overtime',
  'penalty_or_liquidated_damages',
  'unreviewed_wage_deductions',
  'extended_probation',
  'insufficient_annual_leave',
  'unilateral_amendment',
  'unilateral_price_change',
  'uncapped_liability',
]

function normalizeWithOffsets(text: string): { value: string; offsets: number[] } {
  let value = ''
  const offsets: number[] = []
  for (let index = 0; index < text.length;) {
    const point = text.codePointAt(index)!
    const original = String.fromCodePoint(point)
    const normalized = original
      .normalize('NFKC')
      .replace(/[\u064b-\u065f\u0670\u0640\u200b-\u200f\ufeff]/g, '')
      .replace(/[أإآ]/g, 'ا')
      .replace(/[٠-٩]/g, (digit) => String(digit.charCodeAt(0) - 0x0660))
      .replace(/[۰-۹]/g, (digit) => String(digit.charCodeAt(0) - 0x06f0))
      .replace(/ى/g, 'ي').replace(/ة/g, 'ه')
      .toLowerCase()
    value += normalized
    for (let unit = 0; unit < normalized.length; unit++) offsets.push(index)
    index += original.length
  }
  return { value, offsets }
}

function evidenceForMatch(
  text: string,
  start: number,
  end: number,
  clauseHeadings: number[],
): { evidence: string; pageNumber: number } {
  const leftBoundary = Math.max(
    text.lastIndexOf('\n\n', start),
    text.lastIndexOf('. ', start),
    text.lastIndexOf('؟', start),
    text.lastIndexOf('? ', start),
  )
  const nextParagraph = text.indexOf('\n\n', end)
  const nextSentence = text.indexOf('. ', end)
  const rightCandidates = [nextParagraph, nextSentence].filter((value) => value >= 0)
  const previousHeading = clauseHeadings.filter((position) => position <= start).at(-1)
  const nextHeading = clauseHeadings.find((position) => position > end)
  let sliceStart = previousHeading ?? (
    leftBoundary >= start - 180 ? leftBoundary + 1 : Math.max(0, start - 80)
  )
  let sliceEnd = nextHeading ?? (rightCandidates.length
    ? Math.min(...rightCandidates) + 1
    : Math.min(text.length, end + 140))
  sliceStart = Math.max(0, sliceStart)
  sliceEnd = Math.max(end, Math.min(text.length, sliceEnd))
  if (sliceEnd - sliceStart > 700) {
    sliceStart = Math.max(sliceStart, start - 240)
    sliceEnd = Math.min(sliceEnd, Math.max(end + 180, start + 460))
  }
  const pageMarkers = [...text.slice(0, start).matchAll(/^\[Page\s+(\d+)\]\s*$/gim)]
  const pageNumber = pageMarkers.length ? Number(pageMarkers[pageMarkers.length - 1][1]) : 0
  return {
    evidence: text.slice(sliceStart, sliceEnd).replace(/[\u200b-\u200f\ufeff]/g, '').trim(),
    pageNumber,
  }
}

export function detectRiskRules(
  text: string,
  language: 'ar' | 'en',
): RiskRuleHit[] {
  const normalized = normalizeWithOffsets(text)
  const clauseHeadings = [...text.matchAll(
    /^[ \t\u200b-\u200f\ufeff]*(?:(?:البند|المادة|مادة|الفقرة)[ \t]+[\p{L}\p{N}][\p{L}\p{N}./-]*|(?:clause|section|article)[ \t]+[\p{L}\p{N}][\p{L}\p{N}./-]*)[^\n]{0,120}$/gimu,
  )].map((match) => match.index ?? 0)
  const normalizedClauseStarts: number[] = []
  let offsetIndex = 0
  for (const heading of clauseHeadings) {
    while (
      offsetIndex < normalized.offsets.length &&
      normalized.offsets[offsetIndex] < heading
    ) offsetIndex++
    normalizedClauseStarts.push(offsetIndex)
  }
  const segmentBoundaries = [...new Set([
    0,
    ...normalizedClauseStarts,
    normalized.value.length,
  ])].sort((left, right) => left - right)
  const hits: RiskRuleHit[] = []
  for (const rule of rules) {
    let matchedIndex: number | null = null
    let matchedLength = 0
    for (const pattern of rule.patterns) {
      const globalPattern = new RegExp(
        pattern.source,
        pattern.flags.includes('g') ? pattern.flags : `${pattern.flags}g`,
      )
      for (let segment = 0; segment < segmentBoundaries.length - 1; segment++) {
        const segmentStart = segmentBoundaries[segment]
        const segmentText = normalized.value.slice(
          segmentStart,
          segmentBoundaries[segment + 1],
        )
        for (const candidate of segmentText.matchAll(globalPattern)) {
          const candidateStart = segmentStart + (candidate.index ?? 0)
          const start = normalized.offsets[candidateStart] ?? 0
          const end = normalized.offsets[candidateStart + candidate[0].length] ?? text.length
          if (
            rule.code === 'one_sided_termination' &&
            /(?:probation|فتر[ةه]\s+(?:الاختبار|تجرب[ةه]))/iu.test(
              evidenceForMatch(text, start, end, clauseHeadings).evidence,
            )
          ) continue
          matchedIndex = candidateStart
          matchedLength = candidate[0].length
          break
        }
        if (matchedIndex != null) break
      }
      if (matchedIndex != null) break
    }
    if (matchedIndex == null) continue
    const normalizedEnd = matchedIndex + matchedLength
    const start = normalized.offsets[matchedIndex] ?? 0
    const end = normalized.offsets[normalizedEnd] ?? text.length
    const evidence = evidenceForMatch(text, start, end, clauseHeadings)
    hits.push({
      code: rule.code,
      title: rule.title[language],
      detail: rule.detail[language],
      evidence: evidence.evidence,
      page_number: evidence.pageNumber,
    })
  }
  return hits.sort((left, right) => {
    const leftPriority = highPriorityRuleOrder.indexOf(left.code)
    const rightPriority = highPriorityRuleOrder.indexOf(right.code)
    const leftRank = leftPriority < 0 ? highPriorityRuleOrder.length : leftPriority
    const rightRank = rightPriority < 0 ? highPriorityRuleOrder.length : rightPriority
    return leftRank - rightRank
  })
}

