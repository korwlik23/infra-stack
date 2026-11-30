# shellcheck shell=bash
# scripts/lib/log-errors.sh — smoke test ต้องเห็น error ของทุก starter และไม่นับบรรทัดปกติ

_log_errors_setup() {
  # shellcheck source=scripts/lib/log-errors.sh
  . "$REPO_ROOT/scripts/lib/log-errors.sh"
}

test_log_errors_catches_each_format() {
  _log_errors_setup
  local line
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    assert_eq "$(printf '%s\n' "$line" | log_error_lines)" "$line" "caught: $line" || return 1
  done <<'LINES'
shop-api-1  | {"time":"2026-11-30T01:00:00Z","level":"ERROR","msg":"database ping failed"}
app-1  | {"level":"error","msg":"boom"}
site-1  | {"level":50,"time":1,"msg":"render failed"}
site-1  | 01:23:45 [ERROR] Cannot read properties of undefined
admin-1  | 2026/11/30 01:00:00 [error] 29#29: *1 open() failed
admin-1  | 2026/11/30 01:00:00 [crit] 29#29: SSL_do_handshake() failed
app-1  | [2026-11-30 01:00:00] production.ERROR: SQLSTATE[08006] connection refused
app-1  | PHP Fatal error:  Uncaught Error: Class "X" not found
api-1  | panic: runtime error: invalid memory address
api-1  | time=2026-11-30T01:00:00Z level=ERROR msg="queue failed"
worker-1  | Unhandled promise rejection
LINES
}

test_log_errors_ignores_normal_lines() {
  _log_errors_setup
  local out
  out="$(log_error_lines <<'LINES'
shop-api-1  | {"time":"2026-11-30T01:00:00Z","level":"INFO","msg":"request","status":200}
shop-api-1  | {"level":"WARN","msg":"slow query"}
site-1  | {"level":30,"msg":"ok"}
site-1  | 01:23:45 [200] / 12ms
admin-1  | 10.0.0.1 - - [30/Nov/2026:01:00:00 +0700] "GET /errors HTTP/1.1" 200 512
app-1  | [2026-11-30 01:00:00] production.INFO: user logged in
api-1  | time=2026-11-30T01:00:00Z level=INFO msg="error_count=0"
LINES
)"
  assert_eq "$out" "" "normal lines are not errors"
}

test_log_errors_empty_input() {
  _log_errors_setup
  assert_eq "$(log_error_lines </dev/null)" "" "no input → no output, exit 0"
}
