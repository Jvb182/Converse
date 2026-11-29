# Converse

A clean, customizable conversation inbox and focused chat alerts for **World of Warcraft: Forever**. Follow the person you are talking to without reading every line in Trade or keeping your eyes on a corner of the screen.

Converse works on its own. It owns its windows and leaves Blizzard, FlareUI, and HUD Hush chat visibility settings alone. Ordinary chat stays in the normal chat frames.

## Start here

1. Install the release ZIP so `Interface/AddOns/Converse/Converse.toc` exists. Enable Converse at character selection.
2. First-run setup opens after entering the world, outside combat. Type `/converse` or click the minimap launcher to resume if you close it. Choose interruptions, try a theme and font, position a sample card, optionally add offers, then try a sample conversation.
3. Open the conversation inbox from `/converse` or the minimap launcher. Right-click the launcher for settings. An optional inbox binding is available in the game's keybinding settings.

Whispers and character-name mentions work without offering a service. Setup can be skipped and replayed using the **Setup** button at the top of the inbox or Settings. Unfinished setup remembers your step across reloads; explicit Skip or Finish stops automatic prompts. No keybinding is taken automatically.

Settings replaces the inbox while you configure Converse. Use the **Inbox** button to return to your selected conversation; setup also opens as its own main view.

## Conversations and attention

The inbox groups saved messages by player, including realm when supplied. Both character and Battle.net whispers are captured. Battle.net conversations retain full display names and verified BattleTags separately from their current native account IDs. Incoming/outgoing whispers and original public requests stay together. **Unread** is independent of **Needs reply**, Replied, and Draft state: hiding an alert never marks messages read or closes the chat. A new incoming message makes a replied conversation need a reply again.

**New chat** starts a conversation before anyone whispers you. Enter an exact character name or name-realm, or select a verified current Battle.net friend. Opening a chat never sends anything. Existing drafts are preserved; conflicting name spellings and uncertain account identities are rejected rather than routed to a different person.

Search beside the conversation list finds **All text**, **People**, or **Messages**, including original requests. Turn **Archived: on** to include archived conversations. Select a result or press Enter in search to open it and focus the composer. Message matches open at the matching history page; **Next matching message** moves through additional matches.

Each chat remembers its page and scroll position, including across reloads. Incoming messages do not pull you away from older history. **Jump to latest** shows unread activity below and catches you up when ready. Only a visible conversation at its latest messages becomes read; hiding the game UI or opening New chat does not silently clear unseen messages. Explicit chat selection focuses your composer; incoming messages never steal keyboard focus.

Public mentions and warnings retain their Guild, Trade, Party, Raid, or other source context in saved history and notification labels. The composer explicitly says **Reply privately to** so a whisper is never confused with a public-channel reply. Older messages without saved source information are labeled honestly.

One Focus card shows the important message, its sender and category, and actions to whisper, open the conversation, or dismiss. Hover pauses expiry. Raid warnings take priority; interrupted work remains queued. Profession requests received during combat enter the inbox quietly, followed by one summary after combat.

**Reply stays inside Converse.** Select a conversation or click Reply on its card, then type in the editor below the messages. The recipient is shown above the editor. Press **Send** or **Enter** to send; Shift+Enter adds a draft line break. You can turn Enter-to-send off in Conversations (Send or Ctrl+Enter still works). Line breaks are sent as spaces in one whisper.

Drafts are kept separately per conversation across reloads and logins. Switching people, opening settings, or receiving another alert never changes the recipient of your current draft. Both character and Battle.net replies use their verified native target, without opening the normal WoW chat box. Saved BattleTag conversations resolve the contact's current friend-list route before sending; uncertain old routes stay readable without guessing a recipient.

**You decide when to send.** Opening a draft does not mark a request Replied. The real outgoing event updates the thread and clears only the acknowledged draft; text typed afterward is kept. While waiting, duplicate sends are blocked. API errors, offline Battle.net contacts, and a ten-second confirmation timeout show a reason and keep the draft for manual retry. There are no automatic advertisements, retries, or sample messages sent to players.

## Any profession, recipe, or custom offer

