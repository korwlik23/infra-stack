# 📖 InfraStack คืออะไร — คู่มือฉบับคนไม่รู้อะไรเลย

> เอกสารนี้เขียนสำหรับคนที่ได้ repo นี้ไปแล้วสงสัยว่า "มันคืออะไร ใช้ยังไง ทำอะไรได้บ้าง"
> ไม่ต้องมีพื้นฐาน DevOps มาก่อน — ถ้าพร้อมลงมือติดตั้งจริง ไปต่อที่ [docs/INSTALL.md](docs/INSTALL.md)

---

## 1. มันคืออะไร (อธิบายใน 1 ย่อหน้า)

InfraStack คือ **ชุดติดตั้งเซิร์ฟเวอร์สำเร็จรูป** — ปกติถ้าคุณเช่าเซิร์ฟเวอร์ (VPS) มาเปล่าๆ
คุณต้องนั่งติดตั้งของเป็นสิบตัวเอง: ตัวรันเว็บ, ฐานข้อมูล, ระบบ HTTPS, ระบบสำรองข้อมูล,
ระบบเฝ้าดูว่าเว็บล่มไหม ฯลฯ ใช้เวลาหลายวันและพลาดง่าย repo นี้ย่อทั้งหมดนั้นเหลือ:

```bash
curl -fsSL https://raw.githubusercontent.com/korwlik23/infra-stack/main/prepare.sh | bash
```

ประมาณ 10–15 นาที (ไม่นับเวลารอ DNS — ถ้าเพิ่งย้ายโดเมนเข้า Cloudflare อาจรอหลายชั่วโมง
ให้ทำเรื่อง DNS ไว้ล่วงหน้า) ได้เซิร์ฟเวอร์พร้อมใช้ระดับ production — และทุกเครื่องที่ติดตั้ง
ด้วยชุดนี้จะมีหน้าตาเหมือนกันหมด ดูแลง่าย ย้ายเครื่องง่าย

**เปรียบเทียบ:** VPS เปล่า = ที่ดินเปล่า / InfraStack = บ้านสำเร็จรูปพร้อมระบบไฟ ประปา
กล้องวงจรปิด และแปลนต่อเติม — คุณแค่ยกเฟอร์นิเจอร์ (เว็บของคุณ) เข้าไปวาง

## 2. ต้องมีอะไรก่อนใช้

| ต้องมี | คือ | หาได้จาก |
|--------|-----|----------|
| VPS | เซิร์ฟเวอร์เช่ารายเดือน/รายปี (Ubuntu, แนะนำ 4 CPU / 8GB RAM ขึ้นไป) | Contabo, Hetzner, GreenCloud, DigitalOcean ฯลฯ |
| โดเมน | ชื่อเว็บ เช่น `example.com` | Namecheap, Cloudflare, GoDaddy ฯลฯ |
| Cloudflare account (ฟรี) | ใช้จัดการ DNS + กันโจมตี (แนะนำแต่ไม่บังคับ) | cloudflare.com |
| ความกล้าพิมพ์คำสั่งใน terminal | copy-paste เป็นก็พอ คู่มือมีคำสั่งให้ทุกขั้น | — |

## 3. ข้างในมีอะไรบ้าง (อธิบายทีละตัวแบบภาษาคน)

### 🏗️ โครงสร้างพื้นฐาน — ทุกอย่างวิ่งผ่านพวกนี้

| ตัว | มันคือ | เปรียบเหมือน |
|-----|--------|--------------|
| **Docker** | ตัวรันโปรแกรมแบบ "กล่อง" แยกกัน — แต่ละแอปอยู่กล่องใครกล่องมัน พังไม่ลามกัน ลบง่าย ย้ายง่าย | ตู้คอนเทนเนอร์บนเรือสินค้า |
| **Traefik** | ประตูหน้าบ้าน — รับทุก request จากอินเทอร์เน็ต แล้วส่งต่อไปยังแอปที่ถูกต้องตามชื่อโดเมน แถมทำ **HTTPS (กุญแจเขียว) ให้อัตโนมัติฟรี** | พนักงานต้อนรับที่รู้ว่าแขกมาหาใคร |
| **PostgreSQL** | ฐานข้อมูลหลัก — ที่เก็บข้อมูลถาวรของทุกแอป (users, orders, posts...) | ตู้เอกสารของบริษัท |
| **Redis** | หน่วยความจำเร็วจัด — เก็บของชั่วคราว (cache), คิวงาน, session login | โพสต์อิทแปะหน้าจอ + กล่อง inbox งาน |

