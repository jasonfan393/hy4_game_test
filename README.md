# Blackjack — `hy4_game_test`

A tiny, self-contained blackjack game: you versus the house, one deck, no insurance, with real card art and animated deals.

> **This project was vibe-coded as a test of Hy4's capability.** It was built in an OpenCode session from a short prompt, iterating through questions, implementation, screenshots and scripted play-tests. It is a deliberate experiment in what a fast model can produce end to end — not a polished commercial product.

## Play it (no source code or Godot needed)

1. Go to **[Releases](https://github.com/jasonfan393/hy4_game_test/releases/latest)** and download the archive for your platform:
   - `blackjack-linux.zip` — Linux (x86_64)
   - `blackjack-windows.zip` — Windows (x86_64)
   - `blackjack-macos.zip` — macOS universal (Intel + Apple Silicon)
2. Unzip it into any folder.
3. Run the game:
   - **Linux:** open a terminal in that folder and run `./blackjack.x86_64` (or make it executable first: `chmod +x blackjack.x86_64`), or double-click it in your file manager.
   - **Windows:** double-click `blackjack.exe`.
   - **macOS:** open `Blackjack.app`. If macOS says the app is from an unidentified developer, right-click it and choose **Open** (the release is unsigned).

Nothing is installed system-wide, and no Godot installation is required. Your progress is saved to the `Blackjack` folder under Godot's user data directory (`~/.local/share/godot/app_userdata/Blackjack/` on Linux, `%APPDATA%\Godot\app_userdata\Blackjack` on Windows, `~/Library/Application Support/Godot/app_userdata/Blackjack/` on macOS).

## How to play

- **Main menu:** New Game, Continue (resumes a saved hand), How to Play, Quit.
- **Betting:** pick a chip (5 / 10 / 25 / 50 / 100 / 250), then press **Deal**. You start with $1,000.
- **Your turn:** **Hit**, **Stand**, **Double** (double the bet, take one card, then stand) or **Split** (same-value first two cards, up to four hands; split aces get one card each).
- **Dealer:** reveals the hole card and draws until 17, standing on soft 17.
- **Payouts:** blackjack pays 3:2, ties push.

## For developers

The Godot 4.7.2 project source lives in this repository. To run it from source, open the folder in Godot and press Play, or:

```bash
godot --path .
```

Main scene: `scenes/Main.tscn`.

| Path | What it is |
| --- | --- |
| `scripts/Main.gd` | switches between menu and game |
| `scripts/Menu.gd` | main menu and rules panel |
| `scripts/BlackjackGame.gd` | betting, rules, turn flow, animation, save/load |
| `scripts/Card.gd` | card textures, face-down state, flip |
| `scripts/DeckUtil.gd`, `UIHelper.gd`, `TableCloth.gd` | deck rules and visuals |
| `assets/cards/` | 52 card fronts + card back (300×430 PNG) |
| `export_presets.cfg` | release export presets used to build the downloads |
| `tests/DriveTest.gd` | scripted harness for split/double/save-load checks |

Run the harness with:

```bash
godot --path . --script res://tests/DriveTest.gd
```

### Credits

Card artwork is from [Public Domain Playing Cards](https://github.com/AustinGabriel/Public-Domain-and-CC0-Playing-Cards) by Austin Gabriel, licensed **CC0 1.0** (full text in `assets/cards/LICENSE-CC0.txt`). Everything else was generated during the vibe-coding session.
