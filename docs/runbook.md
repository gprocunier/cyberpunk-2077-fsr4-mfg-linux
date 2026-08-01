---
layout: document
title: "Known-good Fedora/Proton runbook"
eyebrow: "Runbook"
description: "A rollback-first recipe for reproducing the tested Cyberpunk 2077 FSR 4.1.1 and MFG deployment."
permalink: /runbook/
canonical_source: RUNBOOK.md
---
<!-- Canonical source: ../RUNBOOK.md. Run scripts/sync_pages_docs.py --write after edits. -->

This recipe recreates the tested Cyberpunk 2077 path without redistributing game or vendor binaries. Read the complete runbook before using `--apply`.

## 1. Understand the loader topology

The working deployment is intentionally split into independent loader roles:

```text
Steam / GE-Proton10-30
  -> Cyberpunk2077.exe
     -> existing mod-loader proxies
        winmm.dll + version.dll + dbghelp.dll
        CET / RED4ext / Ultimate ASI Loader remain authoritative
     -> wininet.dll
        pinned OptiScaler 0.10.0-pre1
        FSR 4.1.1 upscaler through FFX DX12
     -> Cyberpunk native DLSSG / Streamline input
        temporary Streamline 2.7.32 runtime files
        dlss-enabler-headless.dll 4.8.13.5
        OptiScaler NvngxFG -> NvngxFG
        static three-frame multiplier
```

Never install DLSS Enabler as `version.dll` or `winmm.dll` in this topology. Those names already belong to the working mod-loader chain.

## 2. Record the starting state

Set paths for your Steam library. The helper accepts the same variables:

```bash
export STEAM_LIBRARY='/path/to/steamapps'
export GAME_DIR="$STEAM_LIBRARY/common/Cyberpunk 2077/bin/x64"
export PREFIX_DIR="$STEAM_LIBRARY/compatdata/1091500/pfx"
```

Stop Cyberpunk. For the safest installation and rollback, stop Steam as well.

Record the game build and selected Proton version:

```bash
awk -F'"' '/"buildid"/{print $4; exit}' \
  "$STEAM_LIBRARY/appmanifest_1091500.acf"

rg -n -A4 '"1091500"' \
  "$HOME/.local/share/Steam/config/config.vdf"
```

The reference deployment used game build `20383525` and GE-Proton10-30. A newer game or Proton build is an adaptation, not an identical reproduction.

## 3. Establish a healthy Radeon and Vulkan baseline

The reference host used Fedora 43, kernel 7.1.5, Mesa 25.3.6, and an RX 9070 XT on `amdgpu`.

```bash
lspci -nnk | grep -A3 -E 'VGA|Display'
vulkaninfo --summary
journalctl -b -k --no-pager | \
  grep -Ei 'amdgpu.*(fault|reset|timeout|hang)|ring.*timeout'
```

Verify the Fedora packages used by the deployment:

```bash
rpm -q \
  mesa-dri-drivers \
  mesa-vulkan-drivers-freeworld \
  mesa-va-drivers-freeworld \
  libavcodec-freeworld \
  vulkan-tools \
  gamemode \
  curl \
  p7zip \
  p7zip-plugins \
  unzip
```

The `freeworld` codec/driver packages require the appropriate RPM Fusion repositories. The setup helper reports missing packages but never installs or changes repositories. Review and approve any package operation separately.

Do not diagnose an old kernel fault as the current game failure without matching timestamps.

## 4. Confirm a Windows 11 Proton prefix

FSR 4/FG on this stack was tested with a Win11 prefix identity:

```bash
grep -n '"Version"="win11"' "$PREFIX_DIR/user.reg"
```

If it is absent, use Protontricks against AppID 1091500 while the game and Steam are stopped:

```bash
protontricks 1091500 winecfg
```

Select Windows 11, close Wine configuration cleanly, then rerun the check. Do not delete or recreate an established prefix merely to change this value; CET and other mods may depend on prefix state.

## 5. Preserve CET, RED4ext, and prefix state

Before touching the game directory, record the existing proxy hashes:

```bash
for proxy in winmm.dll version.dll dbghelp.dll; do
  if [[ -f "$GAME_DIR/$proxy" ]]; then
    sha256sum "$GAME_DIR/$proxy"
  fi
done

sha256sum \
  "$PREFIX_DIR/user.reg" \
  "$PREFIX_DIR/system.reg" \
  "$PREFIX_DIR/userdef.reg"
```

