# WoW Legends — Complete Command Reference (for the GM Addon)

## ▶ Start here — prompt for the addon build

**Read this whole file, then build the _WoW Legends GM Addon_.**

**What it is:** an in-game admin panel for **World of Warcraft 3.3.5a (WotLK)** that gives GMs/admins one-click control over the WoW Legends custom systems and the playerbots *without typing commands* — start/stop **World PvP** and **World Events** (with a zone picker + teleport-to-battlefront), build & command bot parties, set roles, quick-gear targets, manage XP, and more.

**Your goal:** the **nicest, cleanest, best-organized** GM addon you can make — fast, clear, WoW-native. Every control sends one of the commands documented below (the server still enforces GM rank).

**Design principles:**
- A tidy, tabbed/sectioned window organized by task: **Events (World PvP / World Events + zone TP) · Bots · Roles · Gear · XP · Utility**.
- Show GM-only controls only to GMs — gate by the player's GM level (see the GM-levels note in §0). Tags below: **[P]** any player, **[GM]** GameMaster.
- Clear icons, helpful tooltips; **confirm disruptive actions** (starting World PvP, spawning an event, etc.).
- Target **WoW 3.3.5a (WotLK) — client build 12340**: `.toc` header `## Interface: 30300`, Lua 5.1 + XML, the WotLK FrameXML API only.
- Implementation is just chat: **dot-commands** (`.worldpvp start`, `.wlevent start <zone>`) go to the server; **bot orders** (`$follow`, `$summon`) go to **whisper** or **party/raid** chat.
- **Testing the commands:** the live realm's Remote Access is wired to the **wow-legends MCP** — use `ra_command` to run dot-commands against the running server and verify their behaviour/output (e.g. `.worldpvp status`, `.wlevent zones`, `.xp view`). The `$` bot orders are in-world chat, so test those on a character in-game.

The complete, source-verified spec follows — including permission tags and the per-zone World Events teleport coordinates (§5.5). The "Addon-builder notes" (§7) suggest a panel layout.

---

Source-verified against the v1.5.0 build (§1.10 + §5.6 Warband Camps, 2026-08-09, read from the shipped `wowlegends_warbandcamp.cpp`); §§1.1–1.9 verified against v1.4.0 (2026-07-14; §§1.1–1.6 originally on v1.1.0, §1.7 on v1.3.0 — all unchanged since). This is the authoritative list for building the GM addon: every WL custom command, every playerbot command, the bot chat (`$`) commands, Dungeon Clear, Warband Camps, World PvP, World Events (with zones), XP and Legend Roads — plus the option lists for dropdowns.

---

## 0. The TWO command types (read this first — it drives everything)

| Type | Prefix | Where typed | Example |
|------|--------|-------------|---------|
| **Dot-command** | `.` | any chat box (like a slash command) | `.worldpvp status`, `.companion create ...` |
| **Bot chat command** | **`$`** | **whisper a bot**, or **say in party/raid chat** | `$follow`, `$summon`, `$talents spec arms` |

**⚠️ The `$` prefix is mandatory for bot orders on this build.** WL sets `AiPlayerbot.CommandPrefix = "$"`:
- A **plain whisper** to a bot (no `$`) → goes to **AI chat** (the bot talks back in character), it is **NOT** an order.
- A **`$`-prefixed** message (whisper or party/raid) → is an **order** (the `$` is stripped, the rest runs as a command).
- `$` was chosen because the core reserves `!` and `.` as GM-command prefixes.
- **Chaining:** multiple commands in one message separated by the configured command separator (`AiPlayerbot.CommandSeparator`).
- **Reply-channel prefixes** (after the `$`): `#w #p #r #a #g` force the bot to reply via whisper/party/raid/addon/guild.

So: **the addon sends `.` commands to the chat edit box as-is, and bot orders as `$<command>` to whisper or PARTY chat.** Tables in §4 list the bare word — send it as `$word`.

Permission tags below: **[P]** = any player (`SEC_PLAYER`), **[GM]** = GameMaster (`SEC_GAMEMASTER`).

**GM levels (AzerothCore — max is 3):** `0` player · `1` moderator · `2` **GameMaster** · `3` **administrator** (highest account level) · `4` console/RA (not assignable to a player account). WL `[GM]` commands require level **2+**; the repack's `admin` account is level **3**. Set with `.account set gmlevel <account> <0-3> <realmID|-1>` (relog to apply). *(This is the AzerothCore scale — not the 0–9 of other cores.)*

---

## 1. WoW Legends custom commands (dot-commands)

### 1.1 `.worldpvp` — all-zones World PvP control **[GM]** *(v1.1, RA/console too)*
Open-world PvP everywhere: enemy-faction players **and** the AI bots become attackable. Only same-faction players, GMs and the **sanctuaries (Dalaran, Shattrath)** stay safe — capitals and starting zones do **not** (verified on the PTR 2026-10-27). Modes are set in `mod_wowlegends.conf` (`WorldPvP.Mode` = `always` | `timed`); these commands drive the **timed** mode.

| Command | Args | What it does |
|---|---|---|
| `.worldpvp start` | `[minutes]` | Open a PvP window now. Optional duration; omit = `Timed.DurationMinutes`. Only meaningful in `timed` mode. Saves nothing — runtime window. |
| `.worldpvp stop` | — | Close the current window. |
| `.worldpvp status` | — | Report: mode (off/always/timed), whether active, and time remaining / time to next window. |

### 1.2 `.wlevent` — World Events / Faction Battlefront control **[GM]** *(v1.1, RA/console too)*
A contested capture point in a curated zone; both factions fight over a war banner (tug-of-war), hold it to win. Auto-spawns on a timer when `WorldEvents.Enabled=1` (the default since v1.9.0), or start manually here.

| Command | Args | What it does |
|---|---|---|
| `.wlevent start` | `[zone\|index]` | Start a battlefront. No arg = random zone; or a zone **name** (keyword) / **1-based index** (see §5.5). |
| `.wlevent stop` | — | End the active battlefront. |
| `.wlevent status` | — | Report the active battlefront: Alliance%/Horde%, time left, and a `.go xyz` line to the banner. |
| `.wlevent zones` | — | List the 16 curated zones with their indices. |

**TP to a battlefront (admin):** `.wlevent status` prints a live `.go xyz` line to the current banner; to jump to any zone's fixed battlefront spot, use the per-zone `.go xyz` coordinates in **§5.5**.

### 1.3 `.xp` — per-character XP rate (mod-individual-xp) **[P]**
Each player controls their own XP rate, capped by the server max (default cap 10).

| Command | Args | What it does |
|---|---|---|
| `.xp view` | — | Show your current XP rate + the max allowed. |
| `.xp set` | `<rate>` | Set your XP rate (1 = blizzlike; up to the server cap). |
| `.xp enable` | — | Enable the individual-XP modifier for you. |
| `.xp disable` | — | Disable it (back to the realm default rate). |
| `.xp default` | — | Reset to the configured default. |

### 1.4 `.companion` — personal permanent battle-companion **[P]**
One companion per player; a bound bot that fights with you and remembers you in AI chat. Drive it like any bot (`$follow`, `$attack`, `$talents spec <name>`).

| Command | Args | What it does |
|---|---|---|
| `.companion` | — | Show your companion's status (or the help line if you have none). |
| `.companion create` | `<race> <class> <name>` | Claim your one companion. Race must match your faction; name 2–12 letters, unique. Auto-joins/follows/fights. e.g. `.companion create orc warrior Grommash`. Races/classes in §5.1/§5.4. |
| `.companion summon` | — | Recall it to your side. |
| `.companion dismiss` | — | Send it away temporarily (recall with `summon`). |
| `.companion forget` | — | Permanently release it (wipes memory, frees the pool char) so you can create a new one. |

### 1.5 `.gear` — quick-gear the target **[GM]**
Operates on a targeted bot/player (GM tool; players use `.companion` + addclass `init` tiers instead).

| Command | What it does |
|---|---|
| `.gear level` | Gear to the target's level (quest/dungeon-grade). |
| `.gear rare` | Full rare (blue) set. |
| `.gear epic` | Full epic (purple) set. |
| `.gear max` | Best available for the level. |
| `.gear undress` | Strip all gear. |
| `.gear pvp [season] [player]` | **(v1.7.0)** Complete arena-season PvP set: Gladiator's pieces for class and spec, PvP gems and enchants, the PvP trinket (skipped for Humans and Forsaken, who have it as a racial), repaired; old gear to bags. Seasons weakest -> strongest: `savage` · `hateful` · `deadly` (S5) · `furious` (S6) · `relentless` (S7) · `wrathful` (S8, **default**). A slot the season cannot fill falls back to an earlier one. Target = named player, else selection, else self. Refuses in combat; needs level 70-80 (`no PvP items fit this character`). GM-only unless `WowLegends.Gear.PvpForPlayers = 1` (§6), and then a player can only gear themselves, never in a BG/arena. The only `.gear` subcommand that runs from RA/console (with a name). Example: `.gear pvp relentless` |

