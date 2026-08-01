#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
helper="$repo_root/scripts/cyberpunk-fsr4-mfg"
test_root=$(mktemp -d --tmpdir cyberpunk-fsr4-mfg-test.XXXXXXXX)

cleanup() {
    find "$test_root" -depth -delete 2>/dev/null || true
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
    exit 1
}

assert_file() {
    [[ -f "$1" ]] || fail "expected file: $1"
}

assert_absent() {
    [[ ! -e "$1" ]] || fail "expected absence: $1"
}

assert_content() {
    local expected=$1
    local file=$2
    [[ "$(<"$file")" == "$expected" ]] || fail "unexpected content in $file"
}

sha_line() {
    local file=$1
    local logical=$2
    printf '%s  %s\n' "$(sha256sum -- "$file" | awk '{print $1}')" "$logical"
}

steam_library="$test_root/Steam Library/steamapps"
game_dir="$steam_library/common/Cyberpunk 2077/bin/x64"
prefix_dir="$steam_library/compatdata/1091500/pfx"
profile_dir="$test_root/User Data/cyberpunk-fsr4-mfg"
cache_dir="$test_root/Cache/cyberpunk-fsr4-mfg"
backup_root="$test_root/State/cyberpunk-fsr4-mfg/backups"
source_root="$test_root/Sources"
manifest="$test_root/tested.sha256"

mkdir -p -- "$game_dir/plugins" "$prefix_dir" "$source_root/opt/OptiScaler" \
    "$source_root/enabler" "$source_root/streamline/bin/x64"
printf 'fixture executable\n' > "$game_dir/Cyberpunk2077.exe"
printf 'old wininet\n' > "$game_dir/wininet.dll"
printf 'optipatcher\n' > "$game_dir/plugins/OptiPatcher.asi"
printf 'WINE REGISTRY Version 2\n"Version"="win11"\n' > "$prefix_dir/user.reg"
printf 'system registry\n' > "$prefix_dir/system.reg"
printf 'userdef registry\n' > "$prefix_dir/userdef.reg"
printf '"AppState"\n{\n  "buildid" "20383525"\n}\n' > "$steam_library/appmanifest_1091500.acf"

streamline_files=(
    sl.common.dll sl.dlss.dll sl.dlss_d.dll sl.dlss_g.dll
    sl.interposer.dll sl.nis.dll sl.pcl.dll sl.reflex.dll
)
for file in "${streamline_files[@]}"; do
    printf 'original-%s\n' "$file" > "$game_dir/$file"
    printf 'staged-%s\n' "$file" > "$source_root/streamline/bin/x64/$file"
done
for file in winmm.dll version.dll dbghelp.dll; do
    printf 'protected-%s\n' "$file" > "$game_dir/$file"
done

printf 'optiscaler loader\n' > "$source_root/opt/OptiScaler.dll"
cat > "$source_root/opt/OptiScaler.ini" <<'EOF'
[Upscalers]
Dx12Upscaler=auto
[FrameGen]
Enabled=false
FGInput=nofg
FGOutput=nofg
FTInput=auto
[FSRFG]
AllowAsync=auto
UseMutexForSwapchain=auto
[DLSSG]
OverrideInterpolationCount=auto
OverrideForceDMFG=auto
DisableHudless=auto
[OptiFG]
DisableHUDFix=auto
HUDFix=auto
[FSR]
UpscalerIndex=auto
FGIndex=auto
Fsr4Update=auto
Fsr4ForceEnableInt8=auto
Fsr4EnableWatermark=auto
FsrAgilitySDKUpgrade=auto
[Menu]
ShowFps=auto
FpsOverlayType=auto
[Spoofing]
SpoofHAGS=auto
[Plugins]
LoadAsiPlugins=auto
[Log]
LogToFile=auto
LogToNGX=auto
EOF

opt_payloads=(
    amd_fidelityfx_loader_dx12.dll
    amd_fidelityfx_upscaler_dx12.dll
    amd_fidelityfx_framegeneration_dx12.dll
    amd_fidelityfx_vk.dll
    libxell.dll
    libxess.dll
    libxess_dx11.dll
    libxess_fg.dll
)
for file in "${opt_payloads[@]}"; do
    printf 'payload-%s\n' "$file" > "$source_root/opt/OptiScaler/$file"
done
printf 'enabler\n' > "$source_root/enabler/version.dll"

opt_archive="$source_root/OptiScaler fixture.7z"
enabler_archive="$source_root/DLSS Enabler fixture.zip"
streamline_archive="$source_root/Streamline fixture.zip"
(cd "$source_root/opt" && 7z a -bd -y "$opt_archive" . >/dev/null)
(cd "$source_root/enabler" && zip -q "$enabler_archive" version.dll)
(cd "$source_root/streamline" && zip -qr "$streamline_archive" bin)

{
    sha_line "$opt_archive" 'archives/OptiScaler_v0.10.0-pre1_20260731.7z'
    sha_line "$enabler_archive" 'archives/DLSS Enabler 4.8.13.5 TRUNK.zip'
    sha_line "$streamline_archive" 'archives/streamline-sdk-v2.7.32.zip'
    sha_line "$source_root/opt/OptiScaler.dll" 'optiscaler/OptiScaler.dll'
    sha_line "$source_root/opt/OptiScaler.ini" 'optiscaler/OptiScaler.ini'
    for file in "${opt_payloads[@]}"; do
        sha_line "$source_root/opt/OptiScaler/$file" "optiscaler/OptiScaler/$file"
    done
    sha_line "$source_root/enabler/version.dll" 'enabler/version.dll'
    for file in "${streamline_files[@]}"; do
        sha_line "$source_root/streamline/bin/x64/$file" "streamline/bin/x64/$file"
    done
} > "$manifest"