### 🖥️ หน้าจอจัดการ — เปิดผ่านเบราว์เซอร์ ไม่ต้องพิมพ์คำสั่ง

| ตัว | เปิดที่ | ใช้ทำอะไร |
|-----|---------|-----------|
| **Portainer** | `portainer.<โดเมน>` | เห็น/สั่ง restart/ดู log ทุกแอปในเครื่อง — ศูนย์บัญชาการหลัก |
| **Adminer** | `adminer.<โดเมน>` | เปิดดู/แก้ฐานข้อมูล PostgreSQL และ MySQL ตัวเดียว (แทน pgAdmin) |
| **phpMyAdmin** | `mysql.<โดเมน>` | เปิดดู/แก้ฐานข้อมูล MySQL (project ที่สร้างด้วย `--mysql`) |
| **Redis Insight** | `redis.<โดเมน>` | ส่องข้างใน Redis ว่ามี cache/คิวอะไรอยู่ |

### 📊 ระบบเฝ้าระวัง — รู้ก่อนลูกค้าว่ามีปัญหา

| ตัว | เปิดที่ | ตอบคำถามว่า |
|-----|---------|-------------|
| **Netdata** | `netdata.<โดเมน>` | "**ตอนนี้**เครื่องเป็นอะไร" — CPU/RAM/Disk แบบวินาทีต่อวินาที |
| **Grafana** (+Prometheus) | `grafana.<โดเมน>` | "**เมื่อวาน/อาทิตย์ก่อน**เกิดอะไร" — กราฟย้อนหลัง 30 วัน |
| **Uptime Kuma** | `uptime.<โดเมน>` | "เว็บไหนล่มบ้าง" — เช็คทุกนาที + **แจ้งเตือนเข้า Telegram** |
| **Dozzle** | `logs.<โดเมน>` | "แอปตัวนี้ error อะไร" — ดู log สดๆ ผ่านเบราว์เซอร์ |
| **Loki** | (ดูผ่าน Grafana) | "3 วันก่อน error อะไร" — ค้น log ย้อนหลังได้ |
| **Alertmanager** | (ทำงานเบื้องหลัง) | ยาม — CPU/RAM/Disk เกินลิมิต → ส่งข้อความเข้า Telegram เอง |
| **อัปเดตอัตโนมัติ** | (ทำงานเบื้องหลัง) | อัปเดตแพตช์ของโปรแกรมในระบบทุกวันอาทิตย์ตี 4 ครึ่ง (ไม่แตะ database) |
| **Beszel** | `servers.<โดเมน>` | มีหลายเซิร์ฟเวอร์ → ดูทุกเครื่องจากจอเดียว |

### 📦 ของเสริม (มีให้ แต่ยังไม่เปิดจนกว่าจะต้องใช้)

| ตัว | ใช้เมื่อ |
|-----|----------|
| **RabbitMQ** | คิวงานซับซ้อน — งาน AI หลายขั้นตอน, retry, กระจายงานหลาย worker |
| **MinIO** | ⚠️ เลิกแนะนำ — MinIO เลิกดูแลรุ่นฟรีแล้ว ใช้ Cloudflare R2 แทน ([docs/21](docs/21-minio.md)) |

## 4. โครงโฟลเดอร์ — อะไรอยู่ตรงไหน

