<p align="center">
  <img src="media/icon.svg" width="96" alt="Statisfaction"/>
</p>

<h1 align="center">Statisfaction</h1>

<p align="center">Secondary stat priority for your spec and hero tree, with live diminishing returns. Get what you came for.</p>

---

## What it does

A small panel that shows the recommended secondary stat priority for your current specialization and active **Hero Talent Tree**, next to your live Crit / Haste / Mastery / Versatility numbers. Priorities follow the [method.gg](https://method.gg) guides (12.1).

By default the panel docks to the right of the Character panel and only shows while that is open. Detach it to keep it on screen (optionally only in combat).

It also tracks secondary stat diminishing returns (DR) in real time, and pushes a stat down the priority once it is past a DR bracket, so the banner always shows what to aim for *now*:

| Rating bonus | Penalty |
|---|---|
| 0% – 30% | none |
| 30% – 39% | 10% |
| 39% – 47% | 20% |
| 47% – 54% | 30% |
| 54% – 66% | 40% |
| > 66% | 50% |

## Commands

| Command | Action |
|---------|--------|
| `/statis` | Toggle the panel (opens the Character panel when docked) |
| `/statis config` | Open settings |
| `/statis dock` | Dock to / detach from the Character panel |
| `/statis lock` | Lock/unlock the detached panel |
| `/statis compact` | Toggle compact mode |
| `/statis reset` | Reset position |
| `/statis info` | Print spec, hero tree, priority and where it came from |
| `/statis pawn` | Pawn import string for your current weights |

`/statisfaction` works too. Settings also live under *Options > AddOns > Statisfaction*.

## Pawn

With [Pawn](https://www.curseforge.com/wow/addons/pawn) installed, Statisfaction adds a read-only scale for your spec (under *Statisfaction* in Pawn's scale list) and keeps it current as your gear, spec, hero tree or priority changes. It updates out of combat.

The weights come from the priority, not from sims:

- The top secondary is worth 1, and each rank below it 0.85 of the one above (`>` is a full rank, `>=` half a rank, `=` none).
- Each weight is multiplied by the share of a rating point that DR lets through at your current rating: a stat in the 10% bracket counts ×0.9.
- Your primary stat is worth 1.05.

Those two numbers come from the Ask Mr. Robot scales bundled with Pawn, so a close comparison is only as good as the priority behind it. Weights are worked out at your current ratings, so a big gear jump is a first-order estimate until it recomputes after you equip.

`/statis pawn` gives the same weights as an import string, for an editable copy or for sharing.

## Priorities from other addons

Addons can supply their own priorities, which take precedence over the built-in table (OffBeat does this for its spec profiles):

```lua
if Statisfaction then
    Statisfaction:RegisterPriorityProvider("MyAddon", function(specId, heroTree)
        -- rank map: lower = higher priority. Equal = "=", gap < 1 = ">=", gap >= 1 = ">"
        return { HASTE = 1, CRIT = 2, MASTERY = 2, VERS = 3 }, "My Profile"
    end)
end
```

Return `nil` to fall through. Legacy strings like `"Haste > Crit = Mastery > Vers"` are accepted as well. Call `Statisfaction:RequestRefresh()` when your answer changes.

## Installation

From source: clone (or symlink) this repo into `Interface/AddOns/Statisfaction`, then fetch the libraries:

```bash
./download_deps.sh      # macOS/Linux
.\download_deps.ps1     # Windows
```

## License

MIT
