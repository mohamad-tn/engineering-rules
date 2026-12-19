#!/usr/bin/env python3
"""Builds the static GitHub Pages site (English and Arabic) into site/.
    python3 tools/build-site.py           write the files
    python3 tools/build-site.py --check   exit 1 if the committed site is out of date
One self-contained HTML page per language: no external fonts, scripts or trackers.
Includes language-specific metadata, Open Graph / Twitter tags, hreflang, canonical URLs,
a sitemap and truthful JSON-LD (SoftwareSourceCode and visible FAQPage content).
Placeholders mohamad-tn and engineering-rules are filled by tools/publish-prep.sh.
"""
import html, json, pathlib, shutil, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SITE = ROOT / "site"
_cfg = {}
_cfg_path = ROOT / "tools" / "publish.json"
if _cfg_path.exists():
    _cfg = json.loads(_cfg_path.read_text(encoding="utf-8"))
OWNER = _cfg.get("owner", "mohamad-tn")
REPO_NAME = _cfg.get("repo", "engineering-rules")
AUTHOR = _cfg.get("author", "")
BASE = f"https://{OWNER}.github.io/{REPO_NAME}"
REPO = f"https://github.com/{OWNER}/{REPO_NAME}"

STACKS = ["Node.js", "Next.js", "React", "React Native", "Vue", "Angular", "Svelte", "NestJS", ".NET", "Laravel", "Symfony", "Flutter",
          "Python", "Django", "FastAPI", "Java", "Spring Boot", "Go", "Rust", "Ruby", "Rails", "Swift", "C / C++", "Terraform", "Docker"]

