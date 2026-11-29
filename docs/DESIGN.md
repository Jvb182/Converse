# Converse: first-release experience

## 0.3.0 conversation editor

Replies stay inside Converse. An editor is pinned beneath the selected conversation with a fixed recipient label, Send action, pending/error status, and configurable Enter-to-send. Focus-card Reply opens and focuses it. Incoming alerts never select another recipient. Each thread's unsent draft is saved locally per character; thread/settings changes, incoming messages, and reloads do not overwrite it.

Only native outgoing events add sent history and mark Replied. Duplicate dispatch is blocked while awaiting acknowledgement; failed or unconfirmed sends retain the draft and require manual retry. The transcript follows new messages when already at the bottom and preserves the reader's position when scrolled back. Page-size controls never delete archived messages or drafts.

Converse is a clean, customizable way to notice and follow conversations without watching every line of chat. Service matching is an optional way to begin a conversation. The product name is **Converse**, without a branding suffix. The current approved scope includes an editor inside Converse and a local per-character archive; the original session-only/normal-composer first-release assumptions have been superseded.

## Main surfaces

- `/converse` and minimap left-click open the conversation inbox. First use opens the walkthrough. Minimap right-click opens settings. A configurable game keybinding opens the inbox; do not take an unassigned key by default.
- The inbox is a movable, screen-clamped window: a compact list of people at left and selected conversation at right. Use real frames owned by Converse under `UIParent`; do not reparent or alter normal chat windows.
- One Focus card floats beside the character, away from the targeting center. It shows icon, category word, sender including realm, age, plain-language headline, original message, then Whisper, View in Inbox, and Dismiss actions.
- Settings use a persistent category rail and one scrollable category at a time. Walkthrough and preview are available again from Help. Prefer direct text labels and brief descriptions to unexplained icons.

## Conversation inbox

The current window is 900 x 660 logical pixels, including its pinned composer. The people canvas is 252 pixels wide. Header contains Converse, unread count, Settings, and Close; avoid a second layer of toolbars. Filters are All, New, Replied, Possible, and Dismissed. Empty state: “Your conversations will appear here. Whispers, mentions, and optional service requests stay together by person.” Include a Preview conversation action.

Each list row has sender, unread marker, last activity age, a short latest message, and a text status. Group by full player identity, preserving realm. Repeated service ads update their existing request; never merge distinct buyers. A person can have several requests inside their single conversation. Their incoming reply must not erase the source request. The thread includes the original request as a labeled context block, then incoming/outgoing messages in chronological order. Direction and author are visible in text, not only color.

Reply selects that full identity and opens the pinned editor inside Converse, with an editable draft. Sending requires the player's explicit Send or configured keyboard action. Opening/cancelling an editor leaves a New lead New; observing the actual outgoing confirmation marks it Replied. Pending sends retain a recovery draft and must never resend automatically after reload. Incoming messages add unread activity and can alert according to Attention. Dismiss acts on the selected request/conversation and remains recoverable using the Dismissed filter.

Save all conversations and drafts locally per character until manual Clear. There is no expiry or count-based archive pruning. People and message count preferences control visible page sizes only; show Older/Newer or equivalent navigation without implying older messages were deleted. The confirmed Clear action deletes archive, live conversations, drafts, and queued cards while preserving preferences and offers. New chat observed by Converse can be saved; historical chat from before installation is not imported.

## Focus card

Default target: 390 pixels wide, 14-pixel body, opaque charcoal background with subtle border and 4-pixel category accent. Default anchor: screen center + 300 x, + 100 y, clamped to screen. Keep message wrapping and sender realm readable; long content belongs in the thread with an obvious View in Inbox action. Colors: teal for conversation, amber for service, red for raid warning; always include category text. Body foreground near-white; secondary text muted but readable against background.

Default duration: 12 seconds. Hover pauses expiry, including while over child action buttons. Resuming starts from remaining duration, not a fresh full interval. Dismissing or natural expiry reveals the next queued item. Raid warning preempts lower priority; the interrupted work remains queued. Never erase a lead simply because another card is more urgent.

Priority: raid warning, direct whisper, character-name mention, strong service lead. Combat defaults: raid warning remains immediate; conversation attention stays immediate by default; profession leads enter inbox quietly and produce one count summary after combat. Do not repeat the summary for duplicate advertisements. Optional quiet-combat mode can defer non-raid attention. Sound defaults off.

## Settings organization and defaults

