#!/usr/bin/env bash
# ================== CONFIGURACIÓN ==================
DB_USER="root"
DB_PASS=""            # Dejar vacío si el usuario no tiene contraseña
DB_NAME="test"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BACKUP_DIR="$SCRIPT_DIR/backups"
LOG_FILE="$SCRIPT_DIR/backup.log"
RETENTION_DAYS=14     # Días que se conservan las copias (0 = no borrar nunca)
DISCORD_WEBHOOK_URL="" # Dejar vacío para no enviar avisos
# ===================================================

set -uo pipefail
umask 077

mkdir -p "$BACKUP_DIR"
STAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP_NAME="${DB_NAME}_${STAMP}.sql.gz"
BACKUP_FILE="$BACKUP_DIR/$BACKUP_NAME"

log() { echo "[$STAMP] $*" >> "$LOG_FILE"; }

notify() {
    [ -z "$DISCORD_WEBHOOK_URL" ] && return 0
    curl -fsS -m 15 -H "Content-Type: application/json" \
        -d "{\"content\": \"$1\"}" "$DISCORD_WEBHOOK_URL" > /dev/null 2>> "$LOG_FILE" \
        || log "AVISO - no se pudo enviar el mensaje a Discord"
}

[ -n "$DB_PASS" ] && export MYSQL_PWD="$DB_PASS"

if mysqldump -u "$DB_USER" --single-transaction --routines --triggers --events \
        --default-character-set=utf8mb4 "$DB_NAME" 2>> "$LOG_FILE" | gzip > "$BACKUP_FILE"; then
    SIZE="$(du -h "$BACKUP_FILE" | cut -f1)"
    log "OK - $BACKUP_NAME - $SIZE"

    if [ "$RETENTION_DAYS" -gt 0 ]; then
        find "$BACKUP_DIR" -type f -name "${DB_NAME}_*.sql.gz" -mtime +"$RETENTION_DAYS" -delete
    fi

    notify "✅ ¡Copia de seguridad de **$DB_NAME** realizada con éxito!\nArchivo: $BACKUP_NAME ($SIZE)\nFecha y hora: $(date '+%Y-%m-%d %H:%M:%S')"
else
    log "ERROR - falló la copia de $DB_NAME (ver mensajes de arriba)"
    rm -f "$BACKUP_FILE"
    notify "❌ **ERROR** en la copia de seguridad de **$DB_NAME**. Revisa backup.log.\nFecha y hora: $(date '+%Y-%m-%d %H:%M:%S')"
    exit 1
fi
