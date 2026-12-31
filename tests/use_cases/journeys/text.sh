#!/usr/bin/env bash
# shellcheck disable=SC2154 # the variables and helpers below come from lib.sh and hostile.sh, which run.sh sources first
# The journeys of text that is not the bar's own. The names in a repository, of its branches and of its people are anybody's: some hold characters that a
# terminal obeys instead of showing them, and most are ordinary names, in every script there is.

# uc_unwanted: every character a terminal is not to get from a name, going by Unicode's own tables: what controls it, what ends a line or a paragraph, what turns
# the direction of a text. (NUL is left out: no name has it.) Last comes an escape with what makes it a colour code like the bar's own, the one that hides a
# text; when the bar has taken the escape out, [8m is left of all this.
uc_unwanted() {
  "$UC_PY" -I -c '
import sys, unicodedata as u
turns = "LRE RLE LRO RLO PDF LRI RLI FSI PDI".split()
found = [c for c in map(chr, range(1, 0x10000)) if u.category(c) in ("Cc", "Zl", "Zp") or u.bidirectional(c) in turns or c in "\u061c\u200e\u200f"]
found.remove("\x1b")
sys.stdout.buffer.write(("".join(found) + "\x1b[8m").encode())'
}

# uc_write_named: the files listed on stdin, a path|text on each line, where ^ stands for the unwanted characters, written as escapes in JSON. They are dated
# ahead, so that no refresh is due while a bar draws.
uc_write_named() {
  "$UC_PY" -I -c '
import json, os, sys
unwanted = sys.argv[1]
for line in sys.stdin.buffer.read().decode().split("\n")[:-1]:
    path, text = line.split("|", 1)
    path = path.replace("^", unwanted)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write((text.replace("^", json.dumps(unwanted)[1:-1] if text[0] in "[{" else unwanted) + "\n").encode())
    os.utime(path, (1893456000, 1893456000))' "$unwanted"
}

# uc_draw_named <plugin> <captures>: everything the plugin draws, in the five repositories
uc_draw_named() {
  local bar beats="$WS/beats-${unwanted}x"
  for bar in notes wall beats mine half; do
    UC_PAYLOAD="$TMPD/$bar.json" uc_capture "$2/$bar" uc_bar_of "$1" "$WS/$bar-${unwanted}x" HMD_HAID="haid:m${unwanted}e" HEIMDALL_HOME="$TMPD/$bar-home" HEIMDALL_MEMORY_DB="$TMPD/memory.db"
  done
  # a plugin without the tool that knows who I am goes by a variable, and the settings of a repository can set those; or by what the bar noted before
  cp -R "$1" "$UC_TMP/$2-alone"
  rm "$UC_TMP/$2-alone/bin/heimdall-identity"
  UC_PAYLOAD="$TMPD/beats.json" uc_capture "$2/alone" uc_bar_of "$UC_TMP/$2-alone" "$beats" HMD_HAID="me${unwanted}too"
  UC_PAYLOAD="$TMPD/beats.json" uc_capture "$2/before" uc_bar_of "$UC_TMP/$2-alone" "$beats" HMD_STATUSLINE_TMP="$TMPD/before"
  UC_PAYLOAD="$TMPD/beats.json" uc_capture "$2/line" uc_drawn_by "$1/sentinels/hmd-subagent-statusline.sh" "$beats" HMD_AGENT_LABEL="ro${unwanted}le"
  UC_PAYLOAD="$TMPD/beats.json" uc_capture "$2/line-model" uc_drawn_by "$1/sentinels/hmd-subagent-statusline.sh" "$beats"
  uc_capture "$2/widget" uc_in_world HMD_NOW=7 COLORTERM=truecolor "$UC_PY" -I "$1/sentinels/hmd-statusline.py" --widget <"$TMPD/beats.json"
  uc_capture "$2/rows" uc_in_world HMD_NOW=1250 COLORTERM=truecolor bash "$1/hooks/subagent-statusline.sh" <"$TMPD/tasks.json"
}

