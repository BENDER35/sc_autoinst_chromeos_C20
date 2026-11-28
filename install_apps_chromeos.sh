#!/usr/bin/env bash
# install_apps_chromeos.sh
# Autoinstalador de aplicaciones para ChromeOS (Crostini/Linux container)
# Generado a partir del inventario del equipo fuente.
#
# Uso:
#   chmod +x install_apps_chromeos.sh
#   ./install_apps_chromeos.sh [--dry-run] [--yes] [--category CATEGORIA] [--report FILE]
#
# Categorías: all, base, desktop, dev, media, games, network, utility, office

set -Eeuo pipefail

VERSION="1.0.0"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="${SCRIPT_DIR}/install_$(date +%Y%m%d_%H%M%S).log"
REPORT_FILE="${SCRIPT_DIR}/install_report.txt"
DRY_RUN=0
ASSUME_YES=0
CATEGORY="all"
TOTAL=0; OK=0; SKIP=0; FAIL=0; ALT=0

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; CYAN='\033[0;36m'; NC='\033[0m'; BOLD='\033[1m'

usage() {
  cat <<'EOF'
Uso: ./install_apps_chromeos.sh [opciones]
  --dry-run            Muestra lo que haría sin instalar
  --yes                No pedir confirmación
  --category CAT       Instalar solo una categoría: all|base|desktop|dev|media|games|network|utility|office
  --report FILE        Archivo de informe (por defecto: install_report.txt)
  -h, --help           Mostrar ayuda
EOF
}

log() { printf '%b\n' "$*" | tee -a "$LOG_FILE"; }
info() { log "${BLUE}[INFO]${NC} $*"; }
ok()   { log "${GREEN}[OK]${NC} $*"; OK=$((OK+1)); }
warn() { log "${YELLOW}[WARN]${NC} $*"; SKIP=$((SKIP+1)); }
err()  { log "${RED}[ERR]${NC} $*"; FAIL=$((FAIL+1)); }
alt()  { log "${CYAN}[ALT]${NC} $*"; ALT=$((ALT+1)); }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    --yes|-y) ASSUME_YES=1; shift ;;
    --category) CATEGORY="${2:-all}"; shift 2 ;;
    --report) REPORT_FILE="${2:-$REPORT_FILE}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Opción desconocida: $1"; usage; exit 1 ;;
  esac
done

have() { command -v "$1" >/dev/null 2>&1; }
is_chromeos() {
  [[ -f /dev/.cros_milestone ]] || [[ -d /mnt/chromeos ]] || grep -qi 'cros' /proc/version 2>/dev/null || [[ -n "${SOMMELIER_VERSION:-}" ]]
}
is_crostini() { grep -qi 'chromiumos' /proc/version 2>/dev/null || [[ -d /opt/google/cros-containers ]]; }

confirm() {
  local msg="$1"
  if [[ $ASSUME_YES -eq 1 ]]; then return 0; fi
  read -r -p "$msg [s/N]: " ans
  [[ "$ans" =~ ^[sSyY]$ ]]
}

run_cmd() {
  local desc="$1"; shift
  TOTAL=$((TOTAL+1))
  if [[ $DRY_RUN -eq 1 ]]; then
    info "[dry-run] $desc: $*"
    SKIP=$((SKIP+1))
    return 0
  fi
  info "$desc"
  if "$@" >>"$LOG_FILE" 2>&1; then
    ok "$desc"
    return 0
  else
    err "$desc (ver $LOG_FILE)"
    return 1
  fi
}

pkg_available_apt() { apt-cache show "$1" >/dev/null 2>&1; }
pkg_installed_apt() { dpkg -s "$1" >/dev/null 2>&1; }
flatpak_installed() { flatpak info "$1" >/dev/null 2>&1; }

ensure_apt() {
  if ! have apt-get; then warn "apt-get no disponible; se omiten paquetes APT"; return 1; fi
  if [[ $DRY_RUN -eq 1 ]]; then info "[dry-run] apt-get update"; return 0; fi
  sudo apt-get update -y >>"$LOG_FILE" 2>&1 || warn "apt-get update falló parcialmente"
}