```text
infra-stack/
├── prepare.sh        ← จุดเริ่มต้น รันตัวนี้บนเครื่องใหม่ (แล้วมันเรียก install.sh ต่อให้)
├── TODO.md           ← checklist งานหลังติดตั้ง
├── docs/             ← คู่มือทุกเรื่อง เรียงเป็นบท 00–31 (เริ่มที่ 00)
├── services/         ← "พิมพ์เขียว" ของแต่ละโปรแกรมข้างบน (1 ตัว = 1 โฟลเดอร์)
├── docker/           ← ตัวรวมพิมพ์เขียวเป็นชุดๆ (core / database / monitoring / ...)
├── scripts/          ← คำสั่งสำเร็จรูป: ติดตั้ง, backup, deploy, ย้อนเวอร์ชัน
├── templates/        ← แม่แบบสำหรับสร้างเว็บใหม่ (laravel / nextjs / go / n8n / ai-worker)
├── projects/         ← เว็บจริงของคุณจะมาอยู่ตรงนี้ (สร้างจาก templates)
├── backup/           ← สคริปต์สำรองข้อมูล + ที่เก็บไฟล์ backup
├── monitoring/       ← ค่าตั้งของระบบเฝ้าระวัง + เกณฑ์แจ้งเตือน
└── environments/     ← ตัวอย่างค่าตั้งต่อสภาพแวดล้อม (production / staging / dev)
```

