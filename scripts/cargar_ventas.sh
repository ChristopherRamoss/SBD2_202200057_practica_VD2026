#!/usr/bin/env bash
# cargar_ventas.sh - Carga masiva de un CSV hacia PostgreSQL (contenedor Docker)
# Uso: ./scripts/cargar_ventas.sh <ruta_al_csv>

set -o pipefail

CONTENEDOR="pg_primary"
PG_USER="postgres"
PG_DB="ventas"

DIR_SCRIPT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIR_PROYECTO="$(dirname "$DIR_SCRIPT")"
DIR_LOGS="$DIR_PROYECTO/logs"
mkdir -p "$DIR_LOGS"
LOG_FILE="$DIR_LOGS/carga_$(date +%Y%m%d_%H%M%S).log"

# Muestra el mensaje en pantalla y lo guarda en el log
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$1] $2" | tee -a "$LOG_FILE"
}

# Registra el error y termina el script
fallar() {
    log ERROR "$1"
    log ERROR "Proceso FINALIZADO CON ERRORES (duración: ${SECONDS}s)"
    exit 1
}

# Ejecuta psql dentro del contenedor
psql_db() {
    docker exec -i "$CONTENEDOR" psql -U "$PG_USER" -d "$PG_DB" -v ON_ERROR_STOP=1 "$@"
}

# 1) Parámetro
if [ $# -ne 1 ]; then
    echo "Uso: $0 <ruta_al_csv>"
    exit 2
fi
CSV="$1"

log INFO "=== Inicio del proceso de carga ==="
log INFO "Archivo: $CSV"

# 2) Validar el archivo
log INFO "Paso 1/6: verificando el archivo..."
[ -e "$CSV" ] || fallar "El archivo no existe: $CSV"
[ -f "$CSV" ] || fallar "La ruta no es un archivo: $CSV"
[ -r "$CSV" ] || fallar "No hay permiso de lectura: $CSV"
[ -s "$CSV" ] || fallar "El archivo está vacío: $CSV"
log INFO "Archivo válido ($(wc -l < "$CSV") líneas)"

# 3) Verificar el servidor
log INFO "Paso 2/6: verificando que PostgreSQL responde..."
docker exec "$CONTENEDOR" pg_isready -U "$PG_USER" -d "$PG_DB" >/dev/null 2>&1 \
    || fallar "PostgreSQL no responde en el contenedor $CONTENEDOR"

# 4) Vaciar staging
log INFO "Paso 3/6: vaciando staging_ventas..."
psql_db < "$DIR_PROYECTO/sql/truncate.sql" >>"$LOG_FILE" 2>&1 \
    || fallar "No se pudo vaciar staging_ventas"

# 5) Carga masiva
log INFO "Paso 4/6: cargando el CSV con \\copy..."
psql_db -c "\copy staging_ventas(id_detalle, id_venta, fecha_venta, codigo_cliente, nombre_cliente, correo_cliente, codigo_producto, nombre_producto, categoria, cantidad, precio_unitario) FROM STDIN WITH (FORMAT csv, HEADER true, DELIMITER ',')" < "$CSV" >>"$LOG_FILE" 2>&1 \
    || fallar "Falló la carga masiva. Revise el log: $LOG_FILE"

FILAS=$(psql_db -t -A -c "SELECT count(*) FROM staging_ventas;" </dev/null) \
    || fallar "No se pudo contar las filas de staging_ventas"
log INFO "Filas cargadas en staging_ventas: $FILAS"

# 6) Procesar con el procedimiento almacenado
log INFO "Paso 5/6: ejecutando sp_procesar_ventas() (puede tardar)..."
psql_db -c "CALL sp_procesar_ventas();" </dev/null >>"$LOG_FILE" 2>&1 \
    || fallar "Falló sp_procesar_ventas(). Revise el log: $LOG_FILE"

# 7) Resumen desde la bitácora
log INFO "Paso 6/6: consultando el resultado en la bitácora..."
RESUMEN=$(psql_db -t -A -c "SELECT descripcion FROM bitacora_operaciones WHERE tipo_operacion = 'CARGA_MASIVA' ORDER BY id_evento DESC LIMIT 1;" </dev/null)
log INFO "Bitácora: $RESUMEN"
log INFO "=== Proceso finalizado CORRECTAMENTE (duración: ${SECONDS}s) ==="
exit 0