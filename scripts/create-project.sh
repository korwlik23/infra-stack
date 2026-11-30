#!/usr/bin/env bash
# สร้าง project ใหม่จาก template ในตัว หรือจาก starter (repo ที่มี deploy/infra-stack/)
# ใช้: ./scripts/create-project.sh <name> <template|starter|suite|owner/repo> [--mysql|--external-db]
#   template ในตัว   laravel | nextjs | go | n8n | ai-worker   (templates/<ชื่อ>/)
#   starter          ชื่อสั้นใน templates/starters.list (เช่น cms-api-go) หรือ owner/repo ตรง ๆ
#                    → clone เข้า projects/<name>/src แล้วใช้ src/deploy/infra-stack/ เป็น template (docs/32)
#   suite            ชุด starter (เช่น cms-go) → สร้าง <name>-api, <name>-admin, <name>-site
#                    + ต่อ URL ข้ามกันให้ + projects/<name>.suite (infra deploy <name> = deploy ทั้งชุด)
#   --mysql        ใช้ MySQL แทน PostgreSQL (laravel/nextjs/go) — เปิด MySQL stack ให้ถ้ายังไม่เปิด
#                  แล้วสร้าง database + user ของ project (สิทธิ์เฉพาะ database ตัวเอง)
#   --external-db  database อยู่เครื่องอื่น (ต่อผ่าน IP / managed DB) — ไม่สร้าง database ในเครื่อง
#                  ค่าเชื่อมต่อใน .env เป็น CHANGE_ME ให้ตั้งเองด้วย infra env <name>
# ผลลัพธ์: projects/<name>/ พร้อม docker-compose.yml + .env (แก้ค่าแล้ว up ได้เลย)
set -euo pipefail
cd "$(dirname "$0")/.."

USAGE="usage: create-project.sh <name> <template|starter|suite|owner/repo> [--mysql|--external-db]"
NAME="${1:?$USAGE}"
TEMPLATE="${2:?$USAGE}"
USE_MYSQL=0
EXTERNAL_DB=0
case "${3:-}" in
  --mysql) USE_MYSQL=1 ;;
  --external-db) EXTERNAL_DB=1 ;;
  "") ;;
  *) echo "$USAGE" >&2; exit 1 ;;
esac
[ -z "${4:-}" ] || { echo "$USAGE" >&2; echo "(--mysql กับ --external-db ใช้พร้อมกันไม่ได้)" >&2; exit 1; }

[[ "$NAME" =~ ^[a-z0-9-]+$ ]] || { echo "ERROR: name must be lowercase [a-z0-9-]" >&2; exit 1; }

# shellcheck source=scripts/lib/starters.sh
. scripts/lib/starters.sh

# ── template มาจากไหน: ในตัว / suite / starter (alias หรือ owner/repo) ──
REPO=""
if [ -d "templates/$TEMPLATE" ]; then
  TPL_DIR="templates/$TEMPLATE"
elif SUITE_MEMBERS="$(starter_suite "$TEMPLATE" 2>/dev/null)"; then
  # shellcheck source=scripts/lib/create-suite.sh
  . scripts/lib/create-suite.sh
  create_suite "$NAME" "$TEMPLATE" "$SUITE_MEMBERS" "${3:-}"
  exit 0
elif REPO="$(starter_repo "$TEMPLATE")" || [[ "$TEMPLATE" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]]; then
  REPO="${REPO:-$TEMPLATE}"
  TPL_DIR="projects/$NAME/src/deploy/infra-stack"
else
  echo "ERROR: ไม่รู้จัก '$TEMPLATE'" >&2
  echo "  template ในตัว: $(find templates -mindepth 1 -maxdepth 1 -type d -printf '%f ' | xargs -n1 | sort | xargs)" >&2
  echo "  starter / suite: $(starter_names | xargs)" >&2
  echo "  หรือ repo ตรง ๆ: owner/repo (ต้องมี deploy/infra-stack/ — docs/32-starters.md)" >&2
  exit 1
fi
if [ -n "$REPO" ] && [ "$USE_MYSQL$EXTERNAL_DB" != 00 ]; then
  echo "ERROR: ${3} ใช้กับ starter ไม่ได้ — ตั้ง database ใน deploy/infra-stack/.env.example ของ repo แทน" >&2; exit 1
fi
if [ "$USE_MYSQL$EXTERNAL_DB" != 00 ] && ! [[ "$TEMPLATE" =~ ^(laravel|nextjs|go)$ ]]; then
  echo "ERROR: ${3} ใช้ได้กับ template laravel / nextjs / go เท่านั้น" >&2; exit 1