### 1.6 `.hardcore` + `.makgora` — permadeath **[P]**
| Command | What it does |
|---|---|
| `.hardcore on` | Opt this char into permadeath. **Level 1 only, irreversible.** Confirm by typing it **twice within 30s** (or use the Herald of the Fallen NPC). Blocked if realm-wide HC is on, opt-in disabled, already fallen/hardcore, or not level 1. |
| `.hardcore status` | Show your state: FALLEN / ACTIVE / normal. |
| `.makgora` | Arm a duel-to-the-death with your **targeted player**. Both must be hardcore, target each other, and **both type `.makgora`**; the next normal duel within 30s becomes lethal. Disabled if `Hardcore.Makgora=0`. |

### 1.7 `.path` — Paths of Legends **[P]/[GM]**

Opt-in, per-character challenge Paths sworn at the Herald of the Fallen NPC (every starting zone). A Path binds only the character that swears it. Players swear/forsake **at the Herald**; the command below is player STATUS plus three self-only GM test tools.

| Command | Tier | What it does |
|---|---|---|
| `.path` | [P] | Show every Path you've sworn and its status (`sworn` / `FULFILLED` / `WALKED` / `forsaken`; Long Road boss progress included). Example: `.path` |
| `.path swear <long/iron/pilgrim/slow>` | [GM] | TEST tool. Force-swears a Path on **yourself**, bypassing all guards (level, starting gear) and skipping the realm announce. Default `long`. Run `.path reset` before re-swearing the same Path. Example: `.path swear iron` |
| `.path credit` | [GM] | TEST tool. Quietly credits your next missing Long Road boss (whisper only). Requires an active Long Road on yourself. Example: `.path credit` |
| `.path reset` | [GM] | TEST tool. Wipes ALL of your own Path records (cache + database). Example: `.path reset` |

*In-game only (`Console::No`) — these do not run over RA/console.*

### 1.8 `.dc` — Dungeon Clear **[P]** *(v1.4.0, bundled mod-dungeon-clear; in-game only)*

A TANK BOT autonomously runs the dungeon for the group. Every command acts on the group's **elected leader tank bot** (lowest-GUID tank bot in a party; Main Tank / best-geared tank bot in a raid; a real-player tank is never eligible), and **any real player in that bot's group** may issue them — not master-only. No tank bot in the group → `No tank bot found in your group.`

**WL master gate:** `DungeonClear.Enable = 0` (in `mod_dungeon_clear.conf`) makes every dispatch subcommand refuse with `Dungeon clear is disabled on this server (DungeonClear.Enable).` — `.dc config` and `.dc spectate` have their own handlers (spectate has its own gate).

| Command | Params | What it does |
|---|---|---|
| `.dc on` | — | Start the autonomous clear. Tank announces `Dungeon clear enabled. Heading to <boss>.` Refusals (whispered): not in a dungeon / no boss table / `<Name> is dead — rez and try again.` |
| `.dc off` | — | Full stop + teardown; tank halts instantly; followers revert to following the player. |
| `.dc skip` | — | Skip the current objective. If a lever/prisoner-style gating event is due it retires THAT first; otherwise skips the boss and re-routes (auto-disables when nothing is left). |
| `.dc pause` | — | Toggle. Pause holds everyone in place, progress preserved (mid-combat: current fight finishes first). Same command resumes; resume refuses while anyone is dead. A run auto-paused at a closed door auto-resumes when a player opens it. |
| `.dc pull` | `[on\|off\|dynamic\|dyn]` | Trash pull mode: `on` = Advanced (camp-pull every pack), `off` = Leeroy (walk in, fight in place), `dynamic` = per-pack auto (recommended). No param = cycle Off → On → Dynamic. Works BEFORE `.dc on` too (pre-sets the mode; reply appends `(applies when dungeon clear starts)`). Example: `.dc pull dynamic` |
| `.dc status` | `[addon\|silent]` | One-liner: `Dungeon clear: on/off. Next boss: <name>. Skipped: <n>.` **(v1.6.0)** a paused run reports `on (PAUSED)` and appends ` Paused: <reason>. Say 'dc pause' to resume.` — the reason falls back to `holding position` when the pause site gave none. ` Stalled: <reason>` still appends when stuck. Works while the run is off. `addon`/`silent` suppresses the chat line. |
| `.dc bosses` | `[addon\|silent]` | Full roster for the dungeon: every boss/objective/event with position and live state (alive / dead / skipped), wing-aware, faction-filtered. Works while the run is off. |
| `.dc go <boss>` | name substring or creature entry (REQUIRED) | Route the tank straight to that boss: `.dc go herod`, `.dc go 3975`. Un-skips it, clears pause, re-routes, announces `Targeting boss: <name>. Navigating...`. **Dot-command/addon only — there is NO `$dc go` chat form.** |
| `.dc config` | — | Dumps every `DungeonClear.*` tunable as the module reads it THIS tick; `*` marks a live per-run addon override. Confirms conf edits without `.reload config`. |
| `.dc spectate` | — | Free-fly spectator camera on the ISSUER (possession dummy; character keeps playing under bot AI). In-dungeon only. Gate: `DungeonClear.SpectateEnable` (default 1); speed: `DungeonClear.SpectateSpeed` (0.5–8, default 2.5). Toggle off with the same command; auto-teardown on death/teleport/logout. |

**Chat forms** (`$dc ...`, whisper the tank or /party — only live while the bot is INSIDE a dungeon; the dot-commands work anywhere): `$dc on` (`$dungeon clear on`) · `$dc off` (`$dungeon clear off`) · `$dc skip` · `$dc pause` (`$dungeon clear pause`) · `$dc pull [on|off|dynamic|dyn]` · `$dc status [addon|silent]` · `$dc bosses [addon|silent]`. There is **no** `$dc go` / `$dc config` / `$dc spectate`, and do NOT document a `dungeon clear pull` long alias (registered upstream but inert).

**⚠️ Hidden-channel display note:** all non-error DC announcements are sent on the hidden addon channel (`LANG_ADDON` party messages, payload `DC\tCHAT\t<text>`) — on a stock client the tank appears silent; only error refusals arrive as visible whispers. The addon listens for the `DC` prefix and prints `CHAT` payloads to the chat frame as `[Dungeon Clear]` lines.

### 1.9 `.wlpaths` — Legend Roads + AI telemetry **[GM/ADMIN]** *(v1.4.0, console OK)*

Legend Roads is the world-wide road/path graph the bots walk (`BotPathways.*` conf keys, §6). The four world maps ship pre-built.

| Command | Security | What it does |
|---|---|---|
| `.wlpaths build <mapId>` | Administrator (3), console OK | Builds the Legend Roads graph for a WORLD map (0/1/530/571) as a chunked background job (~30 ms/tick — the server stays responsive; the conf.dist "freezes the world" comment is stale). Saves `<DataDir>/pathways/map<id>.wlp`, goes live immediately; restart later to release terrain grids. One job at a time. Example: `.wlpaths build 571` |
| `.wlpaths status` | Administrator (3), console OK | Prints `Pathways ON/OFF (all bots: yes/no), comfort N deg, climb xN, water xN`, build-job progress if running, and every loaded graph (`map 1: 205302 nodes, 615645 edges`). |
| `.aichat stats` | GameMaster (2), console OK | Pre-existing (v1.2.0) AI-chat telemetry. Since v1.4.0 the Today/Since-start lines also append `orders N / parse-miss N` when talk-and-command is on. |

### 1.10 `.camp` — Warband Camps **[P]/[GM]/[ADMIN]** *(v1.5.0, on by default since v1.9.0, in-game only except `diag`)*

A permanent personal camp on any patch of open world. The camp belongs to the **ACCOUNT** — every character on it shares one camp — and it is **phased**: only players within 40 yd of the centre see it (`ViewDistance`, §6), no invite needed, friends just walk in. Props are placed **in front of the player** from a fixed 69-piece catalogue (§5.6); the owner's other characters log in as bots and gather round the fire. **(v1.6.0)** the same `.camp place` also brings in up to **6 staff NPCs** (banker, merchant, barkeep, two guards — §5.6), counted separately from the prop cap.

**WL master gate:** `WowLegends.WarbandCamp.Enabled` — **on by default since v1.9.0**; off before, and an owner can still switch it off. While off, every subcommand answers `Warband Camps are not enabled on this realm.` **Probe with bare `.camp` and hide/grey the UI on that reply** — there is no other way to read the gate in-game.

