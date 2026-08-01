# Troubleshooting map

Use the narrowest branch that matches the observed stage. Make one controlled change at a time and preserve failed evidence before retrying.

## First classify the failure stage

| Last successful stage | Likely surface |
| --- | --- |
| Steam Play button only | launch options, Proton selection, missing executable |
| Windows process starts, no title | proxy collision, OptiScaler/Enabler/Streamline initialization |
| Title loads, save does not | mod compilation, CET/RED4ext, game data |
| Save loads, motion crashes | upscaler/FG resources, driver, VRAM, unstable tuning |
| Benchmark passes, return to menu crashes | swapchain/resource lifecycle, HUD-less/UI resources |
| Game exits but next launch fails | Streamline not restored, stale staged payload, wrapper interruption |

## `Failed to initialize graphics`

Example:

```text
Failed to initialize graphics.
InitializeEngineGraphics failed
```

Check in order:

1. Confirm DirectX 12/default mode rather than a stale DX11 launch switch.
2. Verify the selected Proton runtime still creates a Vulkan D3D12 device.
3. Run `vulkaninfo --summary` outside the game.
4. Look for duplicate root proxies or DLL overrides.
5. Confirm `wininet.dll` is the pinned OptiScaler build.
6. Confirm the wrapper restored Cyberpunk's original Streamline set after the previous attempt.

Do not install DirectX into the prefix merely because the generic Windows error mentions DirectX 11.

## Compilation error or all mods appear broken

Likely cause: an installer replaced `version.dll`, `winmm.dll`, or another proxy owned by CET/RED4ext/Ultimate ASI Loader.

Evidence:

```bash
sha256sum "$GAME_DIR"/{winmm.dll,version.dll,dbghelp.dll}
```

Compare against the pre-install manifest. Restore the entire matched proxy/prefix baseline rather than copying a random loader DLL from another setup.

## Title-screen crash with DLSS Enabler

The tested 4.8.12.11 backend crashed before the stable title path even though it was the nominal stable build. The tested resolution was 4.8.13.5 trunk with all other variables held constant.

Confirm:

- Enabler is named `dlss-enabler-headless.dll`;
- it is not also installed as `version.dll`, `winmm.dll`, `dxgi.dll`, or `dlss-enabler.dll`;
- the member hash matches the selected manifest;
- Streamline 2.7.32 is staged;
- OptiScaler 0.10.0-pre1 is the matching loader;
- no duplicate FakeNVAPI/NVAPI proxy is active.

If any version differs, classify the run as a candidate rather than applying the reference diagnosis mechanically.

## DLSS or frame-generation option is missing

Check the actual loader route rather than relying only on Cyberpunk's label:

```ini
[FrameGen]
Enabled=true
FGInput=nvngxfg
FGOutput=nvngxfg
```

Then inspect the OptiScaler overlay and bounded debug log for:

- native Streamline/DLSSG input discovery;
- `dlss-enabler-headless.dll` load;
- Streamline 2.7.32 plugin versions;
- FSR4/FFX upscaler selection;
- effective interpolation override.

Cyberpunk can show a native DLSS/MFG label that does not equal the final OptiScaler output. Treat overlay/log evidence as authoritative for the translated route.

## Only FSR 3 appears instead of FSR 4.1.1

Possible causes:

- wrong FFX upscaler DLL;
- OptiScaler falling back because the GPU or payload is unsupported;
- two simultaneous FSR upgrade mechanisms;
- wrong DX11/Vulkan backend selection;
- stale Goverlay/profile payload replacing the pinned files;
- missing `PROTON_FSR4_UPGRADE=1` or incompatible Proton/VKD3D.

Verify the exact payload hashes and confirm `Dx12Upscaler=ffx`. Use the FSR4 watermark only as a temporary diagnostic; remove it for normal use.

## HUD flicker

Distinguish two effects:

### Whole image flickers

Test VRR independently. On the reference workstation, global VRR caused whole-image flicker and was disabled.

### HUD elements flicker but the world does not

This was observed with FSR-FG output. XeFG removed it in the pre-MFG control. For the Enabler MFG path, verify the HUD-less handling and compare a still HUD edge while moving the camera.

Do not add MangoHud during the first comparison; the OptiScaler overlay already provides the required routing and FPS evidence, and another overlay adds a hook variable.

## Return to main menu crashes

This was the final confirmed failure after x2/x3/x4 gameplay succeeded.

Required setting:

```ini
[DLSSG]
DisableHudless=true
```

This is not the similarly named general `[FrameGen]` setting. After changing it, repeat:

1. cold start;
2. load a save;
3. move in live 3D;
4. return to main menu;
5. load again;
6. exit cleanly;
7. verify at-rest Streamline hashes.

## Game freezes during loading or shader warmup

First determine whether it is merely slow compilation or a dead process:

```bash
pgrep -a -f 'Cyberpunk2077.exe|proton'
```

Correlate the exact time with:

```bash
journalctl -b -k --since '-10 minutes' --no-pager | \
  grep -Ei 'amdgpu|fault|reset|timeout|hang'
```

If the GPU has not reset, inspect the OptiScaler/Streamline initialization sequence and temporarily return to the XeFG control. Avoid deleting shader caches until the loader and backend variables have been isolated.

## Streamline did not restore

Run verification before starting the game again:

```bash
./scripts/cyberpunk-fsr4-mfg verify
```

The runtime wrapper accepts only two versions of each live Streamline file: the installation's captured original hash or the pinned staged hash. If a third hash appears, it refuses to overwrite it.

Recovery:

1. stop Cyberpunk and Proton;
2. preserve the unexpected files for diagnosis;
3. compare the managed original and staged manifests;
4. restore the exact original set from the managed profile or rollback backup;
5. rerun `verify`.

Steam file verification is a last resort because it can also replace other intentionally modified game files.

## Helper refuses an archive

The tested channel deliberately rejects a different hash even when the filename matches.

```bash
sha256sum '/path/to/archive'
rg 'archives/' config/tested-2026-07-31.sha256
```

Use candidate mode to inventory a newer artifact. Do not edit the tested manifest just to make a mismatch pass.

## Helper refuses an existing profile

An existing managed profile means an installation is already active or a rollback was incomplete.

1. Run `verify`.
2. If valid, do not reinstall.
3. If replacement is intended, run and review `rollback` first.
4. Preserve the retired profile stored under the rollback backup.

## Performance is high but input feels slow

MFG multiplies displayed frames; it does not multiply simulation or input sampling. Estimate base-render FPS by dividing the displayed rate by the effective multiplier and compare latency at that base rate.

Prefer a stable base frame rate and conservative x3 over chasing x4 solely to reach a monitor's nominal refresh number.

## Debug logging cleanup

Normal config:

```ini
[Log]
LogToFile=false
LogToNGX=false
```

For one reproduction:

```ini
[Log]
LogToFile=true
LogLevel=0
LogToNGX=true
```

Reproduce once, copy the relevant log outside the game directory, restore normal logging, and sanitize private paths before sharing.
