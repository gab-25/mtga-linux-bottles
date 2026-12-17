# MTG Arena on Linux with Bottles

A single script that installs **Magic: The Gathering Arena** on Linux using
[Bottles](https://usebottles.com/) (Flatpak), with a configuration that is known to work.

## Requirements

- A Linux distribution with [Flatpak](https://flatpak.org/setup/) and `curl`
- A GPU with working Vulkan drivers (DXVK and VKD3D-Proton need Vulkan)
- About 10 GB of free disk space

The script installs Bottles from Flathub if it is missing.

## Usage

```bash
git clone https://github.com/gab-25/mtga-linux-bottles.git
cd mtga-linux-bottles
./install-mtga.sh
```

If Bottles has just been installed, open it once to complete its first-run setup
(it downloads the default Wine runner), then run the script again.

When the script finishes, open Bottles, select the `MTGA` bottle and launch **MTG Arena**,
or run:

```bash
flatpak run --command=bottles-cli com.usebottles.bottles run -b MTGA -p "MTG Arena"
```

The first launch downloads the game data, which takes a while.

### Options

| Variable      | Default            | Description                  |
|---------------|--------------------|------------------------------|
| `BOTTLE_NAME` | `MTGA`             | Name of the bottle to create |
| `RUNNER`      | `protosoda-11.0-3` | Wine runner to use           |

```bash
BOTTLE_NAME=Arena RUNNER=soda-11.0-10 ./install-mtga.sh
```

If the selected runner is not downloaded, the script falls back to the Bottles default runner.
You can download other runners in **Bottles → Preferences → Runners**.

## What the script does

1. Installs the Bottles Flatpak if needed.
2. Creates a 64-bit bottle with the **Gaming** environment: DXVK, VKD3D-Proton,
   `d3dx9`, `d3dcompiler_43`, `d3dcompiler_47`, core fonts (`arial32`, `times32`, `courie32`),
   `msls31`, `mono` and `gecko`. Windows version: Windows 10.
3. Downloads the latest official installer from the Wizards of the Coast servers
   (`mtgarena.downloads.wizards.com`).
4. Runs the installer inside the bottle and adds the MTG Arena launcher to the bottle's programs.

The script can be run again safely: it reuses an existing bottle and skips the steps already done.

## Tested on

| Distribution | Bottles | Runner             | DXVK  | VKD3D-Proton |
|--------------|---------|--------------------|-------|--------------|
| Fedora 45    | 67.12   | `protosoda-11.0-3` | 3.1.1 | 3.1          |

Tested it on another setup? Open an issue or a pull request to add it to the table.

## Uninstall

Delete the bottle from Bottles (bottle menu → **Delete**), or:

```bash
rm -rf ~/.var/app/com.usebottles.bottles/data/bottles/bottles/MTGA
```

## Disclaimer

This project is not affiliated with or endorsed by Wizards of the Coast.
MTG Arena is downloaded from the official servers; no game files are distributed here.
Magic: The Gathering and MTG Arena are trademarks of Wizards of the Coast LLC.

## License

[MIT](LICENSE)
