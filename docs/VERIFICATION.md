# Converse 0.9.0 verification

## Client evidence

The installed Forever client at `C:\Program Files (x86)\World of Warcraft\_forever_` has `Wow.exe` product/file version **1.60.1.71139**, and HUDHush and Taskboard manifests declaring Interface 16001. Converse targets that same manifest version and Lua 5.1.

Installed FlareUI `Dialog.lua` uses `ChatFrameUtil.OpenChat`; the adapter also checks legacy whisper-composer entry points rather than assuming a retail-only API. Installed HUDHush provides the minimap/UI ownership pattern. These observations establish local compatibility references, not proof that Converse has run in game.

## Reproducible offline checks

From the repository root:

```powershell
python -m pip install -r requirements-dev.txt
python scripts/test.py
python scripts/package.py
```

The test runner uses independent Lua 5.1 runtimes for core/session tests and mocked UI/runtime tests. The packager verifies all manifest files, exact ZIP membership, CRC integrity, and byte-for-byte equality with the source. The installer repeats tests and package verification, backs up an existing installation, and verifies copied file hashes.

Release result: **1,662 checks passed under Lua 5.1**: 55 matcher/event-engine checks, 442 mocked UI/runtime checks (including registration checks across simulated reloads), 28 independent product regressions, 94 profession-template/matching checks, 777 appearance checks, 26 whisper-transport checks, 111 direct-composer checks, 94 persistent-history checks, and 35 natural-conversation checks. Manifest dependencies, implicit-loader keybinding XML, native RGBA shape masks, and packaged texture dependencies also passed. Mocked WoW frames do not establish real rendering, real event delivery, or server behavior.

## 0.9.0 natural conversation behavior and independent reviews

The six usability findings are addressed together. Popup dismissal no longer changes unread or reply workflow. Effective visibility, latest-page state, rendered message count, and scroll position govern read marking. A true Unread filter and content-based Draft filter coexist with Needs reply/Replied workflow. New incoming activity resets Replied to Needs reply. Hidden UI and the New chat dialog cannot silently mark unseen messages read, and sending does not pretend older content was read.

New chat accepts exact character recipients and verified native Battle.net friends. Friend selections are checked again by BattleTag before creation; explicit sends retain the existing fresh-route checks. Conflicting canonical character identities cannot silently select another saved recipient. Creation/restoration preserves drafts and never invokes a send API.

Search covers people, message bodies, and original/latest requests, with explicit archived scope. Selecting a match or pressing Enter opens the actual message page or request anchor; next-match navigation handles additional results. Explicit search jumps take precedence over saved reading positions. Ordinary switching restores per-chat page/scroll state, and a fixed Jump to latest control signals unread activity below. Position snapshots persist with incremental writes rather than recopying the whole archive on every scroll.

Messages and requests retain public source context in the archive. Every notification layout, including Minimal, exposes the source in visible metadata; Spotlight adapts to wrapped metadata. Bubbles label source and the composer says Reply privately to. Old records without source context do not invent it. Explicit chat/result selection focuses the editor; passive incoming updates preserve the user's focus and draft target.

A fresh code-review agent found and verified fixes for modal stale/sample content, hidden-ancestor visibility, maximum-font controls, draft filtering, recipient collisions, request-only result anchoring, and Minimal source visibility. The same original usability reviewer then independently reassessed all six findings and found one cross-chat search precedence regression; it was fixed and the exact repro independently verified. Both reviews reported no remaining concrete blocker within these changes. Reviews and tests were read-only/mocked; a live WoW visual/input smoke test remains necessary.

## 0.8.0 archive and delete individual chats

A selected chat now has Dismiss, Archive/Restore, and Delete toolbar actions. Archive uses a separate persisted flag, retains messages, requests, reply status and draft, clears unread attention, and removes that chat's queued/deferred notifications. Main inbox filters exclude archived chats; the filter menu exposes Archived directly. New incoming activity restores the chat automatically, while outgoing echoes and repeat advertisements do not.

Delete has an inline confirmation with the recipient and consequences, a separate Cancel action, and a pending-send explanation when relevant. Confirmation removes only that chat's live/saved data and order entries, queue/deferred attention, draft, pending state, selected composer binding, and per-chat message paging. Stale editor writes and delayed confirmations cannot recreate the deleted record. A new incoming message starts with fresh history. Unknown future archive formats remain protected from these individual mutations, and samples cannot archive or delete real chats.

Regression coverage includes archive persistence, restore, new incoming reactivation, outgoing-echo behavior, selective deletion, preserved neighboring chat, canceled deletion, delayed confirmations, stale writes, draft/editor cleanup, direct Archived navigation, and preview guards. Native visual/hit testing of the new toolbar still requires an in-game check after reload.

