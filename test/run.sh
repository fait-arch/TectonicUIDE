#!/usr/bin/env bash

# =============================================================================
# deploy.sh — Prepara el entorno y despliega el escenario Tectonic
# =============================================================================

set -euo pipefail

# -----------------------------------------------------------------------------
# Configuración
# -----------------------------------------------------------------------------
TECTONIC_INI="./tectonic.local.ini"
SCENARIO="./scenarios/password_cracking.yml"
LOG_FILE="tectonic_deploy_$(date +%Y%m%d_%H%M%S).log"

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# -----------------------------------------------------------------------------
# Helpers
# -----------------------------------------------------------------------------
log()     { echo -e "${BLUE}[$(date +%H:%M:%S)]${NC} $*" | tee -a "$LOG_FILE"; }
success() { echo -e "${GREEN}[$(date +%H:%M:%S)] ✅ $*${NC}" | tee -a "$LOG_FILE"; }
warn()    { echo -e "${YELLOW}[$(date +%H:%M:%S)] ⚠️  $*${NC}" | tee -a "$LOG_FILE"; }
error()   { echo -e "${RED}[$(date +%H:%M:%S)] ❌ $*${NC}" | tee -a "$LOG_FILE"; }

TECTONIC_BIN=""

tectonic_cmd() {
    log "Ejecutando: tectonic $*"
    "$TECTONIC_BIN" -c "$TECTONIC_INI" "$SCENARIO" "$@" 2>&1 | tee -a "$LOG_FILE"
}

# -----------------------------------------------------------------------------
# Cleanup — solo si falla durante el deploy
# -----------------------------------------------------------------------------
cleanup() {
    local exit_code=$?
    echo "" | tee -a "$LOG_FILE"
    if [ $exit_code -ne 0 ]; then
        error "Deploy terminó con error (código $exit_code)"
        if [ -n "$TECTONIC_BIN" ]; then
            warn "Ejecutando destroy por fallo en deploy..."
            tectonic_cmd destroy || warn "destroy falló o no había nada que limpiar"
        fi
        log "Log guardado en: $LOG_FILE"
    fi
}
trap cleanup EXIT

# -----------------------------------------------------------------------------
# PASO 1 — Entorno Tectonic (~/.tectonic)
# -----------------------------------------------------------------------------
log "🐍 Verificando entorno Tectonic (~/.tectonic)..."

TECTONIC_VENV="$HOME/.tectonic"
TECTONIC_ACTIVATE="$TECTONIC_VENV/bin/activate"

if [ -f "$TECTONIC_ACTIVATE" ]; then
    log "Entorno ~/.tectonic ya existe, activando..."
    # shellcheck source=/dev/null
    source "$TECTONIC_ACTIVATE"
else
    warn "No se encontró ~/.tectonic — creando e instalando tectonic..."

    if ! command -v python3 &>/dev/null; then
        error "python3 no está instalado. Instálalo antes de continuar."
        exit 1
    fi

    python3 -m venv "$TECTONIC_VENV"
    # shellcheck source=/dev/null
    source "$TECTONIC_ACTIVATE"
    pip install --upgrade pip --quiet

    if [ -f "requirements.txt" ]; then
        log "📥 Instalando dependencias desde requirements.txt en ~/.tectonic..."
        pip install -r requirements.txt --quiet
        success "Dependencias instaladas en ~/.tectonic"
    else
        warn "No existe requirements.txt — ~/.tectonic creado pero sin dependencias"
    fi
fi

if ! command -v tectonic &>/dev/null; then
    error "tectonic no está disponible después de activar ~/.tectonic"
    error "Verifica que requirements.txt incluye el paquete tectonic"
    exit 1
fi

TECTONIC_BIN="$(command -v tectonic)"
success "Tectonic listo: $TECTONIC_BIN"

# -----------------------------------------------------------------------------
# PASO 2 — Validaciones de archivos del proyecto
# -----------------------------------------------------------------------------
log "🔍 Validando archivos del proyecto..."

for f in "$TECTONIC_INI" "$SCENARIO"; do
    if [ ! -f "$f" ]; then
        error "Archivo no encontrado: $f"
        exit 1
    fi
done

success "Archivos del proyecto validados"

# -----------------------------------------------------------------------------
# PASO 3 — Verificar imágenes Docker necesarias
# -----------------------------------------------------------------------------
log "🐳 Verificando imágenes Docker..."

MISSING_IMAGES=()
for img in elastic bastion_host; do
    if ! docker images --format '{{.Repository}}' | grep -q "$img"; then
        MISSING_IMAGES+=("$img")
    fi
done

if [ ${#MISSING_IMAGES[@]} -gt 0 ]; then
    warn "Imágenes faltantes: ${MISSING_IMAGES[*]}"
    warn "Se ejecutará create-images (puede tardar 15-30 minutos)..."
    NEEDS_CREATE_IMAGES=true
else
    log "Todas las imágenes Docker están presentes"
    NEEDS_CREATE_IMAGES=false
fi

# -----------------------------------------------------------------------------
# PASO 4 — Destruir despliegue previo
# -----------------------------------------------------------------------------
log "🚀 Iniciando flujo Tectonic..."
log "Destruyendo despliegue previo (si existe)..."
tectonic_cmd destroy || warn "No había despliegue previo o destroy falló (continuando)"

# -----------------------------------------------------------------------------
# PASO 5 — Crear imágenes si faltan
# -----------------------------------------------------------------------------
if [ "$NEEDS_CREATE_IMAGES" = true ]; then
    log "🏗️  Creando imágenes (esto puede tardar 15-30 minutos)..."
    tectonic_cmd create-images
    success "Imágenes creadas"
fi

# -----------------------------------------------------------------------------
# PASO 6 — Desplegar
# -----------------------------------------------------------------------------
log "📦 Desplegando escenario..."
tectonic_cmd deploy
success "Escenario desplegado correctamente"

log "Log guardado en: $LOG_FILE"
success "🏁 Listo. Ahora puedes ejecutar: ./test/validate.sh"