ensure_flatpak() {
  if have flatpak; then return 0; fi
  if [[ $DRY_RUN -eq 1 ]]; then info "[dry-run] instalar flatpak"; return 0; fi
  if have apt-get; then
    sudo apt-get install -y flatpak >>"$LOG_FILE" 2>&1 || return 1
  else
    return 1
  fi
  flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo >>"$LOG_FILE" 2>&1 || true
}

ensure_snap() {
  if have snap; then return 0; fi
  warn "snapd no está disponible; los paquetes snap se omitirán o se buscará alternativa"
  return 1
}

detect_disk() {
  log "\n${BOLD}=== Detección de disco y particiones ===${NC}"
  if have lsblk; then
    lsblk -o NAME,SIZE,FSTYPE,TYPE,MOUNTPOINTS,MODEL 2>/dev/null | tee -a "$LOG_FILE" || true
  elif have df; then
    df -h | tee -a "$LOG_FILE" || true
  fi

  log "\n${BOLD}=== Espacio disponible ===${NC}"
  local root_avail_kb root_avail_gb home_avail_gb
  root_avail_kb=$(df -Pk / | awk 'NR==2{print $4}')
  root_avail_gb=$((root_avail_kb / 1024 / 1024))
  home_avail_gb=$(df -Pk "${HOME}" | awk 'NR==2{print int($4/1024/1024)}')
  log "Raíz (/): ${root_avail_gb} GB disponibles"
  log "Home (${HOME}): ${home_avail_gb} GB disponibles"

  local required_gb=15
  local rec_gb=30
  if [[ "$root_avail_gb" -lt "$required_gb" ]]; then
    err "Espacio insuficiente en /. Disponible: ${root_avail_gb} GB, mínimo recomendado: ${required_gb} GB"
    log "Sugerencia: libera espacio, amplía el contenedor Crostini o instala solo categorías esenciales (--category base)."
    if [[ $ASSUME_YES -ne 1 ]]; then
      confirm "¿Continuar de todos modos?" || exit 1
    fi
  elif [[ "$root_avail_gb" -lt "$rec_gb" ]]; then
    warn "Espacio justo: ${root_avail_gb} GB disponibles. Recomendado: ${rec_gb} GB para instalación completa."
  else
    ok "Espacio suficiente: ${root_avail_gb} GB disponibles"
  fi

  # Estimación por categorías
  log "\n${BOLD}=== Estimación aproximada de espacio por categoría ===${NC}"
  log "  base:    ~1.5 GB"
  log "  desktop: ~2.0 GB"
  log "  dev:     ~4.0 GB"
  log "  media:   ~3.0 GB"
  log "  games:   ~4.0 GB"
  log "  network: ~0.5 GB"
  log "  utility: ~1.5 GB"
  log "  office:  ~1.0 GB"
  log "  total:   ~17.5 GB (varía según dependencias y caché)"

  export DISK_AVAIL_GB="$root_avail_gb"
}

check_crostini_size() {
  if is_crostini; then
    info "Entorno Crostini detectado. Si necesitas más espacio, ajusta el tamaño del contenedor Linux en Ajustes de ChromeOS > Desarrolladores > Linux."
  fi
}

install_apt_pkg() {
  local pkg="$1" desc="${2:-$1}" catg="${3:-all}"
  [[ "$CATEGORY" != "all" && "$CATEGORY" != "$catg" ]] && return 0
  TOTAL=$((TOTAL+1))
  if pkg_installed_apt "$pkg"; then ok "$desc ya instalado ($pkg)"; return 0; fi
  if ! pkg_available_apt "$pkg"; then
    warn "$desc ($pkg) no disponible en APT"
    return 1
  fi
  if [[ $DRY_RUN -eq 1 ]]; then info "[dry-run] apt install $pkg"; SKIP=$((SKIP+1)); return 0; fi
  info "Instalando $desc ($pkg)..."
  if sudo DEBIAN_FRONTEND=noninteractive apt-get install -y "$pkg" >>"$LOG_FILE" 2>&1; then
    ok "$desc ($pkg)"
  else
    err "$desc ($pkg)"
    return 1
  fi
}

