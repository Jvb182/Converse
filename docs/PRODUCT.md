# Converse v0.1 product scope

Converse makes conversations easy to notice, follow, and act on through a clean, customizable interface. Profession matching is an optional way to start a conversation, not the product identity. Use **Converse** alone in visible branding and `/converse` as the entry point.

## Release experience

The default mode works immediately for incoming whispers, exact character-name mentions, and raid warnings. A compact inbox groups session messages by person; selecting a person shows incoming and outgoing messages and the original public request when present. A reply action opens Converse's inline editor with the exact recipient, including realm or stable Battle.net identity. The player explicitly sends each message. No automated messages, price promises, or claim about available cooldowns.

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

## Follow-up: understandable setup and deeper appearance customization

The player's feedback is that the last setup page looks like a form without explaining what it accomplishes. Replace that teaching moment with a short demonstration of the conversation loop. Retain the detailed diagnostic tester in Settings for deliberate experimentation.

### Onboarding acceptance

- Step 4 states the purpose before its controls: see which messages Converse notices and what to do next. It must be understandable without knowing terms such as classification, intent matching, or event type.
- Offer clearly named sample scenarios: a direct whisper, a mention of your character, and an optional service request. A direct whisper works with services off; no walkthrough step requires profession configuration.
- One example action produces an immediate plain-language outcome and a visibly labeled sample card. Explain why it appears or stays quiet. Distinguish a card from a quiet inbox entry and Possible Leads.
- Explain the next real-world action: Reply opens an editable message inside Converse; only the player sends it. The original conversation/request remains available in the inbox.
- Samples must never send chat, create live inbox threads, mark a lead replied, play attention sounds, or change service availability. Do not silently enable optional matching to make a demo succeed.
- Next/Back/Finish/Skip remain reachable and work without running an example. Back/forward must not duplicate sample cards or rerun actions. Completing or skipping removes preview state and does not conceal an existing live conversation.
- The setup state survives reload appropriately; completion stays completed and replay remains available. The detailed editable tester belongs behind a clear Settings link rather than dominating first-run learning.

### Appearance acceptance

Customization should change the actual experience, not merely update saved values. Organize controls into theme, typography, and card layout sections with a persistent or easy-to-open preview. Keep essential controls near the top and advanced options below them.

- Offer useful distinct theme presets and clear text/background/border/accent choices. If custom overrides are supported, selecting a preset has a predictable stated effect on them. Reset appearance restores a consistent default without touching conversations or service definitions.
- Font selection, size, and emphasis/outline controls affect their declared targets. Independent message, heading/sender, and secondary-text sizes let players establish readable hierarchy. Clarify whether a control affects cards, conversations, or the entire interface.
- Changes update the existing visible preview and existing live UI immediately; do not require a new message, category change, or reload to show typography/theme changes. When a control intentionally has narrower scope, say so in its label.
- Preview uses sample text long enough to expose wrapping; it includes sender, metadata, headline, message, and action buttons. A short one-line example is insufficient for validating text settings.
- The combination of narrowest card width, largest allowed text sizes, longest sender-realm text, and multiline message must retain readable separation, no overlapping actions, and reachable Open/Reply/Dismiss. Adapt layout by measured text height or constrain controls to verified supported combinations. Insets, scroll/crop behavior, and full-message access must be explicit.
- Theme text remains legible against backgrounds at supported opacity. Unread, selected, warning, and service states retain distinguishable meaning after theme changes; color is complemented by labels.
- Missing fonts, unknown preset IDs, and invalid saved values fall back safely. Persist all advertised appearance choices and restore them on reload. Switching a preset or resetting cannot overwrite unrelated preferences.
- Tests must verify actual FontString font/color/size application and computed geometry or observed rendered layout, not merely that a button changed a preference. Add regressions for existing-message restyling, independent typography scopes, reset isolation, and boundary-size layout. Offline UI mocks do not establish in-game visual quality; inspect rendered UI in game where available.

## Follow-up: adaptable profession and item matching

`Professions.lua` supplies opt-in templates for Alchemy, Blacksmithing, Enchanting, Engineering, Herbalism, Inscription, Jewelcrafting, Leatherworking, Mining, Skinning, Tailoring, Cooking, Fishing, and First Aid, plus a blank custom entry and the original Arcanite starter. This is a manual catalog, not automatic profession discovery. Adding a template creates an independent editable copy; it never changes the template or another configured service.

Each entry has editable names, aliases, request/action words, reply draft, enabled state, and matching mode. A profession-wide entry treats `LF blacksmith` as a hiring request without requiring a second redundant action word. To watch a specific recipe instead, narrow aliases to that item and turn profession-wide matching off. In service mode, `WTB Lionheart Helm` is Possible because buying a finished item is distinct from hiring a crafter; `LF someone to craft Lionheart Helm` or `WTB Lionheart Helm, my mats` is a clear commission. Profession-material and recipe purchases such as `WTB enchanting mats` or `WTB blacksmithing plans` remain Possible in service mode.

