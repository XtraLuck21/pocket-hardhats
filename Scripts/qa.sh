#!/bin/bash
# Run from a signed-in macOS desktop after building dist/Pocket Hardhats.app.
# Live metadata is never needed unless --live is explicitly supplied.
set -euo pipefail
cd "$(dirname "$0")/.."
case "${1:-}" in
  ""|--live) ;;
  *) echo 'usage: Scripts/qa.sh [--live]' >&2; exit 64 ;;
esac
app="$PWD/dist/Pocket Hardhats.app"
plist="$app/Contents/Info.plist"
plutil -lint "$plist"
test "$(plutil -extract CFBundleDisplayName raw "$plist")" = "Pocket Hardhats"
test "$(plutil -extract CFBundleIdentifier raw "$plist")" = "local.pockethardhats.companion"
for key in CFBundleShortVersionString CFBundleVersion; do
    test "$(plutil -extract "$key" raw "$plist")" = "$(plutil -extract "$key" raw Scripts/Info.plist)" || {
        echo "Stale application bundle ($key). Rebuild before running QA." >&2
        exit 1
    }
done
for lang in en zh-Hans; do
    strings="$app/Contents/Resources/$lang.lproj/InfoPlist.strings"
    plutil -lint "$strings"
    name="Pocket Hardhats"
    if [[ "$lang" == "zh-Hans" ]]; then name="口袋工地"; fi
    test "$(plutil -extract CFBundleDisplayName raw "$strings")" = "$name"
done
test "$(plutil -extract LSUIElement raw "$plist")" = false
binary="$app/Contents/MacOS/$(plutil -extract CFBundleExecutable raw "$plist")"
test -x "$binary"
codesign --verify --strict "$app"
mkdir -p .build-qa
previews="$(mktemp -d "$PWD/.build-qa/render.XXXXXX")"
POCKETHARDHATS_QA_VISUALS=1 CODEX_HOME="$previews" Scripts/swift-local test --scratch-path .build-qa
if CODEX_HOME="$previews" "$binary" --probe; then
  echo 'An unscoped probe should have been rejected' >&2
  exit 1
else
  test "$?" = 64
fi
# A retired preview shortcut must not open the user's local sessions.
if CODEX_HOME="$previews" "$binary" --demo; then
  exit 1
else
  test "$?" = 64
fi
CODEX_HOME="$previews" "$binary" --smoke-test
CODEX_HOME="$previews" "$binary" --smoke-test --reduce-motion --language zh-Hans -PocketHardhats.showInDock NO
# Exercise the real provider's UI with synthetic records, including a scrolling list.
mkdir "$previews/checkpoint"
sqlite3 "$previews/checkpoint/state_5.sqlite" <<'SQL'
PRAGMA journal_mode=WAL;
CREATE TABLE projects(id TEXT PRIMARY KEY,name TEXT);
CREATE TABLE project_roots(project_id TEXT,path TEXT);
INSERT INTO projects VALUES ('studio','Design Studio');
INSERT INTO project_roots VALUES ('studio','/qa/fixture');
CREATE TABLE threads(id TEXT PRIMARY KEY,cwd TEXT,name TEXT,agent_nickname TEXT,updated_at INTEGER, archived INTEGER);
WITH RECURSIVE ids(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM ids WHERE i<30)
INSERT INTO threads SELECT i, '/qa/fixture', '检查很长的任务名在窄窗口中的截断效果及状态显示 '||i,
NULL, strftime('%s','now')-i, 0 FROM ids;
ALTER TABLE threads ADD COLUMN agent_path TEXT;
UPDATE threads SET agent_path='/root/agent-'||id WHERE id IN ('2','3','5');
CREATE TABLE thread_spawn_edges(child_thread_id TEXT PRIMARY KEY, parent_thread_id TEXT NOT NULL, status TEXT NOT NULL);
INSERT INTO thread_spawn_edges VALUES ('2','1','active'), ('3','1','active'), ('5','1','completed');
UPDATE threads SET id='00000000-0000-4000-8000-000000000001' WHERE id='1';
UPDATE thread_spawn_edges SET parent_thread_id='00000000-0000-4000-8000-000000000001' WHERE parent_thread_id='1';
CREATE TABLE thread_read_receipts(thread_id TEXT PRIMARY KEY NOT NULL,first_unread_turn TEXT,
  revision TEXT NOT NULL,last_published_turn TEXT);
