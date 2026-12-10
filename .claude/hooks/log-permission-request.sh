#!/usr/bin/env bash
# PermissionRequest hook: logs every command that needed a permission
# decision, so session-close/task-close can grep real prompts instead of
# scanning the conversation from memory. Pure logging — emits no `decision`
# field, so the permission flow proceeds unchanged (never auto-allows or
# auto-denies).
input="$(cat)"

for vault in "$HOME/obsidian" "$HOME/Documents/obsidian"; do
    [ -d "$vault/system" ] && LOG="$vault/system/permission-prompts.ndjson" && break
done
[ -n "${LOG:-}" ] || exit 0

SUGGESTIONS="${LOG%.ndjson}-suggestions.ndjson"
THRESHOLD=5

python3 -c "
import json, sys, datetime, os

try:
    data = json.loads(sys.argv[1])
except Exception:
    sys.exit(0)

log_path, suggestions_path, threshold = sys.argv[2], sys.argv[3], int(sys.argv[4])
tool = data.get('tool_name', '')
command = data.get('tool_input', {}).get('command', '')

entry = {
    'ts': datetime.datetime.now().astimezone().isoformat(),
    'session_id': data.get('session_id', ''),
    'tool_name': tool,
    'command': command,
    'file_path': data.get('tool_input', {}).get('file_path', ''),
}
entry = {k: v for k, v in entry.items() if v}
with open(log_path, 'a') as f:
    f.write(json.dumps(entry) + '\n')

# Recurrence detection: suggest allowlist patterns for frequently-prompted commands
if not tool or not command:
    sys.exit(0)

# Build a prefix key for grouping (first 2-3 tokens of the command)
parts = command.split()
if not parts:
    sys.exit(0)
if len(parts) >= 2 and parts[0] in ('git', 'gh', 'gcloud', 'tmux', 'ssh', 'kubectl', 'docker', 'helm', 'bq', 'gsutil', 'operon', 'hunk'):
    prefix = ' '.join(parts[:2])
else:
    prefix = parts[0]
pattern_key = f'Bash({prefix} *)'

# Count how many times this prefix has appeared in the log
count = 0
if os.path.exists(log_path):
    with open(log_path) as f:
        for line in f:
            if not line.strip():
                continue
            try:
                rec = json.loads(line)
            except Exception:
                continue
            c = rec.get('command', '')
            rparts = c.split()
            if not rparts:
                continue
            if len(rparts) >= 2 and rparts[0] in ('git', 'gh', 'gcloud', 'tmux', 'ssh', 'kubectl', 'docker', 'helm', 'bq', 'gsutil', 'operon', 'hunk'):
                rpfx = ' '.join(rparts[:2])
            else:
                rpfx = rparts[0]
            if rpfx == prefix:
                count += 1

if count < threshold:
    sys.exit(0)

# Skip a pattern that is already pending, archived (reviewed and rejected or
# accepted at session close), or already in an allowlist. Without the archive
# and allowlist checks, clearing the suggestions file makes every pattern come
# back at the next prompt, because the count above is cumulative.
already_suggested = False
sys_dir = os.path.dirname(suggestions_path)
archive_path = os.path.join(sys_dir, '.archive', os.path.basename(suggestions_path))
allow_paths = [os.path.join(sys_dir, n) for n in ('claude-permissions.json', 'claude-project-permissions.json')]
for p in [suggestions_path, archive_path] + allow_paths:
    if os.path.exists(p):
        with open(p) as f:
            if pattern_key in f.read():
                already_suggested = True
                break

if not already_suggested:
    suggestion = {
        'ts': datetime.datetime.now().astimezone().isoformat(),
        'pattern': pattern_key,
        'count': count,
        'sample': command[:200],
    }
    with open(suggestions_path, 'a') as f:
        f.write(json.dumps(suggestion) + '\n')
" "$input" "$LOG" "$SUGGESTIONS" "$THRESHOLD" 2>/dev/null

exit 0
