<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>{{ $title }} - CarMall</title>
    <link rel="icon" type="image/png" href="{{ asset('images/logo.png') }}">
    <style>
        :root {
            --bg: #0A0E1A;
            --surface: #131826;
            --border: rgba(255, 255, 255, 0.08);
            --accent: #FF6B00;
            --text: #F8FAFC;
            --muted: #94A3B8;
        }
        * { box-sizing: border-box; margin: 0; padding: 0; }
        body {
            font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Tahoma, Arial, sans-serif;
            background: var(--bg);
            color: var(--text);
            line-height: 1.85;
            padding: 24px 16px 64px;
        }
        .container {
            max-width: 860px;
            margin: 0 auto;
        }
        header {
            display: flex;
            flex-direction: column;
            align-items: center;
            text-align: center;
            padding: 28px 20px;
            background: var(--surface);
            border: 1px solid var(--border);
            border-radius: 20px;
            margin-bottom: 24px;
        }
        header img {
            height: 76px;
            width: auto;
            object-fit: contain;
            margin-bottom: 14px;
        }
        header h1 {
            font-size: 1.65rem;
            color: #fff;
            margin-bottom: 6px;
        }
        header p {
            color: var(--muted);
            font-size: 0.92rem;
        }
        nav {
            display: flex;
            flex-wrap: wrap;
            gap: 10px;
            justify-content: center;
            margin-top: 18px;
        }
        nav a {
            text-decoration: none;
            color: var(--text);
            background: rgba(255, 255, 255, 0.04);
            border: 1px solid var(--border);
            padding: 7px 14px;
            border-radius: 10px;
            font-size: 0.88rem;
            transition: all 0.2s;
        }
        nav a.active, nav a:hover {
            border-color: var(--accent);
            color: var(--accent);
        }
        .card {
            background: var(--surface);
            border: 1px solid var(--border);
            border-radius: 18px;
            padding: 26px 24px;
            margin-bottom: 18px;
        }
        h2 {
            color: var(--accent);
            font-size: 1.15rem;
            margin-bottom: 10px;
        }
        p, li {
            color: #CBD5E1;
            font-size: 0.96rem;
            margin-bottom: 8px;
        }
        ul {
            padding-right: 22px;
            margin-bottom: 10px;
        }
        .alert {
            background: rgba(239, 68, 68, 0.1);
            border: 1px solid rgba(239, 68, 68, 0.35);
            border-radius: 12px;
            padding: 16px;
            margin-top: 12px;
        }
        footer {
            text-align: center;
            color: var(--muted);
            font-size: 0.85rem;
            margin-top: 28px;
        }
        a.mail { color: var(--accent); text-decoration: none; font-weight: bold; }
    </style>