common_args=(
    --manifest "$manifest"
    --steam-library "$steam_library"
    --game-dir "$game_dir"
    --prefix-dir "$prefix_dir"
    --profile-dir "$profile_dir"
    --artifact-cache "$cache_dir"
    --backup-root "$backup_root"
)

"$helper" fetch "${common_args[@]}" \
    --optiscaler-archive "$opt_archive" \
    --enabler-archive "$enabler_archive" \
    --streamline-archive "$streamline_archive"

# A bad archive must fail closed without replacing the verified cache.
printf 'not an archive\n' > "$test_root/bad.zip"
if ARTIFACT_CACHE="$test_root/Other Cache" "$helper" fetch "${common_args[@]}" \
    --artifact-cache "$test_root/Other Cache" \
    --optiscaler-archive "$opt_archive" \
    --enabler-archive "$test_root/bad.zip" \
    --streamline-archive "$streamline_archive" >/dev/null 2>&1; then
    fail 'hash mismatch was accepted'
fi

"$helper" install "${common_args[@]}"
assert_content 'old wininet' "$game_dir/wininet.dll"

# A failure after the backup is complete must restore the live files and retire
# the incomplete profile into that backup for inspection.
chmod 0555 "$game_dir"
if "$helper" install "${common_args[@]}" --apply --force-steam-running >/dev/null 2>&1; then
    chmod 0755 "$game_dir"
    fail 'post-backup write failure was accepted'
fi
chmod 0755 "$game_dir"
assert_content 'old wininet' "$game_dir/wininet.dll"
assert_absent "$game_dir/OptiScaler.ini"
assert_absent "$profile_dir"
find "$backup_root" -mindepth 2 -maxdepth 2 -type d \
    -name managed-profile-after-failed-install -print -quit | grep -q . || \
    fail 'failed install profile was not preserved in its backup'

"$helper" install "${common_args[@]}" --apply --force-steam-running
assert_file "$profile_dir/launch-mfg"
assert_absent "$game_dir/plugins/OptiPatcher.asi"
assert_content 'protected-winmm.dll' "$game_dir/winmm.dll"
"$helper" verify "${common_args[@]}"

grep -q '^FGInput=nvngxfg$' "$game_dir/OptiScaler.ini" || fail 'MFG input was not merged'
grep -q '^OverrideInterpolationCount=2$' "$game_dir/OptiScaler.ini" || fail 'x3 override was not merged'
grep -q '^DisableHudless=true$' "$game_dir/OptiScaler.ini" || fail 'hudless fix was not merged'
grep -q '^LogToFile=false$' "$game_dir/OptiScaler.ini" || fail 'normal logging was not disabled'

checker="$test_root/check-staged.sh"
cat > "$checker" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
game_dir=$1
shift
for file in "$@"; do
    grep -q "^staged-$file$" "$game_dir/$file"
done
EOF
chmod 0755 "$checker"
"$profile_dir/launch-mfg" "$checker" "$game_dir" "${streamline_files[@]}"
for file in "${streamline_files[@]}"; do
    grep -q "^original-$file$" "$game_dir/$file" || fail "normal exit did not restore $file"
done

# A terminated wrapper must also put the originals back.
"$profile_dir/launch-mfg" bash -c 'sleep 30' &
wrapper_pid=$!
for _ in {1..50}; do
    grep -q '^staged-sl.common.dll$' "$game_dir/sl.common.dll" 2>/dev/null && break
    sleep 0.02
done
kill -TERM "$wrapper_pid"
wait "$wrapper_pid" 2>/dev/null || true
for file in "${streamline_files[@]}"; do
    grep -q "^original-$file$" "$game_dir/$file" || fail "signal exit did not restore $file"
done

tested_hash_before=$(sha256sum "$cache_dir/tested/archives/OptiScaler_v0.10.0-pre1_20260731.7z")
"$helper" fetch "${common_args[@]}" --channel candidate --allow-unvalidated \
    --optiscaler-archive "$opt_archive"
tested_hash_after=$(sha256sum "$cache_dir/tested/archives/OptiScaler_v0.10.0-pre1_20260731.7z")
[[ "$tested_hash_before" == "$tested_hash_after" ]] || fail 'candidate fetch changed tested cache'

launch_line=$("$helper" print-launch-options "${common_args[@]}")
[[ "$launch_line" == *"$profile_dir/launch-mfg"* ]] || fail 'launch options use the wrong profile path'

"$helper" rollback "${common_args[@]}"
"$helper" rollback "${common_args[@]}" --apply --force-steam-running
assert_content 'old wininet' "$game_dir/wininet.dll"
assert_file "$game_dir/plugins/OptiPatcher.asi"
assert_absent "$game_dir/dlss-enabler-headless.dll"
assert_absent "$profile_dir"
assert_content 'protected-winmm.dll' "$game_dir/winmm.dll"
assert_absent "$backup_root/current"

printf 'PASS: setup helper fixture tests\n'
