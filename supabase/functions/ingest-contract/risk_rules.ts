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
      /(?:غرامه|جزاء)[\s\S]{0,55}(?:تاخير|اخلال|انهاء|الغاء|يوم|شهر)/,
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

function normalizeWithOffsets(text: string): { value: string; offsets: number[] } {
  let value = ''
  const offsets: number[] = []
  for (let index = 0; index < text.length;) {
    const point = text.codePointAt(index)!
    const original = String.fromCodePoint(point)
    const normalized = original
      .normalize('NFKC')
      .replace(/[\u064b-\u065f\u0670\u0640]/g, '')
      .replace(/[أإآ]/g, 'ا')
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
  let sliceStart = leftBoundary >= start - 180 ? leftBoundary + 1 : Math.max(0, start - 80)
  let sliceEnd = rightCandidates.length
    ? Math.min(...rightCandidates) + 1
    : Math.min(text.length, end + 140)
  sliceStart = Math.max(0, sliceStart)
  sliceEnd = Math.max(end, Math.min(text.length, sliceEnd))
  const pageMarkers = [...text.slice(0, start).matchAll(/^\[Page\s+(\d+)\]\s*$/gim)]
  const pageNumber = pageMarkers.length ? Number(pageMarkers[pageMarkers.length - 1][1]) : 0
  return { evidence: text.slice(sliceStart, sliceEnd).trim(), pageNumber }
}

export function detectRiskRules(
  text: string,
  language: 'ar' | 'en',
): RiskRuleHit[] {
  const normalized = normalizeWithOffsets(text)
  const hits: RiskRuleHit[] = []
  for (const rule of rules) {
    let match: RegExpExecArray | null = null
    for (const pattern of rule.patterns) {
      pattern.lastIndex = 0
      match = pattern.exec(normalized.value)
      if (match) break
    }
    if (!match || match.index == null) continue
    const normalizedEnd = match.index + match[0].length
    const start = normalized.offsets[match.index] ?? 0
    const end = normalized.offsets[normalizedEnd] ?? text.length
    const evidence = evidenceForMatch(text, start, end)
    hits.push({
      code: rule.code,
      title: rule.title[language],
      detail: rule.detail[language],
      evidence: evidence.evidence,
      page_number: evidence.pageNumber,
    })
  }
  return hits
}