install_flatpak_app() {
  local appid="$1" desc="${2:-$1}" catg="${3:-all}"
  [[ "$CATEGORY" != "all" && "$CATEGORY" != "$catg" ]] && return 0
  TOTAL=$((TOTAL+1))
  if ! have flatpak; then warn "$desc ($appid): flatpak no disponible"; return 1; fi
  if flatpak_installed "$appid"; then ok "$desc ya instalado (flatpak $appid)"; return 0; fi
  if [[ $DRY_RUN -eq 1 ]]; then info "[dry-run] flatpak install $appid"; SKIP=$((SKIP+1)); return 0; fi
  info "Instalando $desc (flatpak $appid)..."
  if flatpak install -y --noninteractive flathub "$appid" >>"$LOG_FILE" 2>&1; then
    ok "$desc ($appid)"
  else
    err "$desc ($appid)"
    return 1
  fi
}

install_with_alternative() {
  local desc="$1" catg="$2" primary_type="$3" primary="$4" alt_type="$5" alt="$6" alt_note="${7:-}"
  [[ "$CATEGORY" != "all" && "$CATEGORY" != "$catg" ]] && return 0

  case "$primary_type" in
    apt) if pkg_available_apt "$primary"; then install_apt_pkg "$primary" "$desc" "$catg"; return $?; fi ;;
    flatpak) if have flatpak && flatpak search "$primary" >/dev/null 2>&1; then install_flatpak_app "$primary" "$desc" "$catg"; return $?; fi ;;
    snap) if have snap; then TOTAL=$((TOTAL+1)); if [[ $DRY_RUN -eq 1 ]]; then info "[dry-run] snap install $primary"; SKIP=$((SKIP+1)); return 0; fi; if sudo snap install $primary >>"$LOG_FILE" 2>&1; then ok "$desc (snap $primary)"; return 0; fi; fi ;;
    none) ;;
  esac

  [[ -n "$alt_note" ]] && info "Alternativa para $desc: $alt_note"
  case "$alt_type" in
    apt) install_apt_pkg "$alt" "$desc (alternativa)" "$catg" && { alt "$desc -> $alt"; return 0; } ;;
    flatpak) install_flatpak_app "$alt" "$desc (alternativa)" "$catg" && { alt "$desc -> $alt"; return 0; } ;;
    manual) warn "$desc: no instalable automáticamente. $alt_note"; return 1 ;;
    skip) warn "$desc: no disponible en ChromeOS/Crostini. $alt_note"; return 1 ;;
  esac
  warn "$desc: sin alternativa instalable"
  return 1
}

install_base() {
  log "\n${BOLD}=== Categoría: base ===${NC}"
  local pkgs=(
    curl wget git ca-certificates gnupg lsb-release apt-transport-https
    software-properties-common unzip zip p7zip-full bzip2 xz-utils
    htop btop neofetch fastfetch tree jq ripgrep fd-find
    build-essential pkg-config cmake meson ninja-build
    python3 python3-pip python3-venv pipx
    flatpak gnome-software-plugin-flatpak
    fonts-dejavu fonts-liberation fonts-noto-core
    gvfs gvfs-backends
  )
  for p in "${pkgs[@]}"; do install_apt_pkg "$p" "$p" base || true; done
}

install_desktop() {
  log "\n${BOLD}=== Categoría: desktop ===${NC}"
  local pkgs=(
    gnome-tweaks dconf-editor file-roller gnome-disk-utility
    gparted baobab seahorse
  )
  for p in "${pkgs[@]}"; do install_apt_pkg "$p" "$p" desktop || true; done

  install_flatpak_app "com.github.tchx84.Flatseal" "Flatseal" desktop || true
  install_flatpak_app "io.github.flattool.Warehouse" "Warehouse" desktop || true
  install_flatpak_app "io.github.giantpinkrobots.flatsweep" "Flatsweep" desktop || true
  install_flatpak_app "io.gitlab.adhami3310.Impression" "Impression (escritor USB)" desktop || \
    install_apt_pkg "usb-creator-gtk" "USB Creator (alternativa)" desktop || true
}

install_dev() {
  log "\n${BOLD}=== Categoría: dev ===${NC}"
  local pkgs=(
    git git-lfs vim neovim tmux zsh
    nodejs npm
    default-jdk
    sqlite3
    docker.io docker-compose-v2
    podman
    shellcheck shfmt
    adb fastboot
  )
  for p in "${pkgs[@]}"; do install_apt_pkg "$p" "$p" dev || true; done

  # VS Code - apt repo o flatpak
  install_with_alternative "Visual Studio Code" dev apt code flatpak com.visualstudio.code "IDE"
  install_with_alternative "Distrobuilder" dev snap distrobuilder skip "" "Distrobuilder es específico de Linux/LXD; en ChromeOS no aplica"
}

