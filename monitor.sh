#!/usr/bin/env bash

LOG="/var/log/nestapp/docker-monitor.log"
MAX_BYTES=$((50 * 1024 * 1024))  # 50MB

CONTAINERS=(
  paddle_postgres
  miapp-api
  miapp-admin
  miapp-superadmin
  miapp-web
  miapp-nginx
)

log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG"
}

rotate_if_needed() {
  if [ -f "$LOG" ] && [ "$(stat -c%s "$LOG")" -ge "$MAX_BYTES" ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] LOG ROTADO — superó 50MB" > "$LOG"
  fi
}

check_containers() {
  log "--- STATS ---"

  # docker stats emite una línea por container; procesamos cada una
  while IFS= read -r line; do
    log "  $line"

    # Extraer el porcentaje de memoria (campo 6, formato "X.XX%")
    mem_pct=$(echo "$line" | awk '{print $6}' | tr -d '%')
    container=$(echo "$line" | awk '{print $1}')

    # Comparación con bc para soportar decimales
    if [ -n "$mem_pct" ] && [ "$(echo "$mem_pct > 85" | bc -l 2>/dev/null)" = "1" ]; then
      log "⚠️ ALERTA: $container usa ${mem_pct}% de memoria (supera 85%)"
    fi
  done < <(docker stats --no-stream --format \
    "{{.Name}}  CPU:{{.CPUPerc}}  MEM:{{.MemUsage}}  MEM%:{{.MemPerc}}" \
    "${CONTAINERS[@]}" 2>/dev/null)

  log "--- FREE -m ---"
  free -m | while IFS= read -r line; do
    log "  $line"
  done

  log "--- ESTADO CONTAINERS ---"
  for c in "${CONTAINERS[@]}"; do
    status=$(docker inspect --format '{{.State.Status}}' "$c" 2>/dev/null || echo "no_encontrado")
    log "  $c: $status"
    if [ "$status" != "running" ]; then
      log "🚨 CAIDO: $c tiene estado '$status'"
    fi
  done
}

mkdir -p "$(dirname "$LOG")"

log "========== monitor.sh iniciado =========="

while true; do
  rotate_if_needed
  check_containers
  sleep 30
done
