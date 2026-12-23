# Telling four busy workers apart

**Archived study from 1.6.0.** The team set these ideas aside. Version 1.6.1 kept [one animation per state](STATUS_MOTION.md). All comparisons below use fictional sessions and run offline. They leave the installed app unchanged.

## The proposal

Give each worker a fixed prop while the session is in the general Running state. Use the label to read its status. For example, Pip would always lift a wooden mallet and Blue would hold an empty wheelbarrow. The same session would keep its pose across restarts, title changes, language switches and sorting. All four workers have the same status, permissions and priority in the example.

![Two proposals for fixed poses](Previews/tool-study.gif)

| Option | Strength | Risk of confusion |
| --- | --- | --- |
| A. Carry bricks, dig, jog or read plans | Distinct silhouettes and a familiar construction site | The app already uses digging for research and bricks for building. People may infer a specific task. |
| B. Hold a tape measure, mallet, empty wheelbarrow or blueprint | Recognizable even with motion paused | A blueprint could suggest planning. A flask or toolbox might give a more neutral signal. |

The [current animation and option A](Previews/fixed-study.gif) use the same workers as the comparison above. We counted pixels that changed color between adjacent frames inside the worker areas, including the last frame back to the first. The current example yielded 294,144 changes, A yielded 38,208 and B yielded 19,232. Each loop lasts eight seconds across 48 frames. In B, at most one worker moves between frames. These counts measure visual change. They cannot tell us how distracting the animation feels.

An earlier [rotating pose study](Previews/running-study.gif) gave each worker a different pose every four seconds. That option also stayed out of the app.

## Evidence and trade-offs

- In an [icon recognition study](https://pubmed.ncbi.nlm.nih.gov/17552310/), 30 participants practiced over multiple rounds. Early recognition depended more on how closely the icon related to its function. Experience mattered more as participants learned the icons. That suggests keeping existing task cues distinct from arbitrary identity cues and avoiding frequent changes of role.
- [Abrams and Christ](https://pubmed.ncbi.nlm.nih.gov/12930472/) found that the onset of movement attracts attention in visual search. In [Bartram and colleagues’ notification experiments](https://www.interruptions.net/literature/Bartram-IJHCS03-BW.pdf#page=28), motion across positions was more disruptive than movement in place. That led us to keep feet, names and labels still, move hands or tools slightly, and stagger the workers. These studies used different settings. The menu bar design still needs user testing.
- Following [W3C guidance on pausing motion](https://www.w3.org/WAI/WCAG22/Understanding/pause-stop-hide.html), the proposed design retains Pause and respects system Reduce Motion. The silhouettes and labels should work even in a still frame.

## Proposed implementation and evaluation

1. Derive props from stable session IDs. Keep a session recognizable after reopening it. Allow duplicate props and use helmet colors and titles to tell workers apart. Avoid assignments based on row position or guesses based on titles, messages or agent roles.
2. Change only the general Running pose. Keep status labels tied to evidence, preserve the distinct cues for input, errors, ended turns and unknown activity, and keep waiting workers first with their signs raised. Avoid flashing, extra copy and reordering.
3. Alternate which design participants see first. Ask who needs input, shuffle the list and ask them to find the same session, then ask what each tool means. Record mistakes, search time and task misinterpretations. If people take longer to spot waiting workers or repeatedly misread tools, reduce motion further or try static props. No user study has been conducted.

The comments in [FixedStudy.swift](../Scripts/FixedStudy.swift), [ToolStudy.swift](../Scripts/ToolStudy.swift) and [RunningStudy.swift](../Scripts/RunningStudy.swift) include commands to reproduce the research previews.
