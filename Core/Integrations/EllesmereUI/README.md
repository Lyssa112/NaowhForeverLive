# EllesmereUI Palette

Colors EllesmereUI with a Naowh theme and puts the colors back after a profile change, an installer or a
profile import. Off unless Settings > EllesmereUI Palette turns it on (`ns.FEATURES.account.euiPalette`),
and only with EllesmereUI installed. Turning that switch off puts EllesmereUI's own colors back, as Restore
does; `/nf palette off` stops the palette and keeps the colors. `/nf palette` does the same by hand. Loads through
`EllesmereUI.xml`, after `Core/Core.xml`.

The palette is your current Naowh theme (`Current Naowh Theme`), Naowh's default, one of the presets or
Forever. Nothing but colors is written, and the switches that let a color show (a unit frame's custom
fill needs "class colored" off). The settings it writes are in `Data.lua`. "Apply To" leaves parts of
EllesmereUI with its own colors: everything, all but the target frame, all but your frame and the target frame,
or all but both frames and the resource bars (swing timer, your cast bar, health, power and class bars); or, for
NaowhUI users, it colors only the windows, tooltips, menus and bags. The game windows, tooltips
and popup menus are EllesmereUI account-wide settings (`EllesmereUIDB`, outside any profile); a game window
picks its colors up the next time it is opened, some after a `/reload`.

"Gradient Backgrounds" (off to start; `/nf palette gradient on|off`) paints the way the headers of Naowh Forever's
windows are painted (`Parts.Band`, `Core/Options/Window.lua`): the accent color at 0.3 on the left (the header bands are 0.16 to 0.2; the chat panel is 70% opaque, so it takes more to look the same), fading to the plain
background on the right, a horizontal gradient. The two start colors are the roles `bgTint` and `bgDeepTint`, the
backgrounds 0.3 of the way to the accent. EllesmereUI can do that only where an element has a background gradient
of its own (`bgGradientEnabled`, `bgGradientDir`, `bgGradientColor`), so it reaches the chat panel, the health and
power bars and the nameplate backgrounds (the cast bar has none). Its game windows, bags and tooltips have no gradient. The lines are `E.GRADIENT` in `Data.lua`; they are part of what the palette
writes only while the box is on, and turning it off gives back what was there, as a narrower scope does.

The account accent (`account.accentColor`) is the palette's accent. EllesmereUI's "Custom Color" theme reads it for its own
highlights, buttons and icons.

"Richer Window Color" (off to start; `/nf palette windows on|off`) paints the game windows (`account.blizzWindowModernDefault`)
the role `windowBg` in place of `bg`. EllesmereUI leaves the Spellbook's parchment page art (`BookBGLeft`, `BookBGRight`) at 10%
over the window color (`EllesmereUIBlizzardSkin_WindowPacks.lua`), which adds about (18, 14, 9) to whatever is under it and
turns a dark plum grey-brown. Taking all of it out, `(bg - 0.1 * page art) / 0.9` per channel and at least 0 (`UnderPageArt` in
`Palettes.lua`), makes the Spellbook show `bg` but is too dark for the NPC dialog, which has a Blizzard picture at 50% over the
whole window, and for windows with no art. `windowBg` is therefore halfway between `bg` and that (`WINDOW_CANCEL_SHARE`):
every window has one color, as EllesmereUI has no setting per window. On Rose Noir that is (31, 11, 26); the Spellbook comes out
near (46, 24, 32) and the NPC dialog near (30, 17, 21), measured on the full version and worked out for this one. The parchment
color `PAGE_ART_COLOR` is fitted from two screenshots of the Spellbook on different window colors, so it is good to a few points
of 255. The line is `E.RICH_WINDOWS`, written only while the box is on; it stays in the windows-only scope.

"Clean Window Art" (off to start; `/nf palette art on|off`) holds the Blizzard art that EllesmereUI leaves over its window
color at alpha 0: the Spellbook's page art, the Appearances backdrop and tile, and the Progress Legacy page backgrounds. The
Legacy cards and category bars become flat panels in the palette's `bg` with a 1px `border` edge, and the ornate divider a
1px line, so the cards still read as cards. Turning it off puts every texture back at the alpha it had. The rules are in
`Art.lua`.