install_media() {
  log "\n${BOLD}=== Categoría: media ===${NC}"
  local pkgs=(
    vlc mpv ffmpeg gimp inkscape imagemagick
    audacity obs-studio handbrake
    libavcodec-extra gstreamer1.0-libav gstreamer1.0-plugins-bad gstreamer1.0-plugins-ugly
  )
  for p in "${pkgs[@]}"; do install_apt_pkg "$p" "$p" media || true; done

  install_flatpak_app "org.audacityteam.Audacity" "Audacity (Flatpak)" media || true
  install_flatpak_app "org.kde.kdenlive" "Kdenlive" media || true
  install_flatpak_app "org.shotcut.Shotcut" "Shotcut" media || true
  install_flatpak_app "org.openshot.OpenShot" "OpenShot" media || true
  install_flatpak_app "org.upscayl.Upscayl" "Upscayl" media || true
  install_flatpak_app "com.github.vkohaupt.vokoscreenNG" "vokoscreenNG" media || true
  install_flatpak_app "org.nickvision.tubeconverter" "Parabolic" media || true
  install_flatpak_app "io.github.aandrew_me.ytdn" "ytDownloader" media || true
}

install_games() {
  log "\n${BOLD}=== Categoría: games ===${NC}"
  local pkgs=(steam lutris gamemode mangohud)
  for p in "${pkgs[@]}"; do install_apt_pkg "$p" "$p" games || true; done

  install_flatpak_app "net.lutris.Lutris" "Lutris" games || true
  install_flatpak_app "com.heroicgameslauncher.hgl" "Heroic Games Launcher" games || true
  install_flatpak_app "com.usebottles.bottles" "Bottles" games || true
  install_flatpak_app "net.davidotek.pupgui2" "ProtonUp-Qt" games || true
  install_flatpak_app "org.libretro.RetroArch" "RetroArch" games || true
  install_flatpak_app "org.ppsspp.PPSSPP" "PPSSPP" games || true
  install_flatpak_app "org.DolphinEmu.dolphin-emu" "Dolphin Emulator" games || true
  install_flatpak_app "org.xonotic.Xonotic" "Xonotic" games || true
  install_flatpak_app "org.yamagi.YamagiQ2" "Yamagi Quake II" games || true
  install_flatpak_app "net._86box._86Box" "86Box" games || true
  install_flatpak_app "rs.ruffle.Ruffle" "Ruffle" games || true
  install_flatpak_app "com.stremio.Stremio" "Stremio" games || true

  # ChromeOS/Crostini: gaming performance limited; GPU passthrough depends on device
  warn "Juegos en Crostini dependen de soporte GPU/Vulkan del dispositivo. Rendimiento puede ser limitado."
}

install_network() {
  log "\n${BOLD}=== Categoría: network ===${NC}"
  local pkgs=(
    firefox-esr chromium transmission-gtk remmina
    openssh-client nmap net-tools dnsutils whois
    wireguard openvpn network-manager-openvpn
  )
  for p in "${pkgs[@]}"; do install_apt_pkg "$p" "$p" network || true; done

  install_flatpak_app "org.mozilla.firefox" "Firefox (Flatpak)" network || true
  install_flatpak_app "org.chromium.Chromium" "Chromium (Flatpak)" network || true
  install_flatpak_app "org.telegram.desktop" "Telegram" network || true
  install_flatpak_app "im.pidgin.Pidgin" "Pidgin" network || true
  install_flatpak_app "org.jdownloader.JDownloader" "JDownloader" network || true

  install_with_alternative "AnyDesk" network apt anydesk flatpak com.anydesk.Anydesk "Acceso remoto; en ChromeOS también puedes usar Chrome Remote Desktop"
  install_with_alternative "Cloudflare WARP" network none "" manual "" "WARP no tiene soporte oficial Crostini; alternativa: usar extensión/VPN Android o WireGuard"
}

