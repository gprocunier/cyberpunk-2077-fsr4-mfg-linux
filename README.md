# Cyberpunk 2077 + FSR 4.1.1 and MFG on Linux

This repository records a working Fedora/Proton deployment of Cyberpunk 2077 on a Radeon RX 9070 XT using:

- OptiScaler FSR 4.1.1 upscaling;
- DLSS Enabler as the multi-frame-generation backend;
- NVIDIA Streamline input supplied by Cyberpunk;
- static 3x frame generation as the conservative known-good setting;
- an intact CET, RED4ext, and Ultimate ASI Loader proxy chain.

The tested configuration passes cold start, live 3D gameplay, benchmark runs, return to the main menu, and clean Streamline restoration after exit. `[DLSSG] DisableHudless=true` was required for repeatable menu transitions on this deployment.

> [!WARNING]
> This is an experimental, version-pinned mod stack. Back up the game, Proton prefix, mod-loader proxies, and Steam manifest before changing anything. Do not install the Windows DLSS Enabler package over an existing modded Cyberpunk directory.

## Why MFG matters on this platform

The reference machine pairs a first-generation Threadripper 1950X and X399 motherboard—2017-era hardware—with a Radeon RX 9070 XT. The 1950X still has plenty of cores, but Cyberpunk's main game and render threads can cap the base frame rate before the modern GPU is fully occupied.

MFG does not move game simulation, input processing, or draw submission from the CPU to the GPU. The engine still produces each complete frame at the base rate. FSR 4.1.1 upscales that frame, and the frame-generation path uses motion and depth data to synthesize two intermediate frames on the GPU, producing an effective x3 display cadence. When the base rate is CPU-limited, this improves presentation without requiring a separate CPU-submitted frame for every displayed frame.

Across the three captures, approximate base-render averages of 53.2, 46.2, and 34.1 FPS corresponded to displayed averages of 159.50, 138.49, and 102.23 FPS. That includes 138.49 displayed FPS at Ray Tracing Ultra and 102.23 FPS in the qualified intended Path Tracing capture. Input response, simulation rate, and CPU-caused stutter remain governed by the base frame rate. The practical gain is smoother 1440p presentation without replacing the CPU, motherboard, and memory at the same time.

## Measured result

All three captures used OptiScaler FSR 4.1.1 with DLSS Enabler reporting an effective 3x multiplier at 2560x1440.

| Workload | Average | Minimum | Maximum | Interpretation |
| --- | ---: | ---: | ---: | --- |
| No ray/path tracing | 159.50 FPS | 126.85 | 189.16 | Best raster result |
| Ray Tracing Ultra | 138.49 FPS | 117.99 | 158.22 | RT reflections, sun, and local lighting |
| Intended Path Tracing run | 102.23 FPS | 90.01 | 114.60 | Qualified result; see the evidence caveat below |

The displayed values include generated frames. At 3x, rough base-render rates were approximately 53.2, 46.2, and 34.1 FPS respectively. Generated FPS is not equivalent to base-render latency.

![Cyberpunk benchmark without ray tracing](docs/assets/benchmark-no-rt.png)

![Cyberpunk benchmark with Ray Tracing Ultra](docs/assets/benchmark-rt-ultra.png)

![Cyberpunk intended Path Tracing benchmark](docs/assets/benchmark-path-tracing.png)

### Path Tracing evidence caveat

The third run was configured for Path Tracing, and the saved `RayTracedPathTracing=true` setting plus the performance delta are consistent with that workload. Cyberpunk's benchmark summary nevertheless printed `Ray Tracing: No`. The image is retained because it is part of the test record, but the result is deliberately labeled as qualified rather than conclusive. A future clean recapture should include both the settings page and result panel.

## Known-good stack

| Component | Tested value |
| --- | --- |
| Distribution | Fedora 43, Wayland |
| GPU | Radeon RX 9070 XT 16 GB, `amdgpu` |
| Kernel | `7.1.5-100.fc43.x86_64` |
| Mesa | `25.3.6-3.fc43` |
| Display | 2560x1440 at 143.91 Hz |
| Proton | GE-Proton10-30 |
| Cyberpunk | Steam AppID 1091500, build 20383525 |
| OptiScaler | 0.10.0-pre1, commit `c59238d2`, build `20260731_051504` |
| DLSS Enabler | 4.8.13.5 trunk, headless mode |
| Streamline | 2.7.32 staged only while the game runs |
| Upscaler | FSR 4.1.1 through the FFX DX12 path |
| Frame generation | `NvngxFG -> NvngxFG`, override `2` = effective 3x |

Global VRR was disabled on the tested desktop because it caused whole-image flicker. That is a deployment observation, not a universal requirement.

## Documents

- [Known-good runbook](RUNBOOK.md) ([web edition](https://gprocunier.github.io/cyberpunk-2077-fsr4-mfg-linux/runbook/)) — acquisition, installation, validation, and rollback.
- [Troubleshooting journal](JOURNAL.md) ([web edition](https://gprocunier.github.io/cyberpunk-2077-fsr4-mfg-linux/journal/)) — what failed, why it failed, and how the final state emerged.
- [Troubleshooting map](TROUBLESHOOTING.md) — symptoms, evidence, and bounded remedies.
- [Adaptation guide](ADAPTATION.md) ([web edition](https://gprocunier.github.io/cyberpunk-2077-fsr4-mfg-linux/agent-guide/)) — inputs and invariants for colleagues and their agents.
- [Third-party and licensing notes](THIRD_PARTY.md) — redistribution boundaries and upstream references.
- [Web edition](https://gprocunier.github.io/cyberpunk-2077-fsr4-mfg-linux/) — visual summary and benchmark gallery.

## Setup helper

The helper is dry-run-first and never bundles vendor or game binaries:

```bash
./scripts/cyberpunk-fsr4-mfg doctor

./scripts/cyberpunk-fsr4-mfg fetch \
  --optiscaler-archive /path/to/OptiScaler_v0.10.0-pre1_20260731.7z \
  --enabler-archive '/path/to/DLSS Enabler 4.8.13.5 TRUNK.zip'

./scripts/cyberpunk-fsr4-mfg install
./scripts/cyberpunk-fsr4-mfg install --apply
./scripts/cyberpunk-fsr4-mfg verify
./scripts/cyberpunk-fsr4-mfg print-launch-options
```

The exact OptiScaler nightly and DLSS Enabler trunk archive are operator-supplied because their rolling download locations are not durable. The helper verifies the pinned SHA-256 values before extracting anything. Streamline 2.7.32 is downloaded from NVIDIA's official release unless `--streamline-archive` is supplied.

See the runbook before using `--apply`.

## Scope and safety

- No DLLs, game files, Steam prefix, proprietary SDK archive, or mod payload is included.
- The helper does not edit Steam's `localconfig.vdf`.
- Unknown injectors and unknown versions fail closed instead of being overwritten.
- The tested install path preserves `winmm.dll`, `version.dll`, and `dbghelp.dll`.
- Static 3x is the supported baseline. A 4x live test worked, but the complete post-fix qualification matrix was not repeated at 4x.
- Newer builds belong in the explicitly unvalidated candidate channel until separately proven.

## Unofficial fan work

This is an unofficial fan work and is not approved or endorsed by CD PROJEKT RED, AMD, NVIDIA, Intel, Valve, the OptiScaler project, or the DLSS Enabler project. Cyberpunk 2077 names and imagery belong to their respective owners. See [THIRD_PARTY.md](THIRD_PARTY.md).
