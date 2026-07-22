# نظام أتمتة مشاريع التخرج — جامعة إيبلا

تطبيق موبايل **Flutter** + Backend **NestJS** + **MongoDB**

## هيكل المشروع

```
backend/     ← NestJS API
mobile/      ← Flutter App
```

## المتطلبات

- Node.js 18+
- MongoDB (محلي أو Atlas)
- Flutter 3.16+

---

## تشغيل Backend

```bash
cd backend
cp .env.example .env
npm install
npm run start:dev
```

API: `http://localhost:3000/api`

### خدمة RAG (Python) — مطلوبة للـ AI

```bash
# من مجلد المشروع الرئيسي
pip install -r requirements.txt
python server.py
```

FastAPI RAG: `http://localhost:8000` — يُستخدم عبر `RAG_SERVICE_URL` في `.env`

| NestJS AI | Python endpoint |
|-----------|-----------------|
| `POST /api/ai/chat` | `POST /api/chat` |
| `POST /api/projects/ai/suggest` | `/api/search` + `/api/chat` |
| `POST /api/projects/ai/from-pdf` | `/api/chat` + `/api/search` |
| `GET /api/ai/health` | `/api/health` |

### حسابات تجريبية (تُنشأ تلقائياً)

| الدور | البريد | كلمة المرور |
|--------|--------|-------------|
| دكتور | doctor@ebla.edu | doctor123 |
| طالب | student@ebla.edu | student123 |

### استيراد المشاريع من Excel

عند أول تشغيل يُقرأ `projects.xlsx` (59 مشروع) من مجلد المشروع ويُخزَّن بحالة **completed (منجزة)**.

لإعادة الاستيراد (مسح القديم واستبداله من Excel):

```env
SEED_FORCE=true
```

في `backend/.env` ثم أعد تشغيل الخادم.

---

## تشغيل Flutter

```bash
cd mobile
flutter pub get
flutter run
```

**مهم:** غيّر `baseUrl` في `mobile/lib/core/constants.dart`:
- Android Emulator: `http://10.0.2.2:3000/api`
- iOS Simulator: `http://localhost:3000/api`
- جهاز حقيقي: `http://<IP-الكمبيوتر>:3000/api`

---

## API Endpoints

| Method | Path | الوصف |
|--------|------|--------|
| POST | /auth/register | تسجيل |
| POST | /auth/login | دخول |
| GET | /projects | كل المشاريع |
| GET | /projects/available | المتاحة |
| POST | /requests | طلب مشروع (طالب) |
| GET | /requests/pending | طلبات معلقة (دكتور) |
| PATCH | /requests/:id/approve | موافقة + قفل المشروع |
| PATCH | /requests/:id/reject | رفض |
| POST | /feedback | ملاحظات للطالب |
| GET | /notifications | الإشعارات |
| POST | /ai/chat | Chatbot |
| POST | /projects/ai/suggest | اقتراحات AI |

---

## قواعد العمل

1. الطالب يطلب مشروعاً متاحاً
2. الدكتور يوافق أو يرفض
3. **أول دكتور يوافق → المشروع يُقفل**
4. إشعار للطالب + إمكانية إرسال ملاحظات

---

## التقنيات

- **Flutter** — Material 3, Provider, RTL Arabic
- **NestJS** — JWT, Guards, Roles
- **MongoDB** — Mongoose