fi
# ยอมรับโฟลเดอร์ที่มีอยู่แล้ว (เช่น clone src/ ไว้ก่อน) — แต่ห้ามมี docker-compose.yml ซ้ำ
if [ -f "projects/$NAME/docker-compose.yml" ]; then
  echo "ERROR: projects/$NAME ถูก setup ไปแล้ว (มี docker-compose.yml)" >&2; exit 1
fi
if [ -f "projects/$NAME.suite" ]; then
  echo "ERROR: มี suite ชื่อ $NAME อยู่แล้ว (projects/$NAME.suite) — ใช้ชื่ออื่น" >&2; exit 1
fi
if [ -d "projects/$NAME" ]; then
  echo "ℹ️  projects/$NAME มีอยู่แล้ว — เติมไฟล์จาก template โดยไม่แตะของเดิม (เช่น src/)"
fi

if [ -n "$REPO" ]; then
  # shellcheck source=scripts/lib/starter-repo.sh
  . scripts/lib/starter-repo.sh
  fetch_starter "$NAME" "$REPO" "$TEMPLATE"
fi

mkdir -p "projects/$NAME"
cp -r "$TPL_DIR/." "projects/$NAME/"

# แทนที่ placeholder __PROJECT__ ทุกไฟล์ — ยกเว้น src/ (โค้ดแอปของจริง ห้ามแตะ)
find "projects/$NAME" -type d -name src -prune -o -type f -exec sed -i "s/__PROJECT__/$NAME/g" {} +

# เตรียม .env จาก example
if [ -f "projects/$NAME/.env.example" ]; then
  # สร้างด้วย umask 077 ก่อนเติมรหัส — ไม่มีช่วงที่ไฟล์เป็น 664 (user อื่นในเครื่องอ่านรหัส DB ได้)
  (umask 077 && cp "projects/$NAME/.env.example" "projects/$NAME/.env")
  chmod 600 "projects/$NAME/.env"
fi

# แทน token ใน .env (__ROOT:KEY__ / __DB_USER__ / __GENERATE__ …) — scripts/lib/project-tokens.sh
# shellcheck source=scripts/lib/project-tokens.sh
. scripts/lib/project-tokens.sh
tokens_resolve_root "projects/$NAME/.env"
tokens_db_user "$NAME" "projects/$NAME/.env"
tokens_generate "projects/$NAME/.env"
tokens_suite "projects/$NAME/.env" "${INFRA_SUITE:-}"
tokens_proxy_cidr "projects/$NAME/.env"
tokens_cloudflare_cidrs "projects/$NAME/.env"

# สร้าง database ของ project ใน postgres กลาง (ถ้า template ใช้ DB_DATABASE)
# init SQL ของ postgres รันแค่ครั้งแรก — ไม่สร้างให้ project ใหม่
# ถ้าไม่สร้าง: deploy.sh (DEPLOY_MIGRATE=1) ล้มที่ migrate "database does not exist"
ensure_project_db() {
  local penv="$1" db pguser
  [ -f "$penv" ] && [ -f .env ] || return 0
  db="$(grep -E '^DB_DATABASE=' "$penv" | head -1 | cut -d= -f2- | tr -d ' ' || true)"
  [ -n "$db" ] || return 0
  # ชื่อมาจาก template + NAME ที่ validate แล้ว — กันไว้อีกชั้นก่อนส่งเข้า SQL
  [[ "$db" =~ ^[a-z0-9_-]+$ ]] || { echo "⚠️  ข้ามการสร้าง database: ชื่อ '$db' ไม่ถูกต้อง"; return 0; }
  if [ "$(docker inspect -f '{{.State.Running}}' postgres 2>/dev/null || true)" != "true" ]; then
    echo "⚠️  postgres ไม่ได้รันอยู่ — เปิด postgres แล้วสร้าง database + user ของ project ทีหลัง:"
    echo "    docker exec -i postgres psql -U <POSTGRES_USER> -c 'CREATE DATABASE \"$db\";'"
    echo "    infra db-user $NAME"
    return 0
  fi
  pguser="$(grep -E '^POSTGRES_USER=' .env | head -1 | cut -d= -f2- | tr -d ' ' || true)"
  pguser="${pguser:-infra}"
  if [ "$(docker exec postgres psql -U "$pguser" -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname = '$db'")" = "1" ]; then
    echo "ℹ️  database '$db' มีอยู่แล้ว"
  else
    # quote ชื่อ — รองรับชื่อ project ที่มี - (เช่น my-app_db)
    docker exec postgres psql -U "$pguser" -d postgres -c "CREATE DATABASE \"$db\";" >/dev/null
    echo "✅ created database '$db'"
  fi
  # user ของ project (ตาม DB_USERNAME / DATABASE_URL ใน .env) + เป็นเจ้าของ database นี้
  ./scripts/db-user.sh "$NAME" --quiet
}

