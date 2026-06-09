#!/usr/bin/env bash
# Smoke-test prune_workflows_for_flavor.py for both flavors (dry-run only).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

TMP_BASE="$(mktemp -d)"
trap 'rm -rf "$TMP_BASE"' EXIT

copy_kit() {
  local dest="$1"
  mkdir -p "$dest/.github/scripts"
  rsync -a .github/workflows/ "$dest/.github/workflows/"
  rsync -a .github/workflow-manifests/ "$dest/.github/workflow-manifests/"
  rsync -a .github/workflow-orchestrators/ "$dest/.github/workflow-orchestrators/"
  rsync -a .github/scripts/prune_workflows_for_flavor.py "$dest/.github/scripts/"
}

assert_no_file() {
  local dir="$1" pattern="$2" msg="$3"
  if compgen -G "$dir/$pattern" >/dev/null; then
    echo "FAIL: $msg (found $dir/$pattern)" >&2
    exit 1
  fi
}

assert_file() {
  local path="$1" msg="$2"
  if [ ! -f "$path" ]; then
    echo "FAIL: $msg (missing $path)" >&2
    exit 1
  fi
}

assert_grep() {
  local file="$1" pattern="$2" expect="$3" msg="$4"
  if [ "$expect" = "present" ] && ! grep -qE "$pattern" "$file"; then
    echo "FAIL: $msg (expected match in $file)" >&2
    exit 1
  fi
  if [ "$expect" = "absent" ] && grep -qE "$pattern" "$file"; then
    echo "FAIL: $msg (unexpected match in $file)" >&2
    exit 1
  fi
}

for flavor in bare expo-committed; do
  FIXTURE="$TMP_BASE/fixture-$flavor"
  copy_kit "$FIXTURE"
  cd "$FIXTURE"

  if [ "$flavor" = "expo-committed" ]; then
    printf '%s\n' '{"dependencies":{"expo":"~55.0.0"}}' > package.json
  else
    printf '%s\n' '{"dependencies":{"react-native":"0.85.2"}}' > package.json
  fi

  python3 .github/scripts/prune_workflows_for_flavor.py --flavor "$flavor" --dry-run
  python3 .github/scripts/prune_workflows_for_flavor.py --flavor "$flavor"

  assert_no_file ".github/workflows" "*-expo*.yml" "EAS workflows should be pruned for $flavor"

  if [ "$flavor" = "bare" ]; then
    assert_file ".github/workflows/rn-job-android-build-bare.yml" "bare-only workflow should remain"
    assert_grep ".github/workflows/rn.yml" "expo-native-dirs" absent "bare rn.yml should not define expo-native-dirs"
  else
    assert_no_file ".github/workflows" "rn-job-android-build-bare.yml" "bare-only workflows should be pruned for expo"
    assert_grep ".github/workflows/rn.yml" "expo-native-dirs" present "expo rn.yml should define expo-native-dirs"
  fi

  python3 .github/scripts/prune_workflows_for_flavor.py --flavor "$flavor" --dry-run
  cd "$ROOT"
  echo "OK: flavor $flavor"
done

echo "All workflow flavor prune validations passed."
