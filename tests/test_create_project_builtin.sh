# shellcheck shell=bash
# template ในตัว (go, laravel, …) ต้องได้ไฟล์เหมือนเดิมทุกไบต์ — กันการแก้ create-project.sh ทำของเดิมพัง
# golden สร้างจากโค้ดก่อนเพิ่ม starter: UPDATE_GOLDEN=1 bash tests/run.sh test_create_project_builtin.sh

BUILTIN_TEMPLATES=(go laravel nextjs n8n ai-worker)

# พิมพ์ทุกไฟล์ใน projects/<name> (เรียงชื่อ) — ค่าสุ่ม hex 48 ตัว → <HEX>
_dump_project() {
  local dir="$1" f
  (cd "$dir" && find . -type f | LC_ALL=C sort) | while IFS= read -r f; do
    printf '=== %s\n' "$f"
    sed -E 's/[0-9a-f]{48}/<HEX>/g' "$dir/$f"
  done
}

test_builtin_templates_unchanged() {
  mk_sandbox
  local t got golden
  for t in "${BUILTIN_TEMPLATES[@]}"; do
    (cd "$SANDBOX" && bash scripts/create-project.sh "p-$t" "$t" >/dev/null 2>&1)
    got="$(_dump_project "$SANDBOX/projects/p-$t")"
    golden="$REPO_ROOT/tests/golden/$t.txt"
    if [ "${UPDATE_GOLDEN:-0}" = 1 ]; then
      mkdir -p "$(dirname "$golden")"
      printf '%s\n' "$got" > "$golden"
    fi
    assert_eq "$got" "$(cat "$golden")" "template $t"
  done
}

test_builtin_env_is_mode_600() {
  mk_sandbox
  (cd "$SANDBOX" && bash scripts/create-project.sh p-go go >/dev/null 2>&1)
  # Windows (Git Bash) ไม่มี permission แบบ unix — ตรวจเฉพาะบน Linux
  [ "$(uname -s)" = Linux ] || return 0
  assert_eq "$(stat -c %a "$SANDBOX/projects/p-go/.env")" 600 ".env mode"
}

# laravel ตั้ง FILESYSTEM_DISK=s3 → ยังไม่ตั้ง R2 ต้องเตือน · ตั้งแล้วต้องเงียบ · template อื่นไม่เตือน
test_laravel_warns_when_r2_missing() {
  mk_sandbox
  local out
  out="$(cd "$SANDBOX" && bash scripts/create-project.sh p-nor2 laravel 2>&1)"
  assert_contains "$out" "ยังไม่ได้ตั้ง R2" "warn without R2" || return 1
  assert_contains "$out" "p-nor2_storage" "warning names the volume" || return 1

  printf 'R2_ACCOUNT_ID=acc\nR2_ACCESS_KEY_ID=key123\nR2_SECRET_ACCESS_KEY=sec\n' >> "$SANDBOX/.env"
  out="$(cd "$SANDBOX" && bash scripts/create-project.sh p-withr2 laravel 2>&1)"
  [[ "$out" != *"ยังไม่ได้ตั้ง R2"* ]] || { echo "    ✗ warned although R2 is set"; return 1; }

  out="$(cd "$SANDBOX" && bash scripts/create-project.sh p-gonor2 go 2>&1)"
  [[ "$out" != *"ยังไม่ได้ตั้ง R2"* ]] || { echo "    ✗ go template warned about R2"; return 1; }
}