In Services, use **Add a profession, recipe, or custom offer**. Templates cover Alchemy, Blacksmithing, Enchanting, Engineering, Herbalism, Inscription, Jewelcrafting, Leatherworking, Mining, Skinning, Tailoring, Cooking, Fishing, and First Aid. A custom template covers other offers; Arcanite remains one optional recipe example. Templates are starting points, not automatic profession or recipe discovery.

Select your offer and edit its name, matching names, service words, and reply draft. Add multiple offers for different recipes, enchants, cooldowns, or items without editing Lua. Choose whether each offer finds **people hiring your service**, **buyers for finished goods**, or **both**. Profession-wide offers can recognize `LF blacksmith` without requiring the word `craft`; specific recipes can require service intent so an item buyer is not mistaken for someone hiring a crafter. Gathering templates start in goods mode; add the names of the resources you sell.

Turn on matching when ready. Available shows clear requests as cards; On cooldown and Off duty keep matches quiet. All drafts remain editable and never send themselves.

The matcher recognizes buyer intent, preserves visible item-link names, and keeps sellers, price checks, and contradictory intent quiet. For the optional Arcanite service example, shorthand and typo matching work like this:

| Message | Result when available |
| --- | --- |
| `WTB Arcanite transumution, my mats + tip` | Strong buyer lead |
| `LF alch for arcanite xmute` | Strong buyer lead |
| `WTS Arcanite xmute, my CD is up` | No buyer alert |
| `WTB Arcanite Bars x10` | No transmute-service alert |
| `How much is an Arcanite transmute?` | Possible lead, no interruption |

Availability is manual in this release. Setup ends with friendly, one-click whisper/mention examples and an optional offer example. The technical message tester is tucked under **Test & Help > Advanced: test a specific message**. Both use the actual classifier without sending chat or creating live conversations.

## Make it yours

Appearance includes **25 themes**, four game fonts shown in their own typefaces, and independent sizes for interface controls, messages, card text, titles, and secondary text. Theme choices include the original five plus Obsidian, Slate, Graphite, Espresso, Bronze, Ember, Crimson, Rosewood, Plum, Amethyst, Deep sea, Ocean, Pine, Emerald, Ivory, Linen, Sandstone, Rose quartz, Lavender, and Ice. The theme menu scrolls and starts at your selected theme. Tune outlines, shadows, line spacing, comfortable/compact density, borders, window/card opacity, and separate inbox/settings/card scales. Choosing a custom background, text, border, or accent color activates custom colors automatically; the native picker updates the live previews, and Cancel restores the entire previous look and mode. Larger card text reflows its frame and actions.

Drag the **chat window header** to move it. Drag the **// grip at the bottom right** to resize it; the transcript and reply box reflow with the window. Position and size are remembered after reload. **Settings → Conversations → Reset chat window position and size** restores the default layout. Click anywhere inside the reply input, including its padding, to focus it.

Choose **Glass**, **Minimal**, or **Spotlight** for the notification popup, independently of its color theme. The full panel offers **Messenger** with incoming/outgoing message bubbles or **Clean rows** for a quieter transcript. People rows include an initial tile, message preview, saved draft indicator, age, and unread count. Header actions are flat; primary reply actions use the selected accent. Panels fit their scale to the available screen.

**Layouts** also offers independent shapes. Notifications can be Square, Soft corners, Rounded, or Capsule. Chat can use Square, Soft corners, Rounded, or **Pill bubbles** with curved message ends and inset text. The modern preset starts with rounded notifications and pill bubbles; the warm gold preset uses softer corners. These use original antialiased texture masks, not square fills hidden behind a decorative border.

Under **Transparency**, tune whole-chat and whole-notification opacity, or adjust window backgrounds, message bubbles, and reply-box backgrounds independently. Lower opacity means more transparency. Background controls keep text solid; whole-window controls fade text too and stop at 20% opacity. Notification opacity also respects hover/fading behavior.

Under **Focus card**, pick Small, Medium, or Large notification presets, or tune width and scale. Open a floating popup preview and drag its **// corner** to resize it proportionally; height follows the content. The floating sample stays open while you edit Appearance. The embedded preview is fitted to its stage; use the floating preview to assess actual screen size and transparency against the game world.