T = {
 "en": dict(
  lang="en", dir="ltr", path="/", other="/ar/", other_label="العربية",
  skip="Skip to main content", nav_label="Language and site navigation",
  title="Engineering rules for AI coding agents and CI | engineering-rules",
  desc="Open-source engineering guardrails for AI coding agents and human teams: secret scanning, pull-request checks, documentation rules and stack-specific test/build workflows. Run locally or in CI.",
  h1="Practical engineering guardrails for AI-assisted and human-written code.",
  lead="Add a compact AGENTS.md and reusable checks to an existing Git repository. Run them locally or wire the same scripts into CI; results depend on the selected profile, stack, repository configuration and installed tools.",
  cta="View the source on GitHub", cta2="Read the adoption guide", install_label="Quick start for an existing Git repository",
  skill_install_h="Or install as an Agent Skill",
  skill_install_p="Install directly with npx skills add (or use the pinned CLI version and commit SHA below for reproducible setups):",
  skill_install_code="""# Quick install (English or Arabic skill)
npx skills add mohamad-tn/engineering-rules --skill engineering-rules
npx skills add mohamad-tn/engineering-rules --skill engineering-rules-ar

# Recommended: exact skills CLI version and full source commit SHA
npx --yes skills@1.11.0 add mohamad-tn/engineering-rules@2c6e4e2442b23f53651fd379953fb4cfb331149b --skill engineering-rules --yes""",
  preview_note="Preview the automatic stack/profile choice and planned files (writes nothing):", apply_note="After reviewing the plan, apply it:",
  problem_h="The problem", problem_p="Writing code has never been faster. Reviewing it has not. These failures slip through:",
  problems=[("Committed secrets", "A .env file or key in git history turns rotation into an incident."),
            ("Configuration in code", "Currency, time zones and hosts typed into code need a release for every new market."),
            ("Giant pull requests", "1,300 changed lines are not reviewed; bugs ride along."),
            ("Docs that lie", "Code changes, documentation and changelog do not."),
            ("Unreproducible builds", "No lockfile, beta dependencies, builds that differ between machines."),
            ("Green that means nothing", "Skipped tests and gates that quietly did not run.")],
  how_h="How it works", how=[("Install", "Detects your stack, offers solo/startup/enterprise presets or --profile auto, previews file operations, and writes only with --yes.", "bash engineering-rules/skills/engineering-rules/scripts/install.sh --target ./my-project --profile auto"),
            ("Work in small tasks", "About one pull request per task, around 400 changed lines.", None),
            ("Prove it", "Runs configured checks and prints a proof block with a top-level compliance score; missing or skipped checks are non-passing. An optional local SVG README badge needs no service.", "bash .github/scripts/local-proof.sh"),
            ("A human merges", "Assistants never merge. A gate that did not run is never a pass.", None)],
  quick_h="Start in 60 seconds", quick_p="From a parent directory, with ./my-project already checked out as a Git repository. First use can take longer if pinned tools need to be downloaded.",
  quick_code="""git clone https://github.com/mohamad-tn/engineering-rules.git
bash engineering-rules/skills/engineering-rules/scripts/install.sh \\
  --target ./my-project --profile standard --dry-run
bash engineering-rules/skills/engineering-rules/scripts/install.sh \\
  --target ./my-project --profile standard --yes
cd my-project
bash .github/scripts/doctor.sh
# Review and commit the adoption, then run:
bash .github/scripts/local-proof.sh""",
  why_h="Why not just ask an AI to review?", why_p="An AI assistant can explain code and spot context-specific risks, but its review may vary and can miss defects. Configured gates apply deterministic checks on each run. A required CI check fails if it fails or cannot run; branch protection must require that status to block merges. Network-dependent commands can still vary.",
  why_cards=[("Repeatable checks", "The same configured scripts run locally and in CI. Results are repeatable for the same inputs and tool versions, though external services and project commands can vary."),
             ("Local secret scan", "In local mode, the built-in secret scan runs on your machine; engineering-rules has no service that receives the scanned source or secrets. Project commands and optional tools can still make network requests."),
             ("A baseline, not a verdict", "A passing run does not prove the software correct or secure. Human review and application-specific testing still matter.")],
  use_h="Use it with or without an AI agent",
  use_cards=[("Without an agent", "Run the setup doctor, review its report, then run the proof after committing the adoption.", "bash .github/scripts/doctor.sh\\nbash .github/scripts/local-proof.sh"),
             ("With an agent", "Ask it to read AGENTS.md, make a scoped change, run the gates, and report every NOT RUN result.", "Read AGENTS.md. Fix issue 42. Run local-proof and report the commit and every gate result. Do not treat a skipped check as a pass.")],
  profiles_h="Choose a profile",
  profiles=[("lite", "Solo work, prototypes, small internal tools. Requires dependency and test gates; uses a smaller documentation and stack-gate set."),
            ("standard", "The default for teams and most applications. Requires dependency, test, and build gates with standard documentation and audit settings."),
            ("strict", "Public libraries and security-sensitive or regulated projects. Requires strict stack checks, lints all Markdown, and uses tighter change-size and audit thresholds.")],
  badges_h="Project links and badges",
  badges=[("CI workflow", REPO + "/actions/workflows/ci.yml"), ("MIT license", REPO + "/blob/main/LICENSE"),
          ("Supported stacks", REPO + "/blob/main/skills/engineering-rules/references/stacks/README.md"),
          ("Run locally", REPO + "/blob/main/docs/ci-providers.md"), ("Contribute", REPO + "/blob/main/CONTRIBUTING.md")],
  badge_note="These are project links, not a live status claim. Open the CI workflow for its current result; none of these badges describes an adopting repository.",
  limits_h="Honest limitations",
  limits=["Gates cover configured rules and supported stacks only; they do not replace code review or a complete security program.",
          "Many stack checks depend on project commands and tools installed by the adopting team. Required checks that cannot run stay NOT RUN, SKIP, or WARN.",
          "Flutter and Java CI jobs in this repository are experimental. The scripts use Bash and Node; on Windows use WSL or Git Bash.",
          "Hosted CI processes source and logs under its provider's terms. Commands may contact package registries, audit services, or other network endpoints."],
  demo_h="See it work", demo_p="The same feature, first as a fast pull request, then done to the rules. This is the real output of the included demo.",
  before_alt="Five gates fail on the first version", after_alt="All gates pass after the rewrite",
  stacks_h="Supported stack adapters", stacks_p="Available checks vary by stack, project scripts, configuration and installed tools. Skipped, unavailable and not-applicable gates remain distinct; see the support matrix before adoption.",
  agents_h="Built for AI-assisted development", agents_p="The repository provides AGENTS.md and bridge files for Claude Code, Cursor, Codex, GitHub Copilot, Gemini and Windsurf. Agent behavior still depends on each tool and its configuration.",
  companion_h="Optional companion", companion_lead="is an independent repository-mapping tool. It is optional and not installed by or required by engineering-rules.",
  companion_note="Install its Agent Skill from the v1.8.0 release commit:",
  companion_install="npx --yes skills@1.11.0 add mohamad-tn/code-atlas@f45583c80f36aea57430122181ae9c72faf8b116 --skill code-atlas --yes",
  faq_h="Questions",
  faq=[("What is engineering-rules?", "An open-source Agent Skill, installer and set of reusable engineering checks. Core checks can be added to an existing Git repository; stack automation is provided for listed engines and varies by project configuration."),
       ("Do I need paid CI?", "You can run the scripts locally without a paid CI service. For team enforcement, configure your CI provider and branch protections; local output is a report, not a server-enforced status."),
       ("Does it work with AI coding assistants?", "Yes. Claude Code, Cursor, Codex, Copilot, Gemini and Windsurf read AGENTS.md or its bridge files. An agent can adopt it with one command and read machine-readable results with --json."),
       ("Which languages and frameworks are supported?", "Node.js, Next.js, React, React Native and Expo, Vue, Angular, Svelte, NestJS, .NET, Laravel and PHP, Flutter, Python and Django, Java and Spring, Go, Rust, Ruby and Rails, Swift, C and C++ with CMake, Terraform and OpenTofu, and Docker."),
       ("Which preset should I choose?", "The installer presets are audience-oriented aliases: solo maps to lite, startup to standard, and enterprise to strict. The existing --profile option remains available; use one selector, not both. Presets are starting points, not compliance certifications, and an existing .github/engineering-rules.env is kept unless you pass --force."),
       ("Can I adopt it in an existing repository?", "Yes. Start with the lite profile and review each finding. Scanning only from an adoption commit narrows historical coverage and should be used only after exposed credentials are rotated and the exception is documented. Disabled gates leave the required list and are not enforced."),
       ("How is the local compliance score calculated?", "It is the share of PASS results among configured top-level outcomes; FAIL, NOT RUN, SKIPPED and unknown outcomes count as non-passing, while N/A is excluded. An optional static SVG badge is generated locally, with no external badge service."),
       ("Is there an Arabic edition?", "Yes. A full Arabic edition of the skill, the README and the guides ships in the same repository.")],
  foot="MIT licensed. Created and maintained by Mohamad Tonbary. Plain bash and Node; no hosted service or tracking.",
  resources_h="Explore the documentation",
  resources=[("Adoption guide", "docs/adoption-guide.md"), ("Roadmap", "ROADMAP.md"), ("Project types and profiles", "docs/project-types.md"), ("Rule examples", "skills/engineering-rules/references/rule-examples.md"), ("Supported stacks", "skills/engineering-rules/references/stacks/README.md"), ("CI provider examples", "docs/ci-providers.md"), ("GitHub Action", "docs/github-action.md"), ("Code Atlas boundaries", "skills/engineering-rules/references/code-atlas-boundaries.md"), ("Security policy", "SECURITY.md"), ("Accessibility statement", "ACCESSIBILITY.md")],
 ),
 "ar": dict(
  lang="ar", dir="rtl", path="/ar/", other="/", other_label="English",
  skip="تخطّ إلى المحتوى الرئيسي", nav_label="التنقل بين اللغة والموقع",
  title="قواعد هندسية لوكلاء البرمجة وCI | engineering-rules",
  desc="حواجز هندسية مفتوحة المصدر لوكلاء البرمجة وفرق التطوير: فحص الأسرار، وضوابط طلبات الدمج، والوثائق، وفحوص الاختبار والبناء بحسب التقنية. شغّلها محليًا أو اربطها بـ CI.",
  h1="حواجز هندسية عملية للكود المدعوم بالذكاء الاصطناعي والكود البشري.",
  lead="أضف ملف AGENTS.md مختصرًا وفحوصًا قابلة لإعادة الاستخدام إلى مستودع Git قائم. شغّلها محليًا أو اربط السكربتات نفسها بـ CI؛ وتعتمد النتائج على النمط والتقنية وإعدادات المستودع والأدوات المثبّتة.",
  cta="استعرض المصدر على GitHub", cta2="اقرأ دليل التبنّي", install_label="بدء سريع لمستودع Git قائم",
  skill_install_h="أو ثبّتها كمهارة وكيل (Agent Skill)",
  skill_install_p="ثبّت المهارة مباشرة عبر npx skills add (أو استخدم الأمر المثبّت بإصدار الأداة وبصمة الـ commit الكاملة للتثبيتات القابلة للتكرار):",
  skill_install_code="""# Quick install (Arabic or English skill)
npx skills add mohamad-tn/engineering-rules --skill engineering-rules-ar
npx skills add mohamad-tn/engineering-rules --skill engineering-rules

# Recommended: exact skills CLI version and full source commit SHA
npx --yes skills@1.11.0 add mohamad-tn/engineering-rules@2c6e4e2442b23f53651fd379953fb4cfb331149b --skill engineering-rules-ar --yes""",
  preview_note="اعرض معاينة لاختيار التقنية والنمط والملفات دون كتابة:", apply_note="بعد مراجعة الخطة، طبّقها:",
  problem_h="المشكلة", problem_p="كتابة الكود لم تكن يومًا أسرع، لكن مراجعته لم تتسارع. وهذه الأخطاء تمر:",
  problems=[("أسرار مرفوعة", "ملف .env أو مفتاح في تاريخ Git يحوّل تغيير المفتاح إلى حادثة."),
            ("إعدادات داخل الكود", "العملة والمناطق الزمنية والمضيفات المكتوبة في الكود تحتاج إصدارًا لكل سوق جديد."),
            ("طلبات دمج ضخمة", "1300 سطر معدّل لا يراجعها أحد جيدًا، فتمر الأخطاء معها."),
            ("وثائق كاذبة", "يتغير الكود ولا تتغير الوثائق ولا سجل التغييرات."),
            ("بناء لا يمكن إعادة إنتاجه", "لا ملف قفل، واعتمادات تجريبية، وبنيات تختلف بين الأجهزة."),
            ("أخضر بلا معنى", "اختبارات متخطاة وبوابات لم تعمل بصمت.")],
  how_h="كيف يعمل", how=[("ثبّت", "يكتشف التقنية ويوفر إعدادات solo وstartup وenterprise أو --profile auto، ويعرض المعاينة قبل الكتابة مع --yes.", "bash engineering-rules/skills/engineering-rules-ar/scripts/install.sh --target ./my-project --profile auto"),
            ("اعمل بمهام صغيرة", "طلب دمج واحد تقريبًا لكل مهمة، بحدود 400 سطر معدّل.", None),
            ("أثبت", "يشغّل الفحوص المهيأة ويطبع كتلة نتائج مع درجة للبوابات العليا؛ وتُعدّ الفحوص التي لم تعمل أو جرى تخطيها غير ناجحة. ويمكن إنشاء شارة SVG محلية لـ README بلا خدمة.", "bash .github/scripts/local-proof.sh"),
            ("الإنسان يدمج", "المساعدون لا يدمجون أبدًا. والبوابة التي لم تعمل ليست نجاحًا.", None)],
  quick_h="بدء سريع خلال 60 ثانية", quick_p="من مجلد أعلى، مع وجود ./my-project كمستودع Git قائم. قد يستغرق التشغيل الأول وقتًا أطول إذا احتاج إلى تنزيل أدوات مثبّتة.",
  quick_code="""git clone https://github.com/mohamad-tn/engineering-rules.git
bash engineering-rules/skills/engineering-rules-ar/scripts/install.sh \\
  --target ./my-project --profile standard --dry-run
bash engineering-rules/skills/engineering-rules-ar/scripts/install.sh \\
  --target ./my-project --profile standard --yes
cd my-project
bash .github/scripts/doctor.sh
# راجع ملفات التبنّي واحفظها في commit، ثم شغّل:
bash .github/scripts/local-proof.sh""",
  why_h="لماذا لا أطلب من الذكاء الاصطناعي المراجعة فقط؟", why_p="يمكن للمساعد شرح الكود واكتشاف مخاطر مرتبطة بسياقه، لكن مراجعته قد تختلف وقد تفوته علة. تطبّق البوابات فحوصًا حتمية في كل تشغيل. تفشل بوابة CI المطلوبة عند فشلها أو تعذر تشغيلها؛ ويجب أن تشترط حماية الفرع هذه الحالة لمنع الدمج. وقد تختلف الأوامر المعتمدة على الشبكة.",
  why_cards=[("فحوص قابلة للتكرار", "تعمل السكربتات المهيأة نفسها محليًا وفي CI. تتكرر النتائج مع المدخلات وإصدارات الأدوات نفسها، مع احتمال اختلاف الخدمات الخارجية وأوامر المشروع."),
             ("فحص أسرار محلي", "في التشغيل المحلي يجري فحص الأسرار المضمّن على جهازك؛ ولا توجد خدمة لـ engineering-rules تستقبل الشيفرة المفحوصة أو الأسرار. وقد تستخدم أوامر المشروع والأدوات الاختيارية الشبكة."),
             ("خط أساس لا حكم نهائي", "لا تثبت نتيجة ناجحة صحة البرنامج أو أمانه. تظل المراجعة البشرية والاختبارات الخاصة بالتطبيق مهمة.")],
  use_h="استخدمه مع وكيل ذكاء اصطناعي أو بدونه",
  use_cards=[("بدون وكيل", "شغّل فاحص الإعدادات، وراجع تقريره، ثم شغّل الإثبات بعد حفظ التبنّي.", "bash .github/scripts/doctor.sh\\nbash .github/scripts/local-proof.sh"),
             ("مع وكيل", "اطلب منه قراءة AGENTS.md وتنفيذ تغيير محدد وتشغيل البوابات والإبلاغ عن كل نتيجة NOT RUN.", "اقرأ AGENTS.md. أصلح المسألة 42. شغّل الإثبات المحلي واذكر الـ commit ونتيجة كل بوابة. لا تعتبر الفحص المتخطى نجاحًا.")],
  profiles_h="اختر نمطًا",
  profiles=[("lite", "للعمل الفردي والنماذج الأولية والأدوات الداخلية الصغيرة. يطلب بوابتي الاعتمادات والاختبارات ويستخدم مجموعة أصغر من الوثائق وبوابات التقنية."),
            ("standard", "الخيار الافتراضي للفرق ومعظم التطبيقات. يطلب بوابات الاعتمادات والاختبارات والبناء مع إعدادات الوثائق والتدقيق القياسية."),
            ("strict", "للمكتبات العامة والمشاريع الحساسة أمنيًا أو المنظمة. يطلب فحوص التقنية الصارمة ويفحص كل Markdown ويستخدم حدودًا أشد لحجم التغيير والتدقيق.")],
  badges_h="روابط وشارات المشروع",
  badges=[("سير CI", REPO + "/actions/workflows/ci.yml"), ("رخصة MIT", REPO + "/blob/main/LICENSE"),
          ("التقنيات المدعومة", REPO + "/blob/main/skills/engineering-rules-ar/references/stacks/README.md"),
          ("التشغيل محليًا", REPO + "/blob/main/docs/ar/ci-providers.md"), ("المساهمة", REPO + "/blob/main/CONTRIBUTING.md")],
  badge_note="هذه روابط تعريفية وليست ادعاءً بحالة حية. افتح سير CI لمعرفة نتيجته الحالية؛ ولا تصف هذه الشارات مستودعًا آخر يتبنّى القواعد.",
  limits_h="حدود موضحة بصدق",
  limits=["تغطي البوابات القواعد المهيأة والتقنيات المدعومة فقط؛ ولا تستبدل مراجعة الكود أو برنامج أمان كاملًا.",
          "تعتمد فحوص تقنية كثيرة على أوامر المشروع والأدوات التي يثبتها الفريق. وتبقى الفحوص المطلوبة التي لا تعمل بحالة NOT RUN أو SKIP أو WARN.",
          "وظائف CI الخاصة بـ Flutter وJava في هذا المستودع تجريبية. تستخدم السكربتات Bash وNode؛ وعلى Windows استخدم WSL أو Git Bash.",
          "يعالج CI المستضاف الشيفرة والسجلات وفق شروط مزوّده. وقد تتصل الأوامر بسجلات الحزم أو خدمات التدقيق أو وجهات أخرى على الشبكة."],
  demo_h="شاهده يعمل", demo_p="الميزة نفسها، أولًا كطلب دمج سريع، ثم مكتوبة وفق القواعد. هذه المخرجات الحقيقية للعرض المرفق.",
  before_alt="خمس بوابات تفشل في النسخة الأولى", after_alt="كل البوابات تنجح بعد إعادة الكتابة",
  stacks_h="محركات التقنيات المدعومة", stacks_p="تختلف الفحوص المتاحة حسب التقنية وسكربتات المشروع وإعداداته والأدوات المثبّتة. تظل حالات التخطي وعدم التوفر وعدم الانطباق متميزة؛ راجع مصفوفة الدعم قبل التبنّي.",
  agents_h="مصمم للتطوير بمساعدة الذكاء الاصطناعي", agents_p="يوفر المستودع ملف AGENTS.md وملفات ربط لـ Claude Code وCursor وCodex وGitHub Copilot وGemini وWindsurf. ويظل سلوك الوكيل معتمدًا على الأداة وإعداداتها.",
  companion_h="أداة مرافقة اختيارية", companion_lead="أداة مستقلة لرسم خريطة المستودع. وهي اختيارية، ولا يثبتها engineering-rules ولا يعتمد عليها.",
  companion_note="لتثبيت مهارة الوكيل من commit إصدار v1.8.0:",
  companion_install="npx --yes skills@1.11.0 add mohamad-tn/code-atlas@f45583c80f36aea57430122181ae9c72faf8b116 --skill code-atlas --yes",
  faq_h="أسئلة",
  faq=[("ما هو engineering-rules؟", "مهارة وكيل ومثبّت ومجموعة فحوص هندسية مفتوحة المصدر. يمكن إضافة الفحوص الأساسية إلى مستودع Git قائم؛ أما أتمتة التقنيات فتتوفر للمحركات المدرجة وتختلف حسب إعداد المشروع."),
       ("هل أحتاج CI مدفوعًا؟", "يمكنك تشغيل السكربتات محليًا دون خدمة CI مدفوعة. وللإنفاذ على مستوى الفريق، أعدّ CI وحماية الفروع؛ فالنتيجة المحلية تقرير وليست حالة يفرضها الخادم."),
       ("هل يعمل مع مساعدي البرمجة بالذكاء الاصطناعي؟", "نعم. Claude Code وCursor وCodex وCopilot وGemini وWindsurf تقرأ AGENTS.md أو ملفات الربط. ويستطيع الوكيل تبنّيه بأمر واحد وقراءة النتائج الآلية بالخيار --json."),
       ("ما اللغات والأطر المدعومة؟", "Node.js وNext.js وReact وReact Native وExpo وVue وAngular وSvelte وNestJS و.NET وLaravel وPHP وFlutter وPython وDjango وJava وSpring وGo وRust وRuby وRails وSwift وC وC++ مع CMake وTerraform وOpenTofu وDocker."),
       ("أي إعداد مسبق أختار؟", "إعدادات المثبّت أسماء موجهة لحجم الفريق: solo يقابل lite وstartup يقابل standard وenterprise يقابل strict. يبقى الخيار --profile متاحًا؛ استخدم أحد الخيارين دون الجمع بينهما. وهذه الإعدادات نقاط بداية وليست شهادات امتثال، كما يُحفظ ملف .github/engineering-rules.env الموجود ما لم تمرر --force."),
       ("هل أستطيع تبنّيه في مستودع قائم؟", "نعم. ابدأ بالنمط lite وراجع كل نتيجة. حصر فحص الأسرار من commit التبنّي يقلّص تغطية التاريخ، ولا يُستخدم إلا بعد تدوير الأسرار المكشوفة وتوثيق الاستثناء. البوابة المعطّلة تخرج من قائمة المطلوب ولا تكون مفروضة."),
       ("كيف تُحسب درجة الامتثال المحلية؟", "هي نسبة نتائج PASS من نتائج البوابات العليا المهيأة؛ وتُعدّ FAIL وNOT RUN وSKIPPED والحالات غير المعروفة غير ناجحة، بينما تُستثنى N/A. ويمكن إنشاء شارة SVG ثابتة محليًا بلا خدمة شارات خارجية."),
       ("هل توجد نسخة عربية؟", "نعم. نسخة عربية كاملة من المهارة وملف README والأدلة في المستودع نفسه.")],
  foot="رخصة MIT. أنشأه ويديره Mohamad Tonbary. سكربتات bash وNode، بلا خدمة مستضافة أو تتبّع.",
  resources_h="استكشف الوثائق",
  resources=[("دليل التبنّي", "docs/ar/adoption-guide.md"), ("خارطة الطريق", "ROADMAP.ar.md"), ("أنواع المشاريع والأنماط", "docs/ar/project-types.md"), ("أمثلة القواعد", "skills/engineering-rules-ar/references/rule-examples.md"), ("التقنيات المدعومة", "skills/engineering-rules-ar/references/stacks/README.md"), ("أمثلة مزوّدي CI", "docs/ar/ci-providers.md"), ("إجراء GitHub", "docs/ar/github-action.md"), ("حدود المعمارية عبر Code Atlas", "skills/engineering-rules-ar/references/code-atlas-boundaries.md"), ("سياسة الأمان", "SECURITY.md"), ("إمكانية الوصول", "ACCESSIBILITY.ar.md")],
 ),
}

