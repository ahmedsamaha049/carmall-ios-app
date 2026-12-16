import http from 'k6/http';
import { check, sleep } from 'k6';

// إعدادات اختبار الضغط والتحمل (Load Test Scenario)
export const options = {
  stages: [
    { duration: '30s', target: 50 },  // تصعيد إلى 50 مستخدم متزامن
    { duration: '1m', target: 200 },  // ذروة التحمل: 200 مستخدم متزامن
    { duration: '30s', target: 0 },   // تهدئة الترافيك
  ],
  thresholds: {
    http_req_duration: ['p(95)<250'], // 95% من الطلبات يجب أن ترد في أقل من 250ms
    http_req_failed: ['rate<0.01'],    // نسبة الأخطاء أقل من 1%
  },
};

const BASE_URL = __ENV.API_URL || 'https://api.carmall.ly/api';

export default function () {
  // 1. جلب قائمة المزادات الحية (قراءة خفيفة مدعومة بـ withCount وفهارس)
  const auctionsRes = http.get(`${BASE_URL}/auctions?status=live`);
  check(auctionsRes, {
    'auctions status is 200': (r) => r.status === 200,
    'auctions returned data': (r) => r.json().data !== undefined,
  });

  // 2. تصفح تفاصيل سيارات البيع والإيجار
  const vehiclesRes = http.get(`${BASE_URL}/vehicles?city=طرابلس&per_page=15`);
  check(vehiclesRes, {
    'vehicles status is 200': (r) => r.status === 200,
  });

  sleep(1);
}

