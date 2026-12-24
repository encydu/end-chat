# Story Writing Guide — END CHAT

For anyone (human or AI) writing a new story in this project. This is not narrative
theory: it is the **data contract**. What the engine reads, what it ignores, and what
breaks a story without any error message.

Read sections 0, 1, 4, and 11 before writing a single line.

---

## 0. Genre and tone

Every story in this project shares the same genre:
**an adult romantic and sexual drama told entirely through a messaging app**, with
branching choices and consequences.

What that means in practice:

- **Adults only.** The onboarding gate says 18+ (`onboarding.age_title` = "ADULTS ONLY").
  `onboarding.point_explicit` = "Romantic and sexual themes, for adults only."
- **Every character is a fictional adult aged 21 or over**, including in sexual scenes
  (`onboarding.point_adults_body`). `story.json` must carry
  `"all_characters_are_adults": true` and `"minimum_character_age": 21`.
  Note: the engine does not read those two fields — they are a written contract,
  and `tools/validate_story.gd` is what enforces them.
- **The story is told through chat.** Messages, photos, links, calls, thoughts. No
  narrator, no prose scenes outside the phone.
- **Choices have weight.** A reply can open or close a route, change what a character
  says later, or lose a photo. Use flags and `branch` for that.
- **Routes.** A story may branch into named routes. The current story `lucia_pilihan_sendiri`
  has no route flags yet and runs as a single line with local branches. A new story may
  define its own route vocabulary in its `path.json`, or none at all.
- **Tone.** Intimate, tense, a little cruel. Characters say less than they mean.
  Keep the writing tight: short messages, real pauses, no exposition dumps.

If a new story drifts outside this genre, say so explicitly before writing it — the
onboarding text, the age gate and the content tiers all assume this one.

### Enforced by the validator

`tools/validate_story.gd` treats this section as a contract and fails the story when
it is broken:

- ERROR: `all_characters_are_adults` is not `true`
- ERROR: `minimum_character_age` is below 21
- ERROR: `player_profile` is missing, not in `profiles.json`, or not marked `player: true`
- ERROR: `title`, `subtitle` or `description` is empty
- ERROR: `days` is empty
- ERROR: the story has no `message` steps at all
- WARN: the story has no `choice` steps
- WARN: the story has no `image` steps

So a new story that is not a branching chat story for adults does not pass.

---

## 1. Folder structure

One story = one folder at `content/stories/<story_id>/`.

```
content/stories/<story_id>/
  story.json        metadata + day list
  flow.json         every block and step (the story itself)
  threads.json      conversation list
  profiles.json     characters and devices
  media.json        photo list
  quests.json       quest line (drives the Quests app)
  path.json         data for the Path app
  audience.json     content tiers
  media/            image files
```

The `story_id` the game loads is hardcoded in `src/main.gd`:

```gdscript
if not repository.load_story("lucia_pilihan_sendiri"):
```

**Changing `story_id` means changing that line too.** There is no story picker.

---

## 2. story.json

```json
{
  "schema": 1,
  "id": "lucia_pilihan_sendiri",
  "title": "Lucia, NieR and Ruth",
  "subtitle": "An original story",
  "description": "Three people, one message thread, ...",
  "start_time": "08:00",
  "start_date": "2026-09-01",
  "player_profile": "mc_main",
  "all_characters_are_adults": true,
  "minimum_character_age": 21,
  "days": [
    {
      "id": "day_1",
      "title": "Day 1",
      "subtitle": "It's raining again",
      "start_thread": "mc_lucia",
      "start_block": "CH0_LUCIA_PAGI"
    }
  ]
}
```

- `days[].start_thread` + `start_block` = the entry point for that day. Required.
- `player_profile` must exist in `profiles.json` with `"player": true`.
- `all_characters_are_adults` and `minimum_character_age` are read by onboarding.

---

## 3. flow.json

```json
{
  "schema": 1,
  "start_thread": "mc_lucia",
  "start_block": "CH0_LUCIA_PAGI",
  "blocks": {
    "CH0_LUCIA_PAGI": [ { "id": "lcp_001", "kind": "message", ... } ]
  }
}
```

- `blocks` = map of `block_name -> array of steps`.
- A block runs top to bottom until a step redirects (`route`, `activate`, `choice`,
  `branch`) or waits for the player.
- **Every step needs a unique `id` and a `kind`.** `id` is how progress is saved, so a
  changed id means lost player progress.

### Text