CSS = """
:root{--bg:#ffffff;--fg:#1f2328;--muted:#59636e;--card:#f6f8fa;--line:#d1d9e0;--accent:#1a7f37;--accent2:#0969da}
@media (prefers-color-scheme:dark){:root{--bg:#0d1117;--fg:#e6edf3;--muted:#9198a1;--card:#161b22;--line:#30363d;--accent:#238636;--accent2:#79c0ff}}
*{box-sizing:border-box}html{scroll-behavior:smooth}
@media (prefers-reduced-motion:reduce){html{scroll-behavior:auto}}
:focus-visible{outline:3px solid var(--accent2);outline-offset:2px}
.skip-link{position:absolute;top:0;inset-inline-start:20px;z-index:10;transform:translateY(-150%);padding:10px 14px;background:var(--bg);border:2px solid var(--accent2);border-radius:8px;color:var(--fg)}
.skip-link:focus-visible{transform:translateY(0)}
body{margin:0;background:var(--bg);color:var(--fg);font:16px/1.6 -apple-system,Segoe UI,Helvetica,Arial,"Noto Naskh Arabic","Noto Sans Arabic",sans-serif}
a{color:var(--accent2)}main,header,footer{max-width:1040px;margin:0 auto;padding:0 20px}
nav{display:flex;justify-content:space-between;align-items:center;padding:16px 0;font-weight:600}
h1{font-size:clamp(28px,5vw,48px);line-height:1.15;margin:32px 0 12px}
h2{font-size:28px;margin:56px 0 12px}
.lead{font-size:20px;color:var(--muted);max-width:760px}
.btn{display:inline-block;padding:10px 18px;border-radius:8px;font-weight:600;text-decoration:none;margin:8px 8px 8px 0;border:1px solid var(--line)}
[dir=rtl] .btn{margin:8px 0 8px 8px}.btn.primary{background:var(--accent);color:#fff;border-color:var(--accent)}
pre{background:var(--card);border:1px solid var(--line);border-radius:8px;padding:14px;overflow:auto;direction:ltr;text-align:left}
code{font-family:ui-monospace,SFMono-Regular,Menlo,Consolas,monospace;font-size:14px}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(260px,1fr));gap:14px}
.card{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:16px}
.card h3{margin:0 0 6px;font-size:17px}.n{display:inline-block;width:26px;height:26px;line-height:26px;text-align:center;border-radius:50%;background:var(--accent);color:#fff;font-size:14px;margin-inline-end:8px}
.card pre{margin:10px 0 0;font-size:12px}.card p{margin:0;color:var(--muted)}
.chips{display:flex;flex-wrap:wrap;gap:8px;padding:0;list-style:none}
.chips li{background:var(--card);border:1px solid var(--line);border-radius:999px;padding:4px 14px;font-size:14px}
.badges{display:flex;flex-wrap:wrap;gap:8px;margin:18px 0}.badge{display:inline-block;padding:4px 12px;border:1px solid var(--line);border-radius:999px;background:var(--card);font-size:14px;text-decoration:none}
.badge:focus-visible,a:focus-visible,summary:focus-visible{outline:3px solid var(--accent2);outline-offset:2px}
img{max-width:100%;height:auto;border-radius:10px;display:block;margin:12px 0}
details{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:12px 16px;margin:10px 0}
summary{cursor:pointer;font-weight:600}footer{padding:40px 20px;color:var(--muted)}
"""


