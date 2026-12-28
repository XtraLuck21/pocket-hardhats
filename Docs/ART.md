# The pixel workers of Pocket Hardhats

![Six current trade loops](Previews/occupations.gif)

## Trades in 1.8.0

A worker keeps a shovel, bricks, mallet, drawing board, magnifying glass or wheelbarrow throughout a working turn. Small pauses and gestures vary by trade. A separate green flag marks confirmed unread results. See [current status behavior](STATUS_MOTION.md) and the [animated popover](Previews/team-dark.gif).

## Animal characters in 1.9.0

The native Swift painter draws a cat, puppy, rabbit, bear, penguin and hamster with natural coats and eight helmet colors. Each can dig, carry bricks, hammer, draw plans, inspect or haul a parcel. All use the same 48-frame cycle as People. Each working pose loops continuously, with offset phases per worker. Signs, coffee breaks, errors and neutral poses replace tools according to the existing session state. Since build 24, the eyes and mouth follow the head without blinking or changing expression during an action. As of build 25, resting animals keep their eyes open while holding a cup. The menu icon stays a hardhat.

The [light](Previews/animals.gif) and [dark](Previews/animals-dark.gif) previews show five of the six species in the same fictional sessions as the People examples. The [Settings preview](Previews/settings-animals.png) shows the crew selector. These previews do not change the installed character selection.

## Original pose library

The gallery below preserves the original activity-specific poses for reference. The current popover uses the assigned trade for working states.

![Ten worker animations and their menu bar icons in light and dark appearances](Previews/art-workers.gif)

The app’s Swift drawing code generates this preview. Light mode appears above dark mode. The preview pairs each worker with its menu bar icon at twice the display size. In the app, the menu bar shows one icon. Its pace depends on whether the popover is open and on motion preferences.

## How the workers move

Each worker starts on a transparent 28 × 28 grid. The popover uses nearest-neighbor sampling to display it at 56 × 56 pt. The brim, face, overalls and gloves shift with the pose. The helmet catches light from the upper left. In dark mode, the outer outlines brighten along transparent edges so the boots and sleeves stay visible.

A stable session seed selects one of eight helmets, four skin tones and three sets of overalls, giving 96 combinations. Sessions can share an outfit. Their names still distinguish them.

| State | Worker animation | Menu bar marker |
| --- | --- | --- |
| Researching | Leans in, digs and tosses dirt | Shovel |
| Building | Holds bricks in both hands and takes alternating steps | Staggered bricks |
| Testing | Moves a magnifying glass from eye level to the work surface | Magnifying glass |
| Needs input | Raises a sign | Exclamation mark |
| Ended | Sits on a crate with eyes closed and steam rising from a cup | Z |
| Error | Shakes head and sweats under a question mark | Cross |
| Unknown | Stands and blinks | Head only |
| Running | Swings arms while jogging, with short speed lines behind | Forward arrow |
| Thinking | Rests chin on hand and looks up at dots lighting up in a blue bubble | Animated dots |
| Writing | Short lines grow inside a green speech bubble | Three lines |

The original gallery includes the jog and speech bubble. In 1.8.0 the worker keeps the assigned trade while working, including during brief Thinking or Writing phases. A question, unread result or terminal state has a separate pose.

The original poses span 12 ticks each. Current trade loops span 48 ticks at six ticks per second while the popover is open. Repeated frames create pauses. Frame zero shows the prop clearly for Pause and Reduce Motion. macOS handles light, dark and selected appearances for a separate 18 × 18 pt monochrome menu bar template. The worker image cache has a suggested limit of 384 entries. Its key contains only the style number, action, tick and appearance.

## Asset record

On December 22, 2026, the Codex Designer subagent wrote the native Swift pixel art code from the user’s brief. The supplied `workers.gif` served as a read-only reference for composition and movement. All artwork is original to this project and ships in source form. It uses no third-party art packs or additional asset licenses. The preview uses system fonts and bundles no font files.