## 0.7.0 independent review and presentation controls

A fresh read-only agent found two reproducible resizing bugs despite the existing suite passing: shrinking the transcript lost bottom-following, and long route errors overflowed a narrow composer. Both are corrected with targeted regression checks. Latest-message views now follow the new bottom, explicit older pages remain in place, and composer height grows around measured status text. The reviewer independently verified the fixes and found no further concrete focus or preview-isolation issue.

Separate whole-chat/whole-notification alpha and message/composer background opacity controls now join the existing background sliders. Background sliders reach fully transparent; whole-window alpha stops at 20%. Notification alpha is honored by rendering, hover, and timed fading. Shadow strength follows background opacity. Embedded chat and notification samples reflect these controls, while the floating popup allows judging transparency against the world.

Notifications have Square, Soft corners, Rounded, and Capsule shapes. Chat supports Square, Soft corners, Rounded, and Pill bubbles. Original RGBA masks provide non-overlapping nine-slice fills and a separate antialiased border ring atlas; transparent backgrounds have no opaque rectangular underlay. The masks rebuild with `python scripts/build-shapes.py` and ship as explicit package dependencies. Curved styles inset content and reflow action rows; shape switching hides old textures.

Floating notifications have a proportional corner resize grip, scale clamping, and Small/Medium/Large presets. Samples do not expire while Appearance is open or while resizing. Tests exercise shape/style combinations, pill text padding, opacity paths, resize clamping, live preset updates, preview isolation, and native-mask/package structure. Native shape rendering and mouse hit testing still require an in-game check after reload.

## 0.6.0 themes, color picking, and window interaction

Twenty additional palettes bring the catalog to 25 themes, with contrast and persistence validation for every palette. The bounded theme menu scrolls with a wheel or scrollbar and reveals the selected item on open. Font choices use their own typefaces, including after a theme repaint and when the same menu widgets are reused for other settings.

The owner's screenshot exposed a custom color picker opening while theme colors remained active. Opening a color picker now activates overrides based on the current visible palette. Modern and legacy callbacks update the effective palette immediately; Cancel restores all previous custom colors and the original theme/custom mode. No separate Customize step is required.

The chat window has a dedicated header drag surface and bottom-right resize grip. Native size limits are 760×560 to 1400×1000; available-screen scaling still applies. Transcript, people viewport, header actions, and composer geometry reflow on size changes. Size and center-relative position persist in preferences and restore through the real addon-load lifecycle. A settings action resets window geometry without changing drafts. Both the reply background and scroll viewport forward clicks to the bound editor; samples remain read-only. Tests cover geometry updates, native sizing/drag callbacks, persistence, reset, complete input-area focus, and absence of sends or draft edits during window manipulation.

In-game follow-up: browse all 25 themes, inspect the four font samples, pick a custom color directly from theme mode and confirm/cancel, drag the chat header, resize using //, reload to verify geometry, and click blank/padded parts of the reply input. Native hit testing and font rasterization still require this live check.

## 0.5.0 live appearance studio

Settings uses a responsive three-column layout with navigation, grouped controls, and a persistent preview rail. Appearance groups collapse independently. Explicit option menus replace cycling choices, and numeric controls include drag sliders with step buttons. A warm gold preset provides a game-inspired palette alongside the modern slate look.

The embedded notification shares construction and rendering with live notifications; chat samples share the real transcript renderer. Neither sample borrows live selection, history, queues, drafts, timers, or send actions. Notification samples fit within a bounded stage; the caption reports the actual game width and scale. The compact transcript scrolls for larger fonts. Full-size chat samples can also stay open alongside settings and follow appearance changes.

Mocked regression checks exercise direct menu selection, immediate slider updates before reflow, color picker update/cancel, warm gold preset application, independent group collapse, retained settings scroll, large-text/maximum-width preview bounds, sample isolation, and full-size preview updates. The new layout still requires an in-game rendering check; offline widget geometry does not establish font rasterization or real client layering.

## 0.4.1 review corrections

Repeat-request suppression expires after a configurable quiet window, independently of permanent archive retention. Regressions cover a replied buyer returning after reload within the window, at its boundary, and a week later; repeated ads cannot extend the window indefinitely. Legacy archives without the new timestamps can notify again too.

Ignored and duplicate chat events no longer rebuild the inbox. Accepted updates preserve the people-list scroll position within the same search/filter/page. Tests exercise these paths with a populated, scrolled list. The reload checklist below now requires retained messages, unread state, and drafts.

The additional screenshot exposed an overstrict character-recipient check: internal spaces in a client-provided sender are now passed unchanged to the native whisper API. Regression coverage verifies exact dispatch, retained draft, and outgoing acknowledgement. No display-name lookup or guessed Battle.net route is introduced. Real server acceptance still needs an explicit in-game send by the user.

