# AGENTS.md

Instructions for AI coding agents (and humans) working on this repository.

## Project

**BisLoot** is a World of Warcraft **3.3.5a** addon (`## Interface: 30300`) that shows the best in
slot gear, talents, glyphs and stats for every class and spec (Phase 5: ICC and Ruby Sanctum), plus
a guild list of who has it installed. See [README.md](README.md) for features.

It carries Warmane BiS Gear 1.9.1, taken out of the Bastion addon's `BiSGear/` module. The globals
keep their names (`WarmaneBiSGear`, `WarmaneBiSGear_Data`, `WarmaneBiSGear_Talents`,
`WarmaneBiSGear_Stats`), so Bastion's BiS Gear tab and roll window use BisLoot's copy when both run.

### Layout

The repository root **is** the addon folder. Locally it must be cloned to
`<WoW>\Interface\AddOns\BisLoot\` (folder name must match the `.toc`), so the game loads the
working copy directly.

| File | Purpose |
|---|---|
| `BisLoot.toc` | Addon manifest: interface version, **version number**, SavedVariables, **file list / load order** |
| `Talents.lua` | Load guard (steps aside if another copy of Warmane BiS Gear runs) + **generated** talent trees from the client's DBC files |
| `BiS.lua` | **Data**: BiS gear, enchants, gems, talents and glyphs per spec (`WarmaneBiSGear_Data`), and the BiS set's stats (`WarmaneBiSGear_Stats`) |
| `Core.lua` | Theme (`W.THEME`, `W.Skin`), settings (`BisLootDB`), item tooltips, `/bl` slash command, minimap button, WBGT talent report |
| `UI.lua` | The window: sidebar, Gear / Talents / Glyphs / Stats tabs |
| `Guild.lua` | Guild list: who has BisLoot (addon prefix `BisLoot`), limited to the ranks in `G.ALLOWED_RANKS` |
| `VersionCheck.lua` | Update notice: hears other copies' versions (guild, raid, party), shows the Update button, the chat [Update] link and the download popup (`/bl testupdate` to try it) |
| `Media/*.blp` | Class background pictures (`/bl bg`); loaded by path, not listed in the `.toc` |
| `.github/workflows/release.yml` | Builds the installable zip and publishes a release of this repo on push to `main` |
| `.github/CODEOWNERS` | Auto-requests a review from `@KostasSot` on every PR |

The game only loads files listed in the `.toc`, in that order; `README.md`, `AGENTS.md` and
`.github/` are ignored by WoW. If you add a new `.lua` file, **add it to the `.toc`**, or neither
the game nor the release zip will include it. Files outside the `.toc` that the addon needs
(like `Media/`) must be copied by the "Build addon zip" step of the workflow.

### Editing BiS data

`BiS.lua` was generated (sixtyupgrades exports, AtlasLoot sources, Questie item ids); the generator
scripts are not in this repo, so small changes are made by hand. A gear entry is
`{ itemId, name, enchant, quality, source (short), source (long), enchantId, { gems }, { enchant item } }`;
talents are one digit per talent, in `Talents.lua` order. Changing items does not update the Stats
tab's "BiS SET" numbers.

## Git workflow

**Never commit or push directly to `main`.** `main` is the release branch: every push to it can
publish a release. GitHub enforces this: `main` only accepts merged pull requests.

1. **Start from up-to-date `main`:**
   ```sh
   git checkout main
   git pull origin main
   ```
2. **Work on your own branch.** The maintainer works on the `Kostas` branch; everyone else
   creates a branch named after themselves or the change, e.g. `feature/new-phase`.
   ```sh
   git checkout -b <your-branch>        # or: git checkout Kostas && git merge main
   ```
3. **Commit** with clear messages describing *what* and *why*.
4. **Push your branch:** `git push -u origin <your-branch>`
5. **Open a pull request into `main`:**
   ```sh
   gh pr create --base main --head <your-branch> --title "<short summary>" \
     --body "<what changed, how it was tested in game>"
   ```
   `.github/CODEOWNERS` requests `KostasSot` automatically.
6. **Do not merge your own PR** unless you are the maintainer. `KostasSot` reviews and merges.

## Releases

Releases are fully automatic. **Do not create tags or releases by hand.**

- This repo is **public** and `main` is **protected**: no direct or force pushes, changes only
  through pull requests. Players download from this repo's **Releases** page
  (https://github.com/KostasSot/bis-loot/releases/latest). `/bl version` prints that link
  (`W.UPDATE_URL` in `Core.lua`).
- On every push to `main`, `.github/workflows/release.yml` reads `## Version:` from `BisLoot.toc`.
- If release `v<version>` doesn't exist yet, it builds `BisLoot.zip` (a `BisLoot/` folder with the
  `.toc`, the files it lists and `Media/`) and publishes release `v<version>` (tagging the merged
  commit) with the commit titles since the previous tag as notes.
- If that version is already released, nothing happens.
- Publishing uses the built-in `GITHUB_TOKEN` (`contents: write`); no secrets to maintain.

**So: if a PR should ship to players, bump `## Version:` in `BisLoot.toc` in that PR.**
The in-game version (`W.ADDON_VERSION`) is read from the same line. (`W.VERSION` is the
Warmane BiS Gear version, sent in the WBGT raid report; leave it.)

| Change | Example |
|---|---|
| Bug fix | `1.0.0` -> `1.0.1` |
| New feature or new BiS data | `1.0.1` -> `1.1.0` |
| Breaking change (e.g. SavedVariables format without migration) | `1.1.0` -> `2.0.0` |

## Coding guidelines (WoW 3.3.5a)

- **Lua 5.1** and the **3.3.5 API** only. Not available: `C_Timer`, `C_*` namespaces,
  `BackdropTemplate`, `Ambiguate`, `GET_ITEM_INFO_RECEIVED`, `IsInGroup()`, `GetNumGroupMembers()`.
  Use `GetNumRaidMembers()` / `GetNumPartyMembers()`, OnUpdate timers, `SetBackdrop` directly.
- Colours, fonts and frame skins come from `W.THEME` / `W.Skin` in `Core.lua`; keep new UI on them.
- A texture in the `BACKGROUND` layer can end up under or over the frame's backdrop (same layer,
  no fixed order): put pictures and fills meant to show above the backdrop in `BORDER` or higher.
- Templates that reference `$parent`-named children (`UICheckButtonTemplate`,
  `FauxScrollFrameTemplate`) need a **unique frame name**.
- `GetItemInfo` may return nil for uncached items; the window primes them (`W:PrimeItems`).
- Do not remove or edit the encoded origin text in `Core.lua` / `UI.lua`: `W:Intact()` checks it,
  and the addon switches itself off if it fails.

## Testing

There is no automated test suite; the addon is tested **in game**:

1. Edit the files in `Interface\AddOns\BisLoot\`, then `/reload`.
   (A `.toc` change or a **new file** needs a full client restart.)
2. `/bl` and go through each class, spec and tab.
3. Guild list: `/blguild` (needs one of the allowed ranks), **Check now** with a guildmate online.
4. Lua errors: `/console scriptErrors 1`, or an error catcher such as !Swatter / BugSack.

In the PR description, state what you tested in game.
