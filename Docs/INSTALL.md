# Installing and using Pocket Hardhats

[简体中文](INSTALL.zh-CN.md) · [English home](../README.md)

## Install or reopen

For a personal install, open Finder, press ⇧⌘G and enter `~/Applications`. Double-click **Pocket Hardhats.app**. A copy in the project’s `dist` folder or the shared `/Applications` folder can have a different version. Open Settings to check the version in the upper right and use **Show in Finder** to locate the running copy. Quit that copy before replacing it.

The [1.9.0 disk image](https://github.com/XtraLuck21/pocket-hardhats/releases/download/v1.9.0/PocketHardhats-1.9.0.dmg) and source build target macOS 14 or later. The prebuilt app was tested on Apple silicon with macOS 26.6. Intel builds have not been verified.

1. Open `PocketHardhats-1.9.0.dmg`. Drag **Pocket Hardhats** to **Applications** for a shared installation. To install for yourself only, press ⇧⌘G in Finder, enter `~/Applications` and drag the app there. Keep one copy and eject the image.
2. Double-click **Pocket Hardhats.app** or reopen it with Spotlight. A hardhat appears in the menu bar. The popover opens at launch. If the menu bar is crowded, leave full screen or make room for the icon.
3. Click outside the popover to dismiss it. The app keeps monitoring until you click its power button. Launch it manually next time. It does not register a login item or change any system login items you configured separately.

Versions 1.6.5 through 1.9.0 share the same bundle identifier. If upgrading from a version earlier than 1.6.5, check Language and Appearance after reopening. To uninstall, quit and remove the app.

## First launch of a download

To verify the 1.9.0 disk image, run `shasum -a 256 PocketHardhats-1.9.0.dmg` in the download folder. The expected SHA-256 is `8bb43d665689bd9b1ecf1b07185b7729ca47ac47cb81aa04289d93968eb945cf`.

The app in the disk image uses an ad hoc signature. It has no Developer ID signature or Apple notarization. macOS may block opening the disk image or launching the app even after you have copied it successfully. This check is separate from access to Codex data.

For an unverified developer or a warning that Apple cannot check for malicious software, first verify the source and integrity of the download. Only if you trust the file, try opening it, then look in **System Settings → Privacy & Security** for **Open Anyway** for this specific item. Confirm the next prompt if appropriate. This option may be unavailable on a managed Mac. Stop if macOS reports malware, damage or a threat to your computer. Leave system protections enabled. You can also review the source and build locally. See [Apple's guide to opening apps safely](https://support.apple.com/en-us/102445).

## Find a session

The menu shows a single count. Expand the popover to see all three states together, as in the [Moon Mail example](Previews/team.gif).

| Priority | State | What the hardhat shows |
| --- | --- | --- |
| 1 | Needs Input | Exclamation mark and the number of pending replies. Respond in Codex. |
| 2 | Ready | Check mark and the unread count. Open the result in Codex. |
| 3 | Running | The number of running workers, including subagents. Zero is hidden. |

A pending question takes precedence even when another project has unread results. After the last reply the menu shows any remaining unread count. Opening the popover leaves read receipts alone.

Within each priority level, newer questions, unread completions or top-level turn starts come first. Streaming output and new subagents leave running projects in place.

When Codex identifies a project, its sessions share one section across registered folders. Hover over the heading to see the folders represented in the list. If ownership is unclear, the heading comes from the working directory. Click a project name to collapse it. Click the area around the right chevron to expand or collapse a family. The rest of the row opens the conversation. By default, families with active members or unread results retain their finished teammates. Choose **Recent** to include ended, failed and unknown sessions. **Active** restores the filter. Hover over a truncated title to see it in full.

The app only displays local records. Close the popover before screen sharing if names or titles are sensitive. The [animated example](Previews/team.gif) uses fictional sessions and is safe to share.

## Open in Codex

Install the Codex desktop app on this Mac. In Active or Recent, click a worker to open the main conversation. Navigation never starts a turn or submits a reply. Rows with an unresolved parent or invalid thread ID have no shortcut. Hover over a supported row to see the action. Right-click still opens customization.

Only main conversations can raise Needs Input or Ready. Once macOS accepts a main-row request, Pocket Hardhats dismisses that turn’s Ready flag. Clicking a child opens the same conversation without recording an acknowledgement. Changes to Codex’s own read receipts still apply. Subagents show Running or Ended with their role and elapsed time. Unknown indicates insufficient evidence. If the request fails, reminders stay in place. The app cannot confirm that Codex displayed the conversation. New results can raise new flags. Questions still need an answer in Codex.

## Worker options

Open [Settings → Characters](Previews/settings-animals.png) and choose **People** (default) or **Animals**. The whole crew changes immediately. The app remembers your selection and saves the two appearances separately on this Mac. Both styles share a trade, session, timer and reminders.

Right-click a worker to customize it.

- **Animals** · Choose **Change animal** for an orange cat, puppy, rabbit, bear, penguin or hamster. **Helmet color** offers eight colors. A manual color follows the worker across species. **Change animal → Original appearance** restores the default animal and helmet while keeping the trade. [Watch the animal crew](Previews/animals.gif)
- **People** · Use **Change appearance** to pick a helmet color. **Shuffle** changes the trade, helmet, skin tone and uniform together. In Animals mode, it changes the trade, animal and helmet color.
- **Reset** · **Change trade → Automatic** restores only the trade. **Reset worker** restores the trade and the current style’s appearance.

The time at right includes time waiting for your response. The subtitle shows how long the current request has been waiting. Ready requires an unread result confirmed by local Codex data. Open the result in Codex to clear the flag. See [coverage limits](INTEGRATION.md).

## Settings

[English preview](Previews/settings.png) · [Simplified Chinese preview](Previews/zh-Hans/settings-dark.png)

- **Language** defaults to English. The gear opens a separate window. Choose Simplified Chinese there. Local names and titles retain the original spelling. The bundle filename stays the same.
- **Appearance** defaults to System. Light and Dark override the popover and Settings without changing macOS. The menu icon retains the system tint.

From 1.8.2, the Dock icon and menu bar hardhat stay available while the app runs. Clicking the Dock icon brings Settings forward if already open or shows the crew. Closing Settings keeps monitoring active. The app ignores the Show in Dock preference saved by earlier versions.

Pause stops animation while monitoring continues. System Reduce Motion uses static frames.

## Coverage

Local activity support is **PARTIAL**. The app selects the 30 most recently updated unarchived records and looks for other active sessions and related teammates. File events are coalesced for about 350 ms. Fallback polling runs approximately every 3 seconds with the popover open and every 10 seconds with it closed. Workers animate at 6 fps while open. The closed menu updates at most twice per second.

Running needs a recent unfinished turn. Thinking and Writing require evidence of a currently open item. Ended includes interrupted turns. A failed main turn shows Error. A failed subagent turn shows Ended.

An outstanding asynchronous structured question can produce a waiting alert. A later user message in the same turn, an ended turn or a new turn clears it. An unrelated reply can clear it too. Plain text questions, approvals and generic test commands are outside reliable coverage. Unknown triggers no alert. With incompatible history only names may be available. Without an index the app cannot list sessions. See [data source and privacy](INTEGRATION.md).

## Build and verify

Install Xcode and select its command line tools. The tested toolchain was Apple Swift 6.3.3. On a signed-in Mac, run these commands from the project root (the folder containing `Package.swift`, such as `PocketHardhats/`).

```sh
Scripts/build.sh --clean
Scripts/qa.sh
```

The build targets the current machine architecture. Optional disk image packaging uses `Scripts/dmg.sh`. Its first run uses Python 3 and pip to install dmgbuild, ds_store and mac_alias inside `.build-package/dmgtools`. The app has no third-party runtime dependencies.

Normal launch monitors all compatible local projects. To limit the list to a single working directory, quit the existing instance and use the command below. This exact path filter excludes subdirectories and other folders in the same project.

```sh
open "dist/Pocket Hardhats.app" --args --project "$PWD"
```

The following commands report counts for one working directory, report global totals, regenerate synthetic previews and watch for 30 seconds respectively. They do not start Codex sessions or make model requests. You can supply an absolute `CODEX_HOME` to the executable. No events during a quiet watch is normal.

```sh
binary="dist/Pocket Hardhats.app/Contents/MacOS/PocketHardhats"
"$binary" --probe --project "$PWD"
"$binary" --probe-all
"$binary" --preview Docs/Previews
"$binary" --watch --project "$PWD" --seconds 30
```
