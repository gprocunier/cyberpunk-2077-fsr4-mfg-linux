---
layout: document
title: "Adaptation guide for operators and agents"
eyebrow: "Agent guide"
description: "Inputs, invariants, decision points, and evidence requirements for adapting the deployment safely."
permalink: /agent-guide/
canonical_source: ADAPTATION.md
---
<!-- Canonical source: ../ADAPTATION.md. Run scripts/sync_pages_docs.py --write after edits. -->

This document is the handoff contract for adapting the deployment to another machine. It separates facts that must remain true from values that are merely specific to the reference workstation.

## Target outcome

A successful adaptation must satisfy all of these conditions:

1. Cyberpunk cold-starts under the selected Proton runtime.
2. The existing mod-loader chain still loads.
3. OptiScaler reports the intended FSR 4 backend rather than an internal FSR 3 fallback.
4. The selected frame-generation route is active at the intended multiplier.
5. There are no observed HUD or whole-frame artifacts in motion.
6. Returning from gameplay to the main menu does not crash.
7. Exiting the game restores the original Streamline files.
8. Rollback returns every touched path to its recorded pre-install state.

Displayed FPS alone is not acceptance evidence.

## Reference facts

These values describe the proven deployment:

| Variable | Reference value | Adaptation status |
| --- | --- | --- |
| Steam AppID | 1091500 | Fixed for Steam Cyberpunk |
| Game build | 20383525 | Revalidate after every game update |
| Distribution | Fedora 43 | Adaptable |
| GPU | Radeon RX 9070 XT, RDNA4 | Adaptable with capability review |
| Driver | RADV / Mesa 25.3.6 | Revalidate |
| Kernel | 7.1.5 | Revalidate |
| Proton | GE-Proton10-30 | Known-good; changes require a new lane |
| Prefix identity | Win11 | Required for the tested FSR4/FG path |
| Injection filename | wininet.dll | Preserve unless a proven proxy conflict requires another supported name |
| OptiScaler | 0.10.0-pre1 c59238d2 | Pinned tested build |
| Enabler | 4.8.13.5 trunk | Pinned tested build |
| Streamline | 2.7.32 during runtime | Pinned tested build |
| Upscaler | FFX / FSR 4.1.1 | Required outcome |
| FG route | NvngxFG -> NvngxFG | Required for this MFG recipe |
| Multiplier | override 2, effective x3 | Known-good default |
| Lifecycle fix | DLSSG DisableHudless=true | Required on the tested build |
| Protected proxies | winmm, version, dbghelp | Discover and preserve per installation |

## Non-negotiable invariants

An adapting agent must not violate these rules:

- Never overwrite an unknown DLL.
- Never assume `version.dll`, `winmm.dll`, or `dbghelp.dll` is disposable.
- Never mix two OptiScaler copies or two NVIDIA API spoofers.
- Never treat a rolling nightly URL as a stable artifact identity.
- Never substitute “latest” for the tested hash without creating a candidate lane.
- Never publish or attach vendor/game DLLs to a derived repository.
- Never edit Steam's VDF files while Steam is running.
- Never restore only half of a matched prefix/mod-loader backup.
- Never interpret old kernel journal faults as proof about a new test without timestamp correlation.
- Never call x4 known-good merely because a short gameplay sample survives.
- Never omit return-to-main and at-rest Streamline verification from acceptance.

## Inputs to collect before changing anything

An operator or agent should produce this inventory:

```text
OS and version:
Kernel:
Desktop/session:
GPU model and PCI ID:
Kernel driver:
Vulkan driver and version:
Display resolution/refresh/VRR state:
Steam library root:
Cyberpunk build ID:
Selected Proton runtime:
Prefix Windows identity:
Existing root DLL/ASI files:
CET version and health:
RED4ext version and health:
Hashes of winmm.dll/version.dll/dbghelp.dll:
Hashes and versions of original Streamline files:
OptiScaler archive/version/hash:
DLSS Enabler archive/version/hash:
Frame-generation target:
Rollback location and free space:
```

The included `doctor` command collects the host and conflict portion without modifying the machine.

## Capability decision tree

```text
Does the game expose a real DLSSG/Streamline input?
  no -> this direct MFG recipe is not proven; use a different OptiFG/FSRFG study
  yes
    |
    +-- Is the existing mod-loader proxy chain known and backed up?
          no -> stop and inventory it
          yes
            |
            +-- Can OptiScaler load under an unused supported proxy name?
                  no -> redesign the loader topology before installing
                  yes
                    |
                    +-- Do exact tested archives pass the manifest?
                          no -> candidate lane only
                          yes -> install, then run the full qualification ladder
```