For a complete starting look, choose **Appearance → Apply modern default look**, then **Preview my chat panel** or **Preview my notification popup**. Both previews use invented sample conversations; they never send messages or change saved history. Use **My chats** to leave the full-panel preview.

**Settings → Appearance** is a live style studio: notification and chat samples stay beside the controls and update immediately. Pick exact options from menus, drag size/opacity sliders, and collapse groups you are finished with. The **warm gold look** gives you a warmer, game-inspired starting point. Native color-picker changes preview live, including Cancel. **Preview my chat panel** also opens the full-size sample alongside settings; drag the windows apart to tune the full layout. The embedded notification is fitted to its stage; its caption shows the actual game scale. Use the floating popup to check screen placement and actual size.

Attention, services, visible page sizes, minimap visibility, card position, timing, and drafts remain configurable. Preview safely before using live chat. Appearance reset preserves offers, attention rules, conversations, and card position. Preferences save automatically.

**Attention → Repeat request quiet time** controls how long repeat ads from the same person for the same offer stay quiet (three minutes by default). A later request becomes New and can notify again, even after a reply or reload. This window never deletes saved history.

## Saved history

Captured conversations, original requests, status, and unsent drafts are saved **locally per character until you delete the chat or clear history**, with no automatic expiry or message-count pruning. Search people and use the older/newer page controls to browse the archive. Conversations per page and Messages per page only limit what is drawn; they do not delete older history.

Select a chat and click **Archive** to move it out of the main inbox while keeping its messages and draft. Open the inbox filter and choose **Archived** to find it; **Restore** brings it back. A new incoming message also brings an archived chat back automatically. Archive does not change its reply status.

Click **Delete**, then **Delete chat and draft**, to permanently remove just that conversation, original requests, and unsent draft. **Cancel delete** keeps everything. Other chats and preferences are preserved. New messages can start a fresh chat afterward. Deleting history cannot recall a reply already sent to the game.

Use **Settings → Conversations → Clear history** to remove the saved archive, live conversations, and drafts for this character. Confirm **Delete conversations and drafts**, or Cancel. Settings, offers, and appearance are kept. Cleared history stays empty after reload; new messages can begin new conversations normally.

WoW writes the per-character `ConverseHistoryDB` SavedVariable on normal logout/reload. Preferences and configured services remain in the separate `ConverseDB`. Pending send timers and alert queues are not restored, and saved drafts never send themselves. Older chat from before this feature was installed is not imported. Development fixtures contain invented messages, never captured account chat.

If a message is missing, `/converse diagnostics` reports event subscriptions, received-event counts, capture state, the game's last whisper transport, and error status locally. It does not print sender names or message contents and requires no custom-script permission. Normal-chat scrollback is not imported into Converse.

## Development

Requires Python 3.11+ and the pinned development dependency:

```powershell
python -m pip install -r requirements-dev.txt
python scripts/test.py
python scripts/package.py
```

The tests execute the shipped Lua with **Lua 5.1** through `lupa.lua51`. They exercise the real matcher/session engine and a mocked WoW UI/runtime. CI runs the same checks. Package generation verifies all TOC dependencies, one top-level `Converse` folder, and every shipped byte. ZIPs are written to `releases/` and excluded from Git.

For the installed local client:

```powershell
.\install.ps1
```

The installer runs tests, builds the ZIP, backs up an existing Converse installation under `backups/`, copies the verified package files, and checks their hashes. Quit/reload the client as appropriate after installing. It does not edit account SavedVariables or other add-ons.

## Compatibility and verification

The installed Forever HUDHush and Taskboard manifests both declare interface **16001**. Their UI/minimap patterns and installed chat code inform compatibility; they are not dependencies. Converse uses capability checks for whisper-composer API variants.

Offline tests and UI mocks cannot prove live server delivery, protected API behavior, sound, or visual fit. No in-game result is claimed until observed. See [verification](docs/VERIFICATION.md) for the release's exact checks and outstanding in-game smoke test, [design](docs/DESIGN.md) for the UI decisions, and [product scope](docs/PRODUCT.md) for acceptance criteria.

This is a local testing release. Automatic profession/cooldown detection, a full public-channel replacement, and CurseForge publication are outside this release.