Settings save immediately with a visible “Changes save automatically” footer. Numeric fields clamp to safe ranges. Invalid service fields explain the issue beside the field and preserve the prior valid value. Defaults and reset actions are section-specific; reset position is separate from reset all preferences. A global reset, if present, requires a confirmation within the UI.

| Category | Main decisions | Advanced controls |
|---|---|---|
| Conversations | Enable Converse; track whispers (on); character-name mentions (on); people/message page sizes; minimap button (on) | Reply keyboard behavior; local archive explanation; confirmed clear; mark/read and dismiss behavior |
| Attention | Raid warnings (on); whispers (on); mentions (on); optional profession leads; sound (off); combat behavior | Channel checklist; repeat suppression interval; card duration; bounded queue behavior; pause on hover |
| Services | Optional, off until enabled. Add/select service; enabled; Available/On cooldown/Off duty; aliases; editable reply | Edit/delete custom services; explain conservative matching; distinguish exact service terms from broad profession terms |
| Appearance | Preview; drag/lock card; scale; text size; width; duration; reset card position | Background opacity; theme/accent presets; inbox scale; reset inbox position |
| Test & Help | Guided samples; advanced classifier; Replay setup | Version/client compatibility; local history privacy; quick controls; known limitations |

Suggested numeric ranges: scale 0.75–1.5 (1); font 11–20 (14); card width 300–600 (390); duration 5–45 seconds (12); background opacity 0.65–1 (0.96). Provide a real color picker only if robust on the installed client; preset themes are preferable to fragile color controls. Every exposed control must affect behavior; do not display decorative toggles.

The channel checklist uses recognizable names such as Trade/General plus joined channel identifiers as the adapter supports. Service scanning defaults to Trade rather than all chat. Mentions match whole character names rather than substrings. Type toggles and channel scope show how they combine, so users do not mistake a disabled Trade channel for a broken matcher.

Arcanite service defaults include `arcanite`, `xmute`, `transmute`, `transmutation`, and the explicit typo `transumution`, with service-specific terms distinguished from action aliases. Recommended draft: “Hey! Saw your Arcanite request. Still need a transmute?” Do not inject price, location, materials, or available cooldown. Manual availability gates interruption, not the test tool's ability to explain its classification. Service editing never requires Lua changes.

## First-run walkthrough

Show once on first initialization, outside combat; defer until combat ends if necessary. Save completion only at Finish or explicit “Skip setup”; merely closing must permit resumption. Back preserves edits. Every page shows “Step n of 4”, Back, Next/Finish, and Skip setup. Help can replay it without clearing preferences.

1. **Make conversations easier to follow.** One paragraph describing inbox and cards. Whispers, name mentions, and raid warnings enabled; sound off. “Trade and service matching are optional.” Explain that conversations and drafts are saved locally per character until cleared. Let the user choose what interrupts them without explaining every advanced option.
2. **Put messages where you notice them.** Show a clearly labeled Sample conversation card. Allow drag, scale, text size, duration, and reset. Save the position immediately; do not add a real inbox row or send a message. Explain hover pause and View in Inbox.
3. **Offer a service, if you want.** Enable Arcanite transmute, availability, alias list, reply draft. The page is optional with “Continue without a service”. Default stays disabled for a conversation-only user.
4. **Try it safely.** A message tester with whisper/mention example and the misspelled Arcanite buyer example. Output explicitly says “Would show a card”, “Possible lead — inbox only”, or “Ignored”, followed by the rule and availability/channel reason. State “Tests never send chat or create conversations.” Finish opens the empty/real inbox and gives one compact reminder: minimap, `/converse`, settings.

Setup target: useful conversation defaults in under a minute, without requiring profession configuration. Advanced options stay accessible afterward.

### Walkthrough refinement after first-user feedback

The final setup page must demonstrate the experience rather than expose a technical event form. Its heading is **Try a conversation**. Show one friendly sample message and a **Show sample alert** action. Explain the result with a complete sentence, such as “This would appear as a conversation card.” Label all sample output. A conversation-only player must not need to understand sender IDs, channel names, chat event types, classifications, or service matching before finishing.

Offer **Try a buyer request** as a secondary optional demonstration when services are enabled. The misspelled Arcanite sample is provided by a button rather than requiring the user to type it. No sample creates live history or sends a message. The final primary action is **Open my inbox**. Advanced sender, channel, and message-type controls belong in **Settings > Test & Help > Advanced message test**, outside the first-run path.