The helper backs up files it will modify and records the three proxy and registry hashes as references. It does not edit registry files. It refuses to proceed when these conflicting root injectors are present:

```text
fakenvapi.dll
_nvngx.dll
nvapi64.dll
nvapi64-proxy.dll
dlss-enabler.dll
OptiScaler.dll
```

Resolve such files deliberately. Do not blindly delete them: identify which mod installed each one and preserve a copy outside the game tree.

`plugins/OptiPatcher.asi` is a known conflict for this route. The helper moves it into the managed profile and records its original location for rollback.

## 6. Obtain the pinned artifacts

The tested manifest is `config/tested-2026-07-31.sha256`.

### OptiScaler

Required archive:

```text
OptiScaler_v0.10.0-pre1_20260731.7z
SHA-256: 13158a211025c2efadd480215da4f01e3885cedec53f559ab2c6dee65333c075
Build: 0.10.0-pre1, c59238d2, 20260731_051504
```

The nightly release is rolling, so the original archive may no longer be attached to the current nightly URL. Obtain it only from a legitimate OptiScaler channel and let the helper enforce the hash.

### DLSS Enabler

Required archive:

```text
DLSS Enabler 4.8.13.5 TRUNK.zip
SHA-256: 5650bff44cbac1dbf0c20be5e047db381b7f36562855257b41c11db1817fe604
Archive member: version.dll
Member SHA-256: bc879197566b9ef9a0b7494c95409e1a3c18b268bddb3a426d218470564b2a19
```

The member is copied under the filename `dlss-enabler-headless.dll`; the existing Cyberpunk `version.dll` is never replaced.

### NVIDIA Streamline

The helper downloads the fixed official release unless an offline archive is supplied:

```text
https://github.com/NVIDIA-RTX/Streamline/releases/download/v2.7.32/streamline-sdk-v2.7.32.zip
SHA-256: 67f721078abcf98fa74379ff97ead5fb14f07a514c808b62eebc364cd961f79e
```

Review the upstream license terms before use.

## 7. Inspect the host with the helper

```bash
./scripts/cyberpunk-fsr4-mfg doctor \
  --steam-library "$STEAM_LIBRARY" \
  --game-dir "$GAME_DIR" \
  --prefix-dir "$PREFIX_DIR"
```

The doctor is read-only. Resolve missing paths, non-Win11 prefix state, or conflicting injectors before continuing.

## 8. Import and verify artifacts

```bash
./scripts/cyberpunk-fsr4-mfg fetch \
  --steam-library "$STEAM_LIBRARY" \
  --optiscaler-archive '/path/to/OptiScaler_v0.10.0-pre1_20260731.7z' \
  --enabler-archive '/path/to/DLSS Enabler 4.8.13.5 TRUNK.zip'
```

For an offline Streamline archive, add:

```text
--streamline-archive /path/to/streamline-sdk-v2.7.32.zip
```

`fetch` writes only to the user cache. It verifies the three archives, extracts into a temporary directory, validates every required payload, and then promotes the extraction.

Newer artifacts must be isolated:

```bash
./scripts/cyberpunk-fsr4-mfg fetch \
  --channel candidate \
  --allow-unvalidated \
  --optiscaler-archive /path/to/newer-build.7z
```

Candidate mode records hashes but cannot install anything.

## 9. Review and apply the install

First run the dry plan:

```bash
./scripts/cyberpunk-fsr4-mfg install \
  --steam-library "$STEAM_LIBRARY" \
  --game-dir "$GAME_DIR" \
  --prefix-dir "$PREFIX_DIR"
```

Stop Steam and apply:

```bash
./scripts/cyberpunk-fsr4-mfg install \
  --steam-library "$STEAM_LIBRARY" \
  --game-dir "$GAME_DIR" \
  --prefix-dir "$PREFIX_DIR" \
  --apply
```

If Steam must remain open, `--force-steam-running` is an explicit override. The helper still refuses while Cyberpunk is running and never edits Steam configuration.

The install does the following:

1. Creates a timestamped restore manifest and backs up every target it will replace.
2. Records hashes for the protected proxies, prefix registry, and original Streamline set.
3. Installs OptiScaler as `wininet.dll` with its matching FFX/XeSS support files.
4. Installs Enabler as `dlss-enabler-headless.dll`.
5. Merges `config/OptiScaler.mfg.ini` into the pinned full OptiScaler template.
6. Creates a user-owned runtime profile containing the launcher, original Streamline copies, and staged 2.7.32 files.
7. Leaves Cyberpunk's original Streamline files in the game directory while the game is not running.