## 0.4.0 permanent local history and redesigned presentation

Conversations and drafts now persist per character until confirmed Clear History. No age or count limit deletes archived data; visible page sizes bound UI rendering. The archive uses independent allowlisted snapshots, durable wall-clock timestamps, an incremental draft-write path, no saved queue/timer state, and no automatic resend after reload. Unknown future archive formats are kept read-only. Clear wipes live/saved history and drafts while preserving preferences/offers, and guards against stale UI writes or delayed cleared send confirmations.

Battle.net native IDs are treated as current routes rather than durable identities. BattleTags key durable accounts; contacts without one use isolated session identities. Every restored route starts unverified. Explicit replies resolve the current native friend-list ID by exact BattleTag, or wait for fresh verified contact information. Reused IDs and identical display names cannot redirect a saved draft. Disconnect/reconnect invalidates old route confirmations.

The native UI now includes Glass, Minimal, and Spotlight notification layouts; Messenger bubbles and Clean rows panel layouts; richer people rows; semantic layered surfaces; flat header actions; contrast-aware primary actions; and a pinned editor. Isolated full-panel and popup previews never mutate history or send. Tests cover minimum-width popup actions, large-font row geometry, Spotlight sender reflow, avatar icon layering, preview exit and isolation, theme contrast, real widget callbacks, responsive scales, complete history across simulated reload, bounded paging without pruning, confirmation/cancel/clear/reload behavior, and retained drafts.

Visual review caught and corrected overlapping badges, long sender names, metadata baselines, and service-icon frame ordering. This version still needs an in-game visual/persistence smoke test: reload when ready, use Appearance → Apply modern default look, preview each popup/panel layout, receive and manually reply to a real message, leave an unsent draft, reload/relog, verify all history/drafts, then test confirmed Clear History. No real chat or saved player archive is included in tests or the repository.

## 0.3.0 replies inside Converse

The owner requested the full conversation in Converse. A pinned inbox editor now binds drafts to the selected thread, shows its recipient, and dispatches only after explicit Send/Enter input. Focus-card Reply opens that editor; normal chat composers are never opened. Enter-to-send is configurable; Shift+Enter inserts a draft line break. Drafts remain session-only.

Tests cover exact character-realm/Battle.net-ID routing through modern and legacy APIs; literal slash text; invalid recipients/lengths; explicit dispatch only; pending duplicate protection; synchronous outgoing acknowledgement; newer text preserved after acknowledgement; API/offline/timeout failures; paused-state and sample guards; settings/thread/incoming draft safety; transcript scrolling; and protection of drafts when inbox retention shrinks or fills. No automated test sends real chat.

Live smoke test: reload when ready, receive a real whisper, click Reply on its card, type and edit in Converse, switch threads and back, then manually press Send. Verify one outgoing line joins that thread, the acknowledged draft clears, and no normal chat box opens. Repeat for character and Battle.net transport, Enter/Shift+Enter, and an offline contact. Sending has offline coverage; this version's live outgoing behavior has not been independently observed.

## 0.2.1 Battle.net whisper correction

The owner reported cyan full-name whispers in normal chat while Converse stayed empty. Runtime only subscribed to character whisper events. The fix subscribes to Battle.net incoming/outgoing events as well, keeps account identity separate from character identity, and passes transport metadata through threads and Focus cards. The native Battle.net composer receives the complete display-name target; no slash command splits a first/last name. Only actual outgoing events change New to Replied.

Offline checks cover raw event-frame delivery (including account ID at argument 13), composer draft/cancel semantics, repeated delivery, display-name changes, same-name different accounts, character/account separation, and diagnostics privacy. Event errors are counted and surfaced locally rather than failing silently. `/converse diagnostics` reports counts and transport types without printing sender names or message bodies. Native chat scrollback is not imported.

The native composer behavior follows the capability-checked client API pattern in [Blizzard chat source](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua). A fresh real Battle.net whisper and reply remain the live smoke test; no external chat is sent by the test harness.

Live observation after installing and reloading 0.2.1: new real incoming whispers appeared in normal chat and as a Converse Focus card with the sender's full display name. Message contents and sender identity are intentionally omitted here. Automation sent no chat; interaction stopped when the owner began typing a reply. Native composer targeting and outgoing-Replied behavior have offline coverage but were not independently exercised in that live check.

## 0.2.0 guided setup, appearance, and professions

The owner found the raw tester form in setup confusing and requested broader customization and support for all professions. Setup now uses friendly scenario buttons, plain outcomes, a labeled sample card, and a direct Open my inbox finish action. Raw sender/channel/event fields live in the optional advanced tester. Samples leave real history, queue, status, and sound untouched.

