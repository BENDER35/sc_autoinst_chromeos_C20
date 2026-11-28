# Guía didáctica (Español)

Esta guía explica **qué hace** el proyecto, **cómo usarlo** y **cómo adaptarlo** en ChromeOS.

## 1. ¿Qué problema resuelve?

Cuando cambias de equipo o reinstalas ChromeOS, volver a instalar tus aplicaciones es lento y propenso a errores. Este proyecto ofrece un script que:

1. Detecta el entorno y el disco.
2. Comprueba si hay espacio suficiente.
3. Instala aplicaciones por categorías.
4. Usa alternativas si una app no está disponible en ChromeOS.
5. Genera un informe final.

## 2. Conceptos básicos

- **ChromeOS**: sistema operativo de Google. Puede ejecutar apps Android, web y Linux.
- **Crostini**: contenedor Linux dentro de ChromeOS (normalmente Debian). Aquí se ejecuta el script.
- **APT**: gestor de paquetes de Debian/Ubuntu (`apt-get install`).
- **Flatpak**: sistema de paquetes de aplicaciones, muy útil en ChromeOS.
- **Snap**: otro sistema de paquetes; en Crostini puede no estar disponible por defecto.

## 3. Preparación en ChromeOS

1. Abre **Ajustes**.
2. Ve a **Desarrolladores**.
3. Activa **Entorno de desarrollo Linux**.
4. Asigna tamaño de disco suficiente (recomendado 30 GB o más para instalación completa).
5. Abre la app **Terminal** y entra en el contenedor Linux.

## 4. Obtener el proyecto

```bash
git clone https://github.com/<USUARIO>/sc_autoinst_chromeos_C20.git
cd sc_autoinst_chromeos_C20
```

Si descargaste un ZIP, descomprímelo y entra en la carpeta.

## 5. Primera ejecución segura (simulación)

```bash
chmod +x install_apps_chromeos.sh
./install_apps_chromeos.sh --dry-run
```

`--dry-run` no instala nada: muestra qué haría. Es la forma recomendada de empezar.

## 6. Elegir una categoría

Instalar solo lo básico:

```bash
./install_apps_chromeos.sh --category base
```

Categorías disponibles:

- `base`: utilidades y dependencias comunes.
- `desktop`: utilidades de escritorio.
- `dev`: herramientas de desarrollo.
- `media`: audio, vídeo, imagen.
- `games`: juegos y emuladores.
- `network`: navegadores, red, comunicación.
- `utility`: utilidades varias.
- `office`: ofimática y PDF.
- `all`: todas.

## 7. Entender la detección de disco

El script muestra:

- **Particiones y discos**: con `lsblk`.
- **Espacio disponible**: con `df`.
- **Estimación**: GB aproximados por categoría.

Si el espacio es bajo, instala por partes:

```bash
./install_apps_chromeos.sh --category base
./install_apps_chromeos.sh --category office
```

## 8. Alternativas cuando una app no existe en ChromeOS

No todas las apps de Linux clásico funcionan igual en ChromeOS. El script aplica esta lógica:

1. Intenta el paquete original (APT/Flatpak/Snap).
2. Si no existe, intenta una alternativa.
3. Si no hay alternativa automática, la marca como omitida y lo escribe en el informe.

Ejemplo: si `anydesk` no está disponible por APT, se puede usar Flatpak o Chrome Remote Desktop.

## 9. Revisar logs e informe

Al finalizar verás:

- `install_YYYYMMDD_HHMMSS.log`: detalle técnico.
- `install_report.txt`: resumen de OK, alternativas, omitidas y fallidas.

Si algo falla, busca el nombre del paquete en el log:

```bash
grep -n "nombre-paquete" install_*.log
```

## 10. Personalizar el script

Abre `install_apps_chromeos.sh` y edita las listas dentro de funciones como `install_media()` o `install_dev()`.

Para añadir un paquete APT:

```bash
install_apt_pkg "nombre-paquete" "Descripción" categoria || true
```

Para añadir Flatpak:

```bash
install_flatpak_app "app.id.Flatpak" "Descripción" categoria || true
```

Para añadir con alternativa:

```bash
install_with_alternative "App" categoria apt paquete flatpak app.id "Nota"
```

## 11. Buenas prácticas

- Prueba con `--dry-run` después de cada cambio.
- No uses `sudo` dentro de listas arbitrarias sin entender el comando.
- Revisa el espacio antes de instalar `games` o `dev`.
- Guarda el informe para comparar instalaciones.

## 12. Ejercicio propuesto

1. Ejecuta `--dry-run --category base`.
2. Instala `base`.
3. Añade una app Flatpak a `utility`.
4. Vuelve a ejecutar `--dry-run` y comprueba que aparece.
5. Genera un ZIP de release.
