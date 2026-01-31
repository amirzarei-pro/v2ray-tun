# V2Ray TUN - پروکسی شفاف برای لینوکس

مجموعه‌ای سبک از اسکریپت‌ها برای پیکربندی **V2Ray/Xray** به عنوان پروکسی شفاف TCP در لینوکس (اوبونتو/دبیان). تمام ترافیک TCP خروجی سیستم را با یک دستور از طریق سرور پروکسی VLESS هدایت کنید.

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Platform](https://img.shields.io/badge/platform-Linux-green.svg)
![V2Ray](https://img.shields.io/badge/V2Ray-5.x-orange.svg)

**[🇬🇧 English](README.md)** | **🇮🇷 فارسی**

## ✨ ویژگی‌ها

- 🚀 **راه‌اندازی با یک دستور** - اعمال کانفیگ VLESS از URL
- 🔒 **پروکسی شفاف** - تمام ترافیک TCP از طریق V2Ray
- 🛡️ **حفظ SSH** - اتصالات SSH حفظ می‌شوند
- ⚙️ **یکپارچه با Systemd** - اجرا به عنوان سرویس سیستم
- 🔄 **روشن/خاموش آسان** - با اسکریپت‌های ساده
- 📦 **بدون وابستگی اضافی** - فقط bash، iptables و V2Ray

## 📋 فهرست مطالب

- [پیش‌نیازها](#-پیشنیازها)
- [نصب](#-نصب)
- [شروع سریع](#-شروع-سریع)
- [استفاده](#-استفاده)
- [سرویس Systemd](#-سرویس-systemd)
- [پیکربندی](#-پیکربندی)
- [عیب‌یابی](#-عیبیابی)
- [لایسنس](#-لایسنس)

## 📦 پیش‌نیازها

- اوبونتو 20.04+ / دبیان 11+ (یا هر لینوکس با systemd)
- دسترسی Root (sudo)
- Xray-core یا V2Ray Core 5.x
- Python 3.6+
- iptables
- curl, unzip

## 🔧 نصب

### مرحله 1: نصب Xray Core (پیشنهادی)

Xray یک فورک بهبود یافته از V2Ray با عملکرد بهتر است.

```bash
# ابتدا بسته‌های سیستم را به‌روزرسانی کنید
sudo apt update && sudo apt upgrade -y

# نصب وابستگی‌های مورد نیاز
sudo apt install -y curl unzip

# دانلود و اجرای اسکریپت نصب رسمی Xray
sudo bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install

# بررسی نصب
xray version

# فعال‌سازی سرویس xray
sudo systemctl enable xray
```

**جایگزین: نصب V2Ray Core**

```bash
# دانلود و اجرای اسکریپت نصب رسمی V2Ray
bash <(curl -L https://raw.githubusercontent.com/v2fly/fhs-install-v2ray/master/install-release.sh)

# بررسی نصب
v2ray version

# فعال‌سازی سرویس v2ray
sudo systemctl enable v2ray
```

> **توجه:** این پروژه با هر دو Xray و V2Ray کار می‌کند. Xray برای پشتیبانی بهتر VLESS/XTLS پیشنهاد می‌شود.

### مرحله 2: کلون کردن مخزن

```bash
cd /opt
sudo git clone https://github.com/amirzarei-pro/v2ray-tunnel.git
cd v2ray-tunnel

# اجرایی کردن اسکریپت‌ها
sudo chmod +x *.sh
```

### مرحله 3: (اختیاری) نصب به عنوان سرویس systemd

```bash
sudo ./install.sh
```

## 🚀 شروع سریع

```bash
# 1. اعمال کانفیگ VLESS
sudo ./apply-vless.sh 'vless://uuid@server:port?type=tcp&security=none'

# 2. فعال‌سازی پروکسی شفاف
sudo ./on.sh

# 3. بررسی IP عمومی (باید IP سرور پروکسی نمایش داده شود)
curl ifconfig.me

# 4. غیرفعال‌سازی پروکسی شفاف
sudo ./off.sh
```

## 📖 استفاده

### اعمال کانفیگ VLESS

تبدیل URL کانفیگ VLESS به کانفیگ V2Ray و اعمال آن:

```bash
sudo ./apply-vless.sh 'vless://YOUR_UUID@your-server.com:443?type=ws&security=tls&path=/ws'
```

**پارامترهای پشتیبانی شده VLESS URL:**
| پارامتر | توضیحات | پیش‌فرض |
|---------|---------|---------|
| `type` | نوع انتقال (tcp, ws) | tcp |
| `security` | لایه امنیتی (none, tls) | none |
| `path` | مسیر WebSocket/HTTP | / |
| `host` | هدر Host | آدرس سرور |
| `headerType` | نوع هدر (none, http) | none |
| `encryption` | روش رمزنگاری | none |

### فعال‌سازی تونل

شروع V2Ray و پیکربندی iptables برای هدایت تمام ترافیک TCP:

```bash
sudo ./on.sh
```

این کار:
- سرویس V2Ray را شروع می‌کند
- قوانین NAT iptables را ایجاد می‌کند
- تمام TCP خروجی را به V2Ray هدایت می‌کند
- اتصالات SSH و محلی را حفظ می‌کند
- IP عمومی جدید را نمایش می‌دهد

### غیرفعال‌سازی تونل

حذف قوانین iptables و توقف V2Ray:

```bash
sudo ./off.sh
```

## 🔌 سرویس Systemd

### نصب سرویس

```bash
# کپی فایل سرویس
sudo cp v2ray-tunnel.service /etc/systemd/system/

# بارگذاری مجدد systemd
sudo systemctl daemon-reload

# فعال‌سازی در بوت
sudo systemctl enable v2ray-tunnel

# شروع سرویس
sudo systemctl start v2ray-tunnel
```

### دستورات سرویس

```bash
# شروع تونل
sudo systemctl start v2ray-tunnel

# توقف تونل
sudo systemctl stop v2ray-tunnel

# راه‌اندازی مجدد تونل
sudo systemctl restart v2ray-tunnel

# بررسی وضعیت
sudo systemctl status v2ray-tunnel

# مشاهده لاگ‌ها
sudo journalctl -u v2ray-tunnel -f
```

### غیرفعال‌سازی شروع خودکار

```bash
sudo systemctl disable v2ray-tunnel
```

## ⚙️ پیکربندی

### متغیرهای محیطی

| متغیر | توضیحات | پیش‌فرض |
|-------|---------|---------|
| `CONFIG_PATH` | مسیر فایل کانفیگ V2Ray | `/usr/local/etc/v2ray/config.json` |
| `TPROXY_PORT` | پورت پروکسی شفاف | `12345` |
| `SOCKS_PORT` | پورت پروکسی SOCKS5 | `10808` |
| `MARK` | مارک iptables (جلوگیری از حلقه) | `255` |
| `TPORT` | پورت هدایت تونل | `12345` |

**مثال با پورت‌های سفارشی:**

```bash
TPROXY_PORT=12380 SOCKS_PORT=1080 sudo ./apply-vless.sh 'vless://...'
TPORT=12380 sudo ./on.sh
```

### محل کانفیگ V2Ray

کانفیگ تولید شده در این مسیر ذخیره می‌شود: `/usr/local/etc/v2ray/config.json`

قبل از هر به‌روزرسانی، بکاپ خودکار ایجاد می‌شود.

## 🔍 عیب‌یابی

### بررسی فعال بودن تونل

```bash
# لیست قوانین iptables
sudo iptables -t nat -L V2RAY -n -v

# بررسی وضعیت V2Ray
sudo systemctl status v2ray

# تست اتصال
curl -v ifconfig.me
```

### مشکلات رایج

#### 1. "Connection refused" یا timeout

```bash
# بررسی اجرای V2Ray
sudo systemctl status v2ray

# بررسی لاگ‌های V2Ray
sudo journalctl -u v2ray -n 50

# تست صحت کانفیگ
sudo v2ray test -c /usr/local/etc/v2ray/config.json
```

#### 2. قطع اتصال SSH

اسکریپت‌ها برای حفظ SSH طراحی شده‌اند. در صورت بروز مشکل:

```bash
# غیرفعال‌سازی فوری تونل
sudo iptables -t nat -F V2RAY
sudo iptables -t nat -D OUTPUT -p tcp -j V2RAY
```

#### 3. ریست کامل

```bash
sudo ./off.sh
sudo systemctl stop v2ray
sudo rm /usr/local/etc/v2ray/config.json
```

#### 4. مشکل DNS

کانفیگ از `1.1.1.1` و `8.8.8.8` استفاده می‌کند. برای DNS سفارشی:

```bash
# ویرایش کانفیگ
sudo nano /usr/local/etc/v2ray/config.json
# بخش "dns" را تغییر دهید
sudo systemctl restart v2ray
```

### مشاهده لاگ‌ها

```bash
# لاگ‌های V2Ray
sudo journalctl -u v2ray -f

# لاگ‌های سرویس تونل
sudo journalctl -u v2ray-tunnel -f
```

## 📁 ساختار فایل‌ها

```
v2ray-tunnel/
├── README.md              # مستندات انگلیسی
├── README.fa.md           # مستندات فارسی (این فایل)
├── LICENSE                # لایسنس MIT
├── install.sh             # اسکریپت نصب
├── uninstall.sh           # اسکریپت حذف
├── apply-vless.sh         # تبدیل URL به کانفیگ
├── on.sh                  # فعال‌سازی پروکسی شفاف
├── off.sh                 # غیرفعال‌سازی پروکسی شفاف
└── v2ray-tunnel.service   # فایل سرویس Systemd
```

## 🔐 نکات امنیتی

- همیشه از TLS (`security=tls`) در محیط تولید استفاده کنید
- پروکسی SOCKS (پورت 10808) فقط به localhost متصل است
- قوانین iptables فقط زنجیره OUTPUT را تحت تأثیر قرار می‌دهند
- سرویس‌های ورودی (وب سرور، SSH) تحت تأثیر قرار نمی‌گیرند
- قبل از هر به‌روزرسانی، بکاپ کانفیگ ایجاد می‌شود

## 🤝 مشارکت

مشارکت‌ها خوش‌آمد هستند! لطفاً Pull Request ارسال کنید.

1. Fork کردن مخزن
2. ایجاد برنچ ویژگی (`git checkout -b feature/amazing-feature`)
3. Commit تغییرات (`git commit -m 'Add amazing feature'`)
4. Push به برنچ (`git push origin feature/amazing-feature`)
5. باز کردن Pull Request

## 📄 لایسنس

این پروژه تحت لایسنس MIT منتشر شده است - فایل [LICENSE](LICENSE) را برای جزئیات ببینید.

## 🙏 قدردانی

- [Xray Project](https://github.com/XTLS/Xray-core) - فورک بهبود یافته V2Ray
- [V2Ray Project](https://www.v2fly.org/)
- [XTLS/Xray-install](https://github.com/XTLS/Xray-install) - اسکریپت نصب Xray
- [v2fly/fhs-install-v2ray](https://github.com/v2fly/fhs-install-v2ray)

---

**⚠️ سلب مسئولیت:** این ابزار فقط برای اهداف آموزشی و حریم خصوصی قانونی است. کاربران مسئول رعایت قوانین محلی هستند.

---

**توسعه‌دهنده:** [Amir Zarei](https://github.com/amirzarei-pro)