| Asset | Source and purpose | Recorded technical check |
| --- | --- | --- |
| WorkerSprite / CrewArt.workerImage | Sources/PocketHardhats/Art/CrewArt.swift, workers for the popover and app icon | Passed at 28 × 28, up to 24 colors including transparency in the sampled frames |
| CrewArt.menuImage | Same file, separate menu bar template | Passed at 18 × 18, black and transparent |
| CrewArt.hardhat | Same file, shared gold helmet | Passed at 16 × 8, five colors including transparency |
| art-workers.gif | Scripts/ArtPreview.swift, documentation preview | Original render passed at 1400 × 372, 12 frames in a 2000 ms loop |

## Reproducing the README animations

The [English](Previews/team.gif) and [Simplified Chinese](Previews/zh-Hans/team.gif) examples use the same synthetic workers, frame offsets and timers. The Moon Mail main conversation holds the Needs Input sign. Its two subagents, Bolt and Mochi, lay bricks and inspect with a magnifier. Luna is a separate main conversation with a Ready flag. The route planner draws. Names stay fixed for the entire loop. Only the offline fixture in `UI/Preview.swift` controls this cast.

After building from this checkout, run the following from the project root. Use the bundled executable so Settings includes the version and app name. The preview command renders fictional records without starting a live watcher.

```sh
Scripts/build.sh --clean
binary="dist/Pocket Hardhats.app/Contents/MacOS/PocketHardhats"
"$binary" --preview "$PWD/.build/previews/en" --language en
"$binary" --preview "$PWD/.build/previews/zh-Hans" --language zh-Hans
```

Review `team.gif`, `team-dark.gif`, `animals.gif`, `animals-dark.gif`, corresponding stills, the collapsed view and all three Settings images before copying them into `Docs/Previews/` and `Docs/Previews/zh-Hans/`.

## Reproducing the original gallery

Run these commands in the project root to generate the GIF and local inspection PNGs. They require macOS and the Swift toolchain.

```sh
mkdir -p .build/art
swiftc -module-cache-path .build/art/modules Sources/PocketHardhats/Core/Models.swift Sources/PocketHardhats/Art/CrewArt.swift Scripts/ArtPreview.swift -o .build/art/preview
.build/art/preview
```

## Review history

The first pass used `asset_report.py` from the create-game-assets skill to check 168 worker PNGs (one style per action, 12 ticks and both appearances), 84 templates and one header helmet. All 253 passed the size, transparency and palette limits. We used `build_preview_sheet.py` to inspect the frames together.

The first review of the app’s light, dark, attention, working, collapsed and idle renders found that the boots disappeared against the dark background and the generic helmet in the header looked out of place. We lightened the boots and dark-mode outlines, drew a matching pixel helmet and adjusted the Z and cross in the menu bar.

The second pass covered all six renders and the 256 × 256 app icon generated by the lead’s `Scripts/AppIcon.swift`. Boots, sleeves and tools were clear in dark mode. The header and app icon shared a gold helmet. Waiting rows and collapsed reminders remained legible. The visual review passed.

After adding Running, Thinking and Writing, all ten states passed the same checks across 240 worker PNGs, 120 templates and one header helmet. A temporary Swift check ran all ten actions in both appearances across 96 styles. Each combination of action and appearance had 96 distinct first frames. Every style moved, and frame 12 matched frame zero. Frame inspection caught a one-pixel gap between the boots and overalls in two frames each of jogging and carrying bricks. We closed the gaps.

The next pass covered nine renders, including the [light group](Previews/zh-Hans/team.png), [dark group](Previews/zh-Hans/team-dark.png) and [collapsed group](Previews/zh-Hans/team-compact.png). Indentation and a vertical rule made parentage clear, and collapsing the group left no extra space. We flagged an ambiguity in the active count for the lead.

In the final Chinese renders, all three group previews displayed “3 个子代理 · 全组 3 人活跃” in full, making clear that three workers were active across the group. There was space before the status and arrow in both appearances and when collapsed. The expanded list showed the parent and two active subagents alongside one finished subagent, matching the group and header totals. The final review passed.