INSERT INTO thread_read_receipts VALUES ('5','t','v1','t');
PRAGMA wal_checkpoint(TRUNCATE);
SQL
sqlite3 "$previews/checkpoint/thread_history_1.sqlite" <<'SQL'
PRAGMA journal_mode=WAL;
CREATE TABLE thread_turns(thread_id TEXT,turn_id TEXT,rollout_ordinal INTEGER,
  status TEXT,started_at INTEGER,completed_at INTEGER);
CREATE TABLE thread_items(thread_id TEXT,turn_id TEXT,rollout_ordinal INTEGER,
  item_type TEXT,created_at_ms INTEGER,started_at_ms INTEGER,completed_at_ms INTEGER);
WITH RECURSIVE ids(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM ids WHERE i<30)
INSERT INTO thread_turns SELECT i,'t',1,
  CASE WHEN i<4 THEN 'inProgress' WHEN i=4 THEN 'failed' ELSE 'completed' END,
  strftime('%s','now')-30,CASE WHEN i>=4 THEN strftime('%s','now')-10 END FROM ids;
INSERT INTO thread_items SELECT thread_id,'t',2,
  CASE thread_id WHEN '1' THEN 'webSearch' WHEN '2' THEN 'fileChange' ELSE 'commandExecution' END,
  started_at*1000, started_at*1000, NULL FROM thread_turns WHERE status='inProgress';
UPDATE thread_turns SET thread_id='00000000-0000-4000-8000-000000000001' WHERE thread_id='1';
UPDATE thread_items SET thread_id='00000000-0000-4000-8000-000000000001' WHERE thread_id='1';
PRAGMA wal_checkpoint(TRUNCATE);
SQL
# Reproduce a fully checkpointed, closed Codex without WAL/SHM files.
cp "$previews/checkpoint/"*.sqlite "$previews/"
original="$(shasum "$previews"/*.sqlite*)"
fixture="$(CODEX_HOME="$previews" "$binary" --probe --project /qa/fixture)"
for expected in 'projects=1 workers=30 running=3' researching=1 implementing=0 testing=0 waiting=0 idle=26 error=1 unknown=0 genericRunning=2 ready=0 thinking=0 generating=0; do
  grep -Fxq "$expected" <<< "$fixture" || { echo "Missing $expected in synthetic probe output" >&2; echo "$fixture" >&2; exit 1; }
done
CODEX_HOME="$previews" "$binary" --interaction-test --project /qa/fixture
CODEX_HOME="$previews" "$binary" --interaction-test --project /qa/fixture --reduce-motion --language zh-Hans --test-label-gap
test "$original" = "$(shasum "$previews"/*.sqlite*)"
# Keep read receipts isolated from the original WAL capture and from live settings.
receipts="$previews/receipts"
mkdir "$receipts"
sqlite3 "$receipts/state_5.sqlite" <<'SQL'
CREATE TABLE threads(id TEXT PRIMARY KEY,cwd TEXT,name TEXT,agent_nickname TEXT,updated_at INTEGER,archived INTEGER);
INSERT INTO threads VALUES ('qa','/qa/ready','PRIVATE_FIXTURE_NAME',NULL,1000,0);
CREATE TABLE thread_read_receipts(thread_id TEXT PRIMARY KEY NOT NULL,first_unread_turn TEXT,
  revision TEXT NOT NULL,last_published_turn TEXT);
INSERT INTO thread_read_receipts VALUES ('qa','latest','v1','latest');
SQL
sqlite3 "$receipts/thread_history_1.sqlite" <<'SQL'
CREATE TABLE thread_turns(thread_id TEXT,turn_id TEXT,rollout_ordinal INTEGER,status TEXT,started_at INTEGER,completed_at INTEGER);
CREATE TABLE thread_items(thread_id TEXT,turn_id TEXT,rollout_ordinal INTEGER,item_type TEXT,
  created_at_ms INTEGER,started_at_ms INTEGER,completed_at_ms INTEGER);
