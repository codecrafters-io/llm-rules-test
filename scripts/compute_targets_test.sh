#!/usr/bin/env bash
# Tests for compute_targets.sh. Plain bash, no bats: stubs `curl` on PATH, serving
# canned GitHub "PR files" pages, then checks what lands in $OUT_ZLIST.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/bin" "$tmp/course/stage_descriptions"
cat > "$tmp/bin/curl" <<'EOF'
#!/usr/bin/env bash
page=1
for arg in "$@"; do
  if [[ "$arg" =~ [?\&]page=([0-9]+) ]]; then page="${BASH_REMATCH[1]}"; fi
done
cat "$CURL_FIXTURES/page-${page}.json"
EOF
chmod +x "$tmp/bin/curl"

fail() { echo "FAIL: $*" >&2; exit 1; }

run() {
  PATH="$tmp/bin:$PATH" \
  CURL_FIXTURES="$tmp/fixtures" \
  REPO_NAME=test OWNER_REPO=codecrafters-io/test COURSE_DIR="$tmp/course" \
  OUT_ZLIST="$tmp/targets.zlist" GITHUB_OUTPUT="$tmp/github_output" \
  EVENT_NAME=pull_request PR_NUMBER=1 GITHUB_TOKEN=x \
    bash "$here/compute_targets.sh" > "$tmp/log" 2>&1 \
    || { cat "$tmp/log" >&2; fail "script exited non-zero"; }
}

reset() {
  mkdir -p "$tmp/fixtures"
  rm -f "$tmp/fixtures"/*.json "$tmp/github_output"
  : > "$tmp/github_output"
}

targets() {
  tr '\0' '\n' < "$tmp/targets.zlist" | sed "s|^$tmp/course/||" | grep -c . || true
}

# A removed file is not linted; a modified one is.
reset
echo '[{"filename":"stage_descriptions/kept.md","status":"modified"},{"filename":"stage_descriptions/gone.md","status":"removed"}]' \
  > "$tmp/fixtures/page-1.json"
run
[[ "$(targets)" == "1" ]] || fail "removed file case: expected 1 target, got $(targets)"
[[ "$(tr '\0' '\n' < "$tmp/targets.zlist")" == "$tmp/course/stage_descriptions/kept.md" ]] \
  || fail "removed file case: expected kept.md, got $(tr '\0' '\n' < "$tmp/targets.zlist")"
grep -q 'none=false' "$tmp/github_output" || fail "removed file case: expected none=false"
echo "PASS: removed file skipped, kept file linted"

# A page of 100 with a removed file still fetches page 2.
reset
jq -n '[range(0;99) | {filename: "stage_descriptions/p1-\(.).md", status: "modified"}]
       + [{filename: "stage_descriptions/gone.md", status: "removed"}]' \
  > "$tmp/fixtures/page-1.json"
echo '[{"filename":"stage_descriptions/p2.md","status":"added"}]' > "$tmp/fixtures/page-2.json"
echo '[]' > "$tmp/fixtures/page-3.json"
run
[[ "$(targets)" == "100" ]] || fail "pagination case: expected 100 targets, got $(targets)"
grep -q 'stage_descriptions/p2.md' <(tr '\0' '\n' < "$tmp/targets.zlist") \
  || fail "pagination case: page 2 target missing"
echo "PASS: pagination continues past a page containing a removed file"

# A PR that only deletes stage files reports none=true and writes no targets.
reset
echo '[{"filename":"stage_descriptions/gone.md","status":"removed"}]' > "$tmp/fixtures/page-1.json"
run
[[ "$(targets)" == "0" ]] || fail "deletion-only case: expected 0 targets, got $(targets)"
grep -q 'none=true' "$tmp/github_output" || fail "deletion-only case: expected none=true"
echo "PASS: deletion-only PR yields none=true"
