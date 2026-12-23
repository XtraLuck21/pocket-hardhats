# App icons and pixel workers

Version 1.4 adopted Pocket Hardhats / 口袋工地 and kept the original app icon, workers and animations. It preserved Codex names and added role labels for subagents. The extra grouping and aliases discussed at the time stayed out of the release.

**A, B and C are static concepts.** Our initial recommendation was to try C for a stronger construction theme while keeping the familiar proportions. A headlamp sits above the brim and two reflective stripes cross the chest. The head stays 16 cells wide, leaving room for tools on both sides.

![Current art and three concepts at several icon sizes, with three poses on two backgrounds](Previews/design-study.png)

## Four approaches

| Version | Silhouette and character | Readability at small sizes |
| --- | --- | --- |
| Current | A square face, blue overalls and a gold helmet give the impression of a young worker on a first job. | Gloves and tools read clearly at 56 pt. In the 16 px app icon, only one eye remains distinct. |
| A. Job site | A 14-cell helmet, short beard, dark boots and reflective vest. This worker takes the widest stance when carrying bricks. A crane and buildings fill the background. | An experienced worker with a serious expression. Dark tones in the beard, collar and buildings sit close together. The small icon omits the buildings. |
| B. Playful | An 18-cell rounded helmet, smile, pink cheeks and short legs. The worker holds bricks close to the chin with the right foot slightly raised. | The smile and warm background stand out. The wider head leaves little room between the eye and magnifying glass. Other poses would need their own hand adjustments. |
| C. Balanced | A headlamp, teal overalls and orange reflective stripes. The face, light and glove stay distinct when the worker raises a hand. | The headlamp reads well at 56 pt. At 16 px it becomes one bright cell, and the reflective stripes are simpler. |

## Checking small sizes

The top row shows the standing poses on a 28 × 28 grid at 7×. The second row shows each actual 16 × 16 app icon at 10× with nearest-neighbor sampling. The bottom row preserves the original dimensions. Open the full image at 100% if your viewer scales it automatically.

![Standing poses and enlarged 16-pixel icons](Previews/design-study-detail.png)

- The current column uses the built app icon and frame zero from `CrewArt.workerImage`. In all four columns, the worker in a yellow helmet carries bricks, green inspects and red signals.
- Swift draws the three proposals cell by cell, with separate artwork at 16 px. The app’s 18 pt monochrome menu bar template remains unchanged. Adapting that template would require a separate design and review.
- The dark strip renders each worker at 56 × 56 image pixels for comparing spacing and silhouettes. The app uses 56 pt, or 112 × 112 display pixels on a 2× Retina screen.
- Both comparison sheets received visual review. Four 256 × 256 icons and four 28 × 28 standing poses passed dimension and alpha checks. The current 256 px icon matched the built icon pixel for pixel in RGBA. We have yet to test full animation, every color combination or the proposed icons in the operating system.

## Reproducing the study

Run these commands from the project root. They place the temporary icon set and executables in a fresh build directory. The final command updates only `Docs/Previews/design-study*.png`.

```sh
mkdir -p .build
work="$(mktemp -d .build/study.XXXXXX)"
mkdir -p "$work/icons"
swiftc -module-cache-path "$work/modules" Sources/PocketHardhats/Core/Models.swift Sources/PocketHardhats/Art/CrewArt.swift Scripts/AppIcon.swift -o "$work/icon"
"$work/icon" "$work/icons"
swiftc -module-cache-path "$work/modules" Sources/PocketHardhats/Core/Models.swift Sources/PocketHardhats/Art/CrewArt.swift Scripts/DesignStudy.swift -o "$work/compare"
"$work/compare" "$work/icons"
```

The [interactive study](Studio.html) uses `design-study-{current,a,b,c}-icon.png` and `design-study-{current,a,b,c}-worker.png`. Use nearest-neighbor sampling when enlarging the transparent worker sprites.