INSERT INTO thread_turns VALUES ('qa','prior',1,'completed',100,141),('qa','latest',2,'completed',200,235);
SQL
checkReadyCount() {
  local before output
  before="$(shasum "$receipts"/*.sqlite*)"
  output="$(CODEX_HOME="$receipts" "$binary" --probe --project /qa/ready)"
  test "$before" = "$(shasum "$receipts"/*.sqlite*)"
  grep -Fxq 'projects=1 workers=1 running=0' <<< "$output"
  grep -Fxq 'waiting=0' <<< "$output"
  grep -Fxq 'idle=1' <<< "$output"
  grep -Fxq "ready=$1" <<< "$output" || { echo "Expected ready=$1 in receipt probe" >&2; exit 1; }
  if grep -Fq PRIVATE_FIXTURE_NAME <<< "$output"; then
    echo 'Session name leaked in aggregate diagnostics' >&2
    exit 1
  fi
}
checkReadyCount 1
sqlite3 "$receipts/state_5.sqlite" "UPDATE thread_read_receipts SET first_unread_turn='prior', revision='v2';"
checkReadyCount 1
sqlite3 "$receipts/state_5.sqlite" "UPDATE thread_read_receipts SET first_unread_turn=NULL, revision='v3';"
checkReadyCount 0
sqlite3 "$receipts/state_5.sqlite" "UPDATE thread_read_receipts SET first_unread_turn='prior', last_published_turn='prior', revision='v4';"
checkReadyCount 0
# A completed child receipt cannot promote or expand an inactive family.
# A real main receipt on the same recent row must still bring back its children.
sqlite3 "$receipts/state_5.sqlite" <<'SQL'
UPDATE thread_read_receipts SET first_unread_turn='latest',last_published_turn='latest',revision='v5';
INSERT INTO threads VALUES ('parent','/qa/ready','P',NULL,1,0),('sibling','/qa/ready','S',NULL,2,0);
WITH RECURSIVE series(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM series WHERE i<29)
INSERT INTO threads SELECT i,'/qa/ready','Other',NULL,100+i,0 FROM series;
CREATE TABLE thread_spawn_edges(child_thread_id TEXT PRIMARY KEY,parent_thread_id TEXT NOT NULL,status TEXT NOT NULL);
INSERT INTO thread_spawn_edges VALUES ('qa','parent','completed'),('sibling','parent','completed');
SQL
sqlite3 "$receipts/thread_history_1.sqlite" <<'SQL'
INSERT INTO thread_turns VALUES ('parent','t',1,'completed',110,120),('sibling','t',1,'completed',80,90);
SQL
familyHash="$(shasum "$receipts"/*.sqlite*)"
family="$(CODEX_HOME="$receipts" "$binary" --probe --project /qa/ready)"
grep -Fxq 'projects=1 workers=30 running=0' <<< "$family"
grep -Fxq 'ready=0' <<< "$family"
test "$familyHash" = "$(shasum "$receipts"/*.sqlite*)"
sqlite3 "$receipts/state_5.sqlite" "DELETE FROM thread_spawn_edges WHERE child_thread_id='qa'; INSERT INTO thread_spawn_edges VALUES ('parent','qa','completed');"
familyHash="$(shasum "$receipts"/*.sqlite*)"
family="$(CODEX_HOME="$receipts" "$binary" --probe --project /qa/ready)"
grep -Fxq 'projects=1 workers=32 running=0' <<< "$family"
grep -Fxq 'ready=1' <<< "$family"
test "$familyHash" = "$(shasum "$receipts"/*.sqlite*)"
echo 'Read receipts passed with unchanged lifecycle and database hashes'
# Use a separate writable test fixture to trigger WAL updates during the read-only watch.
# The test lasts less than one fallback poll interval. Only watch events can trigger the change.
watchHome="$previews/checkpoint"
watchLog="$previews/watch.log"
CODEX_HOME="$watchHome" "$binary" --watch --project /qa/fixture --seconds 5 > "$watchLog" &
watchPid=$!
for ((i=0; i<20; i++)); do
  if grep -Fq 'activeSessions=1 workers=30 running=3 ended=26' "$watchLog"; then break; fi
  sleep 0.1