The positioning page should present a quick look: Theme, Font, Text size, and Show sample alert. Full styling controls belong in Appearance. A player who accepts defaults should finish setup with a handful of decisions; editing every visual property is optional.

### Expanded appearance customization

Customization is a core product feature. Provide a curated default and usable alternatives, while allowing deliberate detailed styling in Appearance. Organize this category into Theme, Typography, Focus card, Inbox, and Advanced colors instead of one unbroken list of numbers.

- **Theme:** named presets with immediate preview. Selecting a preset updates all associated surface, text, border, and accent values consistently. Make any manual overrides explicit; a theme button that changes only one accent is insufficient. Include a high-contrast option.
- **Typography:** choose supported bundled/game font families; independently control interface text, conversation/message text, sender/title text, and optionally secondary metadata. Show each role with a short sample. Avoid opaque file-path input as the primary selector. Reset typography independently.
- **Focus card:** width, scale, duration, background opacity, border style/weight, icon visibility/size if implemented, compact/comfortable spacing, original message visibility, hover pause, position lock/reset. Label whether opacity affects background only.
- **Inbox:** panel scale, usable density and text choices, and position reset. If resizing is supported, enforce a readable minimum. Avoid suggesting a setting exists until it changes real behavior.
- **Advanced colors:** background, surface, primary text, muted text, border, conversation accent, service accent, and urgent accent where available. Keep category names and states visible as text so color is supplementary. Provide an accessible preset to recover contrast. Reset colors/appearance without erasing services or conversation preferences.

Typography changes must reflow layout. Button heights, wrapped checkbox rows, metadata gaps, scroll content heights, and card sections must derive from the active font metrics or have safe enforced bounds. A large-font setting that clips labels is a broken setting. Test minimum card width with maximum supported text sizes, long realm-qualified names, long service names, compact/original-hidden cards, and a scrolled settings panel. Live preview must stay above the settings/walkthrough while being clearly labeled sample-only.

Theme and font controls must apply consistently to the wizard, settings, inbox, and Focus card; role-specific controls can differ intentionally. Reopening a panel, switching category, and selecting another theme must not silently restore hardcoded font/color values. The chosen values persist across reloads.

### Visual redesign: a messenger, not a stock plugin panel

The visual target is a restrained, polished messenger with deliberate hierarchy and visibly different layout presets. A color swatch change alone does not satisfy a popup-style or panel-style choice. Implement this inside the native Lua UI with owned frames and game textures. Rectangular surfaces, fine borders, offset shadow layers, and thoughtful spacing are acceptable; do not call them rounded or blurred glass unless those effects are actually rendered.

**Default surface system.** The implementation uses a 900 x 660 panel and 252-pixel people canvas; preserve a clear application header and protect the pinned composer footprint. Dark outer background `#0B111B`, raised surfaces `#101A27`, fine border `#26354A`, primary text `#EDF4FC`, metadata `#8EA4BB`, teal accent `#48D7C2`. Incoming message surface `#172536`; outgoing surface `#19413F`. Other themes adapt these roles while preserving hierarchy. Use 1-pixel separators and a restrained offset black shadow, not several thick nested outlined boxes. Active items get a subtle filled surface plus an accent marker; hover gets a mild surface change.

**Header.** Converse at left in a clean 20-pixel title, a short conversation subtitle underneath if useful, and flat Settings/Close actions at right. Avoid giving every navigation action the same heavy outlined treatment as a primary task. The selected person's thread header contains an initial/avatar tile, their name at 18 pixels, a state or full realm line at 12 pixels, and a subdued dismiss action. Settings and Setup headers follow the same visual language.

**People rows.** Comfortable rows target 76 pixels with a 34-pixel initial tile at left, name at 14 pixels, one-line latest-message snippet at 12–13 pixels, age at 11 pixels top-right, and a compact unread count at right. Selected row uses an accent-tinted fill. Long names truncate or wrap within an explicit name area rather than colliding with age/count. Row details should make conversations recognizable before clicking; a sender name with a large generic button border is insufficient.

**Messenger thread style.** Use separate incoming and outgoing message blocks with a maximum width around 70–78% of the content area. Incoming aligns left, outgoing right. Author/time are quiet labels, the body is the focus, and the block has approximately 12-pixel inner padding with 7-pixel inter-message gaps. Keep original public requests as distinct context blocks labeled Original request. Never imply an outgoing sample was sent live. The thread scrolls independently; opening a conversation begins near its recent messages, with older history reachable through clear pagination or scrolling. Retain the pinned editor below history with recipient, visible editable draft, Send action, and clear pending/error feedback. Sending always requires an explicit player action; do not add a fake input field as decoration.

