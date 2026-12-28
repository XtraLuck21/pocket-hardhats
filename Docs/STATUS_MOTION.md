# Status and motion in 1.8.0

[Light example](Previews/team.gif) · [Dark example](Previews/team-dark.gif) · [Still image](Previews/team.png)

In Moon Mail, one main conversation needs a reply, another main conversation called Luna has an unread result, and three workers are running. The menu says **1 waiting**. Answering that question reveals **1 ready** as long as Luna’s result stays unread. The worker count can change as sessions start or finish.

![Six trades in their eight-second work cycles](Previews/occupations.gif)

A session keeps its assigned trade throughout active work. A worker at a drafting table can be running a build. The label uses evidence from Codex and the menu icon keeps its phase marker. No tool name, recent verb or message is used to select a trade.

| Evidence | Worker | Time |
| --- | --- | --- |
| Running, Thinking, Writing, Researching or Building | Assigned trade | Elapsed time since turn start |
| Needs Input | Amber exclamation sign | Total at right and current wait below the name |
| Ready | Green check flag | Frozen turn duration |
| Ended | Coffee break | Frozen turn duration in Recent |
| Error | Confused expression | Frozen duration if valid |
| Unknown | Neutral pose | Hidden |

The first worker in each family stays at the top. A family with a question precedes one with unread results, followed by active work. The menu shows only the highest-priority count. With one question and one unread result it shows an exclamation mark and “1 waiting”. Once the question clears, it shows a check and “1 ready” if the result remains unread. Reading a result in Codex clears its flag when the local receipt changes. Opening the main row also dismisses its current Ready flag locally. Clicking a child only navigates. A new turn supersedes the old result. The role under a child name comes from Codex metadata.

## Project and session order

The active list ranks projects and session families by their highest-priority member. Within each priority level, the most recent relevant event wins.

| Priority | Event used for ordering |
| --- | --- |
| Needs Input | Question arrival |
| Ready | Completion of the unread turn |
| Running | Start of a top-level turn |
| Inactive in Recent | Turn completion |

Output, tool calls and changes between working phases leave the order alone. Starting a child or grandchild cannot move an already running family ahead of another. Only main conversations can move a family into Needs Input or Ready. Subagents keep their trade and total timer while running. All confirmed terminal states, including interruption or failure, display as Ended for subagents. Unknown remains the fallback for incomplete evidence. A new top-level turn can move the session and its project forward.

Missing timestamps follow known times within a level. Full project paths and thread identifiers break ties, even when project names match. Parents remain above their children, with siblings ordered by priority and stable identifier. The menu uses the same priority and event times as the list.

## Animation and timers

Six work loops use 48 frames at 6 fps. Workers have different starting offsets. Reduce Motion and pause freeze artwork while elapsed time keeps updating in an open popover. A single shared one-second clock stops when the popover closes or all timed live rows collapse. It never queries the provider.

**Settings → Characters** switches between [People](Previews/team.gif) and [Animals](Previews/animals.gif). Both use the same trade and status rules. Animals keep their eyes open during coffee breaks and never blink. Each species can perform every trade. Changing the trade leaves the animal in place.

Right-click a row to change one choice or select **Shuffle**. For people, Shuffle changes the trade, helmet, skin tone and uniform. For animals, it changes the trade, species and helmet color. Each choice differs from the previous one. Automatic restores only the trade. Reset worker restores the trade and the current style’s appearance. Choices are local and keyed by a hash of the worker ID. New workers favor underrepresented trades within their project, with active peers considered first. Previous assignments never rotate to rebalance a crew.

See the [local evidence and limits](INTEGRATION.md) and [regression report](QA_V2.md).

## Historical reference for 1.6.5

**The local provider recognizes eight states and falls back to Unknown, for nine possible displays.** Five count as running. The other three are Needs input, Ended and Error. Offline artwork includes Testing, bringing the number of animations to ten. These counts come from the code. We have yet to verify that every state reliably occurs in live sessions.

### Earlier mapping

| Label | Evidence in local mode | Worker | Menu bar marker |
| --- | --- | --- | --- |
| Running | An open turn with activity in the past 10 minutes, with no more specific phase available | Jogs empty-handed | Right arrow |
| Thinking | The latest item is unfinished `reasoning` that started within 15 seconds | Rests chin on hand and looks up | Three dots |
| Writing | The latest item is an unfinished `agentMessage` that started within 15 seconds | Lines grow in a speech bubble | Three lines |
| Researching | The latest item is an unfinished `webSearch` that started within 10 minutes | Digs | Shovel |
| Building | The latest item is an unfinished `fileChange` that started within 10 minutes. This establishes only that a file is changing. | Carries bricks | Bricks |
| Needs input | An open turn has a structured asynchronous question after the last user message, with evidence in the past 24 hours | Raises a sign | Exclamation mark |
| Ended | A `completed` or `interrupted` turn with a valid end time | Sits with coffee | Z |
| Error | A `failed` turn with a valid end time | Shakes head and sweats | Cross |
| Unknown | Missing, stale or inconsistent evidence | Stands and blinks | Head only |
| Testing | Offline artwork only. The provider cannot reliably distinguish tests from other commands. | Holds a magnifying glass | Magnifying glass |

Structured questions take priority. Coverage excludes approvals and free-text questions. For up to 15 seconds after reasoning or writing ends, the subtitle can say “Just thought” or “Just wrote” while the worker has already returned to Running. A newer tool item replaces that subtitle. The [local observation](INTEGRATION.md) explains why these phases can be hard to see. Role, recent activity and data source health have no separate animations.