done
sqlite3 "$watchHome/thread_history_1.sqlite" "UPDATE thread_turns SET status='completed', completed_at=strftime('%s','now') WHERE status='inProgress';"
wait "$watchPid"
cat "$watchLog"
grep -Fq 'health=ready sessions=27 activeSessions=1 workers=30 running=3 ended=26' "$watchLog"
grep -Fq 'health=ready sessions=27 activeSessions=0 workers=30 running=0 ended=29' "$watchLog"
# Global mode must follow a split history key, even when the visible ID still has a finished turn.
cross="$previews/cross"
mkdir -p "$cross"
sqlite3 "$cross/state_5.sqlite" <<'SQL'
CREATE TABLE threads(id TEXT PRIMARY KEY,cwd TEXT,name TEXT,agent_nickname TEXT,updated_at INTEGER,archived INTEGER,rollout_path TEXT);
INSERT INTO threads VALUES ('one','/qa/local','A',NULL,1,0,NULL),
('11111111-aaaa-4000-8000-111111111111','/qa/other','B',NULL,2,0,
'/mock/rollout-2026-12-22T13-10-20-11111111-aaaa-4000-8000-111111111111_22222222-bbbb-4000-8000-222222222222.jsonl');
SQL
sqlite3 "$cross/thread_history_1.sqlite" <<'SQL'
CREATE TABLE thread_turns(thread_id TEXT,turn_id TEXT,rollout_ordinal INTEGER,status TEXT,started_at INTEGER,completed_at INTEGER);
CREATE TABLE thread_items(thread_id TEXT,turn_id TEXT,rollout_ordinal INTEGER,item_type TEXT,created_at_ms INTEGER,started_at_ms INTEGER,completed_at_ms INTEGER);
INSERT INTO thread_turns VALUES ('one','1',1,'inProgress',strftime('%s','now')-5,NULL),
('11111111-aaaa-4000-8000-111111111111','2',30,'interrupted',100,102),
('22222222-bbbb-4000-8000-222222222222','3',1,'inProgress',strftime('%s','now')-5,NULL);
SQL
CODEX_HOME="$cross" "$binary" --probe-all | grep -Fx 'health=ready activeProjects=2 activeSessions=2 running=2'
# Register both roots as one project without changing either active session.
sqlite3 "$cross/state_5.sqlite" <<'SQL'
CREATE TABLE projects(id TEXT PRIMARY KEY,name TEXT);
CREATE TABLE project_roots(project_id TEXT,path TEXT);
INSERT INTO projects VALUES ('studio','Design Studio');
INSERT INTO project_roots VALUES ('studio','/qa/local'), ('studio','/qa/other');
SQL
CODEX_HOME="$cross" "$binary" --probe-all | grep -Fx 'health=ready activeProjects=1 activeSessions=2 running=2'
sqlite3 "$cross/thread_history_1.sqlite" "UPDATE thread_turns SET status='completed',completed_at=strftime('%s','now') WHERE turn_id='3';"
CODEX_HOME="$cross" "$binary" --probe-all | grep -Fx 'health=ready activeProjects=1 activeSessions=1 running=1'
# A structured question remains visible while the agent continues other work.
sqlite3 "$cross/thread_history_1.sqlite" <<'SQL'
ALTER TABLE thread_items ADD COLUMN item_json TEXT;
INSERT INTO thread_items VALUES ('one','1',5,'agentMessage',strftime('%s','now')*1000,NULL,NULL,
    '{"delivery":"async","questions":[{"title":"Choose","options":null}]}'),
    ('one','1',6,'commandExecution',strftime('%s','now')*1000,NULL,NULL,NULL);
SQL
CODEX_HOME="$cross" "$binary" --interaction-test --project /qa/local --expect-input
CODEX_HOME="$cross" "$binary" --interaction-test --project /qa/local --expect-input --language zh-Hans
sqlite3 "$cross/thread_history_1.sqlite" "INSERT INTO thread_items VALUES ('one','1',7,'userMessage',strftime('%s','now')*1000,NULL,NULL,NULL)"
CODEX_HOME="$cross" "$binary" --probe --project /qa/local | grep -Fx 'waiting=0'
CODEX_HOME="$previews" "$binary" --preview "$previews"
chinese="$previews/zh-Hans"
CODEX_HOME="$previews" "$binary" --preview "$chinese" --language zh-Hans
scenes=(light dark collapsed attention idle working team team-dark team-compact settings settings-dark animals animals-dark settings-animals)
for folder in "$previews" "$chinese"; do
  test -s "$folder/crew.gif"
  test -s "$folder/team.gif"
  test -s "$folder/team-dark.gif"
  test -s "$folder/animals.gif"
  test -s "$folder/animals-dark.gif"
  for scene in "${scenes[@]}"; do
    png="$folder/$scene.png"
    test -s "$png"
    width="$(sips -g pixelWidth "$png" | awk '/pixelWidth:/ {print $2}')"
    case "$scene:$width" in
      settings*:440|settings*:880) ;;
      settings*:*) echo "Unexpected settings width $width in $png" >&2; exit 1 ;;
      *:720) ;;
      *) echo "Unexpected popover width $width in $png" >&2; exit 1 ;;
    esac
    if [[ "$folder" == "$chinese" ]] && cmp -s "$png" "$previews/$scene.png"; then
      echo "Identical language renders in $scene" >&2
      exit 1
    fi
  done
  test "$(shasum "$folder"/*.png | cut -d' ' -f1 | sort -u | wc -l)" -ge "${#scenes[@]}"
done
echo "Preview files in $previews"
if [[ "${1:-}" == --live ]]; then
  "$binary" --probe --project "$PWD"
fi