## GPU adaptation

### RDNA4

The reference GPU is RDNA4 and supports the tested FSR 4 FP8 path. Confirm the OptiScaler overlay or watermark identifies FSR 4 rather than FSR 3 fallback.

### RDNA3 discrete GPUs

FSR 4.1.1 may use an INT8 path. Treat `Fsr4ForceEnableInt8` as a GPU-specific candidate change, not a default copied from RDNA4. Confirm actual backend selection and inspect ghosting under motion.

### RDNA2 and older AMD

Do not extrapolate the tested FSR 4.1.1 payload blindly. Older generations can have different compiler, precision, and artifact behavior. Start from upstream compatibility guidance and create a separate artifact manifest.

### Intel or NVIDIA

The upscaler and frame-generation backends may fall back or select different precision/hardware paths. Re-evaluate FakeNVAPI, native Reflex, XeFG capabilities, and the meaning of the displayed overlay labels. Preserve the same lifecycle and rollback tests.

## Proton adaptation

Changing Proton can alter:

- VKD3D feature support;
- DLL override behavior;
- prefix registry and installed runtimes;
- Wayland presentation;
- NT synchronization;
- shader/pipeline-cache buckets;
- CET and RED4ext loader behavior.

Do not overwrite the known-good prefix. Clone or back it up, change only Proton, and run:

1. unmodified game control;
2. mods without OptiScaler;
3. FSR 4 without frame generation;
4. XeFG control;
5. MFG x2;
6. MFG x3;
7. return-to-main and exit.

If a new Proton build fails, compare it directly with the last known-good runtime before deleting caches.

## Game-update adaptation

After Cyberpunk updates:

1. Record the new build ID.
2. Let Steam restore its original files before staging.
3. Reinventory the eight Streamline hashes and versions.
4. Recheck CET, RED4ext, and every proxy owner.
5. Do not reuse an old original-Streamline manifest.
6. Re-import OptiScaler only after the unmodified/modded control passes.
7. Repeat the complete lifecycle test.

The public helper intentionally captures each installation's own original Streamline hashes instead of imposing the reference game's proprietary hashes.

## Artifact-channel policy

### Tested

The tested channel requires every archive and extracted payload to match `config/tested-2026-07-31.sha256`. It is the only installable channel.

### Candidate

Candidate mode requires `--allow-unvalidated`, stores files under a timestamped isolated directory, and records their hashes. It cannot install. To promote a candidate:

1. create a new manifest rather than editing the old one;
2. document source and license;
3. compare extracted layout and exports;
4. run isolated fixture tests;
5. create a separate live backup;
6. run the full qualification ladder;
7. record both success and failure evidence;
8. update documentation only after the tested result is reproducible.

## Evidence bundle for a failed adaptation

Collect the minimum needed to reason about the failure:

- host inventory and exact test timestamp;
- game, Proton, OptiScaler, Enabler, and Streamline versions/hashes;
- sanitized launch options;
- protected-proxy hashes before and after;
- critical OptiScaler INI deltas;
- final 250 relevant OptiScaler log lines;
- whether Cyberpunk reached process start, title, save load, live movement, benchmark, main menu, and clean exit;
- current-boot GPU fault lines in the same time window;
- confirmation that original Streamline files were restored.

Do not publish the entire Proton registry, Steam configuration, browser state, account identifiers, or unrelated mod logs.

## Result classification

Use these terms consistently:

- **Host healthy**: Vulkan works and no correlated GPU reset is present.
- **Loader healthy**: OptiScaler and existing mod loaders all initialize.
- **Backend confirmed**: overlay/log/watermark identifies the intended FSR path.
- **FG confirmed**: routing and effective multiplier are observed, not inferred from the game UI alone.
- **Gameplay stable**: sustained movement without crash or visible artifact.
- **Lifecycle stable**: save load, return to menu, reload, and exit all pass.
- **Known good**: all above plus rollback and at-rest file verification pass.
- **Candidate**: anything that has not completed the full matrix.

## Suggested agent completion report

```text
Outcome:
Reference or adapted lane:
Versions and hashes:
Loader topology:
Upscaler backend evidence:
FG route and multiplier evidence:
Lifecycle tests passed:
Visual artifacts observed:
Streamline restoration verified:
Rollback verified:
Remaining uncertainty:
```
