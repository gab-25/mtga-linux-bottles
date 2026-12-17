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
3. Downloads the official `MTGAInstaller.exe` from the Wizards of the Coast servers
   (`mtgarena.downloads.wizards.com`).
4. Runs the installer inside the bottle (complete its window: Next → Install → Finish)
   and adds the MTG Arena launcher to the bottle's programs.
   The launcher downloads the game and keeps it up to date.

The script can be run again safely: it reuses an existing bottle and skips the steps already done.

## Tested on

| Distribution | Bottles | Runner             | DXVK  | VKD3D-Proton |
|--------------|---------|--------------------|-------|--------------|
| Fedora 45    | 67.12   | `protosoda-11.0-3` | 3.1.1 | 3.1          |

Tested it on another setup? Open an issue or a pull request to add it to the table.

## Export your card collection

MTG Arena has no built-in collection export, and the collection has not been written to
`Player.log` for years. Community tools read it from the memory of the running game instead.
[MTGA-collection-exporter](https://github.com/NthPhantom10/MTGA-collection-exporter) runs on Linux,
finds the game process on its own (no paths to configure for Bottles) and writes:

- `mtga_collection.txt`: a readable list (`Count Name (SET)`)
- `mtga_collection.csv`: import it at [moxfield.com](https://moxfield.com) → Collection → Import
- `mtga_collection.json`: count, name, set and collector number of every card

Requirements: Python 3.10+ and memory reads allowed by the kernel.
Check it with `sysctl kernel.yama.ptrace_scope`: with `0` no extra step is needed,
with `1` or higher run the tool with `sudo`.

1. Install the tool:

   ```bash
   git clone https://github.com/NthPhantom10/MTGA-collection-exporter.git
   cd MTGA-collection-exporter
   python3 -m venv .venv && .venv/bin/pip install .
   ```

2. Start MTG Arena from Bottles, log in and open the **Collection** (or **Decks**) tab once,
   so the collection is loaded in memory.

3. Run the export from the tool's folder:

   ```bash
   .venv/bin/python mtg.py
   ```

   The tool asks for a few **anchor cards**: cards you own and how many copies you have.
   It uses them to find your collection in memory, so pick rare cards
   (for example legendaries) and enter the exact quantities.
   The anchors are saved and offered again on the next run.

Notes:

- The first run downloads the Scryfall card database (about 250 MB) and caches it.
- If the collection is not found, make sure the Collection tab was opened and try different anchor cards.
- MTGA-collection-exporter is a third-party, unofficial tool: it reads the game's memory read-only,
  like other Arena trackers. Use it at your own risk.
- To export a **single deck** you don't need any tool: in Arena open **Decks**, select the deck
  and click **Export**. The deck list is copied to the clipboard in a format Moxfield,
  Archidekt and other sites can import.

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
