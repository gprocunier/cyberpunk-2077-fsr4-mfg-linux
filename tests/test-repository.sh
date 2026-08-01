#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)

fail() {
    printf 'FAIL: %s\n' "$*" >&2
    exit 1
}

for required in \
    README.md RUNBOOK.md JOURNAL.md ADAPTATION.md TROUBLESHOOTING.md \
    THIRD_PARTY.md docs/index.html docs/style.css docs/_config.yml \
    docs/_layouts/document.html docs/runbook.md docs/journal.md \
    docs/agent-guide.md scripts/sync_pages_docs.py \
    docs/assets/benchmark-no-rt.png \
    docs/assets/benchmark-rt-ultra.png \
    docs/assets/benchmark-path-tracing.png; do
    [[ -f "$repo_root/$required" ]] || fail "missing $required"
done

if find "$repo_root" -path "$repo_root/.git" -prune -o -type f \
    \( -iname '*.dll' -o -iname '*.exe' -o -iname '*.7z' -o -iname '*.zip' \
       -o -iname '*.dmp' -o -iname '*.mdmp' -o -iname '*.log' \) -print -quit | grep -q .; then
    fail 'a forbidden runtime artifact is present in the repository'
fi

local_home=$(printf '/home/%s' 'd00d')
local_artifact_root=$(printf '/steam/%s%s' 'code' 'x-')
credential_pattern='ghp_''[A-Za-z0-9]|github_''pat_|Authoriza''tion:|Cook''ie:'
if rg -n --hidden --glob '!.git/**' \
    "(${local_home}|${local_artifact_root}|${credential_pattern})" "$repo_root"; then
    fail 'machine-local or credential-like material is present'
fi

if ! rg -q 'unofficial fan work' "$repo_root/README.md"; then
    fail 'the required unofficial fan-work notice is missing'
fi

if ! rg -q 'DisableHudless=true' "$repo_root/config/OptiScaler.mfg.ini"; then
    fail 'the return-to-main fix is missing from the known-good config'
fi

printf 'PASS: repository policy checks\n'
