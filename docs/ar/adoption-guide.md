<!-- rtl -->
<div dir="rtl">

# دليل التبنّي

## اختر إعدادًا مسبقًا أو نمطًا (Profile)

| الإعداد (`--preset`) | النمط الحالي | لمن | حد الحجم (تحذير / فشل) | بوابات التقنية المطلوبة |
|---|---|---|---|---|
| `solo` | `lite` | العمل الفردي والنماذج الأولية | 600 / 1200 | `deps` و`test` |
| `startup` | `standard` (الافتراضي) | الفرق الصغيرة ومعظم المنتجات | 400 / 800 | `deps` و`test` و`build` |
| `enterprise` | `strict` | الفرق والمنتجات المنظَّمة والمكتبات العامة | 300 / 600 | كما في standard مع `format` و`lint` و`types` و`audit` |

هذه أسماء موجهة لحجم الفريق للأنماط الحالية؛ ويبقى `--profile lite|standard|strict` مدعومًا.
استخدم أحد الخيارين دون الجمع بينهما. إنها نقاط بداية وليست شهادات امتثال. لا يُكتب النمط المختار إلى `.github/engineering-rules.env`
إلا إذا لم يكن الملف موجودًا؛ استخدم `--force` فقط عند رغبتك المتعمدة في استبدال ملف موجود.
يمكنك تعديل أي قيمة لاحقًا.

## التثبيت كمهارة وكيل (Agent Skill)

إذا كنت تستخدم وكيل برمجة يدعم مهارات الوكلاء (Agent Skills)، ثبّت المهارة مباشرة عبر `npx skills add`:

<div dir="ltr">

```bash
npx skills add mohamad-tn/engineering-rules
npx skills add mohamad-tn/engineering-rules --skill engineering-rules-ar
```

</div>