หลักการเดียวที่ต้องรู้: **1 โปรแกรม = 1 โฟลเดอร์ใน services/** อยากรู้อะไรตั้งค่ายังไง
เปิดโฟลเดอร์มัน มี README ของตัวเองทุกตัว

## 5. ใช้งานยังไง — 3 เรื่องที่ทำบ่อยสุด

### 5.1 ติดตั้งเครื่องใหม่ครั้งแรก

```text
1. เช่า VPS (Ubuntu) + ย้ายโดเมนเข้า Cloudflare ไว้ล่วงหน้า (ต้องรอเป็น Active)
2. ทำ SSH key บนคอมตัวเอง: ssh-keygen -t ed25519
3. ssh root@<IP> แล้ววางคำสั่งเดียว:
     curl -fsSL https://raw.githubusercontent.com/korwlik23/infra-stack/main/prepare.sh | bash
4. ตอบคำถามบนจอ: รหัส sudo ของ deploy, วาง SSH key, โดเมน, อีเมล, ติดตั้ง n8n ไหม
5. สคริปต์โชว์ตาราง DNS record → ไปสร้างใน Cloudflare (มันรอและเช็คให้เองทุก 30 วินาที)
6. จบด้วยสรุป: เปิดลิงก์สร้างบัญชี n8n / Uptime Kuma / Beszel + จดรหัส 2 ตัวที่สำคัญ
   ไม่ต้อง logout/login ระหว่างทาง ไม่ต้องแก้ไฟล์เอง ไม่ต้องรันซ้ำ
```

เวอร์ชันละเอียดทีละคลิก (ตั้งแต่เช่า VPS, Cloudflare, SSH key — บอกทุกขั้นว่าสำเร็จแล้วจะเห็นอะไร):
**[docs/INSTALL.md](docs/INSTALL.md)** · ติดปัญหา: [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)

### 5.2 เอาเว็บขึ้น (deploy)

```bash
# สร้างจากแม่แบบ — laravel / nextjs / go / n8n / ai-worker (+ --mysql ถ้า app ใช้ MySQL)
infra new myapp laravel

# เชื่อม GitHub — repo private จะได้ deploy key ไปวางใน GitHub แล้วรันซ้ำ (docs/19)
infra git myapp <github-user>/<repo>

# ใส่ค่าที่เหลือ (APP_KEY, API keys — ค่า DB/Redis/โดเมนเติมให้แล้วจาก .env กลาง)
infra env myapp

# เพิ่ม DNS record myapp.<โดเมน> → IP เครื่อง "ก่อน" ขึ้นเว็บ (Traefik ขอ HTTPS ทันที)

# ขึ้นเว็บครั้งแรก (build + migrate + ถามว่าจะ seed ไหม + start)
infra deploy myapp
# ต่อจากนี้ push เข้า main → ขึ้นเว็บเองใน 2–4 นาที (seeder เปลี่ยน → seed เอง)
```

ระบบสำเร็จรูปทั้งชุด (starter) — repo มีแม่แบบ deploy อยู่แล้ว ไม่ต้อง `infra git` / `infra env`:

```bash
infra new shop cms-go      # CMS: shop-api (Go) + shop-admin (Vue) + shop.<โดเมน> (Astro) — docs/32
# เพิ่ม DNS 3 record ตามที่บอก แล้ว
infra deploy shop          # ทั้งชุดตามลำดับ · ครั้งแรกตอบ y เพื่อสร้างผู้ดูแลคนแรก
```

ขั้นตอนเต็มทีละข้อ: [docs/26-new-project.md](docs/26-new-project.md)

**deploy ครั้งถัดๆ ไป** ใช้คำสั่งเดียว — ระบบจะเปิดเวอร์ชันใหม่คู่กับตัวเก่า
รอจนแน่ใจว่าใช้งานได้ ค่อยสลับ (เว็บไม่ดับเลยแม้แต่วินาทีเดียว และถ้าเวอร์ชันใหม่พัง
เว็บเดิมยังอยู่):

```bash
infra deploy myapp        # deploy แบบเว็บไม่ดับ
infra rollback myapp      # เวอร์ชันใหม่มีปัญหา? ถอยกลับใน 1 นาที
infra env myapp           # แก้ .env แล้วใช้ค่าใหม่ให้เลย
```

ทุกคำสั่งขึ้นต้นด้วย `infra` พิมพ์ได้จากทุกโฟลเดอร์ — พิมพ์ `infra` เปล่า ๆ ดูทั้งหมด
และกด **Tab** เติมคำสั่ง / ชื่อ project ได้ (ไม่ใส่ชื่อ project = เลือกจากรายการ)

### 5.3 ดูแลรายวัน/รายสัปดาห์

| อยากรู้ว่า... | ทำแบบนี้ |
|---------------|----------|
| ทุกอย่างยังปกติไหม | `infra status` — หรือไม่ต้องทำอะไร ถ้าผิดปกติ Telegram จะเด้งเอง (หลังตั้ง notification ใน Uptime Kuma / Alertmanager แล้ว) |
| ลืมรหัส | `infra secrets` |
| แอปตัวไหน error | เปิด `logs.<โดเมน>` (Dozzle) คลิกดูตัวนั้น |
| ทำไมเครื่องช้า | เปิด `netdata.<โดเมน>` ดู CPU/RAM ตอนนี้ |
| เว็บของฉันมีอะไรบ้าง ขึ้นเวอร์ชันไหน | `infra list` |
| อยาก restart แอป | `infra restart myapp` (อ่าน `.env` ใหม่ด้วย) — หรือ `portainer.<โดเมน>` → Containers → Restart |
| backup ยังทำงานไหม | `infra logs backup` — ต้องจบด้วย `✅ full backup complete` และไม่มี `backup อยู่แค่ในเครื่องนี้` |
| push แล้วขึ้นเว็บไหม | `infra logs auto-deploy` (หรือ `infra list`) — `✅` ขึ้นแล้ว · `❌` ล้ม (เว็บยังเป็นเวอร์ชันเดิม) · `⏸` รอคุณตอบเรื่อง seed |
| เครื่องยังปลอดภัยไหม | `infra audit` — ❌ ต้องแก้ · ⚠️ ควรแก้ (cron ตรวจทุกจันทร์แล้วแจ้ง Telegram เมื่อมีปัญหา — [docs/30](docs/30-security-checklist.md)) |
| มี CVE / แพตช์ใหม่ไหม | ไม่ต้องทำอะไร — PHP/Node ใน image อัปเดตเองทุกคืน (`infra logs refresh`) · CVE ที่ยังค้างแจ้ง Telegram ทุกเช้า (`infra cve`) · library ของแอปใช้ Renovate ([docs/31](docs/31-security-updates.md)) |
| มีคนบุกรุกไหม | ไม่ต้องทำอะไร — `infra watch` ตรวจทุกชั่วโมง เจอแล้วแจ้ง Telegram ทันที + สรุปทุกเช้า (ต่อ Gemini: `infra watch --setup` — [docs/31](docs/31-security-updates.md)) |
| deploy แล้ว migration ทำข้อมูลเสีย | `infra rollback myapp` แล้ว `infra restore db myapp` — ย้อนแค่ DB ของ project นั้น ([docs/13](docs/13-backup.md)) |

Checklist สุขภาพประจำสัปดาห์ (5 นาที): [docs/14-monitoring.md](docs/14-monitoring.md)

## 6. ทำอะไรได้บ้าง (use cases จริง)

- ✅ โฮสต์เว็บ **Laravel / Next.js** หลายเว็บบนเครื่องเดียว แยกกันเด็ดขาด
- ✅ รัน **n8n** ทำ automation — auto post โซเชียล, AI chatbot, เชื่อม API ต่างๆ
- ✅ รัน **AI worker** หลังบ้าน — สร้างรูป/คลิป/ประมวลผลโดยเว็บหน้าบ้านไม่สะดุด
- ✅ **CI/CD ฟรี** — push โค้ดเข้า GitHub แล้วเว็บอัปเดตเองใน 2-4 นาที (ไม่ใช้ GitHub Actions ไม่มีค่าใช้จ่าย)
- ✅ Deploy แบบ **zero-downtime** — อัปเดตเว็บโดยผู้ใช้ไม่รู้สึกอะไรเลย
- ✅ **Backup อัตโนมัติทุกคืน** + ส่งสำเนาขึ้น cloud (Cloudflare R2)
- ✅ เครื่องพัง? เช่าเครื่องใหม่ → clone → install → `infra restore-server` (ข้อมูล + รหัสผ่าน + cert
  กลับมาครบ — ต้องจด `BACKUP_ENCRYPTION_PASSWORD` ไว้) → ย้าย DNS ([docs/13-backup.md](docs/13-backup.md))
- ✅ โตขึ้น? มีแผน scale เป็นหลายเครื่องโดยไม่ต้องรื้อ ([docs/18-scale.md](docs/18-scale.md))

## 7. กติกาความปลอดภัย (สั้นๆ แต่ห้ามข้าม)

1. **ห้าม commit ไฟล์ `.env` หรือรหัสผ่าน/token ใดๆ เข้า Git** — repo นี้ตั้ง `.gitignore` กันไว้แล้ว อย่าไปฝืนมัน
2. ค่าที่เขียนว่า `CHANGE_ME` = ต้องเปลี่ยนก่อนใช้จริง — รหัสผ่าน (`*_PASSWORD`) `install.sh` สุ่มให้เอง
   ส่วนค่าอื่น เช่น key ของ R2 ต้องใส่เอง
3. เปิด repository ของ reusable code เป็น public ได้ แต่ `.env`, keys, backup,
   operator notes และข้อมูล runtime ต้องเป็น **Private** เสมอ
4. เข้าเซิร์ฟเวอร์ด้วย SSH key เท่านั้น (ตัวติดตั้ง `harden.sh` จัดให้) — เก็บไฟล์ key ไว้ให้ดี หายแล้วเข้าเครื่องไม่ได้
5. Backup ที่ไม่เคยลอง restore = ไม่มี backup — ซ้อมเดือนละครั้ง

## 8. อ่านต่อที่ไหน

| อยาก | ไปที่ |
|------|-------|
| ติดตั้งจริงทีละขั้น | [docs/INSTALL.md](docs/INSTALL.md) |
| ติดปัญหา / error | [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) |
| อ่านทีละบทเชิงลึก | [docs/00-introduction.md](docs/00-introduction.md) |
| เข้าใจภาพรวมสถาปัตยกรรม | [docs/architecture.md](docs/architecture.md) |
| รู้ว่าระบบนี้ตั้งใจรองรับอะไร | [docs/requirements.md](docs/requirements.md) |
| ดูว่ามีแผนพัฒนาอะไรต่อ | [docs/roadmap.md](docs/roadmap.md) |
| งานหลังติดตั้ง | [TODO.md](TODO.md) |
| ประวัติเวอร์ชัน | [CHANGELOG.md](CHANGELOG.md) |
| เงื่อนไขการใช้งาน | [LICENSE](LICENSE) |

---

*InfraStack ถูกพัฒนาเหมือนซอฟต์แวร์ตัวหนึ่ง: มี requirement, มี version, มี changelog
และคู่มือทุกบทเขียนจากการติดตั้งจริง — เจอปัญหาอะไรระหว่างใช้ จดใส่ docs ไว้ให้คนถัดไปเสมอ*