"More Windows" (off to start; `/nf palette more on|off`) skins the game and addon windows EllesmereUI leaves alone (Guild
Control, the guild bank, the PvP and arena windows, the classic quest log and trade skill windows, chat settings, the clock,
BtWQuests, DBM's options and more; the list is `WINDOWS` in `Windows.lua`) through EllesmereUI's own Skinning API, so they
take the window color like the rest. A name the client does not have is never found.

Saved in the account store, `ns.AccountSettings()`: `euiPalette` (the switch) and `euiPaletteState`,
`{ palette = <key>, scope = <key>, gradient = <true or nil>, richWindows = <true or nil>, cleanArt = <true or nil>,
moreWindows = <true or nil>, shared = { applied, backup, switched }, profiles = { [EllesmereUI profile] = { applied,
backup, switched } } }`. Nothing is
saved until the switch is on. Profile strings do not carry it.

### What a window color cannot reach

A window color shows only where EllesmereUI paints a solid color. Where it leaves Blizzard's own art on top, at part opacity
or not faded at all, the art shows through and no palette color changes it. That is how EllesmereUI draws them (10.1.8), not
something the palette writes. Clean Window Art takes out the Spellbook, Appearances and Progress Legacy art below; the rest
needs a change in EllesmereUI:

- Spellbook: the page art at 10% over the whole window. The window color makes up for half of it.
- NPC dialog: a Blizzard picture at 50% over the whole window. This is why the window color is halfway.
- Collections, Appearances tab: `Bg` and `BackgroundTile` kept at 50% behind the grid (`WindowPacks.lua`). On Rose Noir with
  the box off the body measured (37, 28, 26) against a header of (39, 18, 28), brown with a green lean.
- Progress Legacy, Tree tab: `EllesmereUIBlizzardSkin_LegacySystemForever.lua` fades five frame pictures and styles only the
  Reward Track and Challenges pages, so the Tree page keeps its brown art and gold frames.
- The title bar of a skinned window is a black strip at 50% with no setting.
- Read from the code but not looked at in the game: the Talents and profession specialization trees (75%), the trainer top
  strip, the Professions Book cards, the pet loadout cards, the Adventure Guide cards (all partly covered) and the Great Vault,
  character sheet, dressing room and world map scenes.

## Layout

```
Core/Integrations/EllesmereUI/
  EllesmereUI.xml   what loads
  Palettes.lua      the colors: the maths, the 23 roles made from a theme's six colors, the palette list
  Data.lua          which EllesmereUI setting takes which role, in groups, and the switches that let it show
  Engine.lua        finds a setting by its path, writes it, keeps what was there, gives it back
  Art.lua           Clean Window Art: the art rules, held at alpha 0, the flat cards and lines
  Windows.lua       More Windows: the windows EllesmereUI does not skin, through its Skinning API
  Follow.lua        the switch, the hooks on EllesmereUI's profile calls, login, the redraw
  Commands.lua      /nf palette and the lines it prints
Core/Options/PaletteSection.lua   the fold on the Settings page
```

## Why

- It writes `EllesmereUIDB`, the table EllesmereUI's own options write, and asks it to redraw with
  `RefreshAllAddons(true)` (the call its profile switcher makes). No Blizzard frame and no Blizzard function
  is touched or hooked.
- EllesmereUI wants 20 colors and a Naowh theme has six, so `Palettes.lua` makes the rest: the accent is
  lightened until it reads on the panel (contrast 4.5, text 7), the deep accent, power, spare and bar colors
  are the accent at other hues, and the cast bar moves 35 degrees off the accent when it is within 25 of it, so
  it never matches the mana bar. Each color is rounded to a whole 8-bit value before the contrast is checked.
- "Current Naowh Theme" is read from `ns.THEME`, the colors the addon itself is drawn in, so it follows the
  theme after the reload Naowh already asks for, and a player's own Custom colors need no second page. The
  fixed palettes come from `ns.ThemePalette` and `ns.FOREVER_SKIN`; Naowh's default is `ns.ThemePalette("")`,
  as `ns.THEME` is repainted with the picked theme. A background's opacity is left out.
- The saved choice is the palette's key, not its name, so a theme renamed in a release keeps its player. A
  key that no longer exists falls back to the current theme and is left saved.
- The bag window is a stone texture with the color laid over it as a tint, so EllesmereUI's own 25% leaves it
  brown: the window takes the background at 70% (`BAG_TINT`). The empty slots are a dark texture multiplied by
  the color, so a dark slot color turns them black: they take `slotLit`, the slot color with its brightest channel
  raised to full, which keeps the hue and on that art looks like the slot color. A bag window that is open is
  redrawn the next time it is opened.
- EllesmereUI uses a color only when its mode setting says so: a custom fill needs `healthClassColored` off,
  a custom power color `powerPercentPowerColor` off, and so on. A fresh install brings the class and power
  versions, so `SWITCHES` and each group's `switches` are written with the colors.
- A path is `addons.<Module>.<keys>`, or `profile.<keys>`, with `[RGB]` for a color kept as three numbers
  (`fooR`, `fooG`, `fooB`, `fooA`). A `*` stands for every table at that level. Arrays use numeric keys
  (`bars.1`), so a key is tried as a number as well.
- It never creates a table on the way: inventing `bars` or `specs` would corrupt a list EllesmereUI builds
  itself. A module or setting that is not there is skipped, a setting that holds another kind of value
  is left alone, and a `*` line touches only what exists. One line, a bar's pandemic glow color, is allowed to
  make its own color (`create = true`): most bars have none, and an unset one shows the default.
- A color is written into the table it is in (`r`, `g`, `b`, and `a` only when the line has one), as
  EllesmereUI may hold the table.
- A scope is a list of path patterns in `Data.lua` (`E.SCOPES`): `skip` leaves the paths that match alone and `only`
  (the windows scope) leaves alone every path that does not match. They are checked against each path before it is
  expanded, so the unit frames are cut by `^addons%.EllesmereUIUnitFrames%.target%.` (the trailing dot keeps
  target of target, which is `targettarget`, colored). Your frame is `player`; the resource bars are the whole
  `EllesmereUIResourceBars` module, as EllesmereUI keeps the swing timer, your cast bar and your health, power and
  class resource bars there. The cast bars of the focus, bosses and nameplates are not in it. A narrower scope
  gives back what a wider one wrote: any path in the record that the scope no longer reaches is put back and
  forgotten at the next pass, and counted, so EllesmereUI is redrawn. An unknown saved scope reads as everything.
- A path that starts with `account.` is a key of `EllesmereUIDB` itself, outside every profile (the game windows'
  accents, the tooltips, the popup menus, the accent). Those belong to no profile, so their originals are kept once, in
  `shared`, and are not compared when an installer replaces a profile; Restore gives them back with the active
  profile's.
- What was there is kept once for each profile: a color in `backup` (`false` says it did not exist, so it
  is removed again), a switch in `switched` (the text `"unset"` for one that was missing, as `false` is a
  value). `Restore` puts them back in every profile that has a record, drops the records and turns the palette
  off, as the palette is off for all of them after it. With EllesmereUI disabled its saved data is not loaded, so
  Restore writes nothing and keeps the records for the next time. A switch is not written as
  `x and old or nil`: it loses `false`.
- `applied` is the text of each color as it was written. When a login or a profile change finds more than
  half of them different, the profile was replaced (an installer), what was kept belongs to the old data
  and is dropped, so Restore gives back what the installer left. A pass started by hand does not do this.
- EllesmereUI builds its frames when its modules are enabled at login, and Naowh does not depend on it, so
  its data may not be loaded when ours is: there is no pass at load, the first one runs one second after
  PLAYER_LOGIN. It costs one redraw when a login finds colors changed.
- `SwitchProfile`, `ApplyProfileData`, `OnSpecSwitchComplete` and `ImportProfile` are hooked, the last being
  what an installer calls. A hook cannot be taken off, so they are installed the first time the
  palette runs, and each starts by asking for the switch. The re-apply is 0.6 seconds after the last of
  them, as an import calls several; the redraw after it is at most every 3 seconds, so a setting something
  else keeps resetting cannot make a loop.
- In combat the redraw waits: PLAYER_REGEN_ENABLED is registered only while one is waiting.
- Every call into EllesmereUI's redraw runs under `pcall` and a failure goes to `geterrorhandler()`.
- EllesmereUI's names are not a contract and a few are built in code (`"party_" .. key`, `prefix .. "ColorMode"`),
  so a search of its source for the whole name can miss one. The paths in `Data.lua` were checked against
  EllesmereUI 10.0.9 by their last name and by those forms.
- With Palette for EUI (the addon this came from) loaded, the palette stands down and the Settings fold
  says so: two writers would fight over the same colors and each would keep its own backup.
- Off, nothing runs: the file only defines functions, PLAYER_LOGIN is not registered, no hook is made and
  EllesmereUIDB is not read.
- Clean Window Art never hides a frame: it sets a texture's alpha to 0 and hooks that texture's `SetAlpha`, so when
  EllesmereUI or Blizzard sets it back (EllesmereUI puts the Spellbook page art at 10% each time the window is skinned) it
  goes to 0 again. The alpha it had is kept and given back when the box is turned off or the palette is restored. The hook
  cannot be taken off, so it checks the box first.
- A texture is matched by its atlas, lower-cased, or its file ID where it has no atlas (the Appearances backdrop,
  `APPEARANCES_BACKDROP`). The Spellbook's page art has neither in a stable form, so it is found by its keys on
  `PlayerSpellsFrame.SpellBookFrame`. The atlas names were read off the client's frames with a region dump, not guessed.
- The Legacy pages are scroll lists that reuse rows: a row that held a card may hold something else after a scroll or a
  filter. Each sweep looks at every texture again, gives its alpha back when its art no longer matches a rule, and hides
  the panel or line made for it. A panel or line follows its texture's Show and Hide.
- A sweep runs when one of the windows or a frame up to `WATCH_DEPTH` levels in is shown, when a scroll list's data or rows
  change (`OnDataRangeChanged`, `OnAcquiredFrame`), and when an addon loads (the windows are load-on-demand). Sweeps
  asked for in the same frame run once (`SWEEP_DELAY`). While the box is off ADDON_LOADED is not registered and the hooks
  return at once.
- Richer Window Color makes up for the Spellbook's page art; with Clean Window Art on that art is gone, so the Spellbook shows
  the deeper window color itself. The NPC dialog's picture is still there, so the two can be on together.
- More Windows goes through `EllesmereUI.RegisterSkin`, EllesmereUI's documented way for another addon to skin its windows,
  so the windows follow EllesmereUI's Background Style and its "Third-Party Addons" switch, where it shows as Naowh Forever.
  EllesmereUI dispatches a skin registered after login at once.
- A window is skinned when its addon loads (most are load-on-demand), when `ShowUIPanel` opens it, and once when the box is
  turned on. There is no polling: a name that never exists only costs a table lookup per addon load. Inside a window,
  Blizzard's panel buttons (`Left`, `Middle` and `Right` art, no `TabTextures`) get EllesmereUI's button skin and edit
  boxes its edit box skin. Tabs, list rows (quest log titles, skill lines), arrows and icon buttons keep their art: a text
  and width test also caught the rows.
- EllesmereUI cannot take a skin off a window, so turning More Windows off stops new windows from being skinned and a
  `/reload` takes it off the ones already skinned. The windows EllesmereUI skins itself are not in `WINDOWS`: each name was
  checked against EllesmereUI's files, so no window gets two skins. BetterFriendlist has its own EllesmereUI skin and is left
  out; the flight and battlefield maps are left out, as a skin would fade the map texture itself.