def isolate_latin(doc):
    """In Arabic pages wrap every Latin run in <bdi> so file names such as .env or
    AGENTS.md keep their direction inside right-to-left sentences. Text nodes only:
    <title>, <style>, <script> and attributes are left alone."""
    import re
    parts = re.split(r"(<title>.*?</title>|<style>.*?</style>|<script.*?</script>)", doc, flags=re.S)
    def fix(m):
        text = re.sub(r"([A-Za-z0-9][A-Za-z0-9_./:\-]*|\.[A-Za-z][A-Za-z0-9_.\-]*)", r'<bdi dir="ltr">\1</bdi>', m.group(1))
        return ">" + text + "<"
    return "".join(x if x.startswith(("<title>", "<style>", "<script")) else re.sub(r">([^<>]+)<", fix, x) for x in parts)


def page(lang):
    t = T[lang]
    url = BASE + t["path"]
    other = BASE + t["other"]
    faq_ld = {"@type": "FAQPage", "mainEntity": [{"@type": "Question", "name": q, "acceptedAnswer": {"@type": "Answer", "text": a}} for q, a in t["faq"]]}
    sw_ld = {"@type": "SoftwareSourceCode", "@id": REPO + "#software", "name": "engineering-rules", "description": t["desc"], "codeRepository": REPO, "license": "https://opensource.org/licenses/MIT",
             "programmingLanguage": ["Shell", "JavaScript"], "url": url, "inLanguage": lang,
             "keywords": ["engineering rules", "AI coding agents", "pull request checks", "CI quality gates", "secret scanning"]}
    if AUTHOR:
        sw_ld["author"] = {"@type": "Person", "name": AUTHOR, "url": f"https://github.com/{OWNER}"}
    ld = json.dumps({"@context": "https://schema.org", "@graph": [sw_ld, faq_ld]}, ensure_ascii=False)
    e = html.escape
    problems = "".join(f'<div class="card"><h3>{e(a)}</h3><p>{e(b)}</p></div>' for a, b in t["problems"])
    how = "".join(
        f'<div class="card"><h3><span class="n">{i}</span>{e(a)}</h3><p>{e(b)}</p>'
        + (f'<pre><code>{e(c)}</code></pre>' if c else "") + "</div>"
        for i, (a, b, c) in enumerate(t["how"], 1))
    stacks = "".join(f"<li>{e(s)}</li>" for s in STACKS)
    badges = "".join(f'<a class="badge" href="{e(url)}">{e(label)}</a>' for label, url in t["badges"])
    why_cards = "".join(f'<div class="card"><h3>{e(title)}</h3><p>{e(text)}</p></div>' for title, text in t["why_cards"])
    use_cards = "".join(f'<div class="card"><h3>{e(title)}</h3><p>{e(text)}</p><pre><code>{e(code)}</code></pre></div>' for title, text, code in t["use_cards"])
    profiles = "".join(f'<div class="card"><h3><code>{e(name)}</code></h3><p>{e(text)}</p></div>' for name, text in t["profiles"])
    limits = "".join(f"<li>{e(text)}</li>" for text in t["limits"])
    faq = "".join(f"<details><summary>{e(q)}</summary><p>{e(a)}</p></details>" for q, a in t["faq"])
    resources = "".join(f'<li><a href="{REPO}/blob/main/{e(path)}">{e(label)}</a></li>' for label, path in t["resources"])
    asset = "../assets/" if lang == "ar" else "assets/"
    install_base = "bash engineering-rules/skills/engineering-rules" + ("-ar" if lang == "ar" else "") + "/scripts/install.sh --target ./my-project --profile auto"
    install = install_base
    doc = f"""<!doctype html>
<html lang="{t['lang']}" dir="{t['dir']}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{e(t['title'])}</title>
<meta name="description" content="{e(t['desc'])}">
<link rel="canonical" href="{url}">
<link rel="alternate" hreflang="en" href="{BASE}/">
<link rel="alternate" hreflang="ar" href="{BASE}/ar/">
<link rel="alternate" hreflang="x-default" href="{BASE}/">
<meta property="og:type" content="website">
<meta property="og:site_name" content="engineering-rules">
<meta property="og:locale" content="{'ar_AR' if lang == 'ar' else 'en_US'}">
<meta property="og:locale:alternate" content="{'en_US' if lang == 'ar' else 'ar_AR'}">
<meta property="og:title" content="{e(t['title'])}">
<meta property="og:description" content="{e(t['desc'])}">
<meta property="og:url" content="{url}">
<meta property="og:image" content="{BASE}/assets/social-preview.png">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="{e(t['title'])}">
<meta name="twitter:description" content="{e(t['desc'])}">
<meta name="twitter:image" content="{BASE}/assets/social-preview.png">
<script type="application/ld+json">{ld}</script>
<style>{CSS}</style>
</head>
<body>
<a class="skip-link" href="#main">{e(t['skip'])}</a>
<header><nav aria-label="{e(t['nav_label'])}"><span>engineering-rules</span><span><a href="{'ar/' if lang == 'en' else '../'}">{e(t['other_label'])}</a> · <a href="{REPO}">GitHub</a></span></nav></header>
<main id="main" tabindex="-1">
<h1>{e(t['h1'])}</h1>
<p class="lead">{e(t['lead'])}</p>
<p><a class="btn primary" href="{REPO}">{e(t['cta'])}</a><a class="btn" href="{REPO}/blob/main/{'README.ar.md' if lang == 'ar' else 'README.md'}">{e(t['cta2'])}</a></p>
<div class="badges" aria-label="{e(t['badges_h'])}">{badges}</div><p>{e(t['badge_note'])}</p>
<h2>{e(t['quick_h'])}</h2><p>{e(t['quick_p'])}</p><pre><code>{e(t['quick_code'])}</code></pre>
<h2>{e(t['install_label'])}</h2>
<pre><code>git clone {REPO}.git engineering-rules
git -C engineering-rules checkout 2c6e4e2442b23f53651fd379953fb4cfb331149b
# Run from a parent directory with an existing Git checkout named my-project.
{e(t['preview_note'])}
{e(install)}
{e(t['apply_note'])}
{e(install_base + ' --yes')}
cd my-project
bash .github/scripts/doctor.sh
# After committing the adoption and fetching the base branch:
bash .github/scripts/local-proof.sh</code></pre>
<h3>{e(t['skill_install_h'])}</h3><p>{e(t['skill_install_p'])}</p><pre><code>{e(t['skill_install_code'])}</code></pre>
<h2>{e(t['problem_h'])}</h2><p>{e(t['problem_p'])}</p><div class="grid">{problems}</div>
<h2>{e(t['how_h'])}</h2><div class="grid">{how}</div>
<h2>{e(t['demo_h'])}</h2><p>{e(t['demo_p'])}</p>
<img src="{asset}demo-before.svg" alt="{e(t['before_alt'])}" width="1000" height="360" loading="lazy">
<img src="{asset}demo-after.svg" alt="{e(t['after_alt'])}" width="1000" height="330" loading="lazy">
<h2>{e(t['stacks_h'])}</h2><p>{e(t['stacks_p'])}</p><ul class="chips">{stacks}</ul>
<h2>{e(t['agents_h'])}</h2><p>{e(t['agents_p'])}</p>
<h2>{e(t['why_h'])}</h2><p>{e(t['why_p'])}</p><div class="grid">{why_cards}</div>
<h2>{e(t['use_h'])}</h2><div class="grid">{use_cards}</div>
<h2>{e(t['profiles_h'])}</h2><div class="grid">{profiles}</div>
<h2>{e(t['limits_h'])}</h2><ul>{limits}</ul>
<h2>{e(t['companion_h'])}</h2><p><a href="https://github.com/mohamad-tn/code-atlas">Code Atlas</a> {e(t['companion_lead'])}</p>
<p>{e(t['companion_note'])}</p><pre><code>{e(t['companion_install'])}</code></pre>
<h2>{e(t['faq_h'])}</h2>{faq}
<h2>{e(t['resources_h'])}</h2><ul>{resources}</ul>
</main>
<footer>{e(t['foot'])} · <a href="https://github.com/{OWNER}">{e(AUTHOR or OWNER)}</a></footer>
</body>
</html>
"""
    return isolate_latin(doc) if lang == "ar" else doc


