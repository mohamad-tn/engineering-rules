<!-- rtl -->
<div dir="rtl">

# فحوص حدود المعمارية الاختيارية عبر Code Atlas

لا تثبّت قواعد الهندسة Code Atlas ولا تشترطه. [Code Atlas](https://github.com/mohamad-tn/code-atlas) رفيق مستقل واختياري لفحوص حدود المعمارية. هذا التكامل ليس جزءًا من المثبّت ولا من workflow الافتراضي `project-gates.yml`.

## ما الذي يفرضه الفحص

يقارن Code Atlas حواف الاعتماديات المكتشفة بالقواعد في `code-atlas.boundaries.json` بجذر المستودع أو `.code-atlas/boundaries.json`. يفشل الفحص الصارم إذا غاب الإعداد أو خالفت حافة مكتشفة قاعدةً. أضف ملف الإعداد وراجعه قبل تفعيل workflow. راجع [مرجع الحدود للإصدار v1.8.0](https://github.com/mohamad-tn/code-atlas/blob/v1.8.0/skills/code-atlas/references/boundaries.md) للمخطط والقيود.

## تفعيل workflow

انسخ [`templates/code-atlas-boundaries.yml`](../templates/code-atlas-boundaries.yml) إلى `.github/workflows/code-atlas-boundaries.yml` فقط بعد إضافة إعداد حدود صالح إلى المشروع. يعمل workflow عند طلبات الدمج، ويمكن لمسؤول المستودع جعله فحصًا مطلوبًا. يستخدم `pull_request` لا `pull_request_target`، وينسخ سجل Git كاملًا كي يقارن الإجراء بفرع الأساس.

يبقى workflow مستقلًا عن البوابات القياسية. تثبيت قواعد الهندسة أو تحديثها لا يضيفه ولا يفعّله ولا يشترطه.

## الصلاحيات والآثار الجانبية

يمنح workflow صلاحيتَي `contents: read` و`pull-requests: write`. يحتاج Code Atlas صلاحية الكتابة لإنشاء تعليق الأثر اللاصق أو تحديثه في طلبات الدمج من المستودع نفسه. ويكتب دائمًا ملخصًا للمهمة. تحصل طلبات الدمج من المستودعات المتفرعة على الملخص بلا تعليق. راجع الصلاحية وسلوك التعليقات قبل تفعيل القالب. انظر [بيانات الإجراء الوصفية](https://github.com/mohamad-tn/code-atlas/blob/v1.8.0/action.yml).

## الإصدار والقيود

يثبّت القالب Code Atlas على commit الإصدار v1.8.0: `f45583c80f36aea57430122181ae9c72faf8b116`؛ ولا ينسخ مصدر Code Atlas إلى هذا المستودع. يثبّت الإجراء `actions/setup-python` بمرجع commit، لكنه يطلب Python `3.x`، لذلك قد يتغير الإصدار الفرعي المختار. لا يرصد فحص الحدود إلا حواف الاعتماديات التي يتعرف عليها الماسح؛ ولا يرصد الاستيراد الديناميكي أو حقن الاعتمادات عبر النصوص.

</div>
