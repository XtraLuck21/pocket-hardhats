# Status and motion in 1.6.5

**The local provider recognizes eight states and falls back to Unknown, for nine possible displays.** Five count as running. The other three are Needs input, Ended and Error. Offline artwork includes Testing, bringing the number of animations to ten. These counts come from the code. We have yet to verify that every state reliably occurs in live sessions.

## Current behavior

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

## Design options

Keep one pose per state and a stable outfit and helmet color per session. If several joggers compete for attention, try a smaller arm swing, remove speed lines and stagger the steps. This needs no extra text, pose rotation or individual tools. The Chinese label for Building could change from “写代码” to “修改文件” to reflect the narrower evidence of a file change.

Reviewed the [local provider](../Sources/PocketHardhats/Core/LocalProvider.swift), [models and fixtures](../Sources/PocketHardhats/Core/Models.swift), [sprites and icons](../Sources/PocketHardhats/Art/CrewArt.swift), [list](../Sources/PocketHardhats/UI/CrewView.swift) and [menu bar](../Sources/PocketHardhats/App.swift).