def build():
    out = {}
    out["index.html"] = page("en")
    out["ar/index.html"] = page("ar")
    out["robots.txt"] = f"User-agent: *\nAllow: /\nSitemap: {BASE}/sitemap.xml\n"
    out["sitemap.xml"] = ('<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
                          f'  <url><loc>{BASE}/</loc></url>\n  <url><loc>{BASE}/ar/</loc></url>\n</urlset>\n')
    return out


def main():
    files = build()
    asset_names = ("banner.svg", "demo-before.svg", "demo-after.svg", "social-preview.png")
    if "--check" in sys.argv:
        bad = [n for n, c in files.items() if not (SITE / n).exists() or (SITE / n).read_text(encoding="utf-8") != c]
        for name in asset_names:
            src, dst = ROOT / "assets" / name, SITE / "assets" / name
            if not dst.exists() or dst.read_bytes() != src.read_bytes():
                bad.append(f"assets/{name}")
        if not (SITE / ".nojekyll").exists():
            bad.append(".nojekyll")
        if bad:
            print("site is out of date:", bad, "- run python3 tools/build-site.py")
            sys.exit(1)
        print("site is current")
        return
    for name, content in files.items():
        p = SITE / name
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(content, encoding="utf-8")
    (SITE / "assets").mkdir(exist_ok=True)
    for a in asset_names:
        shutil.copyfile(ROOT / "assets" / a, SITE / "assets" / a)
    (SITE / ".nojekyll").write_text("", encoding="utf-8")
    print("wrote", len(files), "pages and 4 assets to site/")


if __name__ == "__main__":
    main()