Stories have **one source language: Bahasa Indonesia**. `TextCatalog.SOURCE_LANGUAGE`
is `"id"` in `src/services/text_catalog.gd`. Write straight into `body` / `label` /
`title` in Indonesian.

`TextCatalog.content_field(data, field)` resolves every text field:

- For locale `id` (the source language), the base `body` / `label` / `title` value is
  returned as-is. `_id` suffix fields are not read; do not duplicate the source there.
- For any other locale (`en`, `es`, `fr`, `pt_br`), the engine looks for the optional
  suffix field `body_<lang>`, `label_<lang>` or `title_<lang>` (for example `body_en`).
  If that field is present and non-empty it is used; otherwise the text falls back to
  the Indonesian source. Translation fields are optional - do not force a translation
  pass.
- For `body`, `label`, and `notice` titles, `content_field()` first checks the
  `StoryLanguage` overlay (`user://story_languages`, lookup per sender + source text).
  It keeps working as before, independently of the UI locale.

Placeholders substituted at display time:

| Placeholder | Becomes |
|---|---|
| `{player}` | player's first name |
| `{mc_surname}` | player's last name |

---

## 4. Step kinds

The complete list recognised by `StoryEngine.advance()`. Any other `kind` is
**silently skipped** — no error, nothing shown.

### Display

| kind | required fields | notes |
|---|---|---|
| `message` | `sender`, `body` | chat bubble |
| `image` | `sender`, `media_id` | media must exist in `media.json`; unlocks the photo in the Gallery |
| `monologue` | `sender`, `body` | the player's inner thought; waits for a click. `spoken: true` renders it as speech instead |
| `notice` | `title`, `body` | centred notice card. `auto_close` is ignored by the code |
| `link` | `sender`, `body`, `url` | link button. `"blocking": true` holds the thread until clicked |
| `day_card` | — | day card |
| `day_end` | — | closes the day; fires `day_completed` |
| `call` | `caller`, `with`, `minutes`, `lines[]` | voice call. Each line: `{who, body, image?}`; `who: "mc"` = player |
| `live_scene` | `slides[]`, `lines[]` | livestream scene. Each line has `slide` matching `n` in `slides` |
| `vn_scene` | `bg`, `cast` (opsional), `lines[]` | visual-novel scene: background + sprite + kotak dialog. Lihat §10.16b |
| `scene` | `scene` | cinematic scene |
| `scene_end` | — | closes a scene |

### Waiting for the player

| kind | fields | notes |
|---|---|---|
| `choice` | `options[]` | each option: `key`, `label`, `next`; optional `silent`, `cost`, `currency` |
| `ask_text` | `var`, `max_length`, `default` | text input; result stored in `variables[var]` |
| `await_flag` | `flag` | stops until the flag is true |
| `money_request` | `sender`, `thread`, `amount`, `currency`, `label` | pay button |

For `choice`: unless `silent` is true, the option label is shown as the player's reply.
With `silent: true`, the player sends nothing.

`cost` on an option = price in `currency` (e.g. `"cost": 60, "currency": "€"`). If the
player cannot afford it, the option still shows but the button is locked.

### Flow

| kind | fields | notes |
|---|---|---|
| `route` | `thread`, `block` | move to another block, same or different thread |
| `activate` | `thread`, `block` | move to a block **and** open the thread |
| `branch` | `branches[]`, `fallback` | automatic branch on `requirements` |
| `clock_sync` | `time` | set the thread clock; can advance the day if the time goes backwards |
| `clock` | `from`, `to` | time range; `to <= from` advances the day |
| `delay` | `seconds` | pause before the next step |
| `effect` | `effect`, `args` | see the table below |

### Effects (`kind: "effect"`)

