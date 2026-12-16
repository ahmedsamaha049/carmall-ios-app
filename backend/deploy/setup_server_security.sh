#!/usr/bin/env bash
# ==============================================================================
# سكربت حماية وتأمين خادم VPS لمشروع CarMall (Ubuntu 22.04 / 24.04 LTS)
# ==============================================================================
set -e

echo "🚀 بدء تثبيت وتأمين خادم VPS لمنظومة CarMall..."

# 1. تحديث النظام والحزم الأساسية
sudo apt-get update && sudo apt-get upgrade -y
sudo apt-get install -y ufw fail2ban curl wget git unattended-upgrades

# 2. تفعيل التحديثات الأمنية التلقائية
sudo dpkg-reconfigure --priority=low unattended-upgrades

# 3. إعداد الجدار الناري (UFW) مع تقييد منافذ الويب لشبكة Cloudflare فقط
echo "🛡️ جاري ضبط جدار الحماية (UFW)..."
sudo ufw default deny incoming
sudo ufw default allow outgoing

# السماح بمنفذ الـ SSH (الافتراضي 22 أو المنفذ المخصص)
SSH_PORT=${1:-22}
sudo ufw allow $SSH_PORT/tcp comment "SSH Port"

# جلب عناوين Cloudflare الرسمية وتصريحها حصرياً لمنافذ 80 و 443
echo "☁️ جاري تصريح نطاقات Cloudflare IPs فقط لمنافذ الويب 80 و 443..."
for ip in $(curl -s -L https://www.cloudflare.com/ips-v4); do
    sudo ufw allow proto tcp from $ip to any port 80,443 comment "Cloudflare IPv4"
done

for ip in $(curl -s -L https://www.cloudflare.com/ips-v6); do
    sudo ufw allow proto tcp from $ip to any port 80,443 comment "Cloudflare IPv6"
done

# تفعيل الـ Firewall
sudo ufw --force enable
sudo ufw status verbose

# 4. إعداد وتفعيل Fail2Ban لحماية SSH وخادم الويب
echo "🛑 جاري إعداد Fail2Ban للحماية التلقائية من محاولات الاختراق..."
cat << 'EOF' | sudo tee /etc/fail2ban/jail.local
[DEFAULT]
bantime  = 1h
findtime = 10m
maxretry = 5

[sshd]
enabled = true
port    = ssh
backend = systemd

[nginx-http-auth]
enabled = true
port    = http,https

[nginx-botsearch]
enabled  = true
port     = http,https
maxretry = 2
EOF

sudo systemctl restart fail2ban
sudo systemctl enable fail2ban

echo "✅ تم تأمين الخادم وجدار الحماية بنجاح! السيرفر يقبل طلبات الويب عبر شبكة Cloudflare فقط."

