# Civil Code text corrections: round 2

Migration: `20261225090000_correct_civil_articles_round2.sql`.

Source: [official Egyptian Civil Code PDF, Law 131/1948](https://eta.gov.eg/sites/default/files/2024-10/law-131-1948.pdf).

| Article | Before | After |
| --- | --- | --- |
| 227 | `أم في أية حالة في المائة`; `الفائدة المتفق عليه`; `لا تقابلها بخدمة حقيقة` | `أم في أية حالة أخرى، على ألا يزيد هذا السعر على سبعة في المائة`; `الفائدة المتفق عليها`; `لا تقابلها خدمة حقيقية` |
| 565 | `جاز للمستأجر أن يطلب فسخ العقد في الحالتين` | `جاز للمستأجر أن يطلب فسخ العقد أو إنقاص الأجرة بقدر ما نقص من الانتفاع مع التعويض في الحالتين` |
| 567 | `يتعهد بالعين المؤجرة`; `تخصيص أو بياض`; `مصاريف المياه` | `يتعهد العين المؤجرة`; `تجصيص أو بياض`; `مصارف المياه` |
| 618 | `ينقص أو يضر انتفاع`; `يمسح لهذا الخلف بهيئة الأرض` | `ينقص أو يؤخر انتفاع`; `يسمح لهذا الخلف بتهيئة الأرض` |

The migration clears embeddings for these four records so the batch ingestion script regenerates them from the corrected bodies.