# uc_named_shows: what is to be read there, one `capture|text|what it is` a line
uc_named_shows() {
  cat <<'END'
notes|my[8mapp:to[8mpic|the repository and its branch
notes|ma[8mllory|my handle in identity.json
notes|Op[8mus|the model
notes|se[8mss|the session
notes|li[8mnt 1/3|the gate
notes|na[8mdia|a teammate on the roster
notes|⎇f[8mx|her branch
notes|co[8mder|the type of an agent
notes|[op[8mus]|its tier
notes|so[8mn(unapplied)|the tier it was to have
notes|src/a[8m.ts|the file it has claimed
notes|ta[8msk|the task another one has claimed
wall|wall-[8mx|the directory
wall|oc[8mto|my login
wall|pr[8miya|somebody on the wall
wall|⌂w[8mb|the branch she was on
wall|db[8m.ts|the file an agent has noted
beats|myapp:wo[8mrk|the working tree
beats|k[8mai|a teammate's heartbeat
beats|⎇t[8mm|the branch in it
mine|myapp:re[8ml|the branch the host names
mine|un[8mit 4[8m1|the gate heimdall noted in my home
mine|ar[8mjun|a teammate it noted
mine|⎇h[8mt|his branch
mine|sc[8mout|the agent of another tool
mine|[ge[8mm]|its model
mine|lo[8mok|what it is at
half|lint 1/3|a gate with half a character
alone|me[8mtoo|my name in a variable
before|be[8mfore|my name in a note of an earlier bar
line|ro[8mle|a subagent's label
line|1[8m/[8m3|the count beside it
line-model|Op[8mus|the model in its place
widget|1[8m/[8m3|the count in the widget
rows|hmd:co[8mder im[8mplement|a subagent's row
END
}

# uc_obeyed <capture>: the characters in it that a terminal obeys, beside the bar's own colour codes and the ends of its rows
uc_obeyed() {
  "$UC_PY" -I -c '
import json, re, sys
text = open(sys.argv[1], "rb").read().decode("utf-8", "surrogateescape")
if text.startswith("{"):   # the rows of the subagents are JSON
    text = "".join(json.loads(line)["content"] for line in text.split("\n")[:-1])
print(*sorted({"U+%04X" % ord(c) for c in re.sub(r"\x1b\[[0-9;]*m", "", text) if c in sys.argv[2][:-3] and c != "\n"}))' "$UC_TMP/$1.out" "$unwanted"
}

# uc_ids <file>: the ids in the JSON lines of the file, of tasks or of their rows
uc_ids() {
  "$UC_PY" -I -c '
import json, sys
for line in open(sys.argv[1], encoding="utf-8"):
    said = json.loads(line)
    print(*(ascii(t["id"]) for t in said.get("tasks", [said])))' "$1"
}

# "I open a repository somebody else wrote. Its name, its branch and its notes hold characters that would clear my screen, hide what follows or turn it around.
# I read the names, and my terminal does nothing."
journey_open_a_repository_whose_names_steer_the_terminal() {
  local unwanted host pool now name shows what left
  uc_world
  uc_more_tools
  host="$UC_TMP/naming-host"
  uc_beside_host "$host"
  unwanted="$(uc_unwanted)"
  # given two agents of mine at work, one of a type the repository has named
  uc_two_agents
  pool="$(sed 's/"type":"coder"/"type":"co^der"/' "$HOMED/.heimdall/agent-pool.json")"
  now="$(($(date +%s) + 600))"
  # and five repositories in directories with such names: one with notes of everything, one whose wall is all there is, one with a heartbeat, one that heimdall has
  # notes of in my home, and one with half of a character that is written as a pair, which cannot be printed at all
  uc_write_named <<END
$HOMED/.heimdall/agent-pool.json|$pool
$TMPD/tasks.json|{"columns":120,"tasks":[{"id":"t^1","name":"co^der","description":"im^plement","status":"running","startTime":1000}]}
$TMPD/notes.json|{"workspace":{"current_dir":"$WS/notes-^x","project_dir":"$WS/notes-^x","repo":{"name":"my^app"}},"model":{"display_name":"Op^us"},"session_id":"se^ss"}
$WS/notes-^x/.git/HEAD|ref: refs/heads/to^pic
$WS/notes-^x/.heimdall/identity.json|{"seed":"batsy","handle":"ma^llory"}
$WS/notes-^x/.heimdall/statusline.json|{"verdict":"deny","passed":1,"total":3,"gate":"li^\u0000nt"}
$WS/notes-^x/.heimdall/.roster-cache.json|[{"handle":"na^dia","haid":"haid:nadia","verdict":"working","branch":"f^x","age_seconds":4}]
$WS/notes-^x/.heimdall/.agent-tiers-cache.json|{"agents":[{"agent":"co^der","declared_tier":"op^us","override":{"model":"so^n"}}]}
$WS/notes-^x/.planning/ledger/claims/1.json|{"haid":"coder-1","claimed_surfaces":["src/a^.ts"],"claimed_at":"$(date -u +%Y-%m-%dT%H:%M:%SZ)","ttl_minutes":90}
$WS/notes-^x/.planning/ledger/claims/2.json|{"haid":"reviewer-1","task_ref":"ta^sk","claimed_at":"$(date -u +%Y-%m-%dT%H:%M:%SZ)","ttl_minutes":90}
$TMPD/wall.json|{"workspace":{"current_dir":"$WS/wall-^x"},"model":{"display_name":"Opus"},"session_id":"s1"}
$WS/wall-^x/.heimdall/.repo-roster-ghuser-1.json|{"login":"oc^to"}
$WS/wall-^x/.heimdall/.wall-cache.json|[{"handle":"pr^iya","haid":"haid:priya","tier":"member","last_branch":"w^b"},{"handle":"myself","haid":"haid:m^e","tier":"member"}]
$TMPD/beats.json|{"workspace":{"current_dir":"$WS/beats-^x","git_worktree":"wo^rk","repo":{"name":"myapp"}},"model":{"display_name":"Op^us"},"session_id":"s1"}
$WS/beats-^x/.heimdall/statusline.json|{"verdict":"deny","passed":"1^","total":"^3"}
$WS/beats-^x/.heimdall/team/kai.json|{"haid":"haid:kai","name":"k^ai","verdict":"working","branch":"t^m","ts":$now,"online":true}
$TMPD/before/hmd-statusline-identity-s1|{"seed":"batsy","handle":"be^fore"}
$TMPD/mine.json|{"workspace":{"current_dir":"$WS/mine-^x","repo":{"name":"myapp","branch":"re^l"}},"model":{"display_name":"Opus"},"session_id":"s1"}
$WS/mine-^x/README|mine
$TMPD/mine-home/ledger/status.json|{"repo":"$WS/mine-^x","daemon":"up","gates":[{"id":"un^it","state":"pass","detail":"4^1"}],"team":[{"user":"ar^jun","haid":"haid:arjun","branch":"h^t","state":"pass","ts":$now}]}
$TMPD/mine-home/agy-subagents/a1.json|{"id":"a1","repo":"$WS/mine-^x","role":"sc^out","model":"ge^m","description":"lo^ok"}
$TMPD/half.json|{"workspace":{"current_dir":"$WS/half-^x","repo":{"name":"myapp"}},"model":{"display_name":"Opus"},"session_id":"s1"}
$WS/half-^x/.heimdall/statusline.json|{"verdict":"deny","passed":1,"total":3,"gate":"li\ud800nt"}
END
  "$UC_PY" -I -c '
import sqlite3, sys
with sqlite3.connect(sys.argv[1]) as db:
    db.execute("CREATE TABLE memory (namespace TEXT, key TEXT, value TEXT, expires_at REAL)")
    db.execute("INSERT INTO memory VALUES (?, ?, ?, NULL)", ("swarm-file", "coder-1", "db" + sys.argv[2] + ".ts"))' "$TMPD/memory.db" "$unwanted"

  # when everything the plugin draws is drawn there
  uc_draw_named "$host" named
  # then each name can be read, and is all that is left of it
  while IFS='|' read -r name shows what; do uc_has "$UC_TMP/named/$name" "$shows" "$what is shown without what would steer my terminal"; done <<<"$(uc_named_shows)"
  for name in notes wall beats mine alone before line line-model widget rows; do
    left="$(uc_obeyed "named/$name")"
    if [ -z "$left" ]; then uc_ok "$name: nothing in it is for my terminal but the bar's own colours"; else uc_bad "$name: nothing in it is for my terminal but the bar's own colours" "$left"; fi
  done
  uc_lacks "$UC_TMP/named/wall" "myself" "and I am not on my own wall, whatever is in my name"
  # and the row of a subagent has the id it was asked for with, or Claude Code would not know whose it is
  if [ "$(uc_ids "$TMPD/tasks.json")" = "$(uc_ids "$UC_TMP/named/rows.out")" ]; then uc_ok "a subagent's row keeps its id as it is"; else uc_bad "a subagent's row keeps its id as it is" "$(uc_ids "$UC_TMP/named/rows.out")"; fi

  # and the checks are not blind: without the one function that cleans a text, not one of the names is whole
  uc_reworded "$host" "$UC_TMP/steered-host" sentinels/hmd_termcaps.py 'return _STEERING.sub("", value)' 'return value' && {
    uc_draw_named "$UC_TMP/steered-host" steered
    left=""
    while IFS='|' read -r name shows what; do
      if grep -qF -- "$shows" <<<"$(uc_plain "$UC_TMP/steered/$name.out")"; then left="$left, $what"; fi
    done <<<"$(uc_named_shows)"
    if [ -z "$left" ]; then uc_ok "mutant caught: without the cleaning not one of the names is whole"; else uc_bad "mutant not caught: without the cleaning" "still whole${left#,}"; fi
  }
  # and a directory is opened by the name it has, whatever is shown of it
  uc_reworded "$host" "$UC_TMP/lost-host" sentinels/hmd-statusline.py 'cwd = ws.get("current_dir")' 'cwd = TC.clean(ws.get("current_dir"))' && {
    UC_PAYLOAD="$TMPD/notes.json" uc_capture lost uc_bar_of "$UC_TMP/lost-host" "$WS/notes-${unwanted}x"
    uc_lacks "$UC_BASE" "1/3" "mutant caught: a bar that cleans the directory too does not find its notes"
  }
}

# "My team and I write our names in our own scripts. The bar shows them as they are written."
journey_work_with_names_in_every_script() {
  local unwanted="" host repo shows no_join=$'\342\200\214' join=$'\342\200\215' accent=$'\314\201'
  uc_world
  uc_more_tools
  host="$UC_TMP/scripts-host"
  uc_beside_host "$host"
  uc_two_agents
  repo="$WS/repo"
  # given names with an accent of their own, with joiners between their letters, from the right to the left, and wide ones
  uc_write_named <<END
$HOMED/.heimdall/agent-pool.json|$(sed 's/"type":"coder"/"type":"Łódź"/' "$HOMED/.heimdall/agent-pool.json")
$TMPD/scripts.json|{"workspace":{"current_dir":"$repo","repo":{"name":"日本語"}},"model":{"display_name":"Opus"},"session_id":"s1"}
$TMPD/tasks.json|{"columns":120,"tasks":[{"id":"t1","name":"Ελένη","description":"données 👩${join}💻","status":"running","startTime":1000}]}
$repo/.git/HEAD|ref: refs/heads/cafe$accent
$repo/.heimdall/identity.json|{"seed":"batsy","handle":"עדן"}
$repo/.heimdall/statusline.json|{"verdict":"deny","passed":1,"total":3,"gate":"نمی${no_join}شود"}
$repo/.heimdall/.roster-cache.json|[{"handle":"👩${join}💻 mei","haid":"haid:mei","verdict":"working","branch":"né","age_seconds":4}]
$repo/.planning/ledger/claims/1.json|{"haid":"coder-1","claimed_surfaces":["src/ß—x.ts"],"claimed_at":"$(date -u +%Y-%m-%dT%H:%M:%SZ)","ttl_minutes":90}
END
  # when the bar and the row of a subagent are drawn; then each name is there, byte for byte
  UC_PAYLOAD="$TMPD/scripts.json" uc_capture scripts/bar uc_bar_of "$host" "$repo"
  uc_capture scripts/rows uc_in_world HMD_NOW=1250 bash "$host/hooks/subagent-statusline.sh" <"$TMPD/tasks.json"
  for shows in "日本語:cafe$accent" "עדן" "نمی${no_join}شود 1/3" "👩${join}💻 mei" "⎇né" "Łódź" "src/ß—x.ts"; do uc_has "$UC_TMP/scripts/bar" "$shows" "$shows is shown as it is written"; done
  shows="hmd:Ελένη données 👩${join}💻"
  if "$UC_PY" "$UC_DIR/peek.py" tasks "$UC_TMP/scripts/rows.out" | grep -qF "$shows"; then uc_ok "$shows is shown as it is written"; else uc_bad "$shows is shown as it is written" "$(cat "$UC_TMP/scripts/rows.out")"; fi

  # and the checks are not blind: a cleaning that takes the joiners too breaks two of them
  uc_reworded "$host" "$UC_TMP/joinless-host" sentinels/hmd_termcaps.py '\u200e\u200f' '\u200b-\u200f' && {
    UC_PAYLOAD="$TMPD/scripts.json" uc_capture scripts/joinless uc_bar_of "$UC_TMP/joinless-host" "$repo"
    uc_lacks "$UC_BASE" "نمی${no_join}شود" "mutant caught: a bar that takes the joiners does not show the gate as it is written"
    uc_lacks "$UC_BASE" "👩${join}💻" "mutant caught: nor my teammate"
  }
}
