# Seeing who is busy and who needs a reply

**Decision recorded for 1.4.** We adopted Pocket Hardhats / 口袋工地 and kept the original icon and worker design. We preserved Codex names and added subagent roles. The additional groups and aliases below remained proposals.

[Offline studio](Studio.html) · [Icon and animation comparison](Previews/design-study.png) · [Small icons](Previews/design-study-detail.png) · [Pixel art study](DESIGN_STUDY.md)

## Original recommendation

Try C, Pocket Hardhats, with roles first. For personal use, the original name would preserve familiar search habits. For a public release, we preferred Pocket Hardhats with the subtitle “A menu bar companion for Codex.” In English, the hardhats stand for the whole crew. The Chinese name suggests a miniature construction site that opens from the menu bar. At the time, the Chinese name, revised artwork and list order were all proposals. Version 1.3 shipped bilingual support and settings, with the original name in both languages.

## What we learned from related products

We reviewed product pages, open-source documentation, app listings and construction terminology. The questions were whether people could find a session that needed a reply, tell roles apart and find the product by name. These observations come from public descriptions. We did no hands-on comparison of each product, user interviews, market-share analysis or trademark search.

| Example | Observation | Design implication |
| --- | --- | --- |
| [AgentMicro](https://github.com/fizzy718/AgentMicro) | A macOS menu bar monitor for Codex that distinguishes tasks needing a response. It can show a title, project or both. | Let users choose how much naming detail they see. Put action items first and make claims about approvals only where our own data supports them. |
| [Pixel Agents Menubar](https://github.com/J0YY/pixel-agents-menubar) | Office characters represent sessions, with speech bubbles for waiting. | Keep one stable character per session. A sign and a label fit the construction setting and make waiting easy to see. |
| [Beepo](https://apps.apple.com/us/app/beepo-vibe-coding-pet/id6775922901?mt=12) | A single pixel pet signals when coding work finishes. | Keep the companion quiet. With multiple projects, each row still needs to identify a particular session. |
| An Orca plugin and [an App Store game](https://apps.apple.com/ie/app/id6825183157) sharing the previous name | The Orca plugin also gives each agent a character. The App Store listing is a children’s game. | A different Chinese name would still leave overlapping English search results. |
| [SiteCrew](https://sitecrew.app/) | Software for managing construction personnel, assignments and time. | The name suggests attendance tracking. Keep the miniature scale and faces and avoid language about time clocks, attendance or performance. |

## Three voices

A [field report from Xinjian District, Nanchang](https://xjq.nc.gov.cn/xjqrmzf/xjbmzwdt8/202207/acd991b6974f492298f3bd563fb99bf0.shtml) illustrates terms such as construction crew, crew leader, site worker and pre-shift briefing. We pictured each project as a site, a parent session and its subagents as a crew, and the user as the supervisor. The interface would keep “project,” “session” and “subagent” for easy comparison with Codex. The following names were creative options. We did not establish their availability.

| Direction | English / Chinese | Sample reminder | Visual trade-off |
| --- | --- | --- | --- |
| A. Job site | Crew on Site / 施工一队 | One item needs a reply | A crane, vest and boots make the site obvious but may suggest time tracking. Omit machinery in small icons. |
| B. Companion | Hardhat Buddies / 帽帽施工队 | Someone has a hand up! | Round faces, blush and short legs feel friendly. Lose the smile when something goes wrong or a worker needs input. |
| C. Balanced | Pocket Hardhats / 口袋工地 | One worker needs a reply | A headlamp, amber and teal leave room for the original actions. Check header counts at 360 pt with the longer English name. |

Two options for a Chinese-only rename were “像素施工队,” which explicitly describes a pixel crew, and “开工啦,” a short, lively name that conveys less about ongoing monitoring. We favored consistent status labels across styles, including Needs input / 等你回复, Running / 运行中 and Ended / 已结束. Ended can include interruptions and should never imply acceptance or success.

## How to tell workers apart

The original icon shows a square-faced worker in a gold helmet and blue overalls against a blue sky with white clouds. The menu bar has a separate 18 pt monochrome icon. The popover displays 28 × 28 pixel sprites at 56 pt. Session IDs select stable combinations of eight helmets, four skin tones and three uniforms. With 96 combinations, outfits can repeat. The [ten animations](Previews/art-workers.gif) represent a separate dimension. Local mode uses only activities backed by evidence.

- **Identity.** Keep a stable color scheme and distinct silhouettes. Skin tone and gender should never signal a job. A beard would be an optional appearance detail.
- **Role.** Suggested accessories included a pencil tucked into the designer’s helmet, a developer’s tool belt and safety glasses for QA. Pair each with a name. Safety glasses alone say nothing about whether tests are running.
- **Status.** Reserve hands and body movement for the activity, leaving room to raise a sign. An amber background and label keep waiting visible with Reduce Motion. The small study icons had custom pixel layouts. The shipping app kept its existing icon and monochrome menu bar art.

## Proposed local organization

The ideas below would affect only this app’s display. Grouping could remove repeated prefixes, while role labels could explain nicknames. Both could be used together.

### Separate responsibilities from progress

A read-only check scoped to this project found one parent and three subagents. All three `agent_role` fields were empty. Their `agent_path` values ended in `designer`, `engineer` and `qa`. At the time, the second line normally showed the role but a waiting prompt could replace it. We suggested preserving the parent title, showing confirmed roles first for subagents and placing nicknames underneath. The sample names are fictional.

| First line | Second line | Status |
| --- | --- | --- |
| Add bilingual settings | 3 subagents | Running |
| ↳ Design | Moss | Needs input |
| ↳ Engineering | Pip | Running |
| ↳ QA | Luna | Ended |

The proposed priority was a local manual label, an explicit role field, then a recognized exact final path component. Conflicting fields would prompt a review. We would avoid inferring roles from chat or tool history. Where the role was unknown, the original name and “Subagent” would stay visible. Nicknames would distinguish people in the same role. A waiting worker would appear first under its parent. Hovering would reveal the original name.

### Group parent sessions in batches

The smallest version would support multiple selection in Recent, grouping, shared-prefix removal, preview, apply and undo. For instance, select “Payments · Check refunds,” “Payments · Edit checkout” and “Payments · Run regression tests.” Move “Payments” to the group header and show each suffix in its row. Keep original names and flag conflicts for empty or duplicate short names. Split only at complete separators to avoid removing words inside a name.

### Keep maintenance light

Default to a single project and require explicit selection before applying a change. Suggest matches for new sessions. Keep children with their parent. A collapsed group would show running and waiting counts and reopen when a new request arrived. Local storage would need only thread IDs, custom group names or aliases and display rules. Read original titles afresh each time without retaining copies. Preview, undo and restore would leave Codex untouched. Turning off the feature would restore the original list.

The [studio](Studio.html) lets you compare nickname-first, role-first and grouped layouts before deciding whether custom labels are worth maintaining. We read no names from other projects and renamed no sessions.
