<!-- rtl -->
<div dir="rtl">

# كيف يعمل

## القطع

| القطعة | أين | مهمتها |
|---|---|---|
| ملف القواعد | `AGENTS.md` (من `templates/AGENTS.md`) | الملف القصير الواحد الذي يتبعه البشر ومساعدو الذكاء الاصطناعي |
| البوابات الأساسية | `scripts/*.sh` و`scripts/*.mjs` و`templates/docs-check.*` و`templates/pr-size-check.sh` | يمكنها إفشال طلب الدمج عند تثبيتها كفحوص مطلوبة في CI للمشروع المتبنّي؛ وتفحص الأسرار والوثائق الناقصة والإعدادات المكتوبة في الكود والاعتمادات التجريبية وأعلام الميزات المنتهية والتغييرات الضخمة |
| بوابات التقنية | `scripts/stack-gates.sh` و`scripts/stacks/<engine>.sh` | تكتشف التقنيات وتشغّل التثبيت والتنسيق وفحص الكود والأنواع والاختبارات والبناء والتدقيق لكل منها |
| الإثبات | `scripts/local-proof.sh` | يشغّل كل شيء ويطبع كتلة لطلب الدمج |
| التكامل المستمر (CI) | `templates/project-gates.yml` و`templates/stacks/*/ci.yml` | تستدعي السكربتات نفسها على GitHub Actions |
| الإعداد | `scripts/install.sh` و`scripts/doctor.sh` | أمر واحد للتبنّي وآخر للفحص |
| المهارة | `SKILL.md` و`references/` | تخبر مساعد الذكاء الاصطناعي كيف يتبنّى ويلتزم |

## الحلقة

<div dir="ltr">

```text
roadmap -> phase -> task (about one pull request, about 400 lines)
        -> gates (CI, or local-proof.sh with the output pasted in the pull request)
        -> human review -> human merge -> phase gate at the end of each phase
```

</div>

## قرارات التصميم

**سكربتات وليست خدمة.** البوابة سكربت له رمز خروج، ويعمل محليًا أو على مشغّل CI متوافق تتوفر فيه المتطلبات. لا حاجة إلى خادم خاص بالمنتج، لكن الأوامر قد تنزّل أدوات مثبّتة أو تتصل بسجلات الحزم وخدمات التدقيق، وقد تستخدم الشبكة عبر أوامر مشروعك؛ وتعالج خدمة CI المستضافة الشيفرة والسجلات وفق شروط مزوّدها.

**مفردات نتائج موحّدة.** كل بوابة تقنية تنتهي بـ `PASS` أو `FAIL` أو `SKIP` أو `NOT RUN` أو `WARN` أو `N/A`. وتفشل البوابات المطلوبة في `STACK_REQUIRE` عند `SKIP` أو `NOT RUN` أو `WARN`؛ وتبقى `N/A` لما لا وجود له في التقنية (لغة PHP بلا خطوة بناء). وهكذا لا يستطيع غياب أداة أو اختبارات أو نتيجة نصحية أن يبدو كنجاح لبوابة مطلوبة.

**اكتشاف تلقائي مع تجاوز صريح.** تُكتشف التقنيات من ملفات الدلالة (`package.json` و`go.mod` و`Cargo.toml` و`*.csproj` و`composer.json` و`pubspec.yaml` و`pyproject.toml` و`pom.xml` و`Gemfile`...). ويمكنك سرد المشاريع صراحة في `.github/engineering-rules.stacks` واستبدال أمر أي بوابة بـ `STACK_CMD_<GATE>`.

**أدوات مثبّتة ومتحقَّق منها.** الأدوات الثنائية المنزّلة مثل `gitleaks` و`lychee` مثبتة في `.github/tool-pins.env` ويُتحقق من SHA-256 لها قبل التشغيل. أما أدوات npm فإصداراتها الدقيقة محددة في `.github/tool-pins.env` (ويحدّثها Renovate)؛ ويثبّت المساعد ذلك الإصدار الدقيق في كاش المستخدم مفهرسًا بالإصدار وruntime، مع تعطيل سكربتات دورة حياة npm وتسلسل عمليات التثبيت المتزامنة. ومتطلب Node.js حدّ أدنى لا سقف: 22 أو أحدث لـ markdownlint-cli2، و24.22.3 أو أحدث لـ Renovate، ويُبنى محرك RE2 صراحةً لتجنب تراجع التحقق النمطي. وإجراءات GitHub Actions في القوالب مثبتة على commit SHA.

**الأسرار تُغيَّر ولا تُتجاهل.** فحص الأسرار يقرأ كل تاريخ Git، ويخفي قيم مخرجاته، ويرفض ملف `.gitleaksignore`.

## التحقق من ملفات الإصدار

ينشئ سير إصدار GitHub إثباتًا لكل أرشيف ZIP ولملف `SHA256SUMS` قبل النشر. نزّل الملفات الثلاثة
من صفحة الإصدار إلى مجلد واحد، ثم تحقّق من الإثبات باستخدام إصدار حديث من GitHub CLI:

<div dir="ltr">

```bash
gh attestation verify engineering-rules-X.Y.Z.zip --repo mohamad-tn/engineering-rules
gh attestation verify engineering-rules-ar-X.Y.Z.zip --repo mohamad-tn/engineering-rules
gh attestation verify SHA256SUMS --repo mohamad-tn/engineering-rules
```

</div>

استبدل `X.Y.Z` برقم الإصدار. وافحص سلامة الأرشيفين أيضًا:

<div dir="ltr">

```bash
sha256sum -c SHA256SUMS
shasum -a 256 -c SHA256SUMS
```

</div>

يربط الإثبات الملفات بمعلومات البناء الصادرة من GitHub Actions وبالمستودع المحدد. لكنه، حتى مع
تطابق البصمات، لا يثبت أن المصدر آمن أو صحيح أو خالٍ من الثغرات؛ راجع commit المصدر وملاحظات الإصدار.

**الاستثناءات ظاهرة.** `no-docs-needed` و`pr-size-reason` وسمان مع سبب مكتوب في الطلب؛ والمراجع يقبل أو يرفض.

**حالة صادقة.** القواعد: «مفروضة» أو «مُنجزة» أو «مراجَعة» أو «تشغيلية» أو «مخططة». والمخططة لا تُقرأ أبدًا كأنها مفروضة.

## ما الذي يشغّل كودك

بوابات التقنية تشغّل أوامر **مشروعك نفسه** (`npm test` و`go test` و`cargo build`...). تعامل مع طلب دمج من نسخة (fork) غير موثوقة كما تتعامل مع أي كود غير موثوق في الـ CI: الـ workflows المرفقة تستخدم `pull_request` (وليس `pull_request_target`)، وصلاحيات قراءة فقط، و`persist-credentials: false`.

## استمرارية التسليم

عندما يتعذر الـ CI المستضاف هناك أربعة مستويات: مستضاف، و`runner` ذاتي الاستضافة، وإعادة تشغيل ملفات الـ workflow محليًا بأداة `act` (عبر `ci-local.sh run --trust-repo` للمستودعات الموثوقة وفي بيئة معزولة)، وبدون اتصال إطلاقًا. البوابات والمراجعة لا تُخفَّف أبدًا، والمساعدون لا يدمجون أبدًا. التفاصيل: [`continuity.md`](../../skills/engineering-rules-ar/references/continuity.md).

</div>
