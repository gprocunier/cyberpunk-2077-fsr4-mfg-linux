---
layout: document
title: "Troubleshooting journal"
eyebrow: "Journal"
description: "The tested paths, failed assumptions, controlled comparisons, and final lifecycle fix."
permalink: /journal/
canonical_source: JOURNAL.md
---
<!-- Canonical source: ../JOURNAL.md. Run scripts/sync_pages_docs.py --write after edits. -->

## Objective

The goal evolved from “replace Cyberpunk's native FSR 3.1 upscaler with FSR 4.1.1” into a stricter target:

- retain the existing CET, RED4ext, and mod stack;
- run FSR 4.1.1 on the Radeon RX 9070 XT under Proton;
- find a frame-generation route without HUD flicker;
- add multi-frame generation without destabilizing title load, gameplay, or return to menu;
- preserve a reversible known-good baseline at each major transition.

This journal distinguishes the live-tested deployment from later public-helper engineering. The standalone helper is tested against isolated fixtures; the original live deployment used a Goverlay-generated `bgmod` stage followed by a hash-pinned wrapper.

## Phase index

- [Phase 1: Start from a healthy host](#phase-1)
- [Phase 2: Protect the modded game first](#phase-2)
- [Phase 3: Establish the pre-MFG control](#phase-3)
- [Phase 4: Why Cyberpunk was a viable MFG target](#phase-4)
- [Phase 5: The stable Enabler build failed](#phase-5)
- [Phase 6: Streamline 2.7.32 became part of the tested set](#phase-6)
- [Phase 7: DLSS Enabler 4.8.13.5 passed](#phase-7)
- [Phase 8: A delayed lifecycle crash remained](#phase-8)
- [Phase 9: The final fix](#phase-9)
- [Phase 10: Benchmark captures](#phase-10)

The short anchors above are intentionally independent of heading wording, so links remain stable if a phase title is refined later.

<a id="phase-1"></a>

## Phase 1: Start from a healthy host

The workstation had recently moved from an Intel Arc A770 to a Radeon RX 9070 XT. Before blaming Proton or OptiScaler, the host was checked for:

- the RX 9070 XT bound to `amdgpu`;
- a valid Vulkan device and RADV driver;
- Fedora's freeworld Vulkan/video codec packages;
- a 2560x1440 AOC display at approximately 144 Hz;
- current-boot AMDGPU resets or timeouts.

The X399 platform was also corrected conceptually: it is not PCIe Gen5 hardware. Link capability was evaluated against the motherboard and CPU rather than the GPU's maximum marketing specification.

No current kernel GPU hang explained the Cyberpunk behavior.

<a id="phase-2"></a>

## Phase 2: Protect the modded game first

Cyberpunk already had multiple independent proxy loaders:

```text
winmm.dll
version.dll
dbghelp.dll
```

They were associated with CET, RED4ext, Ultimate ASI Loader, and the existing mod set. A generic Windows DLSS Enabler installer could replace one of these names and break every mod even if graphics injection worked.

The safe rule became:

1. OptiScaler owns `wininet.dll`.
2. DLSS Enabler is loaded only as `dlss-enabler-headless.dll`.
3. The three existing proxies are hashed, copied aside, restored after staging, and verified.
4. Unknown NVIDIA API or duplicate OptiScaler injectors stop the launch rather than being stacked.
5. Proton prefix registry files are treated as a matched part of the mod deployment.

This rule prevented the MFG experiment from repeating an earlier all-mods-broken state.

<a id="phase-3"></a>

## Phase 3: Establish the pre-MFG control

The first stable Cyberpunk configuration used:

```ini
Dx12Upscaler=fsr31
FGInput=dlssg
FGOutput=xefg
FTInput=0
AllowAsync=false
UseMutexForSwapchain=true
DisableHUDFix=true
Fsr4Update=true
```

OptiScaler upgraded the game's input to FSR 4.1.1 and translated Cyberpunk's native Streamline/DLSSG input to XeFG.

Two frame-generation outputs were compared in the built-in benchmark:

| Output | Average FPS | Minimum | Maximum | 1% low | Observation |
| --- | ---: | ---: | ---: | ---: | --- |
| XeFG | 84.803 | 69.145 | 103.902 | 62.500 | Stable; no observed HUD flicker |
| FSR-FG | 88.995 | 76.010 | 103.557 | 70.077 | Faster, but HUD elements visibly flickered |

The flicker was isolated to HUD elements inside the viewport rather than the background. XeFG was retained as the control despite its slightly lower average.

Global VRR also caused whole-image flicker on the tested desktop and was disabled. That was a separate effect from FG-specific HUD flicker.

<a id="phase-4"></a>

## Phase 4: Why Cyberpunk was a viable MFG target

Cyberpunk was a better MFG candidate than a title with no native frame-generation integration because it already supplied a real Streamline/DLSSG input. OptiScaler could therefore expose DLSS Enabler as a frame-generation output rather than inventing all motion/depth/HUD inputs through a generic injector.

The planned chain was initially:

```text
Cyberpunk DLSSG input
  -> OptiScaler
  -> DLSS Enabler headless backend
  -> FSR3-based multi-frame generation
```

The exact routing labels changed during implementation. The working overlay ultimately reported the equivalent direct route as `NvngxFG -> NvngxFG`, with “Artur's DLSSG -> FSR3-MFG via DLSS Enabler.”

<a id="phase-5"></a>

## Phase 5: The stable Enabler build failed

DLSS Enabler 4.8.12.11 was the conservative first candidate. It exported the required functions and was isolated under the headless filename, but Cyberpunk crashed while entering the title path.

That failure invalidated an important assumption: “stable” did not mean compatible with this exact OptiScaler/Streamline/Proton combination.

The experiment was kept single-variable:

- same Proton;
- same game build and mod set;
- same OptiScaler nightly;
- same FSR 4.1.1 payload;
- same launcher/proxy protection;
- change only the Enabler build after recording the failure.

<a id="phase-6"></a>

## Phase 6: Streamline 2.7.32 became part of the tested set

Cyberpunk shipped Streamline 2.7.1 in the tested build. DLSS Enabler's MFG route needed a newer API surface, so NVIDIA Streamline 2.7.32 was staged.

Permanently overwriting the game's eight Streamline DLLs was rejected. The launcher instead:

1. verifies the original eight-file set;
2. stages the pinned 2.7.32 set immediately before the game;
3. restores the originals when the game exits;
4. handles normal exit and wrapper signals;
5. refuses to overwrite an unexpected third version.

This made a failed game launch recoverable without Steam verification or manual file surgery.

<a id="phase-7"></a>

## Phase 7: DLSS Enabler 4.8.13.5 passed

The 4.8.13.5 trunk archive was imported, its `version.dll` member was renamed only in the managed payload store, and its SHA-256 was pinned.

Unlike 4.8.12.11, the new build reached:

- the title screen;
- the OptiScaler overlay;
- live 3D gameplay;
- static x2;
- static x3;
- static x4 during gameplay.

The working configuration was reduced to the meaningful deltas:

```ini
[Upscalers]
Dx12Upscaler=ffx

[FrameGen]
Enabled=true
FGInput=nvngxfg
FGOutput=nvngxfg

[DLSSG]
OverrideInterpolationCount=2
OverrideForceDMFG=false
```

Static x3 was retained as the normal baseline. x4 was clearly functional in gameplay, but it increased the distance between displayed FPS and base-render latency and had not yet completed every lifecycle test.

<a id="phase-8"></a>

## Phase 8: A delayed lifecycle crash remained

Gameplay stability was misleading. Returning from a save to the main menu crashed the game.

The useful log sequence showed Streamline/FG resources being invalidated, freed, and recreated as the menu transition changed the swapchain/resource set. The crash occurred during that lifecycle transition, not during ordinary generated-frame dispatch.

That distinguished the problem from:

- insufficient GPU performance;
- shader compilation;
- a generic Proton startup failure;
- the x3 multiplier itself;
- CET or RED4ext startup.

<a id="phase-9"></a>

## Phase 9: The final fix

The controlled OptiScaler change was:

```ini
[DLSSG]
DisableHudless=true
```

OptiScaler's general `[FrameGen] DisableHudless` setting remained `auto`; the targeted DLSSG backend setting was changed.

That setting alone does not describe how the HUD was handled. The complete effective path in the successful sessions was:

| Layer | Effective state | Result |
| --- | --- | --- |
| OptiScaler DLSSG backend | `DisableHudless=true` | The game's HUD-less color resource was set to null before DLSS Enabler evaluation. |
| OptiScaler HUDFix | `DisableHUDFix=true`; `HUDFix=auto` | OptiScaler's separate HUD-less capture and tracking path was not used. |
| OptiScaler dispatch override | `DispatchFlags=auto` (`0`) | OptiScaler did not explicitly request a DLSS Enabler HUD mode. |
| DLSS Enabler HUD selector | `GAME`/`AUTO` (`HudDetectionMode=0`) | No HUD-detection mode was forced on or off. |
| DLSS Enabler UI path | UI-texture support remained at its default disabled state | DLSS Enabler added `MFG_DEBUG_FLAG_IGNORE_UI_TEXTURE` (`0x10000000`), selecting its legacy HUD path. |
| Temporal HUD pinning | Not enabled | `MFG_DEBUG_FLAG_TEMPORAL_HUD_PIN` (`0x04000000`) was not part of this tested recipe. |

DLSS Enabler 4.8.13.5 ran without a `dlss-enabler.ini`, so the Enabler states above came from its compiled defaults and game auto-configuration. Cyberpunk was not in that build's automatic UI-pinning list. Because OptiScaler nulled `DLSSG.HUDLess` before the Enabler evaluated the frame, the Enabler's HUDless/backbuffer color-space mismatch heuristic also had no HUD-less resource with which to activate temporal HUD pinning.

The active HUD-handling mechanism was therefore DLSS Enabler's legacy HUD path, selected by `IGNORE_UI_TEXTURE`; it was not OptiScaler HUDFix or verified temporal HUD pinning. HUD elements remained visually stable during the 20-30 minute gameplay tests, including movement and busy five-star-alarm scenes. That observation qualifies this exact stack, but it is not a general claim that disabling HUD-less is safe for every game or Enabler build.

Afterward, MFG remained active and the game survived repeated gameplay-to-main resource teardown and reallocation. No new REDengine crash dump appeared during the successful cycles.

The bounded conclusion is that disabling delivery of the HUD-less resource removed the reproducible menu-transition failure while leaving MFG and the Enabler's legacy HUD path active. The tests established that behavioral result; they did not establish the deeper internal cause of the resource-lifetime failure.

<a id="phase-10"></a>

## Phase 10: Benchmark captures

The final x3 configuration produced three approximately 64-second captures:

| Capture | Average | Minimum | Maximum |
| --- | ---: | ---: | ---: |
| No RT/PT | 159.50 | 126.85 | 189.16 |
| RT Ultra | 138.49 | 117.99 | 158.22 |
| Intended Path Tracing | 102.23 | 90.01 | 114.60 |

The Path Tracing capture has an evidence inconsistency: the saved settings enabled the path-tracing flag, but the result panel says `Ray Tracing: No`. The result remains useful as part of the journey, but it is not presented as an unqualified path-tracing benchmark.

## What was actually required

The decisive elements were:

- a known-good Radeon/Vulkan/Proton foundation;
- a Win11 prefix without discarding CET state;
- OptiScaler loaded as `wininet.dll`;
- preservation of the existing three-proxy mod-loader chain;
- FSR 4.1.1 through the pinned FFX payload;
- DLSS Enabler 4.8.13.5 under its headless filename;
- Streamline 2.7.32 only during the game session;
- direct `NvngxFG -> NvngxFG` routing;
- conservative static x3;
- `[DLSSG] DisableHudless=true` for return-to-menu stability;
- hash-gated changes and a matched rollback record.

## Lessons for future work

1. A successful title load is not a complete graphics-mod test.
2. A successful benchmark is not a complete resource-lifecycle test.
3. “Stable” and “trunk” labels are weaker evidence than an isolated comparison on the real stack.
4. Do not let a graphics installer claim proxy names already owned by unrelated mods.
5. Temporarily staged game-owned SDK DLLs need automatic restoration.
6. Keep baseline, candidate, and failed evidence separate.
7. Generated FPS must always be discussed alongside estimated or measured base FPS and latency.
8. Record contradictions in benchmark UI instead of silently resolving them in favor of the desired conclusion.
