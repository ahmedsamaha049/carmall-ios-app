#!/usr/bin/env bash
# ==============================================================================
# سكربت النشر والتحديث الآلي بدون توقف (Zero-Downtime Deployment)
# ==============================================================================
set -e

echo "🚀 [$(date +'%Y-%m-%d %H:%M:%S')] بدء نشر التحديثات لمنظومة CarMall..."

PROJECT_DIR="/var/www/carmall/backend"
cd $PROJECT_DIR

# 1. سحب أحدث نسخة من المستودع البرمجي
echo "📥 سحب الكود المصدري من Git..."
git pull origin main

# 2. تحديث الحزم البرمجية المحسنة للإنتاج فقط
echo "📦 تثبيت وتحديث حزم Composer..."
composer install --no-dev --optimize-autoloader --prefer-dist --no-interaction

# 3. تشغيل أي هجرات جديدة في قاعدة البيانات بأمان
echo "🗄️ تشغيل هجرات قاعدة البيانات..."
php artisan migrate --force

# 4. تنظيف وتوليد التخزين المؤقت للإعدادات والمسارات والـ Views
echo "⚡ تحسين الذاكرة المؤقتة (Optimize Caches)..."
php artisan optimize:clear
php artisan optimize
php artisan view:cache
php artisan event:cache

# 5. إعادة تحميل OPcache في PHP-FPM لتحديث الملفات المخزنة في الرام
echo "🔄 إعادة تحميل PHP-FPM لتطبيق إعدادات OPcache..."
sudo systemctl reload php8.3-fpm

# 6. إعادة تشغيل خدمات Supervisor (Reverb WebSockets وطوابير Redis)
echo "🔁 إعادة تشغيل عمال Supervisor..."
sudo supervisorctl restart carmall:*

echo "✅ تم النشر بنجاح تام! الخادم يعمل الآن بأعلى كفاءة وأمان 🚀"