# ── MySQL (--mysql) — database + user ต่อ project ใน MySQL กลาง ──
# user แยกต่อ project (ไม่ใช้ root) → project หนึ่งหลุด อ่าน database ของ project อื่นไม่ได้
setup_mysql_db() {
  local penv="projects/$NAME/.env" root_pw db user pw
  root_pw="$(grep -E '^MYSQL_ROOT_PASSWORD=' .env 2>/dev/null | head -1 | cut -d= -f2- || true)"
  if [ -z "$root_pw" ] || [ "$root_pw" = "CHANGE_ME" ]; then
    root_pw="$(openssl rand -hex 24)"
    sed -i '/^MYSQL_ROOT_PASSWORD=/d' .env
    printf 'MYSQL_ROOT_PASSWORD=%s\n' "$root_pw" >> .env
    echo "✅ สร้าง MYSQL_ROOT_PASSWORD ใน .env กลาง (backup ด้วย infra backup)"
  fi
  if [ "$(docker inspect -f '{{.State.Running}}' mysql 2>/dev/null || true)" != "true" ]; then
    echo "[create-project] เปิด MySQL stack…"
    docker compose --env-file .env -f docker/docker-compose.mysql.yml up -d
  fi
  for _ in $(seq 1 60); do
    [ "$(docker inspect -f '{{.State.Health.Status}}' mysql 2>/dev/null || true)" = "healthy" ] && break
    sleep 2
  done
  if [ "$(docker inspect -f '{{.State.Health.Status}}' mysql 2>/dev/null || true)" != "healthy" ]; then
    echo "❌ mysql ไม่ healthy ใน 2 นาที — ดู: docker logs mysql --tail 50" >&2; exit 1
  fi

  db="${NAME}_db"
  user="${NAME:0:32}"                 # MySQL จำกัดชื่อ user 32 ตัวอักษร
  pw="$(openssl rand -hex 24)"        # hex ล้วน — ใส่ใน URL / sed ได้โดยไม่ต้อง escape
  # รหัส root อ่านจาก env ใน container — ไม่ส่งผ่าน argument (ไม่โผล่ใน ps)
  docker exec -i mysql sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot' <<SQL
CREATE DATABASE IF NOT EXISTS \`$db\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS '$user'@'%' IDENTIFIED BY '$pw';
ALTER USER '$user'@'%' IDENTIFIED BY '$pw';
GRANT ALL PRIVILEGES ON \`$db\`.* TO '$user'@'%';
SQL
  if grep -qE '^DB_CONNECTION=' "$penv"; then
    sed -i -e "s|^DB_CONNECTION=.*|DB_CONNECTION=mysql|" -e "s|^DB_HOST=.*|DB_HOST=mysql|" \
      -e "s|^DB_PORT=.*|DB_PORT=3306|" -e "s|^DB_DATABASE=.*|DB_DATABASE=$db|" \
      -e "s|^DB_USERNAME=.*|DB_USERNAME=$user|" -e "s|^DB_PASSWORD=.*|DB_PASSWORD=$pw|" "$penv"
  fi
  sed -i "s|^DATABASE_URL=.*|DATABASE_URL=mysql://$user:$pw@mysql:3306/$db|" "$penv"
  echo "✅ MySQL database '$db' + user '$user' (รหัสอยู่ใน projects/$NAME/.env)"
}

# ── External DB (--external-db) — database อยู่เครื่องอื่น ──
# ไม่สร้างอะไรใน postgres/mysql กลาง · ล้างค่าที่ชี้ไป container ในเครื่อง (postgres / mysql) เป็น CHANGE_ME
# ให้ deploy ล้มชัด ๆ ถ้ายังไม่ตั้ง ดีกว่าต่อ database ในเครื่องเงียบ ๆ
setup_external_db() {
  local penv="projects/$NAME/.env" note
  [ -f "$penv" ] || return 0
  note="# database ภายนอก (--external-db) — ใส่ IP/host จริง · ข้าม internet ให้เปิด TLS (sslmode=require)"
  sed -i -e 's|^DB_HOST=.*|DB_HOST=CHANGE_ME|' -e 's|^DB_DATABASE=.*|DB_DATABASE=CHANGE_ME|' \
    -e 's|^DB_USERNAME=.*|DB_USERNAME=CHANGE_ME|' -e 's|^DB_PASSWORD=.*|DB_PASSWORD=CHANGE_ME|' \
    -e 's|^DATABASE_URL=.*|DATABASE_URL=CHANGE_ME|' "$penv"
  if grep -qE '^DB_CONNECTION=' "$penv"; then
    sed -i "0,/^DB_CONNECTION=/s||$note\n&|" "$penv"          # Laravel: DB_HOST/DB_DATABASE/…
  else
    # nextjs/go: DB_DATABASE มีไว้บอกว่าจะสร้าง database ในเครื่องชื่ออะไร — ไม่ใช้แล้ว
    sed -i -e '/^DB_DATABASE=/d' -e '/create-project.sh สร้าง database/d' "$penv"
    sed -i "0,/^DATABASE_URL=/s||$note\n&|" "$penv"
  fi
  echo "✅ database ภายนอก — ไม่สร้าง database ในเครื่อง"
  echo "   ตั้งค่าเชื่อมต่อ (ตอนนี้เป็น CHANGE_ME): infra env $NAME"
  echo "   ⚠️  ฝั่ง database: เปิด firewall ให้เฉพาะ IP ของเครื่องนี้ · ใช้ TLS · backup เอง (infra backup ไม่รวม database ภายนอก)"
}

# Laravel template ตั้ง FILESYSTEM_DISK=s3 ชี้ R2 — ถ้า .env กลางยังไม่มี key ของ R2 ไฟล์ที่ user อัปจะเขียนไม่ได้
# เตือนอย่างเดียว ไม่เปลี่ยนค่าให้ (เลือกเองว่าจะตั้ง R2 หรือใช้ disk ในเครื่องผ่าน volume <name>_storage)
warn_missing_r2() {
  local env="$1" key
  key="$(grep -E '^AWS_ACCESS_KEY_ID=' "$env" 2>/dev/null | head -1 | cut -d= -f2-)" || true
  grep -qE '^AWS_ACCESS_KEY_ID=' "$env" 2>/dev/null || return 0
  case "$key" in
    ""|CHANGE_ME*|__ROOT:*)
      echo "⚠️  ยังไม่ได้ตั้ง R2 (R2_ACCESS_KEY_ID ใน .env กลาง) — FILESYSTEM_DISK=s3 ของ project นี้จะเขียนไฟล์ไม่ได้"
      echo "    เลือกอย่างใดอย่างหนึ่ง: ตั้ง R2_* ใน .env กลางแล้ว infra env $NAME ·"
      echo "    หรือ infra env $NAME → FILESYSTEM_DISK=local (ไฟล์อยู่ใน volume ${NAME}_storage บนเครื่องนี้ · backup รายวันเก็บให้)"
      ;;
  esac
}

if [ "$USE_MYSQL" = 1 ]; then
  setup_mysql_db
elif [ "$EXTERNAL_DB" = 1 ]; then
  setup_external_db
else
  ensure_project_db "projects/$NAME/.env"
fi

warn_missing_r2 "projects/$NAME/.env"

if [ -n "$REPO" ]; then
  enable_local_build "projects/$NAME" "$NAME"
  echo "✅ created projects/$NAME from $REPO (template: src/deploy/infra-stack/)"
  # สมาชิกของ suite — create-suite.sh พิมพ์ขั้นต่อไปของทั้งชุดเอง
  [ -z "${INFRA_SUITE:-}" ] || exit 0
  echo "next:"
  echo "  1. infra env $NAME                  # ตรวจค่าที่ยังเป็น CHANGE_ME (URL ของ api/admin/site ถ้าไม่ได้สร้างเป็น suite)"
  echo "  2. เพิ่ม DNS record: $(grep -E '^APP_DOMAIN=' "projects/$NAME/.env" 2>/dev/null | head -1 | cut -d= -f2- || echo "$NAME.<BASE_DOMAIN>") → server IP (Cloudflare)"
  echo "  3. infra deploy $NAME               # build + migrate + start"
  exit 0
fi

echo "✅ created projects/$NAME from template '$TEMPLATE'"
echo "   (ค่า DB/Redis/domain ดึงจาก .env กลางให้แล้ว — เหลือเฉพาะ per-project keys)"
echo "next:"
echo "  1. infra env $NAME                  # ตั้งเฉพาะที่เหลือ (APP_KEY, API keys, ฯลฯ — docs/26)"
echo "  2. infra git $NAME <owner/repo>     # clone + เปิด build (private repo → ได้ deploy key ไปวางใน GitHub)"
echo "  3. เพิ่ม DNS record: $NAME.<BASE_DOMAIN> → server IP (Cloudflare)"
echo "  4. infra deploy $NAME               # build + migrate + start — project ใหม่จะถาม \"รัน seed ด้วยไหม? [y/N]\""
echo "     ต่อจากนั้น push เข้า main → auto-deploy ขึ้นเอง + seed เองเมื่อ seeder เปลี่ยน (docs/19, docs/25)"
echo "     (migrate/seed ทำตอน deploy ไม่ใช่ตอนนี้ — ตอนนี้ยังไม่มีโค้ดและ image ให้รัน)"