استخدم `--skill engineering-rules-ar` للعربية أو `--skill engineering-rules` للإنجليزية. لتثبيتات الفرق أو التكامل المستمر القابلة للتكرار، فضّل الأمر المثبّت بالبصمة الكاملة `npx --yes skills@1.11.0 add ...` في [`README.ar.md`](../../README.ar.md#الخيار-ب-كمهارة-وكيل-agent-skill).

## معاينة التهيئة الذكية

اعرض معاينة لاختيار نمط محافظ والملفات التي ينوي المثبّت كتابتها:

<div dir="ltr">

```bash
bash skills/engineering-rules-ar/scripts/install.sh --target ./my-project --profile auto
```

</div>

يختار `auto` النمط `lite` عند عدم اكتشاف تقنية مدعومة، و`standard` عند اكتشاف تقنية مدعومة واحدة أو أكثر. ولا يخمّن `strict` لأن المتطلبات التنظيمية أو الأمنية لا يمكن استنتاجها بموثوقية؛ اختر `--profile strict` عمدًا. وأي خطأ في اكتشاف التقنية يوقف الاختيار التلقائي قبل الكتابة. راجع المعاينة، ثم أعد تشغيل الأمر نفسه مع `--yes` لتطبيقه. تبقى الملفات الموجودة محمية ما لم تمرّر `--force`.

## مستودع جديد

<div dir="ltr">

```bash
# Preview the file operations first (you can also use --preset solo|startup|enterprise).
bash skills/engineering-rules-ar/scripts/install.sh --target ./my-project --preset startup
# After review, repeat with --yes to apply.
bash skills/engineering-rules-ar/scripts/install.sh --target ./my-project --preset startup --yes
```

</div>

الوضع الافتراضي معاينة بلا كتابة تسرد الملفات التي ستُنشأ وتُبقي الملفات الموجودة. راجعها، ثم أعد الأمر مع `--yes` للتطبيق. لاستبدال ملفات، اعرض المعاينة الدقيقة بالأمر `--force --dry-run`، ثم طبّقها باستخدام `--force --yes`. لا يستخدم التثبيت `sudo`. املأ الأماكن المحجوزة، وشغّل `doctor.sh`، واحفظ في commit، ثم شغّل `local-proof.sh`.

## مستودع قائم (الطريق الواقعي)

1. اعرض معاينة بالإعداد `--preset solo` (النمط `lite`)؛ وأضف `--yes` بعد مراجعة عمليات الملفات المعروضة. لاستبدال ملفات موجودة، اعرض أولًا المعاينة الدقيقة بالأمر `--force --dry-run`، ثم طبّقها باستخدام `--force --yes`.
2. شغّل `bash .github/scripts/local-proof.sh`. توقّع إخفاقات؛ هي قائمة عملك المتراكمة.
3. أصلح الأهم أولًا: الأسرار المرفوعة (غيّرها)، ثم ملفات القفل الناقصة، ثم الاختبارات الفاشلة.
3أ. الـ Markdown القديم الفوضوي لا يمنعك: في النمطين `lite` و`standard` تُفحص فقط الملفات التي يغيّرها طلب الدمج وتُفحص روابطها (والخيار `DOCS_LINT_SCOPE=all` يفحص كل شيء).
3ب. أسرار قديمة في التاريخ: غيّرها، وسجّل ADR، ثم اضبط `SECRET_SCAN_FROM=<commit التبنّي>` في `.github/engineering-rules.env`. عندها يغطي الفحص الـ commits الأحدث فقط ويقول ذلك بوضوح.
4. لبوابة لا تستطيع تحقيقها الآن، عطّلها **عن قصد**: `STACK_SKIP_GATES=audit` في `.github/engineering-rules.env` مع تعليق مؤرَّخ ومهمة لإزالته. البوابة التي عطّلتها تخرج من قائمة المطلوب؛ أما التي «لا تفعل شيئًا» بصمت فلا تخرج.
5. انتقل إلى `--preset startup` (`standard`) عندما ينجح `lite`، ثم إلى `--preset enterprise`
   (`strict`) عندما يصبح فريقك مستعدًا للبوابات المطلوبة الأكثر صرامة.

تاريخ قديم فيه سر: غيّر السر. إعادة كتابة تاريخ مشترك قرار منفصل؛ ولا يُوجَّه فحص الأسرار نحو الـ commits الجديدة فقط إلا بعملية فريقك، وليس بملف تجاهل أبدًا.

## مستودع كبير متعدد المشاريع (Monorepo)

يُكتشف كل مشروع (`web/` بـ Next.js و`api/` بـ Go و`mobile/` بـ Expo...) ويأخذ تشغيله الخاص. استخدم `STACK_EXCLUDE="examples/ third_party/"` لتجاهل مجلدات، أو `.github/engineering-rules.stacks` لسرد المشاريع. لكل تقنية ملف workflow خاص بها يشغّل محركها فقط (`--engine`).

## عدة مستودعات (الخلفية، والويب، والموبايل، والبنية)

مستودع واحد (`infra`) يملك البوابات المشتركة وملف القواعد وتثبيت الأدوات. والباقي يستخدم `--layout member` الذي يثبّت `project-gates.multi-repo.yml`: يستدعي إجراءات مركّبة (composite actions) من `infra` مثبّتة على commit تمت مراجعته، فلا يستطيع مستودع إضعاف بوابة. أبقِ `AGENTS.md` واحدًا؛ وافتح طلبات التحديث بـ `scripts/sync-rules-file.sh`. تخطيط `infra` موصوف في [`templates/shared-actions/`](../../skills/engineering-rules-ar/templates/shared-actions).

## ترقية القواعد المثبّتة

<div dir="ltr">

```bash
# Preview each add, update, and conflict first.
bash skills/engineering-rules-ar/scripts/install.sh --target ./my-project --update
# After review, repeat with --yes to apply.
bash skills/engineering-rules-ar/scripts/install.sh --target ./my-project --update --yes
```

</div>

شغّل `--update` أولًا دون `--yes`؛ فالمعاينة تسرد كل إضافة وتحديث وتعارض. يحدّث الخيار `--update` فقط ما تملكه المهارة (`.github/scripts/**` وملفات الـ workflow الخاصة بالبوابات). ويتذكر ما ثبّته في `.github/engineering-rules.manifest`: الملف الذي لم تلمسه يُحدَّث؛ والملف الذي عدّلته يبقى كما هو وتُكتب النسخة الجديدة بجانبه بامتداد `.new` لتقارن وتدمج. لا يستبدل المثبّت ملف `.new` موجودًا ومختلفًا. وإذا فشل نسخ ملف أثناء التحديث، يعيد الملفات المُدارة وملف manifest إلى حالتهما السابقة. أما `AGENTS.md` والوثائق وCODEOWNERS والإعدادات فلا تُمَسّ أبدًا. وإذا اختلف `.github/tool-pins.env` عن تثبيتات النسخة الجديدة فيُخبَرك بذلك.

## إزالة التبنّي

إذا حُفظ التبنّي في commit، راجعه ثم ألغِه بـ revert. وإذا لم يُحفظ، استخدم المعاينة و`git status` لتحديد الملفات التي أنشأها المثبّت فقط، ثم احذفها واحدًا واحدًا. أبقِ الملفات التي تركها المثبّت أو أي ملف عدّلته أنت أو أحد أعضاء الفريق. لا توجد إزالة آلية. وإذا اخترت تثبيت الخطاف المحلي الاختياري، شغّل `pre-commit uninstall` لإزالة `.git/hooks/pre-commit`.

## حماية الفرع (إعداد وليس ملفًا)

على الفرع الافتراضي: اطلب طلب دمج، وموافقة واحدة، ومراجعة أصحاب الكود، ونجاح الفحصين `project-gates / gates` وفحوص `stack-*`؛ وامنع الدفع بالقوة. الأداة `doctor.sh` تقرأ هذه الإعدادات عند توفر `gh`.

## عادات اليوم التالي

- حدّث `docs/status.md` عند بداية كل مرحلة ونهايتها.
- أبقِ `docs/rules-compliance.md` صادقًا؛ وعُدّ صفوف «مخطط» واجعل الرقم ينخفض.
- راجع `.github/tool-pins.env` وإعداد Renovate المشترك بجدول زمني.

</div>
