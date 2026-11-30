# shellcheck shell=bash
# log_error_lines — อ่าน log จาก stdin พิมพ์เฉพาะบรรทัดที่เป็น error ของแอป (ใช้โดย scripts/smoke.sh)
# รู้จักรูปแบบของ template/starter ที่ infra-stack มี (ไม่สนตัวพิมพ์เล็ก/ใหญ่):
#   Laravel         production.ERROR / local.CRITICAL …   · PHP Fatal error / Parse error
#   JSON logger     "level":"ERROR" (Go slog) · "level":"error" · "level":50 / 60 (pino)
#   logfmt          level=error (slog text handler, Traefik)
#   วงเล็บ          [ERROR] (Astro / Node) · [error] [crit] [alert] [emerg] (nginx)
#   crash           panic: (Go) · Unhandled / uncaught (Node)
LOG_ERROR_PATTERN='(production|local)\.(error|critical|alert|emergency)|php (fatal|parse) error'
LOG_ERROR_PATTERN+='|"level" ?: ?"(error|fatal|panic|critical|alert|emergency)"|"level" ?: ?(50|60)[,}]'
LOG_ERROR_PATTERN+='|level=(error|fatal|panic)'
LOG_ERROR_PATTERN+='|\[(error|fatal|crit|critical|alert|emerg|emergency)\]'
LOG_ERROR_PATTERN+='|(^|[ |])panic: |unhandled|uncaught'

log_error_lines() { grep -iE -- "$LOG_ERROR_PATTERN" || true; }
