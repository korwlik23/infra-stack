# Changelog

All notable changes to InfraStack are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/) and [SemVer](https://semver.org/).

## [Unreleased]

### Changed — stack เบาลง
- Monitoring เหลือ Beszel (+ agent ผ่าน unix socket) / Uptime Kuma / Dozzle — ปิด Netdata, Prometheus + exporters,
  Alertmanager, Grafana, Loki + Promtail (ทำหน้าที่ซ้ำกัน · ลด RAM/disk) · เปิดกลับ: เอา `#` ออกใน `docker/docker-compose.monitoring.yml`
- Tools: pgAdmin → **Adminer** (`adminer.<โดเมน>`, ใช้ได้ทั้ง PostgreSQL และ MySQL · กั้น `dashboard-auth`) ·
  ต้องเพิ่ม DNS `adminer` เอง · เครื่องเดิม: `docker rm -f pgadmin` (volume `pgadmin_data` ยังอยู่)

### Added — token `__CLOUDFLARE_CIDRS__`
- project ใหม่ได้รายการ IP ของ Cloudflare จาก `trustedIPs` ของ Traefik (แหล่งเดียว) — starter `cms-api-go`
  ใช้ `TRUSTED_PROXY_CIDRS=__PROXY_CIDR__,__CLOUDFLARE_CIDRS__` แทนการก๊อปรายการไว้ใน template ·
  อ่านไม่ได้ → `CHANGE_ME` + เตือน

### Fixed — smoke test เห็น error ของ Go / Astro
- `infra smoke` เดิมจับแค่ `"level":"error"` ตัวเล็ก → log ของ Go (slog: `"level":"ERROR"`) และ Astro (`[ERROR]`)
  ไม่เคยถูกนับ · ตัวกรองย้ายไป `scripts/lib/log-errors.sh` (ไม่สนตัวพิมพ์ · รู้จัก pino `"level":50`, logfmt
  `level=error`, nginx `[crit]`, Go `panic:`) พร้อม test

### Deprecated — MinIO (storage stack)
- MinIO เลิกดูแลรุ่น community (repo archive · image ถูกลบจาก Docker Hub · ไม่มี patch) → เลิกแนะนำ ใช้ R2 แทน
- `infra up storage` เตือนก่อนเปิด · `infra update all` ไม่หยุดทั้งชุดเมื่อ pull MinIO ไม่ได้ ·
  docs/21 มีวิธีย้ายออก · stack ยังอยู่ให้เครื่องเดิม จะเอาออกใน major version ถัดไป

### Added — suite เรียกกันเองผ่าน network ภายใน
- Token `__SUITE_PROJECT:api|admin|site__` = ชื่อ project ในชุด (`shop-api`) — starter `cms-site` ใช้เรียก API ที่
  `http://shop-api:8080` (alias ใน network `proxy`) แทนโดเมนสาธารณะ: ไม่ต้องรอ DNS · ไม่วนออก Cloudflare ·
  โดเมนสาธารณะของ API ยังเปิดเหมือนเดิม · suite เดิมบนเครื่อง: แก้ `SITE_API_BASE_URL` ด้วย `infra env` + deploy API ใหม่

### Added — ไฟล์ที่ user อัปของ Laravel ไม่หายตอน deploy
- template `laravel`: app / queue / scheduler ต่อ volume `<project>_storage` ที่ `/var/www/html/storage/app`
  ร่วมกัน (ไฟล์อยู่รอดข้าม deploy · queue เห็นไฟล์ที่ app รับมา · backup รายวันเก็บ named volume ให้แล้ว) ·
  project เดิมไม่เปลี่ยน — เพิ่ม `volumes:` ใน `projects/<name>/docker-compose.yml` เอง
- `infra new <name> laravel` เตือนเมื่อ .env กลางยังไม่ได้ตั้ง R2 (`FILESYSTEM_DISK=s3` จะเขียนไฟล์ไม่ได้)
  พร้อมทางเลือก `FILESYSTEM_DISK=local` + volume ข้างบน

### Added — กัน disk เต็ม
- log ของทุก container ใน stack + template ของ project มีเพดาน `max-size 10m × 3` (default ของ Docker ไม่มีเพดาน) ·
  project เดิมมีผลเมื่อ deploy ครั้งถัดไป
- `cleanup.sh`: ลบ image ที่ไม่มี container ใช้และไม่ได้ pull เกิน `CLEANUP_IMAGE_DAYS` (7) — เว้น `:previous` / base และ
  build stage ใน Dockerfile ของ project / Trivy / alpine · ลบไฟล์ของ user ใน /tmp ที่ไม่ได้แตะเกิน `CLEANUP_TMP_DAYS` (7) ·
  `--dry-run`
- `refresh.sh` เรียก `cleanup.sh` หลัง build (เดิม cache ที่ build ตอน 05:00 ค้างทั้งวันจนถึง cleanup 04:00 วันถัดไป — เจอ 13GB)

### Changed
- `CLEANUP_CACHE_MAX` default 4gb → 2gb
- backup ไม่เก็บ volume ที่เป็น cache โหลดใหม่ได้: `trivy-cache`, `*_clamav`, `redisinsight_data` (ประหยัด ~1GB ต่อ 7 วัน)

### Added — อัปเดตแพตช์ image ของ stack อัตโนมัติ (docs/31)
- `infra update --auto` (cron ทุกอาทิตย์ 04:30) — เทียบ digest ใน registry แล้ว pull + recreate **เฉพาะ service ที่รันอยู่**
  ใน core / monitoring / tools / messaging / storage · ไม่ healthy ใน 120 วินาที = ถอยกลับ image เดิมเอง · Telegram เมื่อมีการเปลี่ยน ·
  ไม่แตะ database / mysql · `--check` ดูอย่างเดียว · `STACK_UPDATE_SKIP` / `STACK_UPDATE=0`

### Removed
- Watchtower — ไม่มี service ไหนติด label opt-in จึงไม่เคยอัปเดตอะไร · โปรเจกต์เลิกพัฒนา (image มี CVE ค้าง 57 รายการ) ·
  ต้องได้ docker.sock แบบเขียนได้ · แทนด้วย `infra update --auto` · เครื่องเดิม: `docker rm -f watchtower`

### Changed
- Grafana pin `grafana/grafana:13.3` (เดิม `:latest` ข้าม major ได้เองตอนอัปเดต)
- cAdvisor ย้ายไป `ghcr.io/google/cadvisor:0.61` — `gcr.io/cadvisor/cadvisor` หยุดที่ v0.55.1 (CVE ค้าง 86 รายการ)

### Added — Starter: ระบบสำเร็จรูปทั้งชุด (docs/32)
- `infra new <ชื่อ> <starter|owner/repo>` — clone repo แล้วใช้แม่แบบใน `deploy/infra-stack/` ของ repo
  (ไม่ต้อง `infra git` ต่อ) · ชื่อสั้นอยู่ใน `templates/starters.list` · compose ที่ mount `docker.sock` /
  `privileged` / host namespace / โฟลเดอร์ระบบ ถูกปฏิเสธ
- `infra new <ชื่อ> <suite>` เช่น `infra new shop cms-go` — สร้าง `shop-api` / `shop-admin` / `shop-site` พร้อม URL
  ข้ามกัน (`shop-api.<โดเมน>` …) · ค้างกลางทาง (รอ deploy key) → รันซ้ำทำต่อ · `infra deploy shop` = ทั้งชุดตามลำดับ
  หยุดเมื่อตัวใดล้ม · `infra list` / Tab completion รู้จัก suite
- Token ใหม่ใน `.env.example`: `__GENERATE_B64__`, `__DB_RUNTIME_USER__` / `__DB_RUNTIME_PASSWORD__`,
  `__SUITE_ORIGIN:<role>__`, `__SUITE_HOST:<role>__`, `__PROXY_CIDR__`
- Runtime user ของ database: `.env` มี `DB_RUNTIME_USER` → `infra db-user` สร้าง user ที่อ่าน/เขียนข้อมูลได้อย่างเดียว
  (สร้าง/ลบ/แก้ตารางไม่ได้) · ตารางที่ migrate สร้างทีหลังได้สิทธิ์เอง · `infra restore db` ให้สิทธิ์คืนหลัง restore
- `DEPLOY_MIGRATE_SERVICE` — migrate/seed รันใน service แยก (เช่น `api-migrate` ที่ถือรหัสเจ้าของ database)
  container ที่รับ traffic ไม่ต้องมีรหัสนั้น
- `INFRA_REPO_BASE_URL` — clone จาก mirror / GitHub Enterprise แทน github.com
- `tests/` — test ของ script (`bash tests/run.sh`) รวม snapshot ของ template ในตัวทุกตัว (ต้องไม่เปลี่ยน)

### Added — ปิด project ชั่วคราว
- `infra pause <p>` / `infra resume <p>` — หยุด container แต่เก็บโค้ด / database / volume / backup ไว้ครบ ·
  auto-deploy, refresh (05:00) และ deploy ข้าม project ที่ปิด (เดิมหยุดด้วยมือแล้ว refresh / push เปิดกลับมาเอง) ·
  `infra list` แสดง ⏸ ปิดไว้

### Added — ยามเฝ้า VPS (docs/31)
- `infra watch` (cron ทุกชั่วโมง) — Telegram ทันทีเมื่อ: SSH login จาก IP ใหม่ · authorized_keys / crontab / sudoers /
  sshd_config / systemd unit เปลี่ยน · container นอก compose ค้าง หรือ container ใหม่ที่ privileged / docker.sock ·
  ไฟล์ `.php` ใหม่ใน storage/public หรือ executable ใน /tmp ของ container (webshell) · CPU ค้าง / ส่งข้อมูลออกพุ่ง
  · แต่ละเรื่องแจ้งครั้งเดียว · deploy image ใหม่ไม่เตือน
- รายงานประจำวันให้ Gemini (free tier) เรียบเรียงผ่าน n8n — ส่งแค่ตัวเลขสรุป แนบตัวเลขดิบเสมอ · AI ไม่มีสิทธิ์บนเครื่อง ·
  `infra watch --setup` นำ workflow เข้า n8n ให้ (webhook ต้องมี token) · ลองซ้ำ + สลับ model เมื่อ Gemini คนใช้เยอะ
- `examples/n8n/infra-watch.workflow.json`

### Added — ใช้ง่ายขึ้น (docs/31)
- `install.sh` ตั้ง cron ทั้งหมดให้เอง (auto-deploy · backup · cleanup · refresh · cve-scan · audit) — เดิมต้องสั่ง `infra cron`
  เองแล้วมักลืม · `infra cron --yes` ไม่ถาม
- `infra db-user --all` — ย้ายทุก project ที่ยังใช้ Postgres superuser ในคำสั่งเดียว (ถามก่อน) แล้ว restart ให้ ·
  `db-user.sh <p> --needs` = ตรวจอย่างเดียว
- `cve-scan.sh` ข้ามเองเมื่อ disk ว่าง < `CVE_MIN_FREE_GB` (default 10) แจ้ง Telegram ครั้งเดียว · `CVE_SCAN=0` ปิด

### Fixed
- n8n (template / `install.sh`) ไม่มี `DB_HOST` ใน `.env` (host อยู่ใน compose) → `db-user` / backup ก่อน deploy / audit
  มองไม่เห็น database ของ n8n · project ใหม่จะได้ `DB_USERNAME` ที่ไม่มี role จริง = n8n ต่อ database ไม่ได้
  · อ่าน `DB_POSTGRESDB_HOST` / `${DB_DATABASE:-…}` จาก compose แทน + template n8n มี `DB_HOST=postgres`

### Added — อัปเดตความปลอดภัยอัตโนมัติ + จำกัดความเสียหาย (docs/31)
- `infra refresh [project…]` (`scripts/refresh.sh`) + cron ทุกคืน 05:00 — base image ของ stage ที่รันจริงมีแพตช์ใหม่
  → deploy ให้เอง (PHP / Node / OS ได้แพตช์แม้ไม่มี commit) · อ่าน `ARG` default + `build.dockerfile`/`target` จาก compose ·
  เทียบ layer ของ `APP_IMAGE` กับ base ล่าสุด (ไม่ต้องจดสถานะ) · ข้าม project ที่มี commit ค้าง / deploy ล้ม / smoke ล้ม / rollback อยู่ · `DEPLOY_REFRESH=0` ปิด ·
  `DEPLOY_REFRESH=1` = project ที่ใช้ image จาก registry (เช่น n8n) เทียบ digest · `DEPLOY_DOCKERFILE`
- `infra cve [--notify]` (`scripts/cve-scan.sh`) + cron ทุกเช้า 06:00 — Trivy สแกนทุก image ที่รันอยู่ เฉพาะ
  `CRITICAL,HIGH` ที่มีแพตช์แล้ว → Telegram เฉพาะ CVE ใหม่ พร้อมวิธีแก้ (refresh / Renovate / update) ·
  `CVE_SEVERITY` · `TRIVY_IMAGE` (pin เวอร์ชัน)
- `infra db-user <project>` (`scripts/db-user.sh`) — ย้าย project จาก Postgres superuser ไปใช้ user ของตัวเอง:
  สร้าง role + ให้เป็นเจ้าของ database/ตาราง/sequence/function + ปิด role อื่นไม่ให้ connect + แก้ `.env` + ทดสอบ login
  (เว็บไม่สะดุด — container เปลี่ยนหลัง `infra restart`)
- `examples/renovate/renovate.json` — Renovate สำหรับ repo ของแอป: แพตช์ merge เองตอนตี 1–5 → auto-deploy ·
  minor/major เปิด PR · ไม่หยิบเวอร์ชันที่ออกไม่ถึง 3 วัน (กัน supply-chain) · ไม่ต้องใช้ GitHub Actions
- `infra audit`: ❌ project ต่อ Postgres ด้วย superuser · ⚠️ container ของ project ไม่มี `no-new-privileges` ·
  ⚠️ project ใช้ R2 key ตัวเดียวกับ backup · ⚠️ ไม่มี cron refresh / cve-scan

### Changed
- `infra new` สร้าง **Postgres user แยกต่อ project** (ชื่อตาม project, รหัสสุ่ม) เป็นเจ้าของ database ของตัวเอง —
  เดิมทุก project ใช้ `POSTGRES_USER` (superuser): แอปเดียวโดนเจาะ = ทุก database + สั่งคำสั่งบนเครื่องผ่าน
  `COPY … PROGRAM` · template ใช้ `__DB_USER__` / `__DB_PASSWORD__` แทน `__ROOT:POSTGRES_USER__` ·
  project เดิม: `infra db-user <ชื่อ>` แล้ว `infra restart <ชื่อ>`
- template ทุกตัว: `security_opt: no-new-privileges:true` ทุก service (project เดิมต้องเพิ่มเอง — docs/31)
- `deploy.sh` build ด้วย `--pull` (ได้ base image ล่าสุดทุก deploy) · `DEPLOY_BUILD_PULL=0` ปิด
- `infra restore db` คืนเจ้าของตารางให้ user ของ project หลังโหลด dump (เดิม superuser เป็นเจ้าของ → migrate ครั้งหน้าล้ม
  "must be owner")
- `cleanup.sh` จำกัดขนาด build cache รวม `CLEANUP_CACHE_MAX` (default `4gb`) — เดิมลบแค่ที่ไม่ได้ใช้เกิน 72h:
  เครื่องที่ deploy ทุกวัน cache ไม่เคยแก่พอ โตถึง 12GB · Docker 29+ ใช้ `--max-used-space` (`--keep-storage` ถูกถอด)
- `rollback.sh` จด `.deploy-rolled-back` — refresh ไม่ rebuild commit ที่พังขึ้นไปทับ · deploy ที่สำเร็จลบให้

### Added — ด่านกันพังรอบ deploy (docs/25)
- ตรวจ `.env` ก่อน build: key ที่เพิ่มใหม่ใน `src/.env.example` ตั้งแต่ deploy ล่าสุดแต่ยังไม่มีใน `.env` ของ project
  → หยุด (เว็บเดิมอยู่) · key เก่าที่ขาดแค่เตือน · `DATABASE_URL`/`DB_HOST` = `CHANGE_ME` หยุด · `DEPLOY_ENV_IGNORE` / `DEPLOY_ENV_CHECK=0`
- smoke test (`scripts/smoke.sh`) อัตโนมัติหลังสลับเวอร์ชัน ล้มรอบแรกลองซ้ำหลัง 20s · `DEPLOY_SMOKE=0` / `DEPLOY_SMOKE_PATHS`
- `DEPLOY_AUTO_ROLLBACK=1` — smoke ล้ม → ถอยกลับ `:previous` ให้เอง (template laravel / nextjs / go เปิดให้)
  · `rollback.sh … --yes` ไม่ถามยืนยัน
- Telegram แจ้งทุกผลจาก `deploy.sh` (ทั้ง deploy มือและ auto): ✅ สำเร็จ (`NOTIFY_DEPLOY_SUCCESS=0` ปิด) · ❌ ล้มตอนขั้นไหน
  + เว็บยังเป็นเวอร์ชันเดิมไหม · ⚠️ ขึ้นเว็บแล้วแต่ smoke ล้ม · ↩️ rollback แล้ว — บอก commit / คน commit / มือหรือ auto
- auto-deploy แจ้ง `git fetch` ล้มครั้งเดียว + ตอนกลับมาได้ (เดิมลงแค่ log — auto-deploy หยุดเงียบ)
- `infra list` แสดง ⚠️ smoke ล้ม / 🔌 fetch ล้ม

### Added — ตรวจความปลอดภัย (docs/30)
- `infra audit` (`scripts/audit.sh`) — ตรวจแบบอ่านอย่างเดียว 8 หมวด: SSH · UFW/fail2ban/port ที่เปิด · security update/reboot ·
  สิทธิ์ไฟล์ลับ + รหัสที่ยังเป็น `CHANGE_ME`/สั้น + ไฟล์ลับใน Git · basicauth หน้าแอดมิน + container ที่ publish port ข้าม UFW
  + อายุ cert · container ของ project ที่ privileged/docker.sock + image เก่า · `APP_DEBUG`/`APP_ENV`/`APP_KEY` + DB ภายนอกไม่มี TLS ·
  cron/อายุ backup/off-site/Telegram — ทุกข้อที่ไม่ผ่านบอกคำสั่งแก้ · exit 1 เมื่อมี ❌
- `infra new` สร้าง `projects/<ชื่อ>/.env` เป็นสิทธิ์ 600 (เดิม 664 — user อื่นในเครื่องอ่านรหัส DB ได้ · เครื่องเดิม: `chmod 600 projects/*/.env`)
- `infra cron` ตั้ง `audit.sh --notify` ทุกจันทร์ 08:00 → Telegram เฉพาะเมื่อมี ⚠️/❌ · `infra logs audit`
- docs/30-security-checklist.md — checklist เต็ม (🤖 = ตรวจอัตโนมัติ) + รอบที่ต้องทำ

### Added — ทางถอยของข้อมูล + แจ้งเตือน backup (docs/13)
- `deploy.sh` dump database ของ project ก่อน migrate ทุกครั้ง (`DEPLOY_MIGRATE=1`) → `backup/archives/pre-deploy/<ชื่อ>/`
  · dump ล้ม = ไม่ migrate · `DEPLOY_DB_BACKUP=0` ปิด · `DEPLOY_DB_BACKUP_KEEP` (default 5) · ข้าม `--external-db`
- `infra restore db <project> [ไฟล์]` — ย้อน database ของ project เดียว (project อื่นไม่โดน): dump สถานะปัจจุบันเก็บไว้ก่อนทับ
  · stop container ระหว่างทับ · Postgres ล้าง schema `public` แล้วโหลดใน transaction เดียว
- ข้อความ Telegram ตอน smoke ล้ม / rollback บอกคำสั่งย้อน DB เมื่อมี dump ของ deploy นั้น
- `backup.sh` แจ้ง Telegram เมื่อส่วนไหนล้ม และเมื่อยังไม่ได้ตั้ง off-site (backup อยู่แค่ในเครื่อง) — เดิมลงแค่ log
  · `NOTIFY_BACKUP_SUCCESS=1` = แจ้งตอนสำเร็จด้วย

### Changed
- `deploy.sh` ไม่ fallback เป็น restart แบบเว็บดับอีกแล้ว: ตั้ง `ROLLOUT_SERVICE` แต่ไม่มี docker-rollout + เว็บรันอยู่ → หยุด
  · ยอมดับ: `DEPLOY_ALLOW_DOWNTIME=1 infra deploy <ชื่อ>`
- deploy มือที่ล้มก็จำ `.deploy-failed` (เดิมเฉพาะ auto) — auto-deploy ไม่ลอง commit นั้นซ้ำทุก 2 นาที
- exit code ของ `deploy.sh`: 3 = ขึ้นเว็บแล้วแต่ smoke ล้ม · 4 = rollback แล้ว

### Added
- `infra new <ชื่อ> <laravel|nextjs|go> --external-db` — database อยู่เครื่องอื่น (ต่อผ่าน IP / managed DB):
  ไม่สร้าง database ในเครื่อง · ค่าเชื่อมต่อใน `.env` (`DATABASE_URL` / `DB_HOST`…) เป็น `CHANGE_ME` ให้ตั้งด้วย `infra env`
  · เตือน firewall / TLS / backup ตอนสร้าง · docs/26 หัวข้อ "Database ภายนอก"

### Fixed
- `infra deploy` มือที่รันตอน auto-deploy (cron) กำลัง deploy project เดียวกัน → `git pull` / build / `docker rollout` / migrate
  ซ้อนกัน · `deploy.sh` ถือ lock ต่อ project (`projects/<ชื่อ>/.deploy.lock`): ตัวที่มาทีหลังรอจนตัวแรกจบ
  · `auto-deploy.sh` เจอ project ที่กำลัง deploy อยู่ → ข้ามรอบนั้นแทนการต่อคิว

### Docs
- README หัวข้อ Versioning บอกเวอร์ชันปัจจุบันเป็น v2.14.0 ให้ตรง `VERSION` · README + GUIDE บอกช่วงคู่มือเป็น 00–29

## [2.14.0] - 2026-11-02

### Added
- phpMyAdmin ใน tools stack — `https://mysql.<BASE_DOMAIN>` (`infra up tools phpmyadmin`) สำหรับ project ที่ใช้ MySQL
  · กั้นด้วย basicauth กลาง (`dashboard-auth`) อีกชั้น แล้ว login ด้วย user ของ project หรือ root · `infra secrets` แสดงรหัส

### Fixed
- `infra up <stack> <service…>` เช็ค DNS ทั้ง stack → เปิด pgAdmin ไม่ได้เพราะ record ของ Redis Insight ยังไม่มี
  · ตอนนี้ระบุ service = เช็คเฉพาะชื่อของ service นั้น

## [2.13.0] - 2026-11-02

### Added — คำสั่ง `infra` ตัวเดียวสำหรับงานประจำ
- `scripts/infra` (ลิงก์ที่ `/usr/local/bin/infra`) ครอบทุก script ที่ต้องพิมพ์เอง — พิมพ์จากทุกโฟลเดอร์ ไม่ต้อง
  `cd /opt/infra-stack && ./scripts/…` · ไม่ใส่ชื่อ project = มีตัวเดียวเลือกให้ / หลายตัวให้เลือกจากเลข · `infra` เปล่า = รายการคำสั่ง
  - project: `list` · `new` · `git` · `deploy` · `rollback` (tag default `previous`) · `check` · `logs` · `artisan` · `shell` · `load`
  - ใหม่: `env <p>` (แก้ `.env` แล้วใช้ค่าใหม่ให้เลย) · `restart <p>` (recreate ด้วย `.env` ปัจจุบัน — rollout service หลัก
    เว็บไม่ดับ · `docker compose restart` ไม่อ่าน `.env` ใหม่)
  - ระบบ: `up` / `stop <stack> [service…]` แทน `docker compose --env-file .env -f docker/docker-compose.<stack>.yml …`
    (`up` เช็ค DNS ก่อนเอง) · `update` · `dns` · `logs <container|auto-deploy|backup|install>`
  - `cron` — ตั้ง cron auto-deploy + backup รายคืนที่ยังขาด (เดิมต้อง `crontab -e` วางบรรทัดยาวเอง และ install.sh ไม่ได้ตั้งให้)
  - backup: `backup` · `restore <postgres|mysql|secrets> [ไฟล์]` (ไม่ใส่ = ล่าสุด) · `restore volumes` · `restore-server`
  - database: `psql [db]` · `mysql [db]` · `redis` — ใช้รหัสใน container ไม่ต้องพิมพ์
  - `reset-password n8n` (ลืมรหัส owner — workflow + credentials อยู่ครบ) · `reset-password grafana` (กลับเป็นค่าใน `.env`)
- Tab completion (`scripts/infra-completion.bash`) — คำสั่ง / ชื่อ project / stack / service / template · `harden.sh` ติดตั้งให้
  · เครื่องเดิม: `git pull` แล้ว `infra completion` ครั้งเดียว

### Changed
- `update.sh` รองรับทุก stack (tools / messaging / storage) · `all` อัปเดต stack เสริมที่เปิดอยู่ด้วย
- ข้อความแนะนำใน script, แจ้งเตือน Telegram ของ auto-deploy และเอกสารทั้งหมดใช้ `infra …` แทน `./scripts/*.sh`
  (script เดิมยังอยู่ — cron และคำสั่งเก่าใช้ได้เหมือนเดิม) · docs/13, docs/19 ตั้ง cron ด้วย `infra cron`
- install.sh สรุปท้ายบอก `infra cron` และ `infra` · ข้อความ template ใน deploy.sh / install.sh มี `go` ครบ
- TROUBLESHOOTING หัวข้อลืมรหัสผ่าน: n8n (ดูอีเมล + reset) และ Grafana ใช้ `infra reset-password`

## [2.12.0] - 2026-11-01

### Changed
- `setup-git.sh <project>` (ไม่ใส่ repo) ใช้กับ src/ ที่ `git clone` เองได้: ข้ามการ clone แต่ยังเปิด `build: ./src`
  + ตั้ง `APP_IMAGE` (เดิมจบทันทีว่า "เป็น git clone อยู่แล้ว" → build ไม่เปิด) · ตรวจว่า `git fetch` ได้โดยไม่ถามรหัส
  (cron ไม่มีคนพิมพ์ token) และ branch track remote — ไม่ผ่าน = หยุดพร้อมวิธีแก้ · ซ่อน token ใน URL ตอนแสดงผล
- docs/19 หัวข้อ "clone เองก็ได้" + ตารางเทียบ deploy key / fine-grained token / key ส่วนตัว

## [2.11.1] - 2026-11-01

### Docs
- เอกสารทุกจุดตาม flow ปัจจุบัน: `setup-git.sh` → deploy ครั้งแรก (project ใหม่ถาม seed) → push main = auto-deploy
  + seed เอง — GUIDE, README, TODO, projects/README, templates laravel/nextjs/go, docs/15, 16, 26, 28, 29
- log ทั้งหมดอยู่ `/opt/infra-stack/logs/` (gitignored, ไม่ต้อง sudo) — docs/13 + backup/README เลิกใช้ `/var/log/infra-*.log`
  (deploy สร้างไฟล์ใน /var/log เองไม่ได้ → cron ล้มเงียบ) · GUIDE 5.3 เพิ่มวิธีดูผล auto-deploy

### Fixed
- `secrets-restore.sh` สร้าง `logs/` ให้หลัง restore crontab — เครื่องใหม่ไม่มีโฟลเดอร์นี้ cron จะเขียน log ไม่ได้

## [2.11.0] - 2026-11-01

### Changed — seed: project ใหม่ถามก่อน · push ใหม่ seed เอง
- `lib/deploy-db.sh`: project เดิม (มี `.deploy-seeders.sha256`) ที่ seeder เปลี่ยน → **seed เองเลย** ทั้ง auto-deploy
  และ deploy มือ (เดิม v2.10.0: auto-deploy พักทุกครั้งที่ seeder เปลี่ยน) · project ใหม่บนเครื่อง (ยังไม่มีไฟล์นั้น)
  → ถาม `[y/N]` เหมือนเดิม · `DEPLOY_AUTO_SEED=0` = กลับไปถามทุกครั้งที่ seeder เปลี่ยน (default เปิด)
- `auto-deploy.sh` พักรอคำตอบเฉพาะ project ใหม่ที่ยังไม่เคยตอบเรื่อง seed (หรือ `DEPLOY_AUTO_SEED=0` + แก้ seeder)
  · project ที่ไม่มีไฟล์ seeder ใน repo ไม่พัก
- ตรวจแล้ว: seeder ที่รันบน production ของ project ที่ deploy อยู่ใช้ `firstOrCreate` / `updateOrCreate`
  (seeder ที่ `create()` ตรง ๆ รันเฉพาะ local/testing) — seed ซ้ำไม่สร้างข้อมูลซ้ำ

## [2.10.0] - 2026-11-01

### Changed — auto-deploy ถามก่อนเมื่อ commit แก้ seeder
- `auto-deploy.sh` เจอ commit ที่แก้ไฟล์ใน `DEPLOY_SEED_PATHS` (เทียบ `git diff` กับ commit ที่ขึ้นเว็บ — รู้ก่อน build)
  → **ไม่ deploy** พักรอคำตอบ: เขียน log + แจ้ง Telegram ครั้งเดียวต่อ commit (`.deploy-waiting`) แล้วให้คนรัน
  `./scripts/deploy.sh <project>` ซึ่งถาม seed y/N (หรือ `--seed` / `--no-seed`) · deploy ผ่านแล้วล้างสถานะพักให้
  · เดิม: deploy โค้ดไปเลยแต่ข้าม seed (เตือนแค่ใน log) · project ที่ตั้ง `DEPLOY_AUTO_SEED=1` ไม่พัก

### Added
- `scripts/lib/notify.sh` — แจ้งเตือน Telegram จาก `NOTIFY_TELEGRAM_BOT_TOKEN` + `NOTIFY_TELEGRAM_CHAT_ID`
  ใน `.env` กลาง (ไม่ตั้ง = เงียบ) · auto-deploy แจ้งเมื่อพักรอคำตอบ และเมื่อ deploy ล้ม

## [2.9.0] - 2026-11-01

### Added — auto-deploy + migrate/seed ทุก stack
- `scripts/setup-git.sh <project> <owner/repo> [branch]` — เชื่อม project กับ GitHub: repo public clone ผ่าน https,
  repo private สร้าง deploy key อ่านอย่างเดียว + host alias แล้วโชว์ key + ลิงก์หน้า Deploy keys (รันซ้ำหลังกด Add)
  · host key ของ GitHub จาก api.github.com/meta · clone เข้า `src/` (เดิมเก็บ `src.prev/`) · ตรวจ Dockerfile
  · เปิด `build: ./src` · แก้ `APP_IMAGE` placeholder
- `scripts/lib/deploy-db.sh` — migrate + seed ตอน deploy สำหรับทุก stack ผ่าน `.env` ของ project:
  `DEPLOY_MIGRATE_CMD` / `DEPLOY_SEED_CMD` (`none` = ไม่ seed) / `DEPLOY_SEED_PATHS` / `DEPLOY_TOOLS_TARGET`
  (build stage ใน Dockerfile ที่มีเครื่องมือ migrate เช่น prisma CLI) / `DEPLOY_AUTO_SEED=1` (auto-deploy seed เอง)
  · ค่า default = Laravel → project Laravel เดิมไม่ต้องแก้
- template `go` (alpine, `/healthz`, `server migrate` / `seed`, drain) + `examples/go-app/` ตัวอย่าง app ครบข้อตกลง
  · `create-project.sh … go [--mysql]` · docs/29-deploy-go.md
- template `nextjs`: `DEPLOY_*` สำหรับ Prisma (`prisma migrate deploy` ผ่าน stage `migrate`) + `DB_DATABASE`
  → `create-project.sh` สร้าง database ให้ (เดิมต้องสร้างเอง)

### Changed
- `auto-deploy.sh`: `flock` กันรันซ้อน (deploy ใช้ 1–2 นาที > รอบ cron) · เทียบ branch กับ commit ที่ขึ้นเว็บแล้ว
  (`.deploy-commit` — deploy.sh เขียนเมื่อสำเร็จ) แทน HEAD ที่ pull แล้วแต่ build อาจล้ม · commit ที่ deploy ล้ม
  จำใน `.deploy-failed` ไม่ลองซ้ำทุก 2 นาที · log แนะนำ `/opt/infra-stack/logs/` (ไม่ต้อง sudo)
- docs/19 เขียนใหม่ตาม setup-git.sh · docs/16, 25, 26 ตาม migrate ทุก stack

## [2.8.1] - 2026-11-01

### Fixed
- rolling deploy ทำ request หลุด: `docker rollout` stop container เก่าทันทีที่ตัวใหม่ healthy ขณะที่ Traefik
  ยังส่ง request ให้ตัวเก่า (วัดบน VPS จริง: ยิงทุก 0.5s ระหว่าง deploy → 1/100 ได้ `000` ซ้ำ 2 ครั้ง)
  → templates laravel/nextjs: healthcheck ล้มเมื่อมี `/tmp/drain` + label
  `docker-rollout.pre-stop-hook=touch /tmp/drain && sleep 35` → ตัวเก่าหลุดจาก Traefik ก่อนถูก stop
  (วัดหลังแก้: 210/210 ได้ 200) · deploy นานขึ้น ~35s · มีผลตั้งแต่ deploy ครั้งที่ 2 (rollout อ่าน label จากตัวเก่า)
  · project เดิม: แก้ compose ตาม docs/25 หัวข้อ Drain

## [2.8.0] - 2026-11-01

### Added
- Grafana dashboard มากับระบบ (provisioned โฟลเดอร์ InfraStack): **Node Exporter Full** (1860) และ
  **Docker monitoring** (193) ใน `monitoring/dashboards/` — ไม่ต้อง import เอง · อ้าง data source ด้วยชื่อ
  `Prometheus` (ไม่ใช่ uid ที่สุ่มต่อเครื่อง) จึงใช้ได้ทุกเครื่อง
- `monitoring/dashboards/README.md`: วิธีเพิ่ม dashboard ให้ใช้ได้ทุกเครื่อง · docs/09: ดู log ผ่าน Loki

### Fixed
- import 193 เองใน UI ได้ทุก panel เป็น N/A / สามเหลี่ยมแดง: panel อ้าง `${DS_PROMETHEUS}` แต่ dashboard เก่าตัวนี้
  ไม่มีช่องเลือก data source ตอน import — ตัวที่ provision ผูก Prometheus ไว้แล้ว

## [2.7.1] - 2026-11-01

### Security
- Traefik: `sysctls: net.mptcp.enabled=0` — ปิด MPTCP ใน namespace ของ Traefik ซึ่งเปิดเองเพราะ build ด้วย
  Go ≥ 1.24 · listener MPTCP คือทางที่ exploit CVE-2026-98432 (Linux TCP use-after-free, CVSS 9.8, ยิงจาก
  เน็ตได้ root) ใช้ ขณะที่ Ubuntu 24.04 ยังไม่ออก kernel ที่แก้ · ลดความเสี่ยงเท่านั้น ยังต้องอัปเดต kernel + reboot
- docs/02-security.md: วิธีอัปเดต kernel + reboot และการเทียบกับประกาศ Ubuntu แทนเลข kernel.org

## [2.7.0] - 2026-11-01

### Added — ทดสอบ project บน VPS
- `scripts/smoke.sh <project> [path…]` — smoke test อ่านอย่างเดียว: container รัน/healthy, service ที่ค้าง
  image เก่า, health endpoint 200 + หน้าแรก < 500 ผ่าน Traefik ของเครื่องเอง (`--resolve` ใช้ได้ก่อนย้าย DNS),
  cert, error ใน log 15 นาทีล่าสุด, migration ค้าง (Laravel) · queue ที่ restart ตามรอบ `--max-time` ไม่นับเป็นปัญหา
- `scripts/load-src.sh <project> <tar.gz>` — แทน `src/` ด้วย `git archive` (project ที่ src ไม่ใช่ git clone)
  ตรวจว่ามี Dockerfile ที่ compose ใช้ก่อนสลับ เก็บของเดิมไว้ที่ `src.prev/`
- docs/28-testing-on-vps.md — คู่มือสำหรับคนและ AI agent: ทำได้เลย / ต้องถามเจ้าของ / ห้าม
  (เช่น `artisan test` บน production ล้าง database จริงผ่าน `RefreshDatabase`)

## [2.6.0] - 2026-10-31

### Added — MySQL ทางเลือก
- `create-project.sh <name> <laravel|nextjs> --mysql` — สำหรับ app ที่เขียนมากับ MySQL (XAMPP):
  สุ่ม `MYSQL_ROOT_PASSWORD` ถ้ายังไม่มี, เปิด MySQL 8.4 stack (`docker/docker-compose.mysql.yml`)
  ถ้ายังไม่เปิด, สร้าง database + user ต่อ project ที่มีสิทธิ์เฉพาะ database ตัวเอง แล้วเขียน `DB_*` /
  `DATABASE_URL` ลง `.env` ของ project · MySQL ไม่เปิดตอนติดตั้ง (เครื่องที่ไม่ใช้ไม่เสีย RAM)
- backup: `mysql-backup.sh` (`mysqldump --single-transaction` + off-site) อยู่ใน `scripts/backup.sh`;
  `mysql_data` ไม่ถูก copy เป็นไฟล์ใน volumes-backup · `mysql-restore.sh` และ `restore-server.sh`
  เปิด MySQL + restore ให้เมื่อ backup มี dump · `update.sh mysql`
- docs/27-mysql.md

## [2.5.1] - 2026-10-31

### Fixed
- `deploy.sh` recreate service ที่ยังรัน image เก่าหลัง deploy (queue / scheduler ฯลฯ): `docker compose up -d`
  ไม่ recreate เมื่อ tag ใน compose เท่าเดิม (`APP_IMAGE=x:latest`) แม้ image ข้างในเปลี่ยน → job และ cron
  รันโค้ดเก่าค้างไว้ (เจอบน VPS จริง: app ใหม่ แต่ queue/scheduler ยังเป็น image ก่อน deploy)
  ตอนนี้เทียบ image ของแต่ละ container กับที่ tag ชี้ แล้ว `up -d --force-recreate --no-deps` เฉพาะตัวที่ค้าง

## [2.5.0] - 2026-10-31

### Added — seed ตอน deploy แบบถามก่อน
- `deploy.sh` หลัง migrate (project ที่มี `DEPLOY_MIGRATE=1`) เทียบ hash ของ `database/seeders/` ใน image ใหม่
  กับครั้งล่าสุด → ครั้งแรกหรือ seeder ใหม่/แก้ไข จะโชว์ไฟล์แล้วถาม `รัน db:seed ด้วยไหม? [y/N]`
  (`db:seed --force` เติมข้อมูล ไม่ล้าง DB) · ตอบ N = จำไว้ ไม่ถามซ้ำจนกว่าจะเปลี่ยน · auto-deploy
  (ไม่มีคนตอบ) ไม่ seed เอง แค่เตือนใน log · `--seed` / `--no-seed` รัน/ข้ามโดยไม่ถาม
- template Laravel / docs 15, 25, 26 / `create-project.sh` อธิบายว่า migrate + seed เกิดตอน deploy
  (ตอน create-project ยังไม่มีโค้ดและ image ให้รัน) และ seeder ต้องรันซ้ำได้

### Fixed
- `deploy.sh` build จาก `src/` ที่ copy มาเอง (ไม่ใช่ git clone) แทนการ `docker compose pull`
  ที่ล้มด้วย "pull access denied" (เจอตอน deploy laravel-starter บน VPS จริง)

## [2.4.0] - 2026-10-31

### Changed — ติดตั้งด้วยคำสั่งเดียว เข้าเครื่องครั้งเดียว
- ใหม่ `prepare.sh` (root, `curl … | bash`): ช่วง A — clone → `harden.sh` → ถาม "เริ่มติดตั้งต่อเลยไหม"
  แล้ว `su - deploy` รัน `install.sh` (ช่วง B) ให้ใน session เดียว ไม่ต้อง logout/login
- `harden.sh` ทำ user ให้เสร็จก่อนงานอื่น: ถามรหัส sudo ของ deploy + ให้วาง SSH public key
  (ถ้า login ด้วยรหัสผ่าน, ตรวจด้วย `ssh-keygen -l`) + ใส่ group `docker` ล่วงหน้า + ติด Docker;
  ข้อความยาวของ apt / Docker ลง `/var/log/infra-prepare.log` ล้มเมื่อไหร่โชว์ท้าย log
- `install.sh` รอบเดียวจบ: ถามโดเมน / อีเมล / ติดตั้ง n8n ไหม แทนการ `nano .env`; ไม่อยู่ใน group
  docker ของ session → รันตัวเองใหม่ผ่าน `sg docker` แทนการบอกให้ login ใหม่; เปิด Portainer,
  database, monitoring, n8n ก่อน แล้วโชว์ตาราง DNS ที่ต้องสร้าง รอ (`check-dns.sh --wait`) จนครบ
  ค่อยเปิด Traefik — DNS ไม่ต้องสร้างล่วงหน้าอีก และไม่โดน Let's Encrypt แบน; Ctrl+C = รอต่อเบื้องหลัง
  แล้วเปิด HTTPS เองเมื่อพร้อม; จบด้วยสรุป URL / รหัส / ของที่ต้องจด; อัตโนมัติไม่ถาม:
  `INFRA_DOMAIN=… INFRA_EMAIL=… [INFRA_N8N_DOMAIN=…] ./install.sh`
- Portainer: `install.sh` สร้าง admin ผ่าน API ทันทีด้วย `PORTAINER_ADMIN_PASSWORD` (ใหม่ใน `.env`)
  — ไม่ต้องแข่งกับเวลา 5 นาที
- `check-dns.sh` แสดงเป็นตาราง Type / Name / IPv4 / สถานะ, รับชื่อเต็ม (เว็บของ project), `--wait`,
  `--list`; ถาม 1.1.1.1 ผ่าน DNS-over-HTTPS ตรง ๆ (systemd-resolved จำ "ไม่มีชื่อนี้" ได้นานถึง 30 นาที)
- template n8n: `N8N_ENCRYPTION_KEY=__GENERATE__` — `create-project.sh` สุ่ม secret ให้ (token ใหม่)
- ใหม่ `infra status` (container + DNS + HTTPS) และ `infra secrets` (รหัสทั้งหมด) ที่ `/usr/local/bin/infra`
- `restore-server.sh` ตั้ง `SKIP_DNS_CHECK=1` — ระหว่างย้ายเครื่อง DNS ยังชี้เครื่องเดิม cert มาจาก acme.json
- docs: INSTALL.md เขียนใหม่ตาม flow คำสั่งเดียว (9 ขั้น), TROUBLESHOOTING แยกช่วง A / ช่วง B,
  README / GUIDE / TODO / docs 00, 02, 03, 05, 11, 13, 17 และ scripts/README ปรับตาม

**อัปเกรดเครื่องเดิม:** `git pull` แล้ว `./install.sh` — `.env` เดิมไม่ถูกถามซ้ำ, เติม
`PORTAINER_ADMIN_PASSWORD` / `INFRA_N8N_DOMAIN` ให้ (Portainer ที่มี admin อยู่แล้วไม่ถูกแตะ) และ
install.sh จะเปิด database + monitoring ด้วยถ้ายังไม่ได้เปิด

### Fixed — จากการติดตั้งจริงบน VPS ใหม่ (2026-10-31)
- `harden.sh` ไม่ล็อกตัวเองออกอีก: ถามรหัส sudo ของ `deploy` ให้เลย (ถ้ารันใน terminal) และ
  ปิด root login เฉพาะเมื่อ `deploy` มีรหัสแล้ว — ถ้าไม่มี (เช่นรันผ่าน ssh แบบไม่ interactive)
  root ยังเข้าได้ด้วย key เท่านั้นพร้อมคำเตือน เดิม root ถูกปิดทั้งที่ `deploy` sudo ไม่ได้ → ต้องแก้ผ่าน VNC
- `harden.sh` โอน repo ที่ clone ด้วย root ให้ `deploy` เอง (เฉพาะตอนยังเป็นของ root)
- `check-dns.sh` เช็คว่า record ชี้มา**เครื่องนี้** ไม่ใช่แค่มีชื่อ — ชี้ไป IP อื่นจะหยุดและบอก IP ที่เจอ
  (เดิม BASE_DOMAIN ซ้ำกับเครื่องเก่าแล้วผ่าน), Proxied ผ่าน Cloudflare เตือนให้ตรวจ IP ใน dashboard
  และข้อความ error ใส่ IP จริงของเครื่องแทน `<IP ของ VPS>`
- templates: comment `__ROOT:KEY__` ใน `.env.example` ทำให้ `create-project.sh` เตือน
  `ไม่มีค่าใน .env กลาง: KEY` ทุกครั้ง → เปลี่ยนเป็น `__ROOT:<ชื่อค่า>__`

### Added — คู่มือสำหรับมือใหม่
- `docs/INSTALL.md` คู่มือติดตั้งทีละขั้นตั้งแต่เช่า VPS, ย้ายโดเมนเข้า Cloudflare, เปิด terminal,
  ทำ SSH key (Windows + Mac), ใช้ nano จนเปิดหน้าแอดมินครบ — ทุกขั้นบอกว่าสำเร็จแล้วจะเห็นอะไร
- `docs/TROUBLESHOOTING.md` รวมอาการที่เจอบ่อยตามลำดับขั้นติดตั้ง พร้อมวิธีแก้และวิธีกู้รหัสผ่าน
- README / GUIDE / TODO / docs/00 ชี้มาที่ INSTALL.md เป็นจุดเริ่มต้นเดียว; docs/11 แนะนำ
  เมฆเทาตอนขอ cert ครั้งแรก

### Fixed — จุดที่ทำให้ติดตั้งบนเครื่องใหม่ล้ม
- watchtower: `DOCKER_API_VERSION` 1.40 → 1.44 (Docker 29 รับขั้นต่ำ 1.44 — 1.40 restart loop)
- postgres: network `backend` เป็น `external` เหมือน service อื่น (สร้างโดย install.sh)
- `install.sh` หยุดถ้า `BASE_DOMAIN` / `ACME_EMAIL` ยังเป็น example.com และเตือนรหัสผ่าน
  `CHANGE_ME` ที่ต้องตั้งก่อน start database stack ครั้งแรก
- `create-project.sh` สร้าง database ของ project (`DB_DATABASE`) ให้อัตโนมัติถ้า postgres
  รันอยู่ — เดิม deploy แรกล้มที่ migrate "database does not exist"
- README quick start ขั้นที่ 5 ใช้ `deploy.sh` แทน `docker compose up -d` ตรง ๆ

### Fixed — installer / hardening
- `install.sh` ตอนยังไม่มี `.env`: สร้างจาก example (chmod 600) แล้ว**หยุด**ให้แก้และรันซ้ำ
  — เดิมรอ Enter ซึ่งแก้ไฟล์ใน terminal เดียวกันไม่ได้
- `harden.sh` รันซ้ำได้จริง: copy key ของ root ให้ deploy เมื่อ deploy ยังไม่มี key
  (เดิม copy เฉพาะตอนสร้าง user → เพิ่ม key ทีหลังแล้วรันซ้ำ ก็ยังข้ามการปิด password login)
- `harden.sh` เขียน `sshd_config.d/00-infra-hardening.conf` กัน `50-cloud-init.conf`
  (`PasswordAuthentication yes`) ชนะค่าที่แก้ใน `sshd_config` + `sshd -t` ก่อน restart
- `harden.sh` ติดตั้ง `apache2-utils` (`htpasswd`) สำหรับสร้าง basicauth hash

### Fixed — Redis / backup
- redis.conf: `maxmemory-policy allkeys-lru` → `volatile-lru` — เดิม RAM เต็มแล้ว job ใน
  queue (ไม่มี TTL) ถูกลบเงียบ ๆ ได้ เครื่องเดิม: `git pull` แล้ว `docker restart redis`
- backup scripts เลิก `source .env` — อ่านทีละ key แทน (รหัสผ่านที่มี `$` ช่องว่าง `&`
  ทำ cron backup ล้มด้วย unbound variable); `volumes-backup.sh` อ่าน `BACKUP_KEEP_DAYS` จาก `.env` ด้วย

### Fixed — rollback ค้าง tag `:previous`
- `rollback.sh` retag image เป้าหมายเป็น `APP_IMAGE` แทนการแก้ `.env` — เดิม `.env`
  ค้าง `APP_IMAGE=…:previous`: deploy ถัดไป (build) เขียนทับ `:previous` จน image ดีหาย
  และโหมด registry `pull …:previous` ล้ม; และไม่ `docker compose pull` (ดึง :latest ตัวพังกลับมา)
- เครื่องที่เคย rollback ด้วยเวอร์ชันเก่า: แก้ `APP_IMAGE` ใน `projects/<name>/.env` กลับเป็น tag เดิม

### Docs — เอกสารให้ตรงกับโค้ด
- ลำดับติดตั้งเดียวกันทุกที่ (README / GUIDE / TODO): SSH key + DNS ก่อน → clone ลง
  `/opt/infra-stack` → harden (root) → `.env` + `install.sh` ด้วย user deploy
- docs/11 ตาราง DNS ต่อ stack (เดิมขาด `traefik`, `servers` ฯลฯ → ACME ล้ม/rate limit)
- deploy docs: สร้าง `APP_KEY` ด้วย openssl (ก่อน deploy ยังไม่มี container ให้ artisan),
  ต้องตั้ง `APP_IMAGE`, clone ผ่าน deploy-key host alias, ใช้ `deploy.sh` ครั้งแรก,
  เลิกสั่ง `CREATE DATABASE` ซ้ำกับ create-project, ชื่อ volume n8n จริง `<p>_<p>_data`
- README ของ service สั่งผ่านไฟล์ stack (เดิม `cd services/x && up` ชนชื่อ container),
  แก้ชื่อ volume `postgres_data` / `portainer_data`, beszel-agent ผ่าน monitoring stack

### Changed — Traefik static config ย้ายเข้า compose `command:`
- ลบ `services/traefik/traefik.yml` — ACME email อ่านจาก `ACME_EMAIL` ใน `.env` ผ่าน CLI flag
- `install.sh` เลิก `sed` แก้ไฟล์ที่อยู่ใน Git (เดิมทำให้ `git status` ไม่ clean และ
  `git checkout -- traefik.yml` ก่อน pull ทำ email กลับเป็น example.com)

### Changed — แยก compose project ต่อ stack + pin ชื่อ volume
- ทุก stack มี project ของตัวเอง (`infra-core`, `infra-database`, `infra-monitoring`,
  `infra-tools`, `infra-messaging`, `infra-storage`) — เลิก WARN orphan ข้าม stack
  และ `--remove-orphans` ของ stack หนึ่งไม่ลบ container ของ stack อื่นอีกต่อไป
- named volume ทั้ง 17 ตัว pin ชื่อเป็น `<name>` (เดิม `docker_<name>`)
- postgres-exporter แยก user/pass ออกจาก DSN — รหัสผ่านที่มี `@ : / # ?` ไม่ทำ DSN พัง

### Changed — ติดตั้งได้เองโดยไม่ต้องมีพื้นฐาน
- `install.sh` สุ่มรหัสให้ทุก `*_PASSWORD=CHANGE_ME` ใน `.env` (hex 48 ตัว — ใส่ใน URL/DSN ได้)
  ข้ามตัวที่ data volume มีอยู่แล้ว (postgres/grafana/pgadmin/rabbitmq จำรหัสตอน init ครั้งแรก)
  — มือใหม่แก้ `.env` แค่ `BASE_DOMAIN` + `ACME_EMAIL` และไม่มีทาง start database ด้วย `CHANGE_ME`
- basicauth กลาง `dashboard-auth@file` สำหรับ Traefik dashboard / Netdata / Dozzle / Redis Insight:
  `install.sh` สร้าง `services/traefik/dynamic/auth.yml` (gitignored) จาก `DASHBOARD_USER` /
  `DASHBOARD_PASSWORD` ใน `.env` — เลิกให้คนรัน `htpasswd` แล้วแก้ compose + escape `$`→`$$` เอง
  (และ compose ไม่ถูกแก้บนเครื่องอีก → `git pull` ไม่ชน)
- `scripts/check-dns.sh <stack…>` (ใหม่): อ่าน `Host(…)` จาก compose ของ stack แล้วเช็คว่าทุก
  subdomain resolve ได้ — `install.sh` เช็ค core ก่อน start, ขาดตัวไหนหยุดและบอกวิธีสร้าง record
  (กัน ACME ล้มซ้ำจน Let's Encrypt แบน ~1 ชม.) ข้ามได้ด้วย `SKIP_DNS_CHECK=1`
- `harden.sh` รัน apt แบบ non-interactive (`DEBIAN_FRONTEND=noninteractive`, `NEEDRESTART_MODE=a`,
  `--force-confold`) — เลิกหน้าจอม่วงของ needrestart / dpkg conffile ที่ค้างกลางทาง
- เอกสารบอกเวลารอ DNS (ย้าย nameserver ไป Cloudflare อาจหลายชั่วโมง) แยกจาก "10–15 นาที"

### Changed — Backup / Disaster Recovery กู้ทั้งเครื่องได้จริง
- `volumes-backup.sh` backup **ทุก** named volume ในเครื่องแทนรายการตายตัว 4 ตัว (เดิมขาด minio,
  rabbitmq, beszel, pgadmin, volume ของ project เช่น n8n) — ข้าม `postgres_data` (ใช้ `pg_dumpall`),
  `docker_*`, volume ไม่มีชื่อ และ `BACKUP_EXCLUDE_VOLUMES` (default: metrics/log history)
- `secrets-backup.sh` (ใหม่): `.env`, `projects/*` (ยกเว้น src/data), `acme.json`, alertmanager token,
  deploy keys, crontab → gpg AES256 ด้วย `BACKUP_ENCRYPTION_PASSWORD` (install.sh สุ่มให้ + เตือนให้จด)
  — เดิมไม่มีการ backup secrets เลย: restore ข้อมูลได้แต่ไม่มีรหัสผ่าน/cert
- `offsite.sh` (ใหม่): ทุกไฟล์ขึ้น `r2:<bucket>/<BACKUP_HOST>/<kind>/` + ตรวจขนาดหลัง upload,
  เตือนดังเมื่อยังไม่ตั้ง — เดิมมีแค่ postgres ขึ้น R2 (volume อยู่บนดิสก์เดียวกับเครื่อง) และไม่ตรวจผล
- `scripts/backup.sh` รันทั้ง 3 ส่วนต่อกันแม้ส่วนแรกล้ม แล้ว exit 1 พร้อมบอกส่วนที่ล้ม; cron เหลือบรรทัดเดียว
- `postgres-restore.sh`: ตรวจ gzip ก่อน, แยก "already exists" ที่ปกติออก แล้ว **ล้มเมื่อมี error จริง**
  (เดิมจบ "done" เสมอ) — เก็บ log ข้างไฟล์ backup; เพิ่ม `--yes`
- `volumes-restore.sh`, `secrets-restore.sh` (ใหม่) — ไม่ทับ volume ที่มีข้อมูล / `.env` เดิมเก็บเป็น
  `.env.before-restore-*` / ไม่ทับ `~/.ssh` ที่มีอยู่
- `scripts/restore-server.sh` (ใหม่): กู้ทั้งเครื่องลง VPS ใหม่จาก R2 หรือโฟลเดอร์ local —
  secrets → volumes → core → database + PostgreSQL → stack ที่เครื่องเดิมเปิดไว้ แล้วบอกขั้น
  deploy project + ทดสอบด้วย `curl --resolve` ก่อนย้าย DNS (cert เดิมจาก acme.json ใช้ได้ทันที)
- `harden.sh` ติดตั้ง `gnupg`

### ⚠️ Upgrade notes — เครื่องที่ติดตั้งก่อนเวอร์ชันนี้ (ทำครั้งเดียว)
container เดิมอยู่ใต้ project `docker` และ volume ชื่อ `docker_<name>` — ถ้า up เลยจะชน
ชื่อ container หรือได้ volume ใหม่ที่ว่างเปล่า ให้รัน `./scripts/migrate-volumes.sh`
(ใหม่) ก่อน up stack — ขั้นตอนเต็มใน `docker/README.md`

basicauth: hash ที่เคยแก้เองใน compose ของ traefik/netdata/dozzle/redisinsight ถูกแทนด้วย
`DASHBOARD_PASSWORD` ใน `.env` (รหัสเดียวทุกหน้า) — `git checkout --` 4 ไฟล์นั้นก่อน `git pull`
แล้วรัน `./install.sh` (เติม `DASHBOARD_*` ลง `.env` + สุ่มรหัสให้ถ้ายังไม่มี)

## [2.3.0] - 2026-07-13

### Added — ดึงค่าจาก .env กลางเข้า project อัตโนมัติ (ลดพิมพ์ซ้ำ + typo)
- `create-project.sh` แทนที่ token `__ROOT:KEY__` ใน project `.env` ด้วยค่าจาก
  `.env` กลางตอนสร้าง (DB/Redis/domain/TZ/R2) — key ที่ไม่มี → CHANGE_ME + เตือน
- template ทุกตัว (laravel/nextjs/n8n/ai-worker) ใช้ `__ROOT:` แทน CHANGE_ME
  ในค่าที่ share กัน; ปล่อยว่างเฉพาะค่า per-project (APP_KEY, encryption key, API key)
- laravel template เพิ่ม `REDIS_CLIENT=predis` เป็น default

### Implementation note (บั๊กที่กันได้ตอนเทสต์)
แทนที่ค่าด้วย bash `${//}` + `shopt -u patsub_replacement` (bash 5.2 ตีความ `&`
เป็น match เหมือน sed) — รองรับรหัสผ่านที่มี `& | \ =` แบบ byte-exact
(sed escape เชื่อถือไม่ได้, nested-regex loop ค้าง — เลี่ยงทั้งคู่)

## [2.2.0] - 2026-07-12

### Added — auto-migrate + rollback (post-mortem จากเว็บดับหลัง push)
- `deploy.sh` รัน `php artisan migrate --force` ก่อน rollout อัตโนมัติเมื่อ
  project มี `DEPLOY_MIGRATE=1` (รันด้วย image ใหม่บน container ชั่วคราว)
- `deploy.sh` tag image ปัจจุบันเป็น `:previous` ก่อน build ใหม่ →
  `rollback.sh <project> previous` ใช้ได้เสมอ (ก่อนหน้านี้ prune ลบ image เก่าทิ้ง)
- template Laravel `.env.example` เพิ่ม `DEPLOY_MIGRATE=1`
- docs/25: post-mortem, ข้อจำกัด healthcheck /up, วิธี health route ที่แตะ DB

### Root cause ที่แก้
push โค้ดที่มี migration ใหม่ → auto-deploy build+deploy โค้ดใหม่ แต่ schema เก่า
→ app คืน 500; healthcheck `/up` ตอบ 200 (เช็คแค่ boot ไม่เช็ค DB) → rolling deploy
คิดว่าสำเร็จ เว็บดับจน migrate มือ

### ต้องทำบน server สำหรับ project เดิม
เพิ่ม `DEPLOY_MIGRATE=1` ใน `.env` ของ Laravel deployments ที่ต้องรัน migration

## [2.1.2] - 2026-07-07

### Fixed — จากการ deploy Laravel จริงครั้งแรก
- ตัวเช็ค docker-rollout ใช้ `docker rollout --help` ซึ่ง exit 0 แม้ไม่มี plugin
  (Docker 29 พิมพ์ help รวม) → install/deploy/rollback เช็คไฟล์ plugin ตรง ๆ แทน
- pgAdmin: Traefik ชี้ port 80 แต่ pgAdmin ย้ายตัวเองไป 8080 เพราะ
  no-new-privileges → แก้ label เป็น 8080
- redis.conf: เลิกปิด FLUSHDB — Laravel `cache:clear`/`optimize:clear` ต้องใช้
  (FLUSHALL/CONFIG ยังปิดอยู่)
- docs/13, 19, TODO: cron ต้อง `sudo touch/chown` ไฟล์ log ใน /var/log ก่อน
  ไม่งั้น cron ล้มเงียบเพราะ deploy เขียนไฟล์ใหม่ใน /var/log ไม่ได้
- docs/13: อธิบาย "already exists" ตอน restore = ปกติ
- docs/15: troubleshooting — Class "Redis" not found (phpredis/predis),
  FLUSHDB, และวิธีย้ายเว็บด้วย temp domain กัน Let's Encrypt rate limit
- docs/04: NXDOMAIN cert spam จาก router ที่ไม่มี DNS record + ทางแก้

### Added
- `scripts/artisan.sh <project> <args>` — รัน artisan จากที่ไหนก็ได้
  (แทน alias ที่หายทุกครั้งที่ ssh ใหม่)

## [2.1.1] - 2026-07-04

### Fixed — จากการติดตั้งจริงครั้งแรก (fresh-install จะไม่เจอปัญหาพวกนี้แล้ว)
- `alertmanager.yml` default เปลี่ยนเป็น receiver "none" ที่ start ผ่านทันที
  (เดิมเป็น CHANGE_ME/chat_id 0 → restart loop แกะกล่อง) — Telegram เป็นบล็อกคอมเมนต์
- `beszel-agent` คอมเมนต์ไว้ default (เดิม start โดยไม่มี KEY → restart loop)
- `install.sh` sync `ACME_EMAIL` จาก .env เข้า `traefik.yml` อัตโนมัติ
  (Let's Encrypt ปฏิเสธ @example.com — ลืมแก้ = ไม่มี cert ทั้งเครื่อง)
- เพิ่ม `.gitattributes` บังคับ LF — กัน Windows checkout ทำ script พังบน Linux
- `docker/README.md`: คำเตือน --remove-orphans + วิธี git pull บนเซิร์ฟเวอร์
- `docs/05`: วิธีหา Portainer setup token จาก log

## [2.1.0] - 2026-07-04

### Added — Zero-Downtime Deployment
- `scripts/deploy.sh`: rolling deploy ด้วย `docker rollout` — เปิด container ใหม่
  รอ healthcheck ผ่านก่อนถอดตัวเก่า; ตัวใหม่พัง = deploy ล้มเฉย ๆ เว็บไม่ดับ
- `scripts/rollback.sh <project> <tag>`: กลับ image tag เก่าแบบ rolling (มี confirmation)
- `install.sh`: ติดตั้ง docker-rollout plugin อัตโนมัติ
- Templates laravel/nextjs: เอา `container_name` ออกจาก service ที่รับ traffic,
  เพิ่ม Docker healthcheck + Traefik healthcheck labels,
  เพิ่ม `ROLLOUT_SERVICE` / `HEALTHCHECK_PATH` ใน .env.example
- `docs/25-zero-downtime.md`: rolling deploy, expand/contract migration, rollback,
  ข้อยกเว้น (n8n/queue/worker), วิธีทดสอบ

### Changed
- `deploy.sh` เลิก restart queue/scheduler ด้วยชื่อ container —
  ใช้ compose recreate ตาม image ที่เปลี่ยนแทน
- docs/15, 16, 19 อัปเดตคำสั่งเป็น `docker compose exec/logs`

## [2.0.0] - 2026-07-04

### Added — Database Tools
- pgAdmin 4 (`services/pgadmin/`) — PostgreSQL UI ผ่าน browser
- Redis Insight (`services/redisinsight/`) — Redis UI (basicauth ผ่าน Traefik)
- Stack ใหม่: `docker/docker-compose.tools.yml`

### Added — Monitoring เต็มระบบ
- postgres-exporter + redis-exporter → Grafana dashboards 9628 / 11835
- Alertmanager → Telegram (`services/alertmanager/`) + Prometheus alerting config
- Loki + Promtail (`services/loki/`) — log aggregation, เลือกแทน ELK
  เพราะกิน RAM น้อยกว่า ~20 เท่า เหมาะเครื่อง 8GB
- Beszel hub + agent (`services/beszel/`) — multi-server monitoring
- Grafana: provision datasource Loki อัตโนมัติ

### Added — v2.0 Platform
- RabbitMQ 3 (`services/rabbitmq/` + `docker-compose.messaging.yml`)
- MinIO self-hosted S3 (`services/minio/` + `docker-compose.storage.yml`)
- AI Worker template (`templates/ai-worker/`) — queue consumer + resource limits

### Added — CI/CD ไม่ใช้ GitHub Actions (ฟรี)
- `scripts/deploy.sh <project>` — build-on-server (มี `src/`) หรือ pull image
- `scripts/auto-deploy.sh` — cron git poll ทุก project → deploy อัตโนมัติ
- Templates laravel/nextjs: เพิ่ม option `build: ./src` (commented)
- `.gitignore`: `projects/**/src/`

### Added — Documentation
- `docs/19-cicd.md` … `docs/24-ai-worker.md`

## [1.0.0] - 2026-07-04

### Added
- Modular service stack: Traefik, Portainer, PostgreSQL 16, Redis 7,
  Netdata, Prometheus, Grafana, Uptime Kuma, Dozzle, Watchtower
- Stack aggregation files: `docker/docker-compose.{core,database,monitoring}.yml`
- Bootstrap scripts: `install.sh`, `scripts/harden.sh`
- Automation: `scripts/{update,backup,restore,create-project}.sh`
- Backup scripts for PostgreSQL and Docker volumes (`backup/scripts/`)
- Project templates: Laravel, Next.js, n8n (`templates/`)
- Environment examples: production / staging / development
- Documentation: `docs/00-introduction.md` … `docs/18-scale.md`,
  plus `architecture.md`, `requirements.md`, `roadmap.md`

### Planned (future versions)
- RabbitMQ, MinIO, ELK stack, AI Worker (v2.x)
- Multi-server monitoring (Beszel)
- Kubernetes migration path (Stage 4)
