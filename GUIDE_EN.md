# Didactic Guide (English)

This guide explains **what the project does**, **how to use it**, and **how to adapt it** on ChromeOS.

## 1. What problem does it solve?

When you switch devices or reset ChromeOS, reinstalling apps is slow and error-prone. This project provides a script that:

1. Detects the environment and disk layout.
2. Checks available disk space.
3. Installs apps by category.
4. Uses alternatives when an app is not available on ChromeOS.
5. Generates a final report.

## 2. Basic concepts

- **ChromeOS**: Google's operating system. It can run web, Android, and Linux apps.
- **Crostini**: the Linux container inside ChromeOS (usually Debian). The script runs here.
- **APT**: Debian/Ubuntu package manager (`apt-get install`).
- **Flatpak**: application packaging system, very useful on ChromeOS.
- **Snap**: another package system; it may not be available by default in Crostini.

## 3. ChromeOS preparation

1. Open **Settings**.
2. Go to **Developers**.
3. Enable **Linux development environment**.
4. Allocate enough disk size (30 GB+ recommended for a full install).
5. Open the **Terminal** app and enter the Linux container.

## 4. Get the project

```bash
git clone https://github.com/<USER>/sc_autoinst_chromeos_C20.git
cd sc_autoinst_chromeos_C20
```

If you downloaded a ZIP, extract it and enter the folder.

## 5. Safe first run (simulation)

```bash
chmod +x install_apps_chromeos.sh
./install_apps_chromeos.sh --dry-run
```

`--dry-run` installs nothing; it shows what would happen. Recommended first step.

## 6. Choose a category

Install only base packages:

```bash
./install_apps_chromeos.sh --category base
```

Available categories:

- `base`: common utilities and dependencies.
- `desktop`: desktop utilities.
- `dev`: development tools.
- `media`: audio, video, image apps.
- `games`: games and emulators.
- `network`: browsers, network, communication.
- `utility`: miscellaneous utilities.
- `office`: office and PDF apps.
- `all`: everything.

## 7. Disk detection

The script shows:

- **Partitions/disks**: via `lsblk`.
- **Available space**: via `df`.
- **Estimate**: approximate GB per category.

If space is low, install in stages:

```bash
./install_apps_chromeos.sh --category base
./install_apps_chromeos.sh --category office
```

## 8. Alternatives when an app is unavailable

Not every classic Linux app behaves the same on ChromeOS. The script:

1. Tries the original package (APT/Flatpak/Snap).
2. Tries an alternative if unavailable.
3. Marks it as skipped and records it in the report if no automatic alternative exists.

Example: if `anydesk` is unavailable through APT, use Flatpak or Chrome Remote Desktop.

## 9. Logs and report

After execution you get:

- `install_YYYYMMDD_HHMMSS.log`: technical detail.
- `install_report.txt`: summary of OK, alternatives, skipped, failed.

To inspect failures:

```bash
grep -n "package-name" install_*.log
```

## 10. Customize the script

Open `install_apps_chromeos.sh` and edit the lists in functions like `install_media()` or `install_dev()`.

Add an APT package:

```bash
install_apt_pkg "package-name" "Description" category || true
```

Add a Flatpak:

```bash
install_flatpak_app "app.id.Flatpak" "Description" category || true
```

Add with alternative:

```bash
install_with_alternative "App" category apt package flatpak app.id "Note"
```

## 11. Good practices

- Test with `--dry-run` after every change.
- Do not run `--yes` before a dry run.
- Check disk space before `games` or `dev`.
- Keep reports to compare installations.

## 12. Suggested exercise

1. Run `--dry-run --category base`.
2. Install `base`.
3. Add a Flatpak app to `utility`.
4. Run `--dry-run` again and verify it appears.
5. Create a release ZIP.