**Clean rows thread style.** Preserve the rail/header/reply architecture, but replace filled chat blocks with clean full-width rows. Show author and age in a slim metadata line followed by body text, separated by soft rules and tighter spacing. Clean rows is a functional alternate layout, not only a smaller font. Both modes honor text sizes, theme, line spacing, and message-history controls.

**Popup style presets.** Each style retains the same priority, recipient, hover, dismissal, and inbox behavior; changing the style changes layout and treatment:

| Style | Shape and hierarchy | Actions and treatment |
|---|---|---|
| Glass | About 400 pixels wide; 42-pixel initial/service tile, sender/category/age hierarchy, three-line body | Translucent dark surface with a fine top accent rule and soft shadow; flat action row. This is transparency, not true background blur. |
| Minimal | About 440 pixels wide; compact horizontal rail, 4-pixel left accent, sender/category inline, two-line body; no large tile or footer | Compact Reply, Open, Dismiss text actions; quiet surface and the shortest height. |
| Spotlight | About 430 pixels wide; category eyebrow, 50-pixel tile, larger 20-pixel headline, 16-pixel body | Visibly emphasized filled Reply action plus secondary Open and Dismiss; generous space and strong category accent. |

Dimensions are targets at default sizes, not fixed clipping bounds. The popup must reflow for the chosen typography and support long names at minimum width. Theme controls color; popup style controls presentation; panel style controls conversation layout. These are independent choices with visible preview outcomes.

**Appearance navigation.** Start with Look presets: Panel style, Popup style, Theme, Preview conversation panel, Preview popup. Defaults are Glass popup and Messenger panel. Follow with Typography; Layout and spacing; Colors; Advanced behavior/reset. Both previews must be populated and clearly labeled Sample, showing enough invented content to compare the options. A panel preview should include two people, unread activity, original context, incoming/outgoing messages, and a clearly disabled or hidden reply area without mutating the real inbox or archive. Its purpose is comparing presentation, not sending sample messages. Preview does not require receiving a real message first.

**Empty state.** Keep the messenger skeleton visible. In the thread area use a small accent motif or initial tile, “Your next conversation starts here”, and a short explanation that whispers and mentions will appear by person. Provide a Preview conversation action and a quiet Settings link; do not fill the empty state with profession instructions or a technical diagnostics paragraph.

**Visual acceptance.** Review both popup and full panel at default and maximum font sizes, with Messenger/Clean rows and all three popup styles. Compare before/after screenshots in the actual client when available. Native frame mocks can verify bounds and visible roles, but cannot establish that the result looks polished. No external website or web-only mockup substitutes for the installed add-on's surfaces.

## Test presentation contract

Use the same pure classifier as live processing. The tester displays original text, normalized match terms if useful, classification, matched service, and a short explanation. Examples include strong buyer typo, seller, finished bars, ambiguous price check, whisper, and whole-name mention. Show availability and attention suppression as a separate explanation where classification remains a buyer but no alert occurs. Preview/test output must be unmistakably sample data and must not mutate live deduplication, lead state, queue, unread counts, or history.

## Compatibility observations and release verification

Local HUDHush manifest uses Interface 16001. Its minimap launcher is an ordinary Minimap child with a launcher data object; it permits minimap collectors to reparent it, uses left/right click, and persists its angle. Installed Taskboard uses isolated backdrop frames and edit-box widgets. These are implementation references, not dependencies or proof of live Converse behavior.

Keep runtime Lua 5.1-compatible and check the actual Forever client APIs in the adapter. Do not assume that a retail-only settings or chat API exists. No modification of Blizzard, FlareUI, HUD Hush chat visibility, alpha, event registrations, or saved preferences is part of Converse.

Release acceptance requires actual core/event tests plus honest separation of offline mocks and in-game checks. In game: walk through setup; compare popup/panel previews; drag/scale popup; test the misspelled buyer; configure a conversation-only setup; exchange an actual cross-realm whisper if available; cancel a draft then send it; reload to verify archive and draft retention without automatic resending; navigate older history; confirm Clear removes history/drafts but keeps preferences; repeat a buyer ad; enter combat with a service request; verify one post-combat summary; verify multiple normal chat windows do not duplicate cards; verify HUD Hush can hide normal chat while Converse remains usable.
