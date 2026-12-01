# Guía didáutica (Bable / Asturianu)

Esta guía esplica **qué fai**'l proyeutu, **cómo usalu** y **cómo adautalu** en ChromeOS.

## 1. ¿Qué problema igua?

Cuando camudes d'equipu o reinstales ChromeOS, volver instalar les aplicaciones ye lento y fácil d'equivocase. Esti proyeutu ufierta un script que:

1. Detecta l'entornu y el discu.
2. Comprueba si hai espaciu bastante.
3. Instala aplicaciones per categoríes.
4. Usa alternatives si una app nun ta disponible en ChromeOS.
5. Xenera un informe final.

## 2. Conceutos básicos

- **ChromeOS**: sistema operativu de Google. Pue executar apps web, Android y Linux.
- **Crostini**: contenedor Linux dientro de ChromeOS (normalmente Debian). Equí execútase'l script.
- **APT**: xestor de paquetes de Debian/Ubuntu (`apt-get install`).
- **Flatpak**: sistema de paquetes d'aplicaciones, mui útil en ChromeOS.
- **Snap**: otru sistema de paquetes; en Crostini pue nun tar disponible por defeutu.

## 3. Preparación en ChromeOS

1. Abri **Axustes**.
2. Ve a **Desendolcadores**.
3. Activa **Entornu de desendolcu Linux**.
4. Pon un tamañu de discu suficiente (recomendao 30 GB o más pa una instalación completa).
5. Abri l'app **Terminal** y entra nel contenedor Linux.

## 4. Algamar el proyeutu

```bash
git clone https://github.com/<USUARIU>/sc_autoinst_chromeos_C20.git
cd sc_autoinst_chromeos_C20
```

Si baxasti un ZIP, descomprímilu y entra na carpeta.

## 5. Primera execución segura (simulación)

```bash
chmod +x install_apps_chromeos.sh
./install_apps_chromeos.sh --dry-run
```

`--dry-run` nun instala nada: amuesa qué fadría. Ye la meyor forma d'entamar.

## 6. Escoyer una categoría

Instalar namái lo básico:

```bash
./install_apps_chromeos.sh --category base
```

Categoríes disponibles:

- `base`: utilidaes y dependencies comunes.
- `desktop`: utilidaes d'escritoriu.
- `dev`: ferramientes de desendolcu.
- `media`: audio, videu, imaxe.
- `games`: xuegos y emuladores.
- `network`: restoladores, rede, comunicación.
- `utility`: utilidaes varies.
- `office`: ofimática y PDF.
- `all`: toes.

## 7. Deteición del discu

El script amuesa:

- **Particiones y discos**: con `lsblk`.
- **Espaciu disponible**: con `df`.
- **Estimación**: GB aproximados per categoría.

Si hai pocu espaciu, instala per partes:

```bash
./install_apps_chromeos.sh --category base
./install_apps_chromeos.sh --category office
```

## 8. Alternatives cuando una app nun esiste en ChromeOS

Non toles apps de Linux clásicu funcionen igual en ChromeOS. El script fai esto:

1. Tenta'l paquete orixinal (APT/Flatpak/Snap).
2. Si nun esiste, tenta una alternativa.
3. Si nun hai alternativa automática, márcalu como omitíu y escríbilu nel informe.

Exemplu: si `anydesk` nun ta disponible per APT, pue usase Flatpak o Chrome Remote Desktop.

## 9. Revisar logs ya informe

Al acabar vas ver:

- `install_YYYYMMDD_HHMMSS.log`: detalle téunicu.
- `install_report.txt`: resume d'OK, alternatives, omitíes y fallíes.

Si daqué falla, busca'l nome del paquete nel log:

```bash
grep -n "nome-paquete" install_*.log
```

## 10. Personalizar el script

Abri `install_apps_chromeos.sh` y edita les llistes dientro de funciones como `install_media()` o `install_dev()`.

Amestar un paquete APT:

```bash
install_apt_pkg "nome-paquete" "Descripción" categoria || true
```

Amestar un Flatpak:

```bash
install_flatpak_app "app.id.Flatpak" "Descripción" categoria || true
```

Amestar con alternativa:

```bash
install_with_alternative "App" categoria apt paquete flatpak app.id "Nota"
```

## 11. Bones práutiques

- Prueba con `--dry-run` dempués de cada cambéu.
- Nun uses `--yes` ensin facer antes una simulación.
- Revisa l'espaciu enantes d'instalar `games` o `dev`.
- Guarda l'informe pa comparar instalaciones.

## 12. Exerciciu propuestu

1. Executa `--dry-run --category base`.
2. Instala `base`.
3. Amiesta una app Flatpak a `utility`.
4. Vuelvi executar `--dry-run` y comprueba qu'apaez.
5. Xenera un ZIP de release.

## Apéndiz: Windows

1. Instala WSL2 con `wsl --install` y trabaya dende la distro Ubuntu.
2. Pa sincronizar espeyos dende PowerShell, define `GITLAB_TOKEN` o `GH_TOKEN` y executa’l `.ps1` correspondiente en `scripts/`.
3. Comprueba’l resultáu con `git status` y `git ls-remote` en dambes plataformes.


## Apéndiz: Android

1. Instala Termux dende F-Droid (non de Google Play) y executa `pkg update && pkg install git openssh`.
2. Clona’l repositoriu: `git clone <url> && cd <repo>`.
3. Pa sincronizar espeyos dende’l móvil, define `GITLAB_TOKEN` o `GH_TOKEN` y executa `scripts/mirror-to-gitlab.termux.sh` o `scripts/mirror-to-github.termux.sh`.
4. Comprueba con `git status`, `git ls-remote` y viendo los cambios na otra plataforma.


## Apéndiz: versión de Windows (.NET)

1. Instala’l SDK de .NET 10 y abre PowerShell en `dotnet/MirrorNet`.
2. Compila con `dotnet publish -c Release -r win-x64 --self-contained false`.
3. Define `GITLAB_TOKEN` o `GH_TOKEN` y executa `MirrorNet.exe --to=gitlab` o `--to=github`.
4. El programa comprueba cada códigu de salida de `git` y avisa si da fallu daqué.
