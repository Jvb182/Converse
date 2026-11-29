# Converse v0.1 product scope

Converse makes conversations easy to notice, follow, and act on through a clean, customizable interface. Profession matching is an optional way to start a conversation, not the product identity. Use **Converse** alone in visible branding and `/converse` as the entry point.

## Release experience

The default mode works immediately for incoming whispers, exact character-name mentions, and raid warnings. A compact inbox groups session messages by person; selecting a person shows incoming and outgoing messages and the original public request when present. A reply action opens the game's normal editable whisper composer with the exact recipient, including realm. No automated messages, price promises, or claim about available cooldowns.

One focus card surfaces the next important message beside the character. It has a readable category, sender, age, headline, original text, and Reply / Open conversation / Dismiss actions. Hover pauses expiry. Important messages may preempt lower priority cards without losing the interrupted work. Routine public chat stays in its normal frames. Converse owns its frames and never changes normal chat visibility.

## First-run walkthrough

1. Explain the conversation experience and let players choose a sensible Conversations default; optional profession leads must not be required.
2. Preview and drag a sample focus card. Clearly label every sample; preview and tester never create live conversations or send messages.
3. Choose interruptions: whispers, exact mentions, raid warnings, and optional service leads. Explain quiet combat behavior. Defaults should be usable without visiting advanced controls.
4. Optionally enable Arcanite transmute, choose manual availability, and test the provided misspelled request. Finish by opening the inbox and explaining the minimap launcher / optional binding.

Back, skip, finish, and rerun setup must be safe. Saving preferences persists them across reloads. First-run guidance must not reopen every session once completed.

## Settings quality bar

Group settings by player decisions: Conversations, Attention, Appearance, Services, Message tester, and Setup/help. Use explicit labels, tooltips where needed, immediate live preview for appearance, bounded sliders, and a reset-position action. Keep advanced options below the essential controls. All visible controls must affect behavior; avoid decorative or future-feature toggles.

Useful customization includes individual message-type switches; monitored public channel selection; combat behavior; optional sound; focus duration, scale, width, text size, opacity and position; inbox dimensions/scale where implemented; minimap visibility/position; bounded session retention; and editable service aliases and reply drafts. Sensible defaults matter more than sheer option count. A player must be able to add another service without editing Lua.

## Required acceptance

- `/converse`, minimap launcher with explanatory tooltip, and optional game keybinding open the inbox. Settings and setup are easy to reach from it.
- Whispers work with no services configured. Incoming and outgoing lines from the same exact player identity appear in one conversation, preserving the original lead. Cross-realm recipients remain intact.
- Opening/cancelling a draft keeps a New lead New. Only an observed outgoing whisper changes it to Replied. Dismissed and Possible are distinct states.
- One sender repeating the same service request updates one lead; different senders remain separate. Separate legitimate whisper lines are not deduplicated merely because they have similar text.
- Register chat events on one owned event frame, once. Multiple normal chat windows must not multiply delivery. Deduplicate actual event identity when a reliable line ID exists.
- Priority: raid warning, incoming whisper / exact character mention, then strong service lead. Queue preemption and bounded retention must not silently lose current or queued work under normal capacity.
- During combat, raid warnings still appear; service leads go quietly to the inbox; one post-combat summary appears. Manual cooldown/off duty never interrupts with buyer cards.
- Persist preferences and configured services only. Channel and whisper histories, focus queue, sender identities, and draft contents derived from live messages stay session-only. The public repository/package contains no account data, logs, SavedVariables, backups, or secrets.
- Matcher is pure and shared by live processing, unit tests, and tester. Tester has zero history, queue, sound, chat, or saved-setting effects.
- Core matcher handles typo `transumution`, `xmute`, WTB/LF/need an alch/can anyone transmute; seller ads do not alert; finished bars are distinct from a service. Bare names, prices, and contradictory intent are Possible, never strong alerts.
- Normalize punctuation, case, item-link visible text; display the original untouched line. Name mention matching uses complete name boundaries, not substrings. Ignore the player's own ads, including realm-qualified identity.
- Bound conversations, per-person messages, and queued cards. Keep UI scrollable and controls reachable at supported scale.
- Lua 5.1 compatibility and installed-client manifest/API evidence are required. Mocked/offline results must be labeled separately from actual in-game observation.

## Release gate and smoke test

Offline tests must exercise the actual matcher and session/event logic against all scenarios above. Inspect the package TOC, top-level folder, dependencies, branding, and privacy boundaries. Install only verified package files; preserve an existing installation first. The local release is for testing, not CurseForge publication.

In game: enable Converse alone, complete/reopen setup, move/scale preview, change an attention option, test the misspelled Arcanite sample, receive and answer a real cross-realm whisper, inspect the thread, try with two normal chat windows, enter/exit combat with queued service leads, and reload to verify preferences persist while messages disappear. Repeat with HUDHush/FlareUI enabled to verify independent visibility. Until observed, these remain unverified smoke-test steps.

## Deliberate v1 limits

Manual service availability. No automatic cooldown/profession discovery, full public-channel replacement/browser, automatic chat sending, persistent chat archive, or dependency on HUDHush or Taskboard. These limits preserve the conversation loop and keep configuration approachable.

## Implementation review findings (2026-11-28)

Product review exercised actual `Core.lua` through a self-contained Lua 5.1 suite (`tests/product.lua`). The review found and the developer repaired: a first ambiguous or unavailable request suppressing later eligible alerts; active/queued service cards surviving combat entry or disappearing without catch-up; and repeated ads overwriting the original request. Nineteen focused checks cover these transitions, cross-realm conversation separation, outgoing-whisper state, warning preemption, immediate attention-setting application, and paused/combat tester decisions. Runtime now canonicalizes local senders with the local realm and owns one event subscriber.

This is offline verification. Receiving a real whisper, game composer behavior, event argument support, and coexistence with other enabled chat add-ons still require the documented in-game smoke test. Additional review feedback led to immediate application of attention settings to queued cards and context-aware paused/combat tester decisions.
