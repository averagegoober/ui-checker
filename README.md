# UI Checker for Roblox Studio

Find clipped text, overlapping buttons, off-screen controls, small touch targets and inconsistent styles before you publish. UI Checker scans temporary copies and lists the affected screen sizes beside each finding.

[![Download UI Checker for Roblox Studio](https://img.shields.io/badge/Download-UI%20Checker%20%28.rbxmx%29-16803c?style=for-the-badge)](https://github.com/averagegoober/ui-checker/releases/latest/download/UI.Checker.rbxmx)

[Direct download](https://github.com/averagegoober/ui-checker/releases/latest/download/UI.Checker.rbxmx) · [Installation instructions](#install) · [Releases](https://github.com/averagegoober/ui-checker/releases) · [Luau source](src)

## Install

1. Download the model above. Save **UI.Checker.rbxmx** without extracting it.
2. Open a blank place in Roblox Studio. Right-click **ServerStorage** in Explorer, choose **Insert from File**, and select the downloaded model.
3. Select the **UI Checker** Script with its child modules intact. Choose **Plugins → Save as Local Plugin**.
4. Close the blank place without saving. Open your project in Edit mode and choose **Plugins → UI Checker**. Restart Studio if the toolbar hasn't refreshed.

Only the model is required. Keep one copy installed to avoid duplicate toolbar buttons.

## Run your first scan

Select a ScreenGui or an individual UI object in Explorer, then click **Scan**. Clear your selection to check all of StarterGui together. The scanner skips hidden branches and disabled screens.

Start with **Error**, then review **Warning** and **Info**. Click a result to select its source and show a two-second outline in the current viewport. This changes your selection, so clear it before the next full scan. Click **All** to cycle through check types. **Ignore** hides a specific finding locally across sessions. **Reset ignores** restores them.

Scanning leaves the original UI untouched. A **Fix** button appears for supported style properties. Check the proposed value before clicking. The plugin records the edit in Studio history and rescans. Use **Undo** to revert it. Layout and wording changes are left to the designer.

## When to use it

| Situation | What to check |
| --- | --- |
| A shop menu works on desktop but loses its close button on phones | Look for off-screen bounds and touch warnings, then review anchor points and offsets. |
| Two HUD actions compete for taps | Scan both screens together. Overlap considers rotation, ZIndex and DisplayOrder and skips parent-child pairs. |
| A translated label gets longer | Put the longer text in a test copy and check overflow, parent clipping and scaled readability. |
| One inventory card looks different | Compare sibling fonts, text sizes, colors, corner radii, strokes and padding. Review the majority value before applying a fix. |

## Sizes and thresholds

Each scan checks phone **390 × 844**, tablet **1024 × 768** and desktop **1920 × 1080**. Open **Show thresholds and custom size** to add a touch-capable resolution. Set both dimensions to zero to disable it. Settings save on scan.

| Setting | Default | Meaning |
| --- | ---: | --- |
| Text minimum | 14 px | Estimated readability threshold for scaled text |
| Button minimum | 44 px | Minimum side length on phone, tablet and custom sizes |
| Overlap tolerance | 2 px | Ignore intersections this narrow or smaller |

## Interpreting results

Preview sizes represent usable content areas. Check safe insets, runtime changes, localization and final input behavior in Studio's device emulator and Play mode. Scaled text size is estimated from bounds and constraints. Rotated clipping, scrolling, multiline text and transparent hit areas can produce missed or uncertain findings. Non-archivable branches are skipped.

Style checks require at least three comparable siblings of the same class and a strict majority. A deliberate accent button may appear as Info. Ignore entries depend on hierarchy and place IDs, so renames or unpublished places can affect matching. Large scans show 20 findings per page and cap new findings at 10,000. Select a smaller branch to narrow the scan.

## Build and test

Run `./build.ps1` in PowerShell from the repository root to rebuild the model from `src`. In a blank place, select the imported root Script and run [Regression.luau](Regression.luau) in the Edit command bar. The tests create temporary screens and check the scanner and cleanup.

The scanner passed Studio Edit-mode tests. Native docking, settings across restarts and Undo/Redo still need an installed-plugin check. For bug reports, include the Studio version, screen size, expected behavior and a minimal example without private game assets.