| `effect` | `args` | purpose |
|---|---|---|
| `set_flag` | `flag`, `value` | turns a flag on — **the only way a flag becomes true** |
| `notify` | `thread` | opens a thread + notification |
| `enable_app` | `app` | shows an app icon on the desktop |
| `set_clock` | `time` | advances the story clock (forward only) |
| `set_var` | `var`, `value` | sets a variable |
| `add_var` | `var`, `amount` | adds to a variable |
| `arm_quest` | `quest` | arms a quest appointment (uses the next step's `start_time`/`next_day`); the clock skip button will then jump to it |

### Requirements

Used in `branch`, `quests.json`, and `audience.json`:

```json
{ "flag": "lnr_lucia_doux", "value": true }
{ "var": "choice", "min": 1, "max": 3 }
```

### Text variants (`variant`)

One step can carry different text depending on a flag:

```json
{
  "id": "c3lsi_055",
  "kind": "message",
  "sender": "mc_main",
  "body": "You just said it was separate",
  "variant": {
    "flag": "lnr_secret",
    "body": "You told me it was separate"
  }
}
```

If the flag is on, the fields inside `variant` override the step's fields.

---

## 5. threads.json, profiles.json, media.json

```json
// threads.json
{ "schema": 1, "threads": [
  { "id": "mc_lucia", "participants": ["mc_main", "lucia_phone"], "initial_block": "CH0_LUCIA_PAGI" }
]}

// profiles.json
{ "schema": 1, "profiles": {
  "mc_main": { "id": "mc_main", "name": "Me", "avatar": "", "player": true, "bio": "" },
  "lucia_phone": { "id": "lucia_phone", "name": "Lucia", "avatar": "", "player": false, "bio": "" }
}}

// media.json
{ "schema": 1, "media": {
  "lucia_sofa": { "id": "lucia_sofa", "title": "Morning, in the rain",
                  "collection": "Lucia",
                  "path": "res://content/stories/<story_id>/media/lucia_sofa.jpg" }
}}
```

- `sender` in a step must be an `id` in `profiles.json`.
- `participants` in a thread must be existing profile ids.
- `media_id` in a step must exist in `media.json`, and its `path` must exist on disk.

---

## 6. quests.json — what drives the Quests and Path apps

**If this file is empty, the Quests and Path apps render empty with no error.**
This is the most common bug.

```json
{
  "schema": 1,
  "free_threads": [],
  "free_after_flag": "",
  "free_after_flags": [],
  "quests": [
    {
      "id": "lucia",
      "character": "lucia_phone",
      "steps": [
        {
          "id": "lucia_matin",
          "title": "It's raining again",
          "thread": "mc_lucia",
          "block": "CH0_LUCIA_PAGI",
          "done_flag": "lnr_lucia_matin_done",
          "requirements": [],
          "audience": "public"
        }
      ]
    }
  ]
}
```

Rules:

- One quest = one main character. Supporting characters get **no** quest.
- `done_flag` must be **set somewhere** in `flow.json` (via `effect`/`set_flag`).
  If it is never set, the step never completes.
- The next step usually uses `requirements` on the previous step's `done_flag`.
- `block` may be a block the main flow already visits. The engine marks a quest step
  as started as soon as its block is entered through `route`/`activate`.
- `start_time` (optional) makes the Quests button schedule instead of opening directly.
- `next_day: true` (optional) schedules for tomorrow.
- `free_threads` + `free_after_flags`: threads listed there are "free" — their clock
  does not drive the global story clock, and they can be advanced at any time.

### The Quests app

The character list in the Quests screen is hardcoded in `src/apps/quests_screen.gd`:

```gdscript
const CHARS: = [
    {"id": "lucia", "name": "Lucia", "quest": "lucia", "character": "lucia_phone", ...},
]
```

Adding a main character = adding an entry there **and** a quest in `quests.json`.
Its portrait goes at `assets/quests/chars/<id>.png`.

The Quests app must also be opened by the story:

```json
{ "id": "q_enable_quests", "kind": "effect", "effect": "enable_app", "args": {"app": "quests"} }
```

---

## 7. path.json

```json
{
  "schema": 1,
  "routes": {},
  "trunk": { "prologue": "Prologue", "common": "Common path" },
  "titles": {},
  "app_flags": {
    "lnr_ghostlink_installed": { "app": "ghostlink", "link": "ghostlink.app" }
  }
}
```

- `routes`: route name per route flag, `{ "flag_route": { "kind": "...", "name": "..." } }`.
- `trunk`: trunk name. Plain string or per-language object. For a per-language object,
  `PathModel.data_text()` reads the active language and falls back to the
  `TextCatalog.SOURCE_LANGUAGE` key (`"id"`), so include an `"id"` entry as the source.
- `titles`: step titles shown only in the Path screen.
- `app_flags`: flags set by an **app**, not by the story. Shape
  `{"flag": {"app": "app_id", "link": "url"}}`. The Path screen uses it to know
  through which link an app opens.

**Route flags must contain `_route_` in their name.** `PathModel._own_route_candidates()`
detects route flags by that substring. A flag named `lnr_ntr` will not be seen as a
route; `lnr_route_ntr` will.

---

## 8. audience.json

Content tiers. Empty = everything is public.

```json
{
  "schema": 1,
  "note": "...",
  "steps": { "step_id": "public" },
  "catalogue": { "quest_id": [ { "id": "...", "title": "...", "audience": "public" } ] },
  "photos": { "media_id": "incoming" }
}
```

Tiers, from `ContentAudience.AUDIENCES`:

| tier | meaning |
|---|---|
| `public` | in the base build |
| `incoming` | tier 2 |
| `omm` | tier 3 |
| `playtest` | testers only |

`catalogue` is what the quest selector (`playtest` app) lists, in game order.

---

## 9. Achievements catalogue

`content/achievements/catalogue.json` is shared by every story. Shape:

```json
{
  "schema": 1,
  "languages": ["en"],
  "categories": [ { "id": "story", "name": { "en": "Story" } } ],
  "achievements": [
    {
      "id": "story_lucia_first",
      "category": "story",
      "secret": false,
      "tier": "public",
      "condition": "Free text describing the rule.",
      "measure": { "kind": "flag", "flag": "lnr_lucia_doux" },
      "name": { "en": "First message" },
      "description": { "en": "..." }
    }
  ]
}
```

`measure.kind` values the engine understands:

| kind | fields | meaning |
|---|---|---|
| `flag` | `flag` | the flag is true in the current game |
| `flags_any` | `flags` | at least one of the flags is true |
| `flag_number` | `flag`, `min` | numeric flag at least `min` |
| `quest_done` | `quest` | the quest's `done_flag` is set |
| `achievements` | `ids` | all listed achievements unlocked, in any save |
| `achievement_count` | `min`, `count` | at least `min` unlocked; `count: "all"` = all the others |
| `all_of` | `measures` | every measure true at once |
| `story_day` | `min` | the game's day number is at least `min` |
| `story_exhausted` | — | `StoryEngine.is_story_exhausted()` |
| `wallet_balance` | `min`, `below`, `without_cheat` | main account balance |
| `novacoin_balance` | `min` | **always returns false** — the NovaCoin server is gone |
| `novacoin_linked` | — | **always false** — there is no stored token any more |
| `gallery_unlocked` | `min`, `count`, `scope`, `collection` | photos unlocked |
| `playtime` | `seconds` | cumulative playtime |
| `real_time` | `hour_from`, `hour_to`, `weekday` | machine clock while the game is open |
| `apps_opened` | `ids` | each app id opened at least once |
| `browser_sites` | `ids` | each site id visited at least once |
| `counter` | `counter`, `min` | cumulative counter |

Achievement names and descriptions are objects keyed by language code, e.g.
`{"en": "..."}`. `Achievements._localized()` (`src/services/achievements.gd`) reads the
active UI language, then falls back to `"en"`, then `"fr"`; the catalogue's `languages`
list is currently `["en"]` and every existing entry defines only `en`. Achievement text
does not go through `content_field()`, and the story source language being Indonesian
does not require changing it. Other keys (for example `"id"`) can be added to the same
objects because `_localized()` reads by language code - keep `"en"` filled as the
fallback.

Two measure kinds are dead code since NovaCoin went local: `novacoin_balance` returns
`false` unconditionally, and `novacoin_linked` reads a token that no longer exists.
Do not build achievements on them.

---

## 10. Feature cookbook — how to use each feature

Each entry: what it does, the exact JSON, and the rule that bites.

### 10.1 A plain message

```json
{ "id": "lcp_002", "kind": "message", "sender": "lucia_phone", "body": "It's raining again." }
```

`sender` must exist in `profiles.json`. If the sender has `"player": true`, the bubble
renders on the player's side.

### 10.2 A photo

```json
{ "id": "lcp_004", "kind": "image", "sender": "lucia_phone", "media_id": "lucia_sofa" }
```

`media_id` must exist in `media.json`. Showing an image automatically adds it to the
player's Gallery. The `collection` field in `media.json` groups photos by character.

### 10.3 A thought

```json
{ "id": "lcp_006", "kind": "monologue", "sender": "mc_main", "body": "Two names. And she hands them to me." }
```

Waits for a click. Add `"spoken": true` to render it as speech with the sender's name
instead of an inner thought.

### 10.4 A choice

```json
{
  "id": "lcp_007",
  "kind": "choice",
  "options": [
    { "key": "bonjour", "label": "Morning. Didn't you sleep?", "next": "CH0_PAGI_A" },
    { "key": "photo",   "label": "Send me another photo.",     "next": "CH0_PAGI_B" }
  ]
}
```

- `next` must be an existing block.
- Unless `silent: true`, the label is echoed as the player's message.
- `cost` + `currency` turns the option into a paid option.
- The chosen `key` is saved in `choices[choice_id]`.

### 10.4b Appointments, time skip, and auto-VN

A quest step with `start_time` (e.g. `"20:00"`) becomes an appointment: the player
taps **Set up** in Quests (or the story uses `{"kind":"effect","effect":"arm_quest","args":{"quest":"quinn_date"}}`),
then the clock button shows `⏩ 20:00`. Pressing it runs `skip_ahead()`: the clock
jumps, `TimeJumpOverlay` plays, and `_fire_due_quests()` routes the thread to the
block. If the block's **first step is `vn_scene`**, `main.gd` marks the thread as
auto-VN and opens the scene automatically once the time-jump overlay is gone
(no Continue tap needed). Blocks reached this way must start directly with
`vn_scene`; anything before it (effects, route) disables auto-open.

### 10.5 A flag and a branch

Set a flag:

```json
{ "id": "lpa_001", "kind": "effect", "effect": "set_flag",
  "args": { "flag": "lnr_lucia_doux", "value": true } }
```

Branch on it automatically:

```json
{
  "id": "br_001", "kind": "branch", "thread": "mc_lucia",
  "branches": [
    { "requirements": [ { "flag": "lnr_lucia_doux", "value": true } ], "next": "BLOCK_A" },
    { "requirements": [ { "flag": "lnr_lucia_direct", "value": true } ], "next": "BLOCK_B" }
  ],
  "fallback": "BLOCK_C"
}
```

First matching branch wins. `fallback` is used when none match.

### 10.6 Text that changes with a flag

```json
{
  "id": "m_055", "kind": "message", "sender": "mc_main",
  "body": "You just said it was separate",
  "variant": { "flag": "lnr_secret", "body": "You told me it was separate" }
}
```

### 10.7 Moving between blocks

```json
{ "id": "lpa_006", "kind": "route",    "thread": "mc_lucia", "block": "CH0_LUCIA_MIDI" }
{ "id": "lno_003", "kind": "activate", "thread": "mc_nier",  "block": "CH0_NIER_SORE" }
```

`route` moves the block. `activate` moves the block **and** opens the thread so it shows
up in Messages. Use `activate` for the first time a thread appears.

### 10.8 Time

```json
{ "id": "lcp_001", "kind": "clock_sync", "time": "08:00" }
{ "id": "lka_001", "kind": "clock", "from": "23:05", "to": "23:50" }
```

- `clock_sync` sets the thread clock. If the new time is earlier than the global clock,
  the day advances.
- `clock` sets a range. `to <= from` advances the day.
- `set_clock` effect advances the global clock forward only.

### 10.9 A pause

```json
{ "id": "d_001", "kind": "delay", "seconds": 1.5 }
```

### 10.10 A notice card

```json
{ "id": "n_001", "kind": "notice", "title": "This answer decides your route",
  "body": "What you answer now opens a new path, or closes it for good." }
```

### 10.11 A link to a site or an app

```json
{ "id": "l_001", "kind": "link", "sender": "lucia_phone",
  "body": "GHOSTLINK — PRIVATE BUILD", "url": "ghostlink.app" }
```

Known sites are listed in `src/domain/browser_state.gd`:
`gogole.com`, `onezone.com`, `fivurr.com`, `doubleline.app`, `lustfit.club`,
`ghostlink.app`, `lamazone.com`, `kittycoffee.fr`.

Special URLs handled by `main.gd`:

| url | opens |
|---|---|
| `twerch...` | the Twerch app |
| `twerch.../live` | the mira_live stream |
| `ghostlink.app` | GhostLink install page in the browser |

`"blocking": true` holds the thread until the player clicks the link. Do not use it
unless the link is guaranteed to be reachable from that thread.

### 10.12 A money request

```json
{ "id": "m_001", "kind": "money_request", "sender": "lucia_phone", "thread": "mc_lucia",
  "amount": 60, "currency": "€", "label": "Season skin" }
```

Shows a pay button. The player must have enough balance; otherwise the button stays
locked and the game tells them to earn more.

### 10.13 Text input

```json
{ "id": "a_001", "kind": "ask_text", "var": "second_name", "max_length": 24, "default": "Alex" }
```

The answer is stored in `variables[var]` and can be read by `requirements` with
`{"var": "second_name", "min": 1}` or by later text via `{player}`.

### 10.14 Waiting for a flag

```json
{ "id": "w_001", "kind": "await_flag", "flag": "lnr_ghostlink_installed" }
```

Stops the thread until the flag is true. Use it when the player has to do something
outside the conversation (install an app, visit a site, finish a quest).

### 10.15 A phone call

```json
{
  "id": "c_001", "kind": "call", "caller": "mc_main", "with": "lucia_phone", "minutes": 41,
  "lines": [
    { "who": "lucia", "body": "Hello? Oh, there you are!", "image": "lucia_call_01" },
    { "who": "mc",   "body": "I'm here." }
  ]
}
```

`who: "mc"` is the player. Any other value is the other side. `image` is a media id.

### 10.16 A livestream scene

```json
{
  "id": "ls_001", "kind": "live_scene",
  "slides": [ { "n": 1, "media_id": "lucia_nuit" } ],
  "lines": [ { "slide": 1, "body": "..." } ]
}
```

Each line references a slide by `n`. Media is unlocked from the slides used.

### 10.16b A visual-novel scene

```json
{
  "id": "vn_quinn_001", "kind": "vn_scene",
  "bg": "res://assets/vn/bg_balcony_day.png",
  "cast": {
    "quinn_phone": {
      "side": "left",
      "sprites": {
        "neutral": "res://assets/vn/quinn_neutral.png",
        "smile": "res://assets/vn/quinn_smile.png"
      }
    }
  },
  "lines": [
    { "who": "narrator", "body": "You pull the curtain back." },
    { "who": "quinn_phone", "expr": "smile", "body": "There you are." },
    { "who": "mc", "body": "You really were watching my window." }
  ]
}
```

Rules:
- `bg` wajib: path `res://...` yang file-nya ada di disk. Aset VN disimpan di
  `assets/vn/` dan **tidak** didaftarkan di `media.json` (tidak masuk Gallery).
- `caption` opsional (string): label lokasi/waktu di pojok kiri atas (mis. `"The balcony — 20:00"`).
- Kontrol pemutar di overlay: AUTO (A), SKIP (S), LOG/riwayat (L), kecepatan teks
  (1×/2×/4×/INST), progres baris `n / total`, klik/Space/Enter/→ untuk lanjut.
- `cast` opsional: key = id profil di `profiles.json`. Nilai: `side` (`left`/`right`)
  dan `sprites` (minimal 1 ekspresi; path file harus ada). Ekspresi default `neutral`
  atau entri pertama.
- `lines` wajib non-kosong: tiap baris punya `who` (`mc`, `narrator`, atau id profil),
  `body` non-kosong, dan `expr` opsional yang harus ada di `cast[who].sprites`.
- Substitusi `{player}` / `{mc_surname}` didukung seperti `call`/`live_scene`.
- Setelah baris terakhir, alur lanjut ke step berikutnya di blok yang sama (biasanya
  `choice`/`route`). Jangan taruh `vn_scene` di blok `CH_GHOST*`.
- `vn_scene` tidak meng-unlock media apa pun; tidak ada pilihan di dalam scene (v1).

### 10.17 A cinematic scene

```json
{ "id": "s_001", "kind": "scene", "scene": "scene2" }
{ "id": "s_002", "kind": "scene_end" }
```

### 10.18 Opening an app from the story

```json
{ "id": "q_enable_quests", "kind": "effect", "effect": "enable_app", "args": { "app": "quests" } }
```

App ids are the keys in `src/shell/desktop/os_app_catalog.gd`:
`messages`, `gallery`, `quests`, `settings`, `story_tree`, `wallet`, `crypto`,
`browser`, `mail`, `wixel`, `saves`, `slutify`, `credits`, `discord`, `achievements`,
`ghostlink`, `novashop`, `novacasino`, `playtest`, `twerch`, `wallpaper`, `mira_live`,
`path`, `image_viewer`, `files`.

### 10.19 A quest line

```json
{
  "id": "lucia", "character": "lucia_phone",
  "steps": [
    { "id": "lucia_matin", "title": "It's raining again", "thread": "mc_lucia",
      "block": "CH0_LUCIA_PAGI", "done_flag": "lnr_lucia_matin_done",
      "requirements": [], "audience": "public" },
    { "id": "lucia_midi", "title": "Two names", "thread": "mc_lucia",
      "block": "CH0_LUCIA_MIDI", "done_flag": "lnr_lucia_midi_done",
      "requirements": [ { "flag": "lnr_lucia_matin_done", "value": true } ],
      "audience": "public" }
  ]
}
```

Each `done_flag` must be set by a `set_flag` effect somewhere in `flow.json`.

### 10.20 Free threads

```json
{ "schema": 1, "free_threads": ["mc_lucia"], "free_after_flags": ["lnr_lucia_matin_done"], "quests": [] }
```

A thread listed in `free_threads` does not drive the global story clock and can be
advanced at any time. `free_after_flags` gates when it becomes free.

### 10.21 Content tiers

```json
{ "schema": 1, "steps": { "lucia_soir": "incoming" }, "photos": { "lucia_nuit": "supporter" }, "catalogue": {} }
```

### 10.22 GhostLink

Three parts must stay in sync:

1. **Story**: a `link` step with `url: "ghostlink.app"`, then a flag for the target.
2. **`src/apps/ghostlink_screen.gd`**: an entry in `TARGETS` — `id`, `profile`, `other`,
   `target` (flag), `used`, `read`, and `segments[]` pointing at feed blocks.
3. **`path.json`**: `app_flags` for the install flag.

Feed blocks use special kinds: `ghost_day`, `ghost_gap`, `ghost_seen`, `ghost_live`,
`ghost_thought`, plus ordinary `message` and `image`. Other kinds are not rendered.

Example target entry:

```gdscript
{"id": "ruth", "profile": "ruth_phone", "other": "NieR", "feed": "tonight",
 "target": "lnr_ghostlink_target", "used": "lnr_ghostlink_used", "read": "lnr_ghostlink_read",
 "segments": [
   {"block": "CH_GHOST_RUTH_NIER", "available": "lnr_ghostlink_used", "read": "lnr_ghostlink_read", "live": false},
 ]},
```

### 10.23 Twerch and mira_live

A `link` step to `twerch...` opens the Twerch app; `twerch.../live` opens the livestream
screen. No livestream scene files ship in v1: the screen reads its scenes from
`content/live/` when that folder has content.

### 10.24 Achievements

Add an entry to `content/achievements/catalogue.json` with a `measure` from the table in
section 9. The `condition` field is free text for humans; the engine reads `measure`.

---

## 11. Pitfalls that have actually bitten

Real incidents, not theory.

1. **Empty `quests.json` → Quests and Path render empty.** No error. Always fill it.
2. **Empty `path.json` → the Path screen says "No story yet."**
3. **`story_id` is hardcoded in `main.gd`.** Change the folder without changing that
   line and the old story loads.
4. **Quests characters are hardcoded in `quests_screen.gd`.** A quest with no `CHARS`
   entry never shows up.
5. **A `done_flag` that is never set** means the quest step never completes.
6. **`link` with `blocking: true`** holds the thread until clicked. If the link never
   appears (wrong thread), the flow can deadlock. Leave `blocking` off for optional links.
7. **A block reachable only through one branch** skips its content for players on other
   branches. Put important things in a block every branch passes (e.g. the day-end block).
8. **Unknown `kind` is silently skipped.** No warning.
9. **Changing a step `id`** breaks saved progress for existing players.
10. **Story text has one source language: Bahasa Indonesia.** Write `body` / `label` /
    `title` in Indonesian (`TextCatalog.SOURCE_LANGUAGE = "id"`). Do not put English or
    another language in the source fields; other locales use the optional `_<lang>`
    suffix fields (section 3) and fall back to the Indonesian source when missing.
11. **`route` vs `activate`**: `route` moves the block, `activate` also opens the thread.
    Wrong choice = the thread never appears in the conversation list.
12. **`clock` with `to <= from` advances the day.** It is a feature, but easy to trigger
    by accident.
13. **Route flags must contain `_route_`** or `PathModel` will not see them as routes.
14. **`--script` harnesses do not load autoloads.** A test script touching
    `DeviceDirectory` fails to compile. That is a harness limit, not a story bug.
15. **`vn_scene` bukan untuk blok `CH_GHOST*`.** Blok ghost dibaca `GhostlinkFeed`,
    bukan `StoryEngine.advance()`.
16. **Aset VN tidak masuk `media.json`.** Taruh background/sprite di `assets/vn/`
    supaya tidak ter-unlock di Gallery.
17. **`vn_scene` diikuti `choice`/`route` biasa.** Tidak ada pilihan di dalam scene
    (v1); jangan mengandalkan field yang tidak ada di §10.16b.
18. **Appointment `start_time` yang sudah lewat** memajukan hari satu kali bila hari
    berikutnya ada di `story.json`; pada hari terakhir jam hanya mundur tanpa menambah
    hari (guard `day < repository.get_days().size()`). Appointment quest dengan
    `vn_scene` di step pertama block-nya otomatis membuka VN setelah time skip.

---

## 12. Checklist before saying "done"

- [ ] Every `days[].start_block` exists in `flow.json`
- [ ] Every `route` / `activate` / `options[].next` / `branches[].next` / `fallback`
      points at an existing block
- [ ] Every `sender` exists in `profiles.json`
- [ ] Every `media_id` exists in `media.json` and the file exists on disk
- [ ] Every `vn_scene` has a `bg` file and at least one sprite file on disk
- [ ] Every `vn_scene` line `who` is valid and its `expr` exists in `cast[who].sprites`
- [ ] Every `done_flag` in `quests.json` is set by some `set_flag`
- [ ] Every `requirements[].flag` is reachable from the flow
- [ ] `quests.json` is not empty if the Quests app is used
- [ ] `path.json` is filled
- [ ] Every block is reachable from one of the `start_block`s
- [ ] Headless boot is clean: `Godot --headless --path . --quit-after 200`

---

## 13. How to verify

### The validator

`tools/validate_story.gd` checks every story under `content/stories/` against the
data contract in this document. It reads JSON only — no autoloads, no engine state.

```powershell
# all stories
& "E:\Program\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" `
  --headless --path . --script tools/validate_story.gd

# one story
& "E:\Program\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" `
  --headless --path . --script tools/validate_story.gd -- --story=lucia_pilihan_sendiri
```

Exit code 0 = no errors (warnings allowed). Exit code 1 = at least one error.

**Errors** (the story is broken):

- a day `start_block` or `flow.start_block` that is not a block
- a `route` / `activate` / `options[].next` / `branches[].next` / `fallback` that
  points at a missing block
- a `sender` that is not in `profiles.json` (skipped inside `CH_GHOST*` blocks)
- a `media_id` that is not in `media.json`, or a media `path` whose file is missing
- a `thread` reference that is not in `threads.json`
- an unknown `kind`
- a duplicate step `id`, or a step without `id` / `kind`
- an `effect` with no `flag` / no `app`
- an empty `quests.json`, a quest step whose `block` is missing, or a `done_flag`
  that is never set
- an empty `path.json`
- **cross-file, active story only**: a `CHARS` entry in `quests_screen.gd` whose
  `quest` is not in `quests.json`, whose `character` is not in `profiles.json`, or
  whose portrait file is missing; a quest in `quests.json` with no `CHARS` entry;
  a GhostLink `TARGETS` entry whose flag the story sets but whose `profile` or
  segment `block` does not exist

**Warnings** (worth a look, not fatal):

- a day with no `start_block`
- an `effect` the engine ignores (`noop`, `set_story_metadata`, ...)
- a requirement flag that neither the story nor any string in `src/**.gd` sets
- a block unreachable from any entry point. Blocks reached only from code
  (GhostLink `TARGETS`, live packs) and `_IDLE` parking blocks are filtered out.
- a flag ending in `_ghostlink_target` that the story sets but no GhostLink target
  reads

The cross-file checks read `src/main.gd` to find the active story and only run for
that one. The `CHARS` list in `quests_screen.gd` and the `TARGETS` list in
`ghostlink_screen.gd` are global, so checking an inactive story against them would
only produce noise.

### Manual checks

```powershell
# clean boot?
& "E:\Program\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" `
  --headless --path . --quit-after 200
```

Temporary check script (delete after use):

```gdscript
extends SceneTree

func _init() -> void:
    var Repo = load("res://src/domain/story_repository.gd")
    var repo = Repo.new()
    print("load: ", repo.load_story("<story_id>"))
    print("quests: ", repo.quests.size())
    var PM = load("res://src/domain/path_model.gd")
    var plan: Dictionary = PM.analyse(repo)
    print("path girls: ", (plan.get("girls", []) as Array).size())
    quit()
```

Run it with:

```powershell
& "E:\Program\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" `
  --headless --path . --script verify_story.gd
```

The only other `validate()` in the project is for livestreams
(`src/domain/livestream_session.gd`).

---

## 14. Suggested workflow for an AI

1. Read this document through section 11.
2. Read `content/stories/lucia_pilihan_sendiri/` as a working example.
3. Write `flow.json` first, then `quests.json`, then `path.json`.
4. Run the validator (section 13). Fix every ERROR before anything else.
5. Run the headless boot. If it exits 0 but something renders empty, suspect
   `quests.json` first.
6. Only then report done.
