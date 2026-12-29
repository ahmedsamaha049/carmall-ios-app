<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>{{ $title }} | CarMall</title>
    <meta property="og:site_name" content="CarMall">
    <meta property="og:type" content="website">
    <meta property="og:title" content="{{ $title }}">
    <meta property="og:description" content="{{ $description }}">
    <meta property="og:image" content="{{ $image }}">
    <meta property="og:url" content="{{ url()->current() }}">
    <meta name="twitter:card" content="summary_large_image">
    <meta name="twitter:title" content="{{ $title }}">
    <meta name="twitter:description" content="{{ $description }}">
    <meta name="twitter:image" content="{{ $image }}">
    <style>
        body { margin:0; background:#0A0E1A; color:#F8FAFC; font-family:Tahoma,Arial,sans-serif; display:flex; align-items:center; justify-content:center; min-height:100vh; padding:20px; box-sizing:border-box; }
        .card { max-width:440px; width:100%; background:#131826; border:1px solid rgba(255,255,255,.1); border-radius:22px; overflow:hidden; box-shadow:0 20px 50px rgba(0,0,0,.45); }
        .hero { width:100%; height:240px; object-fit:cover; background:#1E2433; display:block; }
        .body { padding:20px; text-align:center; }
        h1 { font-size:20px; margin:0 0 8px; }
        p { color:#94A3B8; font-size:14px; line-height:1.6; margin:0 0 18px; }
        .btn { display:block; width:100%; box-sizing:border-box; padding:14px; border-radius:12px; text-decoration:none; font-weight:bold; font-size:15px; margin-bottom:10px; }
        .primary { background:#FF6B00; color:#fff; }
        .secondary { background:#1E293B; color:#E2E8F0; border:1px solid rgba(255,255,255,.12); }
    </style>
</head>
<body>
<div class="card">
    <img class="hero" src="{{ $image }}" alt="{{ $title }}">
    <div class="body">
        <h1>{{ $title }}</h1>
        <p>{{ $description }}</p>
        <a id="openApp" class="btn primary" href="{{ $deepLink }}">فتح في تطبيق CarMall</a>
        <a class="btn secondary" href="{{ $storeUrl }}">تحميل التطبيق من المتجر</a>
    </div>
</div>
<script>
    (function () {
        var deepLink = @json($deepLink);
        var iosStore = @json($iosStore);
        var androidStore = @json($androidStore);
        var isIOS = /iPad|iPhone|iPod/.test(navigator.userAgent);
        var storeFallback = isIOS ? iosStore : androidStore;
        var started = Date.now();
        window.location.href = deepLink;
        setTimeout(function () {
            if (Date.now() - started < 2200) {
                window.location.href = storeFallback;
            }
        }, 1500);
    })();
</script>
</body>
</html>