| Command | Tier | What it does |
|---|---|---|
| `.camp` | [P] | Status. No camp → `You have no Warband Camp yet. Stand somewhere you like and use .camp claim.` (+ a line saying the camp belongs to the account). Has one → `Your Warband Camp is in <zone>, with N of M things set up.` — or `... with N things set up.` when `MaxProps=0` (unlimited). **Parse both forms and read the prop cap from here; never hardcode it.** Example: `.camp` |
| `.camp claim` | [P] | Founds the camp where you stand. Already own one → describes it + `Give it up with .camp leave first if you want to move.` Refusals are one-line and self-explaining — instance / battleground / arena / sanctuary / capital city / indoors / water / flying / falling / mid-air / dead / in combat / on a transport / no solid ground / not on the ground itself — plus `Somebody else is camped too close to here.` (150-yard separation) and `This corner of the world is crowded with camps.` **Display them verbatim; do not enumerate them in the UI.** **(v1.8.0)** a new camp can be claimed only `ClaimCooldownHours` (6) after your last claim → `You pitched a camp not long ago. You can claim a new one in <time>.`; a camp older than that can still move right away (reported by **Cardano**). Example: `.camp claim` |
| `.camp leave` → `.camp leave confirm` | [P] | **Two-step on the server too.** The bare form re-describes the camp, warns `This cannot be undone` and instructs `Type .camp leave confirm if you are sure.`; only the `confirm` form destroys the camp and every prop → `You have struck camp. The ground is free again.` Also un-parks the gathered alts (they stay logged in). **(v1.8.0)** the warning adds `You can claim a new camp N hours after you claimed this one.` Example: `.camp leave confirm` |
| `.camp go` | [P] | Teleport to your own camp. **5-minute cooldown** → `You must rest before travelling again (N seconds).` Blocked in combat, under stun/fear/confuse/root, while dead or a ghost, in flight, falling, being teleported, in a BG/arena, spectating, inside an instance — and by the **Pilgrim's Way** oath (§1.7: `You swore the Pilgrim's Way. Every mile on your own two feet.`). The cooldown is charged only if the teleport was actually accepted. Example: `.camp go` |
| `.camp visit <name>` | [P] | Travel to another player's camp, by **character** name (the camp itself belongs to their account). Arrives ~12 yd off-centre facing in; replies `Travelling to <Name>'s camp.` **Shares the 5-minute `go` cooldown and the same travel blockers.** `No character called X on this realm.` · `X has not claimed a camp.` · your own camp → `That is your own camp - .camp go.` Example: `.camp visit Aeonflux` |
| `.camp back` | [P] | **(v1.8.0, idea: StretchtGorilla)** After `.camp go` or `.camp visit`, return to exactly where you were - once per trip, within an hour, from the camp you travelled to → `Back on the road.` Otherwise `There is no trip to return from. .camp back works within an hour of .camp go or .camp visit.` / `You can only head back from the camp you travelled to.` / `Something is keeping you here - you cannot travel right now.` Example: `.camp back` |
| `.camp list` | [P] | Who is camped **on your current continent**, nearest first — header `N camps on this continent, M in the world:`, then up to **8** rows `<owner> in <zone> (N yards away)` (+ `...and N more.`), then a `.camp visit <name>` hint. Owner = that account's most recently played character. Empty realm → `Nobody has claimed a camp yet.` Example: `.camp list` |
| `.camp props` | [P] | Prints every prop **key**, three per line, then `Stand where you want it and use .camp place <name>.` **(v1.6.0)** it then prints `People you can bring in (up to 6):` followed by the staff keys — one list, two named groups. The keys are the §5.6 lists. Example: `.camp props` |
| `.camp place <name>` | [P] | Puts one thing up **in front of you** (bigger props stand further out; standing on a table places at table height, not the floor). You must be **within 32 yd of the camp centre and on the ground**. Success: `<Label> set up (N of M).` / `<Label> set up (N so far).` **3-second per-prop cooldown** → debounce the button; too fast = `Steady on - one thing at a time.` Other replies: `Place what? .camp props lists everything.` · `There is no 'X'. Try .camp props.` (name matching is case-insensitive) · `You have to be standing in your camp. .camp go will take you there.` · `Put your feet on the ground first.` · `Your camp is full (N things). Take something down with .camp remove.` · `That is right on the edge of your camp, so it went down at your feet.` (info, not an error) · `That would not stand up here. Try a step to one side.` · `That could not be saved. Please tell an admin.` (server-side DB problem). **(v1.6.0)** the same command places **staff** by key (`.camp place banker`); staff have their own cap of **6**, independent of the prop cap, and guards spawn on the **placer's faction**. Example: `.camp place campfire` |
| `.camp remove` | [P] | Packs away the **nearest prop within 10 yd** → `<Label> packed away.` **(v1.6.0)** it also takes down staff, with a different reply: `<Label> leaves your camp.` — parse both. Nothing that close → `Stand closer to whatever you want to take down.` Nothing placed at all → `There is nothing set up here yet.` Must be standing in the camp. Example: `.camp remove` |
| `.camp rotate [left\|right\|<degrees>\|face]` | [P] | **(v1.7.0)** Turns the nearest prop in your camp; **(v1.8.0, idea: StretchtGorilla)** also your banker, merchant, barmaid or steward, who keep the new facing. Guards wander, so they are left as they are. No argument = 45 degrees clockwise; `left`/`right` = 45 degrees either way; a number = that many degrees (-360 to 360); `face` (or `me`) = turn it to face you. Reply `<Label> turned.`; bad argument prints the usage line. Must be standing in the camp. Example: `.camp rotate face` |
| `.camp alts` | [P] | Wakes your other characters as bots and seats them round the fire — **max 8**, ungrouped, follow stood down, quietly strolling the camp. Normally automatic at login (`AutoAlts=1`, §6); this is the manual re-gather. Must be standing in the camp. Replies `Your warband is being roused - they will gather at the fire over the next few moments.` / `You have no other characters on this realm.` To take one adventuring, **whisper that alt `follow`** — a bot order, not a dot-command. Example: `.camp alts` |
| `.camp catalogue` | **[GM]** | Screenshot rig, **not** a player tool: **wipes your own camp's props**, then lays the ENTIRE catalogue out on an 8x8 grid around you and lists the labels in placement order (centre outward), so every prop can be photographed. You must be standing in the camp. Slots that fail the flatness check are skipped → `Catalogue laid out: N placed, M skipped (K slots passed the flatness check).` + `Not enough level ground here for all of them - try somewhere flatter, Mulgore is ideal.` Example: `.camp catalogue` |
| `.camp diag <name>` | **[ADMIN]** *(console/RA OK)* | Admin self-test aimed at any **online** character (a bot will do — it takes a NAME, not a selection, precisely so it runs from RA). Reports map/zone/area/position, outdoors + ground delta + water + phase mask, whether a claim would be `ALLOWED` (or the blocker string), the phase bit it would hand out and the realm's camp count — then really spawns one prop through the real spawn path, proves it exists in the map, and takes it back out. Also exercises the proximity-phase pipeline with a throwaway camp. `No online character called 'X'.` **The only `.camp` subcommand that works from RA/console.** Example: `.camp diag Claudius` |

*Everything except `diag` is `Console::No` — in-game only, exactly like `.path` (§1.7) and `.dc` (§1.8). All replies arrive as **CHAT_MSG_SYSTEM** lines carrying `|cffffff00…|r` colour codes: strip the codes before matching.*

⚠️ **Repack version:** `.camp` needs **repack v1.5.0 or newer**. Both lanes have the base family now (the free release is v1.5.3). Newer parts need newer builds: **staff** v1.6.0+, **`.camp rotate` and the steward** v1.7.0+, **`.camp back`, turning staff and the claim wait** v1.8.0+ — tag features by version, never present them as available on every realm.

### 1.11 `.dkskip` — skip the Death Knight starting zone **[P]** *(v1.7.0, in-game only)*