Once the restore manifest is complete, any later install failure triggers automatic recovery. The helper restores the recorded pre-install targets and moves the incomplete managed profile into that backup for inspection instead of silently leaving a half-installed stack.

## 10. Set Steam launch options

Print the path-correct line:

```bash
./scripts/cyberpunk-fsr4-mfg print-launch-options
```

The reference form is:

```text
WINEDLLOVERRIDES="winmm,version=n,b" PROTON_ENABLE_WAYLAND=1 PROTON_NO_ESYNC=1 PROTON_NO_FSYNC=1 PROTON_USE_NTSYNC=1 ionice -c2 -n4 gamemoderun "/path/to/profile/launch-mfg" %command% --launcher-skip -modded
```

The launcher appends `wininet=n,b`, exports `PROTON_FSR4_UPGRADE=1`, stages Streamline 2.7.32, starts the game, and restores the originals on normal exit or signal.

Select GE-Proton10-30 in Steam's Compatibility tab. If adapting to another Proton version, preserve the entire prefix first and repeat the qualification ladder.

## 11. Set Cyberpunk and OptiScaler

In Cyberpunk:

- use the 2560x1440 center display and confirm its actual refresh rate;
- select DLSS as the exposed input if required by the Streamline path;
- leave Cyberpunk's native FSR frame generation disabled for the MFG test;
- begin without ray tracing;
- disable other performance overlays during first validation.

The installed OptiScaler values are:

```ini
[Upscalers]
Dx12Upscaler=ffx

[FrameGen]
Enabled=true
FGInput=nvngxfg
FGOutput=nvngxfg
FTInput=0

[DLSSG]
OverrideInterpolationCount=2
OverrideForceDMFG=false
DisableHudless=true
```

`OverrideInterpolationCount=2` means effective 3x. Do not begin at 4x. Normal-use logging is disabled; enable `LogToFile=true`, `LogLevel=0`, and `LogToNGX=true` only for a bounded reproduction.

## 12. Qualification ladder

After each step, stop if there is a crash, hang, visual corruption, missing mod loader, or Streamline restoration failure:

1. Cold start to the title screen.
2. Open the OptiScaler overlay and confirm FSR 4.1.1 and the Enabler FG route.
3. Load a save and stand still for one minute.
4. Move through a repeatable scene and inspect HUD edges.
5. Run the built-in benchmark at no RT.
6. Return from live gameplay to the main menu.
7. Exit the game and verify the original Streamline hashes.
8. Repeat with RT Ultra.
9. Treat Path Tracing as a separate test.
10. Test 4x only after all previous steps pass at 3x.

Returning to the main menu is a mandatory acceptance test. It exposed the final resource-lifetime crash even after x4 gameplay appeared stable.

## 13. Verify the installed state

```bash
./scripts/cyberpunk-fsr4-mfg verify \
  --steam-library "$STEAM_LIBRARY" \
  --game-dir "$GAME_DIR" \
  --prefix-dir "$PREFIX_DIR"
```

Verification covers the pinned loader/support DLL hashes, at-rest original Streamline files, protected proxy hashes, prefix-registry hashes, Win11 identity, and critical MFG settings.

If a run fails, collect only relevant evidence:

```bash
tail -n 250 "$GAME_DIR/OptiScaler.log"
journalctl -b -k --since '-10 minutes' --no-pager | \
  grep -Ei 'amdgpu|fault|reset|timeout|hang'
```

Sanitize paths, account identifiers, and unrelated mod information before sharing logs publicly.

## 14. Roll back

Stop Cyberpunk and Steam. Preview the current rollback:

```bash
./scripts/cyberpunk-fsr4-mfg rollback
```

Apply it:

```bash
./scripts/cyberpunk-fsr4-mfg rollback --apply
```

Or select a timestamp explicitly:

```bash
./scripts/cyberpunk-fsr4-mfg rollback --backup 20260731T190000Z --apply
```

Rollback restores pre-install files, removes only files recorded as absent before install, restores `OptiPatcher.asi` when applicable, and moves the retired managed profile into the backup instead of deleting it. Files displaced during rollback are preserved for diagnosis.

After a successful rollback, the helper retires the `current` pointer into that backup. Repeating the same rollback therefore requires an explicit `--backup ID` and a fresh review of the plan.

The helper never modifies or restores Steam's VDF files, game saves, or the entire Proton prefix.