install_utility() {
  log "\n${BOLD}=== Categoría: utility ===${NC}"
  local pkgs=(
    filezilla keepassxc synaptic gdebi
    gnome-calculator gnome-clocks gnome-weather
    timeshift testdisk gddrescue
    qemu-system-x86 qemu-utils virt-manager
  )
  for p in "${pkgs[@]}"; do install_apt_pkg "$p" "$p" utility || true; done

  install_flatpak_app "com.github.PintaProject.Pinta" "Pinta" utility || true
  install_flatpak_app "io.github.vikdevelop.SaveDesktop" "Save Desktop" utility || true
  install_flatpak_app "org.gnome.Snapshot" "Cámara" utility || true
  install_flatpak_app "org.gnome.Weather" "Meteorología" utility || true
  install_flatpak_app "org.kde.kclock" "Reloj KDE" utility || true
  install_flatpak_app "org.fedoraproject.MediaWriter" "Fedora Media Writer" utility || true
  install_with_alternative "Balena Etcher" utility none "" flatpak io.gitlab.adhami3310.Impression "Escritura de imágenes USB; en ChromeOS usa Recuperación de Chromebook o Impression"
}

install_office() {
  log "\n${BOLD}=== Categoría: office ===${NC}"
  local pkgs=(libreoffice libreoffice-l10n-es hunspell-es aspell-es evince okular)
  for p in "${pkgs[@]}"; do install_apt_pkg "$p" "$p" office || true; done

  install_flatpak_app "org.kde.okular" "Okular" office || true
  install_flatpak_app "eu.scarpetta.PDFMixTool" "PDF Mix Tool" office || true
  install_flatpak_app "io.github.intoolswetrust.JSignPdf" "JSignPdf" office || true
  install_with_alternative "Calibre" office apt calibre flatpak com.calibre_ebook.calibre "Gestor de ebooks"
}

print_report() {
  {
    echo "=============================================="
    echo " Informe de instalación - ChromeOS Autoinstaller"
    echo " Fecha: $(date -Is)"
    echo " Host: $(hostname 2>/dev/null || echo unknown)"
    echo " Kernel: $(uname -r 2>/dev/null || echo unknown)"
    echo " Categoría: $CATEGORY"
    echo " Dry-run: $DRY_RUN"
    echo "----------------------------------------------"
    echo " Total acciones: $TOTAL"
    echo " OK:             $OK"
    echo " Alternativas:   $ALT"
    echo " Omitidas:       $SKIP"
    echo " Fallidas:       $FAIL"
    echo " Espacio /:      ${DISK_AVAIL_GB:-?} GB disponibles"
    echo " Log:            $LOG_FILE"
    echo "=============================================="
  } | tee "$REPORT_FILE"
}

main() {
  : > "$LOG_FILE"
  log "${BOLD}ChromeOS Autoinstaller v${VERSION}${NC}"
  log "Log: $LOG_FILE"
  log "Categoría: $CATEGORY | dry-run=$DRY_RUN | yes=$ASSUME_YES"

  if is_chromeos; then
    ok "ChromeOS detectado"
  else
    warn "No se detectó ChromeOS. El script está pensado para Crostini/ChromeOS; continuará en modo compatible Debian/Ubuntu."
  fi
  is_crostini && info "Contenedor Crostini detectado"

  detect_disk
  check_crostini_size

  if [[ $DRY_RUN -eq 0 && $ASSUME_YES -eq 0 ]]; then
    confirm "¿Proceder con la instalación?" || { info "Cancelado por el usuario"; exit 0; }
  fi

  ensure_apt || true
  ensure_flatpak || warn "Flatpak no disponible; instalaciones Flatpak se omitirán"
  # snap es opcional en Crostini
  ensure_snap || true

  case "$CATEGORY" in
    all)
      install_base; install_desktop; install_dev; install_media; install_games; install_network; install_utility; install_office ;;
    base) install_base ;;
    desktop) install_desktop ;;
    dev) install_dev ;;
    media) install_media ;;
    games) install_games ;;
    network) install_network ;;
    utility) install_utility ;;
    office) install_office ;;
    *) err "Categoría desconocida: $CATEGORY"; usage; exit 1 ;;
  esac

  print_report
  if [[ $FAIL -gt 0 ]]; then
    log "${YELLOW}Completado con errores. Revisa $LOG_FILE${NC}"
    exit 2
  fi
  log "${GREEN}Completado correctamente.${NC}"
}

main "$@"