Suggested by **Jordan**. A new Death Knight still in Acherus can leave without replaying the Ebon Hold chain: every chain quest is marked rewarded (race/faction-matched, which also clears the Dungeon Finder's DK lock), the character is raised to `DkSkip.Level` (58) with talents recomputed, learns Runeforging, the Deathcharger and Death Gate exactly as the quests teach them, is geared at `DkSkip.GearQuality` (blue; old pieces to bags), and arrives before Varian or Thrall with the hearthstone bound.

| Command | What it does |
|---|---|
| `.dkskip` | Explains the skip and asks for confirmation. |
| `.dkskip confirm` | Does it - must follow within a minute. |

Gate: `WowLegends.DkSkip.Mode` — `0` off · `1` **optional (default)**: a DK in Acherus is told about `.dkskip` and nothing happens unless they ask · `2` always: every new DK is skipped on first login.

### 1.12 Living World — `.bounty` `.nemesis` `.botlife` `.innkeeper` `.crowd` **[P]/[GM]** *(v1.8.0)*

Read from the command tables in `wowlegends_bounty.cpp`, `_nemesis`, `_botlife`, `_innkeepers` and `_makgora_crowd`. All GM subcommands are `Console::Yes` (RA works) except `.bounty` bare, `.crowd test` and `.crowd clear`. Name arguments are **character names**, not a selection. Town raids: §1.13.

**`.bounty` — Most Wanted** (created and designed by **Cazius**). Gate: `WowLegends.Bounty.Enabled` (**1 - on by default since v1.8.0**).

| Command | Tier | What it does |
|---|---|---|
| `.bounty` | [P] | Your own price, wanted level and Bounty Coins. In-game only. |
| `.bounty top` | [P] | The most-wanted list. |
| `.bounty status` | [GM] | Overview of the system. |
| `.bounty set <char> <amount>` | [GM] | Set the bounty exactly; wanted level = floor(sqrt(amount / 10)) → 250 = W5, 1000 = W10, 4000 = W20. Online only. |
| `.bounty coins <char> <amount>` | [GM] | Set Bounty Coins exactly. Online only. |
| `.bounty addcoins <char> <amount>` | [GM] | Add coins. Works offline. |
| `.bounty hunter [char]` | [GM] | Send a hunter now, ignoring smoke; blank = yourself. Online only. Reply `Bounty hunter on <name>: SENT (arrives in 3 s)` or the reason it was not. |
| `.bounty hitman <target> <W> <delay s> <buyer>` | [GM] | A contract as if the buyer paid: wanted level W, after the delay. Target and buyer may be offline. `A hitman is already hunting <name>.` if one is out. The player shop caps W at `Shop.HitmanMaxWanted` (10, max 20); the addon offers 1-20. |
| `.bounty reset <char>` | [GM] | Wipe the character's bounty record. Online only. |

**`.nemesis` — Nemesis bots.** Gate: `WowLegends.Nemesis.Enabled` (**1 - on by default since v1.8.0**).

| Command | What it does |
|---|---|
| `.nemesis status <player>` | `<name>: nemesis <bot> (...) \| player wins N / nemesis wins N \| rank N \| last hunt N min ago`, or `no nemesis`. Online only. |
| `.nemesis set <player> <bot>` | Make that bot the player's nemesis. Both online. |
| `.nemesis test <player>` | Send the hunt now → `Nemesis hunt on <name>: SENT` or the reason. Only where the player can be attacked. |
| `.nemesis clear <player>` | `Nemesis of <name> cleared.` Online only (`<name> is not online.`). |

**`.botlife` — Bot life** (idea: **DeewaTT**). Gate: `WowLegends.BotLife.Enabled` (**1 since v1.9.0**; 0 before). `status` · `on` · `off` (until restart) · `hour <0-23\|auto>` (pretend it is that hour; `auto` follows the clock again) · `census` (`Bot census: N bots \| in town/inns ... \| out in the world ...`).

**`.innkeeper` — Innkeepers who know you** (idea: **Kneuma**). Gate: `WowLegends.Innkeepers.Enabled` (**1 since v1.9.0**; 0 before).

| Command | What it does |
|---|---|
| `.innkeeper status` | Feature state, current shift (and whether forced), night hours, each inn's day and night keeper. |
| `.innkeeper shift [auto\|day\|night]` | Force a shift, or follow the clock. |
| `.innkeeper deeds <player>` | The deeds the server remembers (last 20). Online only. |
| `.innkeeper deed <player> <raid\|dungeon\|worldboss\|loot\|level\|pvp\|death\|quest> <what> [\| where]` | Record a deed by hand → `Deed recorded for <name>: ...`. Online only. |
| `.innkeeper test <sw\|org\|dal-a\|dal-h> <player> [say text]` | The keeper on duty greets the player, or answers the line. The reply is AI-written and queued: `queued (see [aichat] in Server.log)` / `not queued (AI off, budget or queue full)`. |

**`.crowd` — Duels get a crowd** (idea: **Cazius**). Defaults in `WowLegends.DuelCrowd.*` - **on, for every duel** (`Enabled = 1`, `AllDuels = 1`) since v1.8.0; every change made here lasts until a restart. Bare `.crowd` = status · `on`/`off` · `count <4-160\|auto>` · `radius <4-30>` · `duels makgora\|all` · `props on\|off` (torches, banners, braziers) · `walls on\|off` (a duelist at the edge is shoved back in) · `pillars <0-4>` (half-size arena pillars that block line of sight) · `test [seconds]` (ring around the GM; in-game only) · `clear` (in-game only).

*Addon: the **Living World** tab, one sub-tab per family.*

### 1.13 Town raids — `.townraid` **[GM]** *(v1.9.0, RA/console too)*

Needs repack v1.9.0 (out 13 December 2026, 17:00 UTC); on an older one the server answers that the command does not exist. Designed by **Cazius**. Read from `wowlegends_townraids.cpp` (2026-12-12). A war party of one faction's bots attacks a town of the other, the factions taking turns, all day about every 30 minutes; every 3 hours a battle for a capital. Gate: `WowLegends.TownRaids.Enabled` (**1 - on by default**); capital battles `WowLegends.TownRaids.CapitalBattle` (**1**). Both need the event bots (`WowLegends.TownRaids.EventBots`, 1). The commands work with `Enabled = 0` too: that switch only stops the scheduled raids.

| Command | What it does |
|---|---|
| `.townraid start [key]` | Raid that town **now**, without the 5-minute warning; no key = a random town. `Raid on <town> started.` - or `Raid on <town>: the event bots are logging in - it strikes in 90 s.` Refusals: `A raid or a ghost town is on - .townraid stop first.` · `A capital battle is on - .townraid capital stop first.` · `Unknown target - see .townraid list` · `The capitals have their own battle now: ...` · `The event bots are off (WowLegends.TownRaids.EventBots = 0): no town raids.` A battlefront at that town ends. Keys are lowercase, exact. Example: `.townraid start southshore` |
| `.townraid warn <key> [seconds]` | The warning now, the raid after that many seconds (10-900; 60 if none given) → `Warning out: <town> is raided in N s.` Same refusals as `start` while something is on, for an unknown key and for the capitals. Example: `.townraid warn southshore 120` |
| `.townraid stop` | Ends the raid or calls off its warning, and brings a fallen town back → `Town raid stopped.` The next scheduled raid comes one interval later. It does **not** stop a capital battle. |
| `.townraid win <town\|raiders>` | Ends the raid under way with that side as the winner → `Raid ended: <side> win.` In a siege, `raiders` is refused until their war banner is planted (`The banner isn't planted yet - ...`). `No raid is on.` otherwise, also during the warning. |
| `.townraid status` | `Town raids: ON \| hours 00-00 (...) \| every ~30 min \| ...`, then the fallen town if there is one, and `No raid. Next in ~N min` / `WARNING: ...` / the raid under way (barricades, banner, leader, raiders and defenders alive, minutes left). |
| `.townraid list` | Every town: `<key> - <name> (<side>-held, levels N-N)`. 46 lines; the two capital gates are marked and cannot be raided with `start`. |
| `.townraid capital start <stormwind\|orgrimmar>` | Starts that battle → `Capital battle started: the talk at the gate, then the battle.` Nothing given = Stormwind. Otherwise `The capital battle could not start: <reason>` - most often `the event bots are logging in - start it again in a minute`: send it again. Also refused while a town raid or its aftermath, or a battlefront near the gate, is on. |
| `.townraid capital stop` | Ends the battle or calls off its warning → `Capital battle stopped - everyone sent home, the city back.` / `No capital battle on.` |
| `.townraid capital status` | `Capital battle: none (on). By itself: every 3 h, next <city> in ~N min`, or the battle under way: phase, both leaders' health, bots and real players on each side, seconds left. |

**Town keys** (key = town, levels; the side is who **holds** it - the other one attacks):

| Region | Held by | Towns |
|---|---|---|
| Azeroth | Horde | `sepulcher`=Sepulcher (14-20) · `crossroads`=Crossroads (18-25) · `camptaurajo`=Camp Taurajo (20-26) · `sunrock`=Sunrock Retreat (23-29) · `splintertree`=Splintertree Post (26-32) · `tarrenmill`=Tarren Mill (29-35) · `hammerfall`=Hammerfall (36-42) · `gromgol`=Grom'gol Base Camp (37-43) · `stonard`=Stonard (38-44) · `kargath`=Kargath (39-45) |
| Azeroth | Alliance | `sentinelhill`=Sentinel Hill (12-18) · `thelsamar`=Thelsamar (13-19) · `auberdine`=Auberdine (14-20) · `lakeshire`=Lakeshire (19-25) · `astranaar`=Astranaar (24-30) · `darkshire`=Darkshire (25-31) · `menethil`=Menethil Harbor (27-33) · `refugepointe`=Refuge Pointe (33-39) · `southshore`=Southshore (34-40) · `theramore`=Theramore (36-42) · `feathermoon`=Feathermoon Stronghold (44-50) |
| Outland | Horde | `thrallmar`=Thrallmar (57-63) · `stonebreaker`=Stonebreaker Hold (59-65) · `zabrajin`=Zabra'jin (59-65) · `garadar`=Garadar (62-68) · `thunderlord`=Thunderlord Stronghold (62-68) · `shadowmoon`=Shadowmoon Village (64-70) |
| Outland | Alliance | `honorhold`=Honor Hold (57-63) · `allerian`=Allerian Stronghold (59-65) · `telredor`=Telredor (59-65) · `sylvanaar`=Sylvanaar (62-68) · `telaar`=Telaar (62-68) · `wildhammer`=Wildhammer Stronghold (64-70) |
| Northrend | Horde | `newagamand`=New Agamand (67-73) · `vengeance`=Vengeance Landing (67-73) · `warsong`=Warsong Hold (67-73) · `agmarshammer`=Agmar's Hammer (69-75) · `taunkale`=Taunka'le Village (70-76) · `conquesthold`=Conquest Hold (72-78) |
| Northrend | Alliance | `valgarde`=Valgarde (67-73) · `valiancekeep`=Valiance Keep (67-73) · `wintergarde`=Wintergarde Keep (71-77) · `amberpine`=Amberpine Lodge (72-78) · `frosthold`=Frosthold (77-80) |

*Addon: **Living World > Town raids** (everything here except `warn` and `win`, which are in Search).*


---

## 2. Playerbot management (dot-commands, `.playerbots ...`)
There is **no bare `.bot` alias** — always `.playerbots bot ...`. [P] unless noted.

### 2.1 Build / manage your party (`.playerbots bot ...`)
| Command | What it does |
|---|---|
| `.playerbots bot list` | Your bots: online (`+`), your offline alts (`-`), randoms in group. |
| `.playerbots bot add <Name[,Name2,...]>` | Log the named char(s) in as **your** bot (you become master). No name = current target. Names are case-insensitive (since v1.4.0). Cap `MaxAddedBots` (40). |
| `.playerbots bot addaccount <Account\|CharName>` | Add **all** chars on that account as bots at once. |
| `.playerbots bot login <Name>` | Same path as `add`. |
| `.playerbots bot remove <Name>` | Remove/log out one of your bots. Aliases: `logout`, `rm`. |
| `.playerbots bot addclass <class> [male\|female\|0\|1]` | Summon a fresh pre-geared **disposable** class bot of your faction. Gated by `AddClassCommand=1` (default on) else [GM]. Classes in §5.1. |
| `.playerbots bot lookup` | List classes available for `addclass`. |
| `.playerbots bot init[=<tier>] <Name\|*\|!>` | **(addclass bots only)** Regear to a tier (§5.3). `*` = all in group, `!` = all (GM). Non-GM master + `AutoInitOnly=1` → only `init=auto`. |
| `.playerbots bot levelup` / `level` | Re-randomize at current level. |
| `.playerbots bot refresh` | Re-roll consumables/gear (`refresh=raid` unbinds instances). |
| `.playerbots bot random` | Full re-randomize. |
| `.playerbots bot quests` | Initialize instance quests. |
| `.playerbots bot initself[=<tier>]` | Regear **your own** char — **[GM]** only (players use `.gear`). |

### 2.2 Account linking (control a trusted friend's chars) — `.playerbots account ...`
The **only** legitimate way to command someone else's characters (NOT friending). Needs `AllowTrustedAccountBots=1`.
| Command | What it does |
|---|---|
| `.playerbots account setKey <key>` | Set a security key on your account so others can link. |
| `.playerbots account link <account> <key>` | Link to another account using its key → you can add its chars as bots. |
| `.playerbots account linkedAccounts` | List linked accounts. |
| `.playerbots account unlink <account>` | Remove a link. |

> **Control model (important for the addon):** a bot obeys only its **master** (whoever `add`ed it) or a **GM**. Friending a bot does NOT grant control (only the `BotActiveAloneForceWhenIsFriend` liveliness toggle). A GM can command **any** bot. "Unsecured" commands any nearby player may issue to any bot: `$who $wts $sendmail $invite $leave $lfg $pvp stats $rpg status`.

---

## 3. Roles & specs (bot chat — `$talents ...`)
A bot's **dungeon role (tank/heal/dps) = its spec.** Set roles by changing spec.

| Command | What it does |
|---|---|
| `$talents` | Report current spec + help. **The tree name it reports is NOT the name the set-command takes** (see below). |
| `$talents spec list` | List the bot's valid **premade** spec names, live from the server config. These exact strings are what `spec <name>` accepts. |
| `$talents spec <premadeName>` | Switch to a premade spec (**this is how you set tank/heal/dps**). `<premadeName>` is matched **exactly, case-sensitive, spaces included** against the `AiPlayerbot.PremadeSpecName.*` config names — e.g. `talents spec prot pve`. The friendly tree name fails: `talents spec protection` → *"Spec protection not found."* Full name map in §5.2. ⚠️ A spec change does NOT re-gear — follow with `$autogear` (the addon's Roles dropdown does both automatically). |
| `$talents switch <1\|2>` | Activate primary/secondary dual-spec (auto-trains dual spec for `2` if eligible). |
| `$talents autopick` | Auto-pick a full tree for the level. |
| `$talents apply <link>` | Apply a specific talent link. |

**Spec → role mapping** (tank/heal by class; everything else = DPS):
| Class | Tank spec | Heal spec |
|---|---|---|
| Warrior | Protection | — |
| Paladin | Protection | Holy |
| Death Knight | Blood | — |
| Druid | Feral *(needs Thick Hide)* | Restoration |
| Priest | — | Discipline / Holy |
| Shaman | — | Restoration |
| Hunter / Rogue / Mage / Warlock | — | — (always DPS) |

### Strategy toggles (advanced, bot chat)
| Command | What it does |
|---|---|
| `$co <list>` | Edit the **combat** strategy set. |
| `$nc <list>` | Edit the **non-combat** strategy set. |
| `$de <list>` | Edit the **dead-state** strategy set. |
`<list>` = comma-separated `+name` (add) / `-name` (remove) / `~name` (toggle) / `?` (list) / `!` (reset). e.g. `$co +heal,-flee`. `$cs <name> <idx> <command>` creates/edits a persisted custom strategy.

---

## 4. Bot chat commands (`$` — whisper a bot or say in party/raid)
**Prefix every command below with `$`.** Tables show the bare word; send `$word`. Whisper → that bot; party/raid → all your bots (they obey silently).

### Movement & positioning
| Cmd | Effect | | Cmd | Effect |
|---|---|---|---|---|
| `follow` | follow you | | `stay` | hold position |
| `flee` | fall back / flee | | `runaway` | run from the group |
| `grind` | resume roaming/grinding | | `move from group` | spread away |
| `disperse` | spread out | | `summon` | pull bot(s) to you (dungeons) |
| `home` | set/return home | | `go <where>` | travel to place/coords |
| `position [set]` | report/set formation pos | | `formation <name>` | set group formation |
| `taxi` | take a flight path | | `teleport` | teleport (e.g. to master) |
| `enter vehicle` / `leave vehicle` | mount/dismount vehicle | | | |

### Travel & guide *(v1.4.0)*
| Cmd | Effect |
|---|---|
| `hearthstone` | The bot really USES its Hearthstone (real, interruptible cast). In /party it's the whole squad's "everyone hearth" button. Silent if the stone is on cooldown or missing (the spoken `go home` order pre-checks and answers `My hearthstone is still cooling down.` instead). Skipped in battlegrounds. Distinct from the old `home` (which only SETS the hearth at an innkeeper). |
| `wl guide stop` | Cancel an active guide escort (`Alright, staying with you.`). `follow`, `stay` and `reset botAI` also cancel it. |
| `wl guide <mapId> <x> <y> <z> <zTol> [label...]` | The RAW escort command (internal/advanced — players never type this; the spoken Guide phrases in the Talk & Command section build it). |

### Dungeon Clear (`$dc ...`) *(v1.4.0)*
Whisper the tank or /party; only live while the bot is INSIDE a dungeon. Full behaviour, refusals and the hidden-channel note: **§1.8**.
`$dc on` (`$dungeon clear on`) · `$dc off` (`$dungeon clear off`) · `$dc skip` · `$dc pause` (`$dungeon clear pause`) · `$dc pull [on|off|dynamic|dyn]` · `$dc status [addon|silent]` · `$dc bosses [addon|silent]` — no `$dc go`/`config`/`spectate` (dot-command only).

### Combat
| Cmd | Effect |
|---|---|
| `attack` | attack current target |
| `pull` | pull target (`pull back`, `pull rti` variants) |
| `tank attack` | tank engages your target |
| `max dps` | maximum-DPS posture |
| `cast <spell> [target]` | cast a spell (`castnc <spell>` = non-combat) |
| `focus heal [targets]` | tell a healer which target(s) to prioritize |
| `save mana` / `drink` | conserve / restore mana |
| `rti [icon]` | set/report the focused raid-target icon |
| `rtsc` | real-time click control |
| `stance <name>` | warrior/druid stance or form |
| `cancel <form>` | druid: drop a form (tree/travel/bear/dire bear/cat/moonkin/aquatic) |
| `naxx` / `bwl` | apply a Naxx / BWL raid combat preset |
| *(info, whisper)* | `dps`, `target`, `attackers`, `spell [name]`, `spells`, `ss` |

### Pets
`tame [pet]` (hunter) · `pet` (manage/summon) · `pet attack`

### Gear & items (whisper)
| Cmd | Effect | | Cmd | Effect |
|---|---|---|---|---|
| `equip <item>` / `e` | equip linked item | | `unequip <item>` / `ue` | take off |
| `autogear` | best available | | `autogear bis` | best-in-slot |
| `equip upgrade` | equip inventory upgrades | | `use <item>` / `u` | use/consume |
| `open items` / `unlock items` | open lockboxes | | `destroy <item>` | destroy |
| `repair` | repair gear | | `craft <recipe>` | craft |
| `c [item]` / `items` / `inv` | report inventory | | `maintenance` | repair/sell housekeeping |

### Loot, trade, money, mail
| Cmd | Effect | | Cmd | Effect |
|---|---|---|---|---|
| `add all loot` / `loot all` | loot nearby (party ok) | | `ll` | loot strategy/list |
| `roll <pass\|need\|greed>` | loot-roll behaviour (party ok) | | `trade [item]` / `t` | trade |
| `nt [item]` | exclude from auto-trade | | `sell <item>` / `s` | sell to vendor |
| `buy <item>` / `b` | buy | | `reward <quest>` / `r` | choose quest reward |
| `wts [item]` | "want to sell" *(unsecured)* | | `bank` | bank |
| `gb` / `gbank` | guild bank | | `mail` / `sendmail <x>` | read / send mail *(sendmail unsecured)* |
| `emblems` | report badge currency | | | |

### Quests
`accept [quest]` · `talk` (turn in) · `quests` · `q [item/quest]` · `qi [item]` · `drop [quest]` · `share [quest]` · `clean quest log` · `rpg status` / `rpg do quest`

### Info & buffs (whisper)
`stats` · `who` · `rep`/`reputation` · `pvp stats` · `los` · `aura` · `range [v]`/`ra` · `buff [class]` · `glyphs` / `glyph equip` / `remove glyph`

### Group & guild
`invite` *(unsec)* · `join` · `leave` *(unsec)* · `give leader` · `lfg` *(unsec)* · `ginvite` · `guild promote`/`demote`/`remove`/`leave`

### Death & recovery
`release` (corpse run) · `revive` (spirit healer)

### Utility
`help` (bot whispers its full list) · `reset` / `reset botAI` · `chat` · `emote` · `calc <item>` · `wipe` / `ready` · `trainer` · `cheat <flags>` / `debug <sub>` / `log <level>` *(GM/debug)*

### Talk & Command — plain English, no `$` *(v1.4.0)*
Gate: `WowLegends.AiCommand.Enabled = 1` (**the default since v1.9.0**; 0 before). The exact phrases below are deterministic — they work with NO AI backend configured; free-form sentences go through the LLM (order-vs-chat) only when a backend is set up. `$` commands always work regardless.

- **Whisper your own bot (no `$`):** `follow` / `stay` / `attack` / `flee` / `drink` / `eat` / `come here` / `go home` (pre-checks hearthstone CD) / `attack the <mob name>` (resolves against live enemies within 60 yds of YOU; sets your target). One whispered ack (`On it - right behind you.`) or an honest refusal (`Pulling is a tank's job - I'm not built for it.`).
- **Group-addressed (party/raid/say/yell):** `everyone follow me` · `all of you attack the kobold miner` · `bots go home` · `you guys stay here`. The group answers with ONE voice. Party-wide `home` and `grind` ask to be repeated within 45 s before obeying (drastic-order confirm). Gate: `WowLegends.AiCommand.PartyOrders.Enabled` (1).
- **The Guide (spoken escort):** `take me to / lead me to / guide me to / show me the way to <place>`. Destinations: teleport-catalog places (`booty bay`), dungeon entrances on the map, `my quest`, role NPCs (`an innkeeper`, `my trainer`, `a repair vendor`, `the auction house`, `a flight master`, `the bank`, `a stable master`), starting zones (`the troll starting zone`). Walks you there by road, yells if you fall behind, comes back for you. Same continent only (`That's beyond this land - we'd need a ship or zeppelin.`). Gates: `WowLegends.BotGuide.Enabled` (1) + AiCommand on. Zero LLM cost — fully deterministic.
- **The Sage (data-grounded answers):** plain whispers that are question-shaped and name a game entity — `who sells Refreshing Spring Water?` · `where is Mankrik?` · `price of the Bronze Tube?` · `what does [linked quest] reward?` — answered from real server data: items (prices, vendors + nearest one with direction), quests (giver, objective, rewards), NPCs (roles, nearest spawn). Gate: `WowLegends.AiChat.Sage.Enabled` (1); rides AI chat.

- **Dungeon Clear by voice, inside an instance *(v1.6.0)*:** said in **party chat** (no `$`, no whisper), and only while the speaker is **inside an instance** — out in the world the same words are ordinary banter and stay AI chat. Exact phrases only. Gate: `WowLegends.AiCommand.DungeonClear.Enabled` (1) on top of AiCommand.
  - **start** — `start pulling` · `start the pull` · `clear the dungeon` · `clear this dungeon` · `clear the place` · `clear this place` · `start clearing` · `start the clear` · `clear it out` · `lets clear` · `lets clear the dungeon` · `go clear` · `dungeon clear` · `dungeon clear on`
  - **stop** — `stop` · `stop pulling` · `stop clearing` · `stop the clear` · `stand down` · `enough` · `dungeon clear off`
  - **pause** — `pause` · `hold on` · `hold up` · `wait` · `wait a sec` · `wait a second` · `one sec` · `one second` · `take a break`. **It is the run's TOGGLE, so the same word resumes** — there are deliberately NO `resume`/`keep going` phrases, because mapped onto a toggle they would pause a running clear.
  - **skip** — `skip` · `skip it` · `skip him` · `skip her` · `skip this boss` · `skip the boss` · `skip this one`
  - **status** — `status` · `where are we` · `whats next` · `what is next` · `which boss is next` · `next boss` · `how far are we`. Answered as **plain chat**, not on the hidden addon channel, so it is readable without the Player addon.

> **Not active in this build:** `hire` (trigger disabled — would crash), `logout` / `wait <sec>` as chat commands (commented out). Plain (non-`$`) whispers feed the AI chat / small-talk — unless they match a Talk & Command pattern above (with `AiCommand.Enabled=1`), in which case they are orders.

---

## 5. Option reference (for dropdowns)

### 5.1 Classes — `addclass` and `.companion create`
`warrior` · `paladin` · `hunter` · `rogue` · `priest` · `dk` *(also `deathknight`)* · `shaman` · `mage` · `warlock` · `druid`

### 5.2 Specs per class — `$talents spec <premadeName>` *(corrected 2026-07-15)*

**The command takes the PREMADE config name (send-as column), matched exactly — lowercase, spaces included.** The friendly tree names the bot *reports* (`protection`, `restoration`, …) are **not** accepted (`Spec protection not found`). Verified verbatim against the live PTR `playerbots.conf` (`AiPlayerbot.PremadeSpecName.<class>.<n>`); the conf is authoritative if a name ever changes — `$talents spec list` prints a bot's own live list. ⚠️ Spec change alone does NOT re-gear — follow with `$autogear`.

| Class | Send-as (label · role) |
|---|---|
| Warrior | `arms pve` (Arms · DPS) · `fury pve` (Fury · DPS) · `prot pve` (Protection · **Tank**) · `arms pvp` · `fury pvp` · `prot pvp` |
| Paladin | `holy pve` (Holy · **Healer**) · `prot pve` (Protection · **Tank**) · `ret pve` (Retribution · DPS) · `holy pvp` · `prot pvp` · `ret pvp` |
| Hunter *(all DPS)* | `bm pve` (Beast Mastery) · `mm pve` (Marksmanship) · `surv pve` (Survival) · `bm pvp` · `mm pvp` · `surv pvp` |
| Rogue *(all DPS)* | `as pve` (Assassination) · `combat pve` (Combat) · `subtlety pve` (Subtlety) · `as pvp` · `combat pvp` · `subtlety pvp` |
| Priest | `disc pve` (Discipline · **Healer**) · `holy pve` (Holy · **Healer**) · `shadow pve` (Shadow · DPS) · `disc pvp` · `holy pvp` · `shadow pvp` |
| Death Knight | `blood pve` · `frost pve` · `unholy pve` · `double aura blood pve` (Double Aura) · `blood pvp` · `frost pvp` · `unholy pvp` — *DKs tank in ANY tree (Frost Presence + gear), so no tank/dps tags here* |
| Shaman | `ele pve` (Elemental · DPS) · `enh pve` (Enhancement · DPS) · `resto pve` (Restoration · **Healer**) · `ele pvp` · `enh pvp` · `resto pvp` |
| Mage *(all DPS)* | `arcane pve` (Arcane) · `fire pve` (Fire) · `frost pve` (Frost) · `frostfire pve` (Frostfire, PvE only) · `arcane pvp` · `fire pvp` · `frost pvp` |
| Warlock *(all DPS)* | `affli pve` (Affliction) · `demo pve` (Demonology) · `destro pve` (Destruction) · `affli pvp` · `demo pvp` · `destro pvp` |
| Druid | `balance pve` (Balance · DPS) · `bear pve` (Feral Bear · **Tank**) · `cat pve` (Feral Cat · DPS) · `resto pve` (Restoration · **Healer**) · `balance pvp` · `cat pvp` · `resto pvp` — *no bear pvp* |

The addon's **Bots → Roles** dropdown drives all of this: pick a friendly label, it whispers the exact premade name and auto-runs `$autogear`.

### 5.3 `init=` tiers — `.playerbots bot init=<tier> <target>`
`auto` (scale to your gear) · `white`/`common` · `green`/`uncommon` · `blue`/`rare` · `purple`/`epic` · `legendary` · or a numeric **gearscore**. Target: a bot name, `*` (your group), `!` (all bots, GM).

### 5.4 Companion races — must match faction
- **Alliance:** human · dwarf · nightelf · gnome · draenei
- **Horde:** orc · undead · tauren · troll · bloodelf

### 5.5 World Events zones — `.wlevent start <zone|index>` + admin TP coords
Pass the zone **name** (keyword) or its **1-based index**; no arg = random. The TP column is the exact `.go xyz <x> <y> <z> <map>` to teleport an admin to that zone's battlefront spot.

| # | Zone | Map | TP (admin) |
|---|------|-----|------------|
| 1 | Westfall | 0 (EK) | `.go xyz -10235.2 1222.5 43.6 0` |
| 2 | Redridge Mountains | 0 | `.go xyz -9266.6 -2188.8 64.1 0` |
| 3 | Duskwood | 0 | `.go xyz -10573.0 -1182.5 28.0 0` |
| 4 | Arathi Highlands | 0 | `.go xyz -1508.5 -2732.1 32.5 0` |
| 5 | Hillsbrad Foothills | 0 | `.go xyz -853.2 -533.5 10.0 0` |
| 6 | The Hinterlands | 0 | `.go xyz 119.4 -3190.4 117.3 0` |
| 7 | Stranglethorn Vale | 0 | `.go xyz -12388.9 172.6 2.8 0` |
| 8 | Eastern Plaguelands | 0 | `.go xyz 2301.0 -4613.4 73.6 0` |
| 9 | The Barrens | 1 (Kalimdor) | `.go xyz -452.8 -2650.8 95.5 1` |
| 10 | Ashenvale | 1 | `.go xyz 1928.3 -2165.9 93.8 1` |
| 11 | Stonetalon Mountains | 1 | `.go xyz 1570.9 1031.5 138.0 1` |
| 12 | Desolace | 1 | `.go xyz -606.4 2211.8 93.0 1` |
| 13 | Thousand Needles | 1 | `.go xyz -4969.0 -1726.9 -62.1 1` |
| 14 | Feralas | 1 | `.go xyz -4841.2 1309.4 81.4 1` |
| 15 | Tanaris | 1 | `.go xyz -7177.1 -3785.3 8.4 1` |
| 16 | Dustwallow Marsh | 1 | `.go xyz -4043.6 -2991.3 36.4 1` |

*(These are the fixed zone spots the event uses; a live battlefront's exact banner location is also reported by `.wlevent status`.)*

### 5.6 Warband Camp props and staff — `.camp place <key>` *(v1.5.0: 69 props · v1.6.0: +5 staff)*

The **key** is what `.camp place` takes (case-insensitive); the **label** is what the server calls it back in `<Label> set up (...)`. Categories are for grouping a dropdown — the server has no query API for this list, so hardcode it and re-check it against the module on every repack release (`.camp props` prints the keys in catalogue order, which is also the order `.camp catalogue` lays them out).

| Category | key = Label |
|---|---|
| Shelter | `tent`=Tent · `tent-a`=Alliance Tent · `tent-h`=Horde Tent · `foodtent`=Food Tent |
| Fire & Light | `campfire`=Campfire · `bonfire`=Bonfire · `brazier`=Brazier · `lantern`=Lantern |
| Furniture | `table`=Table · `chair`=Chair · `bench`=Bench · `rug`=Rug · `bookshelf`=Bookshelf · `bookcase`=Bookcase |
| Storage | `crate`=Supply Crate · `crate-h`=Horde Crate · `barrel`=Barrel · `keg`=Keg · `cauldron`=Cauldron · `cookpot`=Cook Pot |
| Yard | `wagon`=Wagon · `haystack`=Haystack · `haybale`=Hay Bale · `woodpile`=Wood Pile · `logpile`=Log Pile · `fence`=Fence · `rockwall`=Rockwall Fence · `pumpkin`=Pumpkin |
| Craft | `anvil`=Anvil · `forge`=Forge · `coals`=Forge Coals · `weaponrack`=Weapon Rack |
| Banners | `banner`=Banner · `banner-a`=Alliance Banner · `banner-h`=Horde Banner |
| Lights | `torch`=Torch · `candle`=Candle · `candelabra`=Candelabra |
| Food & Provisions | `sack`=Grain Sack · `basket`=Basket · `corn`=Basket of Corn · `bucket`=Bucket · `bottle`=Bottle · `bread`=Bread · `food`=Spread of Food · `chest`=Chest |
| Atmosphere | `skull`=Skull · `totem`=Totem · `gong`=Gong · `drum`=Drum · `statue`=Jade Statue · `grave`=Grave · `cage`=Cage · `anchor`=Anchor · `signpost`=Signpost · `scroll`=Scroll · `shovel`=Shovel |
| Nature | `mushroom`=Giant Mushroom · `flower`=Flowers · `bush`=Bush |
| Professions | `alchemy`=Alchemy Table · `fishing`=Fishing Gear |
| Buildings | `cottage`=Cottage · `beertent`=Beer Tent · `pavilion`=Pavilion · `bigtent`=Large Tent · `stable`=Stable · `doghouse`=Doghouse · `outhouse`=Outhouse |

**Staff — `.camp place <key>`, cap 6 *(v1.6.0)***

People, not props: they are stored apart from the props, counted against their own limit of **6**, and taken down with the same `.camp remove` (which answers `<Label> leaves your camp.`). `.camp props` lists them under `People you can bring in (up to 6):`.

| key | Label | Note |
|---|---|---|
| `banker` | Goblin Banker | |
| `merchant` | Goblin Merchant | |
| `barkeep` | Barmaid | |
| `steward` | Camp Steward | **(v1.7.0)** repairs, mailbox, sickness removal, dungeon reset - suggested by **bengeldirk** |
| `guard-human` | Human Guard | spawns on the **placer's faction** |
| `guard-orc` | Orc Guard | spawns on the **placer's faction** |

⚠️ `bones`, `bell`, `lodge` and `tower` do **not** exist — they were removed or never shipped (invisible models; `lodge` is a suspected crash cause). Never offer them.

---

## 6. Config-only features (no command — surface as info, not buttons)
These have **no in-game command**; they're `mod_wowlegends.conf` toggles (apply on restart / `.reload config`). Listed so the addon can show their state, not trigger them:
- **Auto-summon into dungeons** — `AutoSummonBots.Enabled` (1), `.DelayMs` (4000). Group bots auto-summon when the leader zones into a dungeon/raid.
- **Bot faction taunts** — `BotTaunts.Enabled` (**1 since v1.9.0**; 0 before).
- **Smarter PvP targeting** (healers first) — `SmartPvpTargeting.Enabled` (1).
- **World PvP mode/schedule** — `WorldPvP.Enabled` (**1 since v1.8.0** - on 24/7; was 0), `.Mode` (`always` default / timed), `.Timed.IntervalMinutes/DurationMinutes/Announce`.
- **World Events schedule/tuning** — `WorldEvents.Enabled` (**1 since v1.9.0**; 0 before) + interval/radius/weights/rewards/zone-spawn knobs.
- **Paths of Legends** — sworn at the Herald NPC (§1.7): `WowLegends.Paths.Enabled` (1), `.MaxLevelToSwear` (4), `.Announce` (1), `.AllowAbandon` (1), `.Trophies.Enabled` (1), `.HeraldHonors.Enabled` (1); per-Path `.LongRoad/.IronOath/.PilgrimsWay/.SlowBurn.Enabled` (1).
- **Talk-and-command** (plain-English orders, §4) — `WowLegends.AiCommand.Enabled` (**1 since v1.9.0**; 0 before), `WowLegends.AiCommand.PartyOrders.Enabled` (1), `WowLegends.BotGuide.Enabled` (1, the Guide), `WowLegends.AiChat.Sage.Enabled` (1, the Sage).
- **Legend Roads** (bot road-walking, §1.9) — `BotPathways.Enabled` (1), `.AllBots` (1), `.MaxSlopeDegrees` (20, range 5–45, baked into built data), `.ClimbWeight` (10, 0–100, baked), `.WaterCostFactor` (5, 1–50, live).
- **Bot behaviour polish (v1.4.0, zero commands)** — `TriageHealer.Enabled` (1, healers prioritize real players), `VoiceCards.Enabled` (1, per-bot personalities), `SpeechGovernor.Enabled` (1, anti chat-spam), `AiChat.NoTrailingQuestions` (1).
- **Warband Camps** (§1.10, v1.5.0) — `WowLegends.WarbandCamp.Enabled` (**1 since v1.9.0**; 0 before), `.MaxProps` (200; **0 = unlimited**, read the live value off the `.camp` status line), `.ViewDistance` (40 yards before a camp phases in; 0 = no gate, clamped 20–250), `.AltsSameFactionOnly` (1), `.AutoAlts` (1 — a camp owner's other characters wake as bots and gather at the fire on login, no command needed).
- **Dungeon Clear** — `mod_dungeon_clear.conf` (NEW FILE): `DungeonClear.Enable` (1, WL master switch) + ~30 upstream keys (pull tuning, rest targets, loot floor, `SpectateEnable`, `SpectateSpeed`…). Inspect live values with `.dc config` (§1.8).
- **Living World switches (v1.8.0, §1.12)** — `WowLegends.Bounty.Enabled` (**1**; ~60 `Bounty.*` keys, full list in `mod_wowlegends.conf.dist`), `WowLegends.Nemesis.Enabled` (**1**; `.CooldownMinutes` 45, `.DefeatsToRetire` 5, `.LevelRange` 5, `.MaxRank` 3, `.MinGrudge` -40), `WowLegends.DuelCrowd.Enabled` (**1**; `.AllDuels` 1, `.Radius` 10, `.Pillars` 2, `.Props` 1, `.Walls` 1, `.Spectators` 0 = auto), `WowLegends.Innkeepers.Enabled` (**1 since v1.9.0**; 0 before), `WowLegends.BotLife.Enabled` (**1 since v1.9.0**; 0 before).
- **Dungeon banter** (v1.8.0, idea: **Nuclear Pasta**) — party bots speak at the moments that matter in a dungeon; players say `banter off` / `banter on` in party chat. `WowLegends.DungeonBanter.Enabled` (1), `.Chance` (60), `.MinGapSec` (45), `.AiBossLines` (1).
- **Bot memory and AI (v1.8.0)** — `WowLegends.Deeds.Enabled` (1; bots and the Companion know what you just did), `WowLegends.LivingChatter.Enabled` (**1 since v1.9.0**; 0 before), `.PlayerReservePct` (30), `WowLegends.AiChat.ReplyDelay` (`"0-0"` = off, e.g. `"1.5-4.0"` seconds; idea: **Kazumi**).
- **The Adventurer's Guide** (v1.8.0, idea: **Nuclear Pasta**) — `WowLegends.Helper.Enabled` (**1 since v1.9.0**; 0 before), `.AiAsk` (1), `.AskCooldown` (15).
- **Bots, v1.8.0** — `WowLegends.RandomBots.KeepSet` (0; 1 = the same random bots after a restart, idea: **skelozard**), `WowLegends.LfgAuto.GearMatch` (1; `$lfg` bots geared close to your item level, idea: **Nuclear Pasta**), `.GearMargin` (10); `playerbots.conf` `AiPlayerbot.MinRandomBots` / `MaxRandomBots` now **200**.
- **Warband Camps, v1.8.0** — `WowLegends.WarbandCamp.ClaimCooldownHours` (6, 0 = no wait), `.RestedRate` (**0 = off**; how many times an inn's rested rate builds by a camp's fire, idea: **Cardano**).
- **Town raids (v1.9.0, §1.13)** — `WowLegends.TownRaids.Enabled` (**1**), `.IntervalMinutes` (30), `.StartHour` / `.EndHour` (0 / 0 = all day; e.g. 17 / 24 = evenings only), `.WarningSeconds` (300), `.Announce` (1), `.HonorReward` (100), `.Siege` (1), `.SiegeDurationMinutes` (20), `.SiegeBannerMinutes` (5), `.SiegeGhostTown` (1) and `.SiegeGhostTownMinutes` (30; the fallen town), `.CapitalBattle` (1), `.CapitalBattleEveryHours` (3; 0 = by hand only), `.CapitalBattleBotsPerSide` (20), `.EventBots` (1), `.EventBotsPerFaction` (120). The rest are in `mod_wowlegends.conf.dist`.
- **`$lfg` group-size limits** (v1.9.0, idea: **Nuclear Pasta**) — `WowLegends.LfgAuto.MaxSizeOpenWorld` (0) and `.MaxSizeTown` (0): the biggest group `$lfg` fills in the open world and in towns and inns (5, 10, 20, 25 or 40; 0 = no cap). Inside a dungeon or raid, or for a named one, the full size still works.
- **Mail between Horde and Alliance** (v1.9.0, idea: **StretchtGorilla**) — `WowLegends.CrossFactionMail` (0); needs a restart.
- **Class spells learned automatically** (v1.9.0, idea: **StretchtGorilla**) — `WowLegends.AutoLearn.Enabled` (0), `.Pay` (1 = the trainer's price, 0 = free).
- **Hunters and warlocks start with a pet** (v1.9.0, idea: **StretchtGorilla**) — `WowLegends.StartingPet.Enabled` (0).
- **Still off by default in v1.9.0** — `WowLegends.AccountProfessions.Enabled`, `.NoHearthstoneCooldown.Enabled`, `.InstantSwing.Enabled`, `.CrossFactionBots.Enabled`, `.BotMoveWatch.Enabled`, `.LiveMap.Enabled`, `.AutoLearn.Enabled`, `.StartingPet.Enabled`, `.CrossFactionMail` (all 0).
- **Natural LFG** (v1.6.0) — bots answer a spoken looking-for-group call: `WowLegends.LfgNatural.Enabled` (**1 since v1.9.0**; 0 before), `.Mode` (`offer` (default) or `auto`), `.MaxResponders` (4), `.Cooldown` (30 s), `.Range` (100 yd).
- **Dungeon Clear spoken orders** (v1.6.0, §4) — `WowLegends.AiCommand.DungeonClear.Enabled` (1), on top of `AiCommand.Enabled`.
- **Frostmind** (v1.6.0) — an archivist NPC: `WowLegends.Frostmind.Enabled`, `.AiAsk` (1).
- **Alt repair** — `playerbots.conf`: `AiPlayerbot.AltMaintenanceRepair` (1) — your alt bots repair during maintenance (random bots always do).


- **PvP gearing for players** (v1.7.0, §1.5) — `WowLegends.Gear.PvpForPlayers` (**0** — `.gear pvp` is GM-only; 1 lets players gear themselves).
- **Death Knight skip** (v1.7.0, §1.11) — `WowLegends.DkSkip.Mode` (**1**, optional), `.Level` (58), `.GearQuality` (3 = blue; 0 = keep the starting set).
- **Realm MOTD** — NOT a config: it's the `motd` table in the auth DB; change with `.server set motd enUS <text>` (core command).

---

## 7. Addon-builder notes
- Send **dot-commands** to the chat edit box verbatim (`.worldpvp start 10`).
- Send **bot orders** as `$<command>` to **whisper** (one bot) or **PARTY/RAID chat** (all your bots). Never send a bot order without the `$` — it'd post as normal chat / AI-chat.
- A GM sees/uses everything; gate **[GM]** buttons behind the player's GM status (the server still enforces it).
- **Dungeon Clear announcements are invisible without a listener** (§1.8): register for `CHAT_MSG_ADDON` prefix `DC` and print `CHAT\t<text>` payloads to the chat frame (errors already arrive as normal whispers). Richer payloads (`STATUS\t…`, `BOSS\t…`) exist on the same prefix for a future status panel.
- **Warband Camps can be off** (§1.10; the default before v1.9.0): probe once per session with bare `.camp` and read the CHAT_MSG_SYSTEM reply — `Warband Camps are not enabled on this realm.` means hide/grey the controls. The same status line carries the live prop cap (`N of M things` vs `N things` = unlimited), so never hardcode 200. `.camp catalogue` [GM] **destroys the caller's own props** — confirm it like any disruptive action.
- Good panels: **Party builder** (addclass per class + "Summon all" → party `$summon`), **Role setter** (`$talents spec <name>` per bot, auto-pick by class via §3 mapping), **Combat bar** (`$attack`/`$tank attack`/`$pull`/`$max dps`/`$flee`/`$focus heal`), **GM Events** (`.worldpvp start/stop/status`, `.wlevent start <zone>/stop/status` with the §5.5 zone dropdown), **Companion** (`.companion create/summon/dismiss/forget`).
- Core/standard AzerothCore GM commands (`.tele`, `.go`, `.modify`, `.npc`, `.lookup`, `.ban`, `.account`, `.server`, …) are unchanged from AzerothCore — pull those from the AC wiki; this doc covers only WL-custom + playerbot + the `$` bot orders.