</head>
<body>
    <div class="container">
        <header>
            <img src="{{ asset('images/logo.png') }}" alt="CarMall Logo">
            <h1>{{ $title }}</h1>
            <p>منصة كار مول (CarMall) — آخر تحديث: {{ date('Y-m-d') }}</p>
            <nav>
                <a href="{{ url('/privacy-policy') }}" class="{{ $slug === 'privacy' ? 'active' : '' }}">سياسة الخصوصية</a>
                <a href="{{ url('/terms') }}" class="{{ $slug === 'terms' ? 'active' : '' }}">شروط الاستخدام</a>
                <a href="{{ url('/child-safety') }}" class="{{ $slug === 'child-safety' ? 'active' : '' }}">معايير سلامة الأطفال</a>
                <a href="{{ url('/delete-account') }}" class="{{ $slug === 'delete-account' ? 'active' : '' }}">حذف الحساب</a>
            </nav>
        </header>

        @if ($slug === 'privacy')
            <div class="card">
                <h2>1. البيانات التي نجمعها</h2>
                <p>نلتزم في منصة <strong>كار مول (CarMall)</strong> بحماية خصوصية مستخدمينا. عند استخدامك للتطبيق قد نجمع البيانات التالية:</p>
                <ul>
                    <li><strong>بيانات الحساب:</strong> الاسم الكامل، البريد الإلكتروني، رقم الهاتف، وصورة الملف الشخصي (اختيارية).</li>
                    <li><strong>بيانات الإعلانات والمزادات:</strong> صور المركبات، المواصفات، العروض، والمزايدات المسجلة.</li>
                    <li><strong>الموقع الجغرافي التقريبي أو الدقيق:</strong> لعرض السيارات والمعارض القريبة من مدينتك عند منح الإذن.</li>
                    <li><strong>بيانات الإشعارات:</strong> رمز جهاز Firebase (FCM) لإرسال تنبيهات المزايدات والرسائل.</li>
                </ul>
            </div>
            <div class="card">
                <h2>2. كيفية استخدام البيانات ومشاركتها</h2>
                <ul>
                    <li>توثيق الحسابات وإدارة المزادات المباشرة وحجوزات التأجير والمحفظة الإلكترونية.</li>
                    <li>إظهار اسمك وصورتك الشخصية في سجل المزايدات العلني أو للمشترين/البائعين عند التواصل.</li>
                    <li><strong>لا نقوم ببيع بياناتك الشخصية لأي طرف ثالث.</strong> تتم معالجة تسجيل الدخول عبر Google وفق معايير الأمان المعتمدة.</li>
                </ul>
            </div>
            <div class="card">
                <h2>3. حقوقك وحذف البيانات</h2>
                <p>يمكنك تعديل بياناتك أو <a class="mail" href="{{ url('/delete-account') }}">حذف حسابك نهائياً</a> في أي وقت من داخل التطبيق أو عبر التواصل معنا على: <a class="mail" href="mailto:support@carmall.online">support@carmall.online</a>.</p>
            </div>
        @elseif ($slug === 'terms')
            <div class="card">
                <h2>1. شروط استخدام منصة CarMall</h2>
                <p>باستخدامك لتطبيق وموقع CarMall، فإنك تقر بأنك تبلغ من العمر 18 عاماً على الأقل وتتمتع بالأهلية القانونية لإبرام المعاملات.</p>
                <ul>
                    <li>يلتزم البائع بصحة مواصفات وصور المركبة المعروضة للبيع أو الإيجار أو المزاد.</li>
                    <li>تُعد المزايدات المسجلة في الغرفة المباشرة التزاماً جدياً، ويُحجز مبلغ التأمين من المحفظة لضمان الجدية ويُسترد لغير الفائزين فور انتهاء المزاد.</li>
                    <li>يُحظر نشر أي محتوى مخالف للقانون أو مضلل أو ينتهك حقوق الملكية الفكرية.</li>
                </ul>
            </div>
        @elseif ($slug === 'child-safety')
            <div class="card">
                <h2>معايير سلامة الأطفال ومنع الاستغلال (CSAE / CSAM Policy)</h2>
                <p>تطبيق <strong>كار مول (CarMall)</strong> مخصص لبيع وشراء وتأجير المركبات والمزادات للبالغين (18 سنة فما فوق)، وتطبق المنصة سياسة <strong>عدم التسامح المطلق (Zero Tolerance)</strong> تجاه أي محتوى يتعلق باستغلال الأطفال أو إساءة معاملتهم جنسياً (CSAE / CSAM).</p>
                <ul>
                    <li><strong>التقييد العمري:</strong> يُمنع إنشاء الحسابات أو المشاركة في المزادات والمعاملات لمن هم دون 18 عاماً.</li>
                    <li><strong>منع المحتوى المسيء:</strong> يُحظر تماماً رفع أو مشاركة أو تداول أي صور أو نصوص أو رسائل تسيء للأطفال أو تنتهك سلامتهم بأي شكل كان.</li>
                    <li><strong>المراقبة والإزالة الفورية:</strong> تخضع الإعلانات والصور والرسائل للمراقبة، ويتم حظر أي حساب مخالف نهائياً وحذف محتواه فوراً وإبلاغ الجهات المختصة وفق القوانين المعمول بها.</li>
                </ul>
                <div class="alert">
                    <strong>آلية الإبلاغ الفوري:</strong> للإبلاغ عن أي محتوى أو سلوك مخالف لسلامة الأطفال، يرجى التواصل فوراً مع فريق الأمان عبر البريد الإلكتروني الرسمي: <a class="mail" href="mailto:safety@carmall.online">safety@carmall.online</a> أو <a class="mail" href="mailto:support@carmall.online">support@carmall.online</a>.
                </div>
            </div>
        @elseif ($slug === 'delete-account')
            <div class="card">
                <h2>طلب حذف الحساب والبيانات نهائياً (Account Deletion)</h2>
                <p>تتيح لك منصة <strong>كار مول (CarMall)</strong> حذف حسابك وبياناتك الشخصية بالكامل بطريقتين:</p>
                <ul>
                    <li><strong>الطريقة الأولى (فورية من داخل التطبيق):</strong> افتح التطبيق ← اذهب إلى تبويب <strong>حسابي (Profile)</strong> ← قسم <strong>الأمان وإعدادات الحساب</strong> ← اضغط على <strong>حذف الحساب نهائياً</strong> وأكد الطلب.</li>
                    <li><strong>الطريقة الثانية (عبر البريد الإلكتروني):</strong> أرسل رسالة من بريدك المسجل إلى <a class="mail" href="mailto:support@carmall.online?subject=Delete%20CarMall%20Account">support@carmall.online</a> بعنوان "طلب حذف حساب" وسيتم تنفيذ الحذف خلال 48 ساعة عمل.</li>
                </ul>
            </div>
            <div class="card">
                <h2>البيانات التي يتم حذفها والتي يتم الاحتفاظ بها</h2>
                <ul>
                    <li><strong>يتم حذفه فوراً:</strong> الاسم، البريد الإلكتروني، رقم الهاتف، الصورة الشخصية، رموز الجلسة، المفضلة، والإشعارات الخاصة بك.</li>
                    <li><strong>ملاحظة هامة:</strong> في حال وجود رصيد محجوز في مزاد نشط حالياً، يُرجى انتظار انتهاء المزاد أو تسوية المحفظة أولاً قبل الحذف، وقد يتم الاحتفاظ بسجلات الفواتير والمعاملات المالية المجهولة الهوية للامتثال القانوني والمحاسبي فقط.</li>
                </ul>
            </div>
        @endif

        <footer>
            &copy; {{ date('Y') }} CarMall (carmall.online) — جميع الحقوق محفوظة.
        </footer>
    </div>
</body>
</html>
