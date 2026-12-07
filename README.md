# Mirror Status
- GitHub: https://github.com/BENDER35/sc_autoinst_chromeos_C20
- GitLab: https://gitlab.com/BENDER_5000/sc_autoinst_chromeos_C20

This project is mirrored between GitHub and GitLab for backup and accessibility.


Script para autoinstalar aplicaciones en **ChromeOS (Crostini/Linux)** a partir de un inventario de aplicaciones, con detección de disco, verificación de espacio, alternativas cuando una app no está disponible en ChromeOS, e informes de instalación.

> **Nota**: El script fue generado en un entorno Ubuntu a partir del inventario real del equipo. Está diseñado para ejecutarse en el contenedor Linux de ChromeOS (Crostini/Debian), pero también funciona en Debian/Ubuntu compatibles.

## Características

- **Detección de entorno**: identifica ChromeOS/Crostini y avisa si se ejecuta en otro Linux.
- **Detección de disco**: muestra particiones (`lsblk`/`df`), espacio disponible y estimación por categoría.
- **Verificación de espacio**: comprueba mínimo recomendado antes de instalar.
- **Instalación por categorías**: `base`, `desktop`, `dev`, `media`, `games`, `network`, `utility`, `office`, `all`.
- **Alternativas**: si una app no está disponible, intenta alternativa APT/Flatpak o indica alternativa manual.
- **Modos seguros**: `--dry-run` para simular, `--yes` para ejecución no interactiva.
- **Registro e informe**: genera log detallado e informe resumen.

## Archivos

| Archivo | Descripción |
|---|---|
| `install_apps_chromeos.sh` | Script principal de instalación |
| `README.md` | Este documento |
| `GUIA_DIDACTICA_ES.md` | Guía didáctica en español |
| `GUIDE_EN.md` | Didactic guide in English |
| `GUIA_DIDACTICA_AST.md` | Guía didáutica en bable/asturianu |
| `scripts/setup_mirrors.sh` | Configura remotos GitHub/GitLab y mirror push |
| `scripts/mirror_sync.sh` | Sincronización bidireccional manual/cron |
| `.github/workflows/mirror.yml` | Mirror automático GitHub -> GitLab |

## Requisitos

- ChromeOS con Linux (Crostini) activado, o Debian/Ubuntu compatible.
- `bash`, `sudo`, `apt-get`.
- Conectividad a Internet.
- Opcional: `flatpak` (el script puede instalarlo), `snap` (opcional).

## Uso rápido

```bash
git clone <REPO_URL>
cd sc_autoinst_chromeos_C20
chmod +x install_apps_chromeos.sh
./install_apps_chromeos.sh --dry-run
./install_apps_chromeos.sh --category base
./install_apps_chromeos.sh --yes --category all
```

## Opciones

```text
--dry-run            Simula sin instalar
--yes                No pide confirmación
--category CAT       all|base|desktop|dev|media|games|network|utility|office
--report FILE        Ruta del informe
-h, --help           Ayuda
```

## Detección de disco y espacio

El script ejecuta:

- `lsblk -o NAME,SIZE,FSTYPE,TYPE,MOUNTPOINTS,MODEL`
- `df -h` / `df -Pk /`

Comprueba el espacio disponible en `/` y advierte si:

- `< 15 GB`: espacio insuficiente para instalación completa.
- `< 30 GB`: espacio justo; recomendable instalar por categorías.

En Crostini, el tamaño del contenedor se ajusta en: **Ajustes de ChromeOS > Desarrolladores > Entorno de desarrollo Linux > Tamaño del disco**.

## Inventario y alternativas

El inventario base se obtuvo con:

```bash
apt-mark showmanual
snap list
flatpak list --app
lsblk
df -h
```

Ejemplos de alternativas:

| App original | Estado en ChromeOS/Crostini | Alternativa |
|---|---|---|
| AnyDesk | Puede no estar en repos APT | Flatpak/Chrome Remote Desktop |
| Cloudflare WARP | Sin soporte oficial Crostini | WireGuard/VPN Android/extensión |
| Balena Etcher | No siempre necesario | Impression / Recuperación de Chromebook |
| Distrobuilder | Orientado a LXD/Linux clásico | No aplica en Crostini |
| Visual Studio Code | Disponible por repo/paquete | Flatpak `com.visualstudio.code` |
| Juegos/Emuladores | Dependen de GPU | Flatpak + verificar soporte Vulkan |

## Mirror GitHub / GitLab

### 1. Configurar remotos

```bash
./scripts/setup_mirrors.sh
```

Variables esperadas (o edición del script):

- `GITHUB_REPO` - ej. `git@github.com:USER/sc_autoinst_chromeos_C20.git`
- `GITLAB_REPO` - ej. `git@gitlab.com:USER/sc_autoinst_chromeos_C20.git`

### 2. Mirror automático

- **GitHub Actions**: `.github/workflows/mirror.yml` empuja a GitLab en cada push.
  - Configura secreto `GITLAB_MIRROR_TOKEN` (token con permiso de escritura al repo GitLab).
  - Configura variable/secreto `GITLAB_REPO_URL`.
- **GitLab CI** (opcional): puede configurarse el sentido inverso con token de GitHub.

### 3. Verificación

```bash
./scripts/mirror_sync.sh --check
```

## Release

El workflow `.github/workflows/release.yml` crea un ZIP en cada tag `v*` o manualmente. También puede hacerse manual:

```bash
zip -r sc_autoinst_chromeos_C20.zip . -x '.git/*'
gh release create v1.0.0 sc_autoinst_chromeos_C20.zip --title "v1.0.0" --notes "Initial release"
```

## Seguridad y advertencias

- Revisa el script antes de ejecutarlo: instala paquetes con `sudo`.
- En ChromeOS, algunas apps gráficas dependen de Wayland/Sommelier.
- Juegos y emulación dependen del soporte de GPU del dispositivo.
- No ejecutes con `--yes` sin haber probado `--dry-run`.

## Licencia

Añade la licencia que prefieras (MIT, GPL-3.0, etc.) antes de publicar.

## Uso en Windows

- **WSL2 (recomendado):** `wsl --install`, después abre Ubuntu y ejecuta los scripts `.sh` como en Linux.
- **PowerShell nativo:** los scripts de espejo tienen versión `.ps1` en `scripts/`:

```powershell
$env:GITLAB_TOKEN = "tu-token-de-gitlab"
.\scripts\mirror-to-gitlab.ps1
$env:GH_TOKEN = "tu-token-de-github"
.\scripts\mirror-to-github.ps1
```

- Si el script principal solo existe en Bash, ejecútalo desde WSL o Git Bash.


## Uso en Android

- **Termux (recomendado):** instala Termux desde F-Droid y ejecuta `pkg update && pkg install git openssh`; después clona el repositorio con `git clone <url>`.
- **Scripts de espejo para Termux:** están en `scripts/` con el sufijo `.termux.sh`:

```bash
export GITLAB_TOKEN="tu-token-de-gitlab"
./scripts/mirror-to-gitlab.termux.sh
export GH_TOKEN="tu-token-de-github"
./scripts/mirror-to-github.termux.sh
```

- Los scripts `.sh` originales también funcionan en Termux. Si alguna herramienta requiere escritorio, usa `proot-distro install ubuntu`.


## Versión Windows (.NET)

El espejo también está implementado en C#/.NET 10 en `dotnet/MirrorNet`:

```powershell
cd dotnet\MirrorNet
dotnet publish -c Release -r win-x64 --self-contained false
$env:GITLAB_TOKEN = "tu-token-de-gitlab"
.\bin\Release\net10.0\win-x64\publish\MirrorNet.exe --to=gitlab
$env:GH_TOKEN = "tu-token-de-github"
.\bin\Release\net10.0\win-x64\publish\MirrorNet.exe --to=github
```

Los repositorios de destino ya vienen configurados en `mirror.json`; también puedes indicarlos con `--repo=owner/name.git`.