Appearance now covers five palettes, four stock font paths with fallback, independent typography roles, native-picker custom colors, outlines/shadows/spacing/density, independent scales, opacity, and borders. UI tests verify real widget styling and control callbacks, card reflow for large fonts, and non-overlapping minimum-width actions. Appearance tests cover palette contrast, persistence, clamping, color-picker preview/cancel, and scoped reset. Real font rendering and native picker presentation remain unobserved.

The shared matcher now uses the profession module. Sixteen templates cover fourteen professions plus custom offers and the optional Arcanite recipe. Each offer has editable names/action words, broad profession matching, and service/goods/both modes. Pure tests exercise every profession, named recipes, finished goods, seller/price/contradiction handling, specific-versus-broad matches, safe cloning, and existing Arcanite regressions. No automatic profession or recipe discovery is claimed.

In game, replay Setup, try a sample whisper, choose a Light theme and larger font, check the card and inbox, add a Blacksmithing or Enchanting offer, and test its matching mode. Verify your preferred colors and font at normal UI scale. All other live event/composer/coexistence checks below still apply.

## 0.1.2 first-run correction

The owner reported missing automatic setup and finding its replay action buried in Settings. First-run scheduling now waits for entering the world instead of opening during add-on loading. Opening the inbox through its command, minimap, or keybinding resumes unfinished setup, and the current step is saved across reloads. Explicit Skip and Finish still stop automatic prompting. Both inbox and settings headers now expose a Setup button directly.

Mocked regressions cover the startup lifecycle, first-open routing, minimap resumption, both visible Setup buttons, combat deferral, saved-step resumption across reloads, and respect for an explicit skip. The revised startup experience still requires an in-game check.

## 0.1.1 navigation correction

The owner's in-game 0.1.0 screenshot showed inbox labels and controls drawing over Settings. Both sibling windows remained visible in the same frame stratum. Main-view navigation now hides the previous inbox, settings, or setup view before showing the next. Settings has an Inbox return button; the selected conversation and filter survive that round trip. Hiding settings still commits focused edits.

Six new mocked regressions exercise the actual Settings and Inbox buttons, setup switching, slash-command navigation, and minimap navigation. A fresh in-game check of 0.1.1 is still required to confirm the visual correction.

## In-game smoke test (requires a player session)

1. Enable Converse and type `/converse`. Complete setup, reopen it from help, and verify Skip prevents it reopening after reload.
2. Keep services off. Receive a whisper, open its conversation, reply, and verify both directions appear in the same thread. Check a realm-qualified recipient if available. Cancel one draft before actually sending: only sending should change New to Replied.
3. Move/scale the sample Focus card. Try text size, width, background, duration, theme, lock, and reset position; verify all controls fit and the card remains on-screen. Hover the card and its buttons to check paused fading.
   Open Appearance and verify both embedded samples are already visible. Select layouts directly, drag typography/opacity sliders, try both presets, and change/cancel a custom color. Samples should redraw immediately while the controls remain open. Open the full-size chat sample alongside settings, drag the windows apart, and verify changes there too. Confirm real conversations and drafts remain unchanged.
4. Enable Arcanite transmute, set Available, and test `WTB Arcanite transumution, my mats + tip`. Confirm the explanation and no live inbox entry. Test seller, bars, and price examples. Set cooldown/off duty and confirm the tester explains quiet handling.
5. Observe a real public buyer message. Repeat it from one sender, then use another sender; confirm one updated request versus separate conversations. Whisper the buyer and verify the original request remains accessible.
6. During combat, receive a service request, then leave combat. Confirm quiet inbox delivery and one summary. Trigger a raid warning while another card is active; confirm interrupted work remains available.
7. Open multiple normal chat windows. Confirm a single event yields one Converse entry/card. Confirm an exact character-name mention alerts and a longer name containing it does not.
8. Check channel/type filters, sound, minimap visibility, and the optional game keybinding. Confirm ordinary chat still works normally.
9. Repeat with HUD Hush and FlareUI enabled. Normal chat may fade; Converse must remain usable and must not change their settings.
10. Reload and relog. Verify preferences, configured services, conversations, messages, statuses, unread counts, and unsent drafts remain. Old notification queues and pending-send timers must not replay or resend. Confirm Clear history, reload again, and verify the archive stays empty while preferences and offers remain.

## Current observation boundary

The owner's screenshot establishes the 0.1.0 window overlap. The 0.1.1 correction has offline regression coverage; its live appearance has not been observed. Other client compatibility references come from installed files, and behavioral verification uses the actual shipped Lua with mocked WoW APIs. The checklist above remains for the owner's local testing session.