Choose **service** for crafting/hiring requests, **goods** for finished items/materials, or **both** for either. Gathering templates start in goods mode; specific resource aliases such as `thorium ore` prevent a broad `ore` entry from catching unwanted resources. Goods mode intentionally makes `WTB Thorium Ore` a buyer lead. A blank custom alias cannot match anything until configured. Price questions and contradictory buyer/seller language stay Possible in every mode; seller advertisements never create buyer alerts.

Templates default to a neutral editable reply (`Hey! Saw your request. Still looking for help?`) and do not promise price, materials, location, or availability. Manual availability controls interruptions. The matcher ranks confidence before alias specificity across all enabled entries, so an ambiguous earlier template cannot hide a clear later recipe match. The returned result still identifies exactly one service and explains its decision. `tests/professions.lua` exercises the actual catalog and matcher under Lua 5.1, including all fourteen professions, matching modes, safe cloning, saved-ID collision avoidance, editable narrowing, disabled entries, existing Arcanite behavior, and overlapping templates.

## Follow-up: reply inside Converse

The player explicitly authorizes sending a message from Converse through its own reply editor. This replaces the earlier game-composer-only interaction. A real Send action is permitted when the player chooses it; automated replies and test/demo sends remain excluded. Converse should keep the conversation readable while composing, with a clearly identified recipient and understandable sending state.

### Recipient and draft safety

- Every composer shows the exact recipient. Character messages retain realm-qualified identity; Battle.net messages use the stable account identity supplied by the runtime, not a display-name guess. Character and Battle.net routes cannot be interchanged merely because display names match.
- Bind an editor to one conversation identity while it is shown. A new focus card, selected row, incoming whisper, refresh, settings change, or reordering of the inbox cannot silently retarget text the player is typing. Capture the recipient and message together when the user sends.
- Keep unsent drafts per conversation in session state. Switching conversations/settings and returning restores the correct draft. A refresh must not erase text or steal keyboard focus. Reload/login discards drafts with other session history; no private draft text enters SavedVariables, logs, repository, or package.
- In a focus card, make the recipient visible even when another conversation arrives. Either retain the editor's bound conversation until it is dismissed/sent, or keep an explicit separately labeled reply area. Never update the recipient under an active cursor without a deliberate user selection.
- Preview/setup/tester cards contain no active Send action. Their example text cannot fall through to a live selected conversation or friend. Offline tests must replace every chat-send API with a mock and assert exact calls; no test sends to actual friends.

### Send and acknowledgement states

- Only an explicit Send action (or clearly documented keyboard action) sends. Explain Enter versus newline behavior beside the editor if multiline input is supported. Escape dismisses or unfocuses safely without sending; empty/whitespace-only messages cannot send.
- Show sending feedback without pretending the server has accepted delivery. Calling an API successfully is not an outgoing-message event. New/Replied changes only on an observed real outgoing whisper; the normal event path appends the authoritative message to history without duplicates.
- Retain the pending recipient/message snapshot until matching acknowledgement, error, or bounded timeout. An unrelated outgoing message, incoming reply, or differently routed recipient cannot acknowledge it. Prevent rapid double-click/Enter from sending the same pending snapshot twice.
- If the player edits or starts another message while one is pending, acknowledgment must clear only the sent snapshot; it must not erase newer text. Switching away and back preserves the relevant pending indicator and current draft.
- Failure, unsupported route, unavailable API, offline recipient, or timeout produces readable feedback with the intended recipient and keeps unsent text recoverable. Do not silently claim success, automatically retry, or send via a guessed alternate route. A manual retry is explicit and should explain that a timed-out send may still have arrived.
- Prefer user-facing wording such as Sending, Sent, Could not send, or No confirmation yet. Technical details belong in diagnostics, with private message bodies excluded.

### Meaningful regression checks

Exercise actual composer and event-handling functions: thread switching preserves independent drafts; incoming events do not retarget or erase an active draft; settings refresh retains editor identity; a pending send to A cannot be acknowledged by B; same-display-name accounts remain distinct; character realm identities are preserved; API exception and timeout retain text; double sends are blocked; a newer draft survives acknowledgment; actual outgoing events update Replied and append exactly once; preview/tester/setup invoke zero sends. Verify that a completed session reload contains no draft or message history in persisted preferences.

In-game confirmation remains necessary for API support, Battle.net event argument interpretation, acknowledgement/error delivery, keyboard behavior, and focus handling. Offline mock success does not establish those behaviors on the installed client.


The chosen layout pins one reply editor below the inbox conversation. Focus-card Reply explicitly opens that person's inbox conversation and focuses this editor; it does not place an editor on the expiring card. New incoming cards, card expiry, and warning preemption must not select a different inbox person. When the player deliberately switches from A to B, save A's text before binding B and restore each draft when returning. Refreshing the same selected thread updates the transcript without resetting the editor text or cursor.

Inline-reply product review verified the inbox-pinned implementation and independently ran all offline suites successfully. Concrete review feedback led to transcript scroll preservation/conditional bottom-follow, protection of drafted/pending threads from ordinary inbox eviction, and an authoritative synchronous outgoing acknowledgement overriding a later API error result. Draft bindings retain the selected person across incoming events and settings; sample guards prevent dispatch. These observations are code/mock verification, not a claim that real game sends, Battle.net acknowledgement routing, or keyboard handling have been observed in game.
