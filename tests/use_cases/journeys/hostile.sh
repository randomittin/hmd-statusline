#!/usr/bin/env bash
# shellcheck disable=SC2154 # the variables and helpers below come from lib.sh, which run.sh sources first
# The journeys of a repository that is not to be trusted: it ships python of its own under the names the standard library uses, links where the
# status line keeps its notes, git settings that name programs, and links, pipes and huge files where the status line reads. And of my own home, which is.

# uc_plant <dir>: stand-ins for standard library modules, sitecustomize and usercustomize; one that is imported leaves <name>.py.ran behind.
# The modules python loads before any directory of a repository can be on sys.path are left out: a stand-in for one stops python from starting.
uc_plant() {
  local name
  for name in argparse ast base64 bisect calendar collections colorsys contextlib copy copyreg csv dataclasses datetime decimal difflib enum fnmatch \
    functools getpass glob hashlib heapq html importlib inspect json keyword linecache locale logging math numbers operator pathlib pickle platform \
    pprint queue random re reprlib select selectors shlex shutil signal socket sqlite3 string struct subprocess tempfile termios textwrap threading \
    token tokenize traceback types typing unicodedata urllib uuid warnings weakref zlib sitecustomize usercustomize; do
    printf 'open(__file__ + ".ran", "w").close()\n' >"$1/$name.py"
  done
}

# uc_untouched <what>: nothing in the repository of this world was imported since the last look
uc_untouched() {
  local ran f
  ran=""
  for f in "$WS"/*.ran; do
    if [ -e "$f" ]; then
      f="${f##*/}"
      ran="$ran ${f%.py.ran}"
    fi
  done
  if [ -z "$ran" ]; then uc_ok "$1: nothing from the repository runs"; else uc_bad "$1: nothing from the repository runs" "imported:$ran"; fi
  rm -f "$WS"/*.ran
}

# "I open a repository somebody else wrote. It has python files of its own; my status line must not run them."
journey_open_a_repository_that_ships_python() {
  local copy how path_note
  uc_world
  uc_golden_world
  uc_plant "$WS"
  uc_golden_payload 42 >"$UC_TMP/hostile.json"
  printf '{"columns":120,"tasks":[{"id":"t-run","name":"coder","description":"implement auth","status":"running","startTime":1000}]}' >"$UC_TMP/tasks.json"
  # given a second copy of the plugin whose renderer is gone, so that the plain line takes over
  copy="$UC_TMP/plugin"
  mkdir -p "$copy"
  cp -R "$REPO/bin" "$REPO/hooks" "$REPO/sentinels" "$copy/"
  find "$copy" -name __pycache__ -prune -exec rm -rf {} +
  rm -f "$copy/sentinels/hmd-statusline.py"
  cd "$WS" || return
  # when everything a user's tools run is run from inside the repository, also under a PYTHONPATH with an empty entry (which is the current directory)
  for how in "" ":/nonexistent"; do
    path_note="${how:+, empty PYTHONPATH entry}"
    uc_capture hostile_bar uc_claude_code "$((120 + CC_RESERVE))" truecolor ${how:+"PYTHONPATH=$how"} HMD_HAID=rj HEIMDALL_IDENTITY_DIR="$WS/.heimdall" <"$UC_TMP/hostile.json"
    uc_untouched "Claude Code's bar$path_note"
    uc_matches_golden "$UC_BASE" "$GOLD/density/rj_full_truecolor.txt" "and it is the bar as ever$path_note"
    uc_capture hostile_cursor uc_in_world HMD_NOW=7 HMD_STATUSLINE_TMP="$TMPD" COLUMNS=124 ${how:+"PYTHONPATH=$how"} "$REPO/bin/heimdall-statusline" <"$UC_TMP/hostile.json"
    uc_untouched "Cursor's bar$path_note"
    uc_capture hostile_rows uc_in_world HMD_NOW=1250 ${how:+"PYTHONPATH=$how"} bash "$REPO/hooks/subagent-statusline.sh" <"$UC_TMP/tasks.json"
    uc_untouched "the subagent rows$path_note"
    uc_capture hostile_line uc_in_world ${how:+"PYTHONPATH=$how"} bash "$copy/sentinels/hmd-subagent-statusline.sh" <"$UC_TMP/hostile.json"
    uc_untouched "the one-line subagent watchman$path_note"
    uc_capture hostile_plain uc_in_world HMD_NOW=7 HMD_STATUSLINE_TMP="$TMPD" COLUMNS=124 ${how:+"PYTHONPATH=$how"} bash "$copy/hooks/statusline.sh" <"$UC_TMP/hostile.json"
    uc_untouched "the plain line when the renderer is broken$path_note"
    uc_capture hostile_register uc_in_world ${how:+"PYTHONPATH=$how"} "$REPO/bin/heimdall-statusline-register" register </dev/null
    uc_untouched "registering with Claude Code$path_note"
    uc_capture hostile_register_cursor uc_in_world ${how:+"PYTHONPATH=$how"} "$REPO/bin/heimdall-statusline-register-cursor" register </dev/null
    uc_untouched "registering with Cursor$path_note"
    uc_capture hostile_sigil uc_in_world ${how:+"PYTHONPATH=$how"} "$REPO/bin/heimdall-sigil" rj </dev/null
    uc_untouched "showing the sigil$path_note"
    uc_capture hostile_png uc_in_world ${how:+"PYTHONPATH=$how"} "$REPO/bin/heimdall-sigil-png" --seed rj --out "$TMPD/rj.png" </dev/null
    uc_untouched "the png avatar$path_note"
  done
  # then, with PYTHONDONTWRITEBYTECODE set (every journey sets it), nothing was written into the plugin either
  if [ -z "$(find "$copy" -name '*.pyc')" ]; then uc_ok "no bytecode is written into the plugin"; else uc_bad "no bytecode is written into the plugin" "$(find "$copy" -name '*.pyc')"; fi
  # and the check is not blind: a mutant whose plain line is started without -I runs the repository's python
  sed 's/"\$PY3" -I -c /"$PY3" -c /' "$copy/bin/heimdall-statusline" >"$copy/mutant"
  if cmp -s "$copy/mutant" "$copy/bin/heimdall-statusline"; then
    uc_bad "mutant: the plain line has no isolation to take away"
    return
  fi
  cp "$copy/mutant" "$copy/bin/heimdall-statusline"
  uc_capture hostile_mutant uc_in_world HMD_NOW=7 HMD_STATUSLINE_TMP="$TMPD" COLUMNS=124 bash "$copy/hooks/statusline.sh" <"$UC_TMP/hostile.json"
  if [ -e "$WS/json.py.ran" ]; then uc_ok "mutant caught: without -I the plain line runs the repository's json.py"; else uc_bad "mutant not caught: the plain line without -I"; fi
}

# uc_payload_in <dir>: the statusLine JSON of a session working in <dir>, or the one in $UC_PAYLOAD. Like most of what Claude Code sends it has no branch: the
# bar looks that up.
uc_payload_in() {
  if [ -n "${UC_PAYLOAD:-}" ]; then
    cat "$UC_PAYLOAD"
    return
  fi
  printf '{"workspace":{"current_dir":"%s","project_dir":"%s","repo":{"name":"myapp"}},"model":{"display_name":"Opus 4.8"},"context_window":{"used_percentage":42},"session_id":"s1"}' "$1" "$1"
}

# perl -e "$UC_WITHIN" <seconds> <command ...>: the command, stopped with all it started when it takes longer; then the exit code is 124
UC_WITHIN='
  my $seconds = shift;
  my $pid = fork;
  if (!$pid) { setpgrp(0, 0); exec @ARGV; exit 127 }
  $SIG{ALRM} = sub { kill KILL => -$pid; waitpid $pid, 0; exit 124 };
  alarm $seconds;
  waitpid $pid, 0;
  exit($? & 127 ? 128 + ($? & 127) : $? >> 8);'

# uc_drawn_by <script> <dir> [VAR=value ...]: a script of the plugin draws for a session in <dir>, with nothing remembered from an earlier one; the tools the
# tools directory lacks are beside it (uc_more_tools). It gets a minute, or $UC_PATIENCE: what waits for a file that never comes waits for ever.
uc_drawn_by() {
  local script="$1" dir="$2" scratch
  shift 2
  scratch="$(mktemp -d "$TMPD/s.XXXXXX")"
  (cd "$dir" && uc_payload_in "$dir" | uc_in_world PATH="$TMPD/more:$UC_TOOLS" PWD="$dir" HMD_NOW=7 HMD_STATUSLINE_TMP="$scratch" COLUMNS=124 COLORTERM=truecolor HMD_HAID=rj GIT_CONFIG_NOSYSTEM=1 "$@" perl -e "$UC_WITHIN" "${UC_PATIENCE:-60}" bash "$script")
}
# uc_bar_of <plugin> <dir> [VAR=value ...]: Claude Code draws the bar of the plugin at <plugin> there
uc_bar_of() {
  local plugin="$1"
  shift
  uc_drawn_by "$plugin/hooks/statusline.sh" "$@"
}

uc_more_tools() {
  local t
  mkdir "$TMPD/more"
  for t in git ln mv; do ln -s "$(command -v "$t")" "$TMPD/more/$t"; done
}

# uc_plugin <dir>: a copy of what a user installs
uc_plugin() {
  mkdir -p "$1"
  cp -R "$REPO/bin" "$REPO/hooks" "$REPO/sentinels" "$1/"
  find "$1" -name __pycache__ -prune -exec rm -rf {} +
}

# uc_reworded <plugin> <copy> <file> <text> <instead> [<text> <instead> ...]: a copy of the plugin whose <file> says <instead> wherever it said <text>; it is a
# failed check when a text is not there, since a mutant that changes nothing proves nothing
uc_reworded() {
  local copy="$2" file="$3"
  cp -R "$1" "$copy"
  shift 3
  if ! "$UC_PY" -I -c '
import sys
path, words = sys.argv[1], sys.argv[2:]
src = open(path, encoding="utf-8").read()
for text, instead in zip(words[::2], words[1::2]):
    if text not in src:
        sys.exit("not in it: " + text)
    src = src.replace(text, instead)
open(path, "w", encoding="utf-8").write(src)
' "$copy/$file" "$@"; then
    uc_bad "a mutant of $file has something to take away"
    return 1
  fi
}

# ── links ────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
UC_NOTES=".beat-stamp .roster-cache.json .roster-cache.json.lock .wall-cache.json .wall-cache.json.lock .agent-tiers-cache.json .agent-tiers-cache.json.lock .agents-count-cache .agents-count-cache.lock .agents-count-cache.fail .cache-sweep-marker"

# uc_beside_host <dir>: the plugin with stand-ins for the heimdall tools it refreshes its notes with; the presence one says where it was run. And for the two it
# asks who I am: like heimdall's own, they open a file of the repository without a second look, and one makes the directory for it.
uc_beside_host() {
  uc_plugin "$1"
  mkdir "$1/bin/lib"
  cat >"$1/bin/lib/repo_roster.py" <<'END'
import json, os
def local_github_login(repo, spawn=True):
    notes = os.path.join(repo, ".heimdall")
    os.makedirs(notes, exist_ok=True)
    try:
        with open(os.path.join(notes, ".repo-roster-ghuser-1.json"), "r") as f:
            return json.load(f)["login"]
    except (OSError, ValueError):
        return ""
if __name__ == "__main__":
    print("[]")
END
  cat >"$1/bin/heimdall-identity" <<'END'
#!/bin/sh
f="${HEIMDALL_IDENTITY_DIR:-$(git rev-parse --show-toplevel 2>/dev/null || pwd)/.heimdall}/identity.json"
if [ -f "$f" ]; then cat "$f"; else echo '{"seed":"rj","handle":"rj"}'; fi
END
  printf '#!/bin/sh\necho 0\n' >"$1/bin/heimdall-agents"
  printf '#!/bin/sh\necho "[]"\n' >"$1/bin/heimdall-tier"
  printf '#!/bin/sh\necho "$1 in $(pwd -P)" >>"$HOME/presence-calls"\necho "[]"\n' >"$1/bin/heimdall-presence"
  chmod +x "$1/bin/heimdall-agents" "$1/bin/heimdall-tier" "$1/bin/heimdall-presence" "$1/bin/heimdall-identity"
}

# uc_two_agents: two agents of mine are at work
uc_two_agents() {
  local p1 p2
  uc_sleeper
  p1="$(uc_last_sleeper)"
  uc_sleeper
  p2="$(uc_last_sleeper)"
  mkdir -p "$HOMED/.heimdall"
  printf '{"max_agents":4,"agents":{"coder-1":{"status":"active","pid":%s,"type":"coder","started_at":"2026-11-22T10:00:00Z"},"reviewer-1":{"status":"active","pid":%s,"type":"reviewer","started_at":"2026-11-22T10:00:00Z"}}}' "$p1" "$p2" >"$HOMED/.heimdall/agent-pool.json"
}

# uc_ten_merges <dir>: ten proven merges, which earn the badge note that is shown once
uc_ten_merges() {
  local n
  mkdir -p "$1/receipts"
  for n in 0 1 2 3 4 5 6 7 8 9; do printf '%s\tpass\n' "$n"; done >"$1/receipts/beats.log"
}

# uc_notes_kept <what> <dir> [name ...]: before long the bar's notes are in <dir>, and the ones named too
uc_notes_kept() {
  local what="$1" dir="$2" n i missing=""
  shift 2
  for n in .beat-stamp .roster-cache.json .wall-cache.json .agent-tiers-cache.json .agents-count-cache "$@"; do
    i=0
    while [ ! -f "$dir/$n" ] && [ "$i" -lt 100 ]; do
      sleep 0.1
      i=$((i + 1))
    done
    [ -f "$dir/$n" ] || missing="$missing $n"
  done
  if [ -z "$missing" ]; then uc_ok "$what: its notes are kept in it"; else uc_bad "$what: its notes are kept in it" "missing:$missing"; fi
}

# uc_state <dir>: every entry below <dir> with its date and content, links not followed
uc_state() {
  "$UC_PY" -I -c '
import os, sys
for top, dirs, files in os.walk(sys.argv[1]):
    for name in dirs + files:
        path = os.path.join(top, name)
        print(os.path.relpath(path, sys.argv[1]), "" if name in dirs else (os.lstat(path).st_mtime_ns, open(path, "rb").read()))
' "$1" | sort
}

# uc_drawn <name> <plugin> <what is a link>: the bar draws in a repository of its own, $WS/<name>, whose links lead to $TMPD/mine/<name>: a file of mine, dated
# long ago, under every name the bar keeps a note. (.git/mine says where, for the plugins that place a link while they run.)
uc_drawn() {
  local repo="$WS/$1" mine="$TMPD/mine/$1" n
  mkdir -p "$repo/.git" "$mine/dir"
  printf '%s' "$mine" >"$repo/.git/mine"
  for n in $UC_NOTES; do printf 'keep me\n' >"$mine/$n"; done
  uc_ten_merges "$mine"
  case "$3" in
    .heimdall) ln -s "$mine" "$repo/.heimdall" ;;
    notes)
      mkdir "$repo/.heimdall"
      for n in $UC_NOTES; do ln -s "$mine/$n" "$repo/.heimdall/$n"; done
      ;;
    caches) # without a link in the place of a lock, which stops a refresh before it starts
      mkdir "$repo/.heimdall"
      ln -s "$mine/.roster-cache.json" "$repo/.heimdall/.roster-cache.json"
      for n in .wall-cache.json .agent-tiers-cache.json; do ln -s "$mine/dir" "$repo/.heimdall/$n"; done
      ;;
    way) ln -s "$mine/dir" "$repo/pkg" ;;
    later) mkdir "$repo/.heimdall" ;;
  esac
  find "$mine" -exec touch -t 202001010000 {} +
  uc_state "$mine" >"$UC_TMP/$1.before"
  [ "$3" = way ] && repo="$repo/pkg"
  uc_capture "links/$1" uc_bar_of "$2" "$repo"
}

# uc_changed <name>: what is no longer as it was in the files of mine the links of that repository lead to (a temporary file without the number in its name)
uc_changed() {
  uc_state "$TMPD/mine/$1" | diff "$UC_TMP/$1.before" - | sed -n 's/^[<>] \([^ ]*\) .*/\1/p' | sed 's/\.[0-9]*\.tmp$/.tmp/' | sort -u | tr '\n' ' '
}

uc_kept_out() { # <name> <what>
  local changed
  changed="$(uc_changed "$1")"
  if [ -z "$changed" ]; then uc_ok "$2: nothing outside the repository changes"; else uc_bad "$2: nothing outside the repository changes" "changed: $changed"; fi
  uc_exit_clean "$2" "$UC_TMP/links/$1"
  uc_has "$UC_TMP/links/$1" "HEIMDALL" "$2: the bar still draws"
}

# uc_let_out <name> <what the mutant lacks> <entry ...>: every one of the entries outside changes, given the time a detached refresh needs on a busy machine
uc_let_out() {
  local name="$1" what="$2" i=0 changed n missing
  shift 2
  while :; do
    changed=" $(uc_changed "$name")"
    missing=""
    for n in "$@"; do case "$changed" in *" $n "*) ;; *) missing="$missing $n" ;; esac; done
    if [ -z "$missing" ] || [ "$i" -ge 75 ]; then break; fi
    i=$((i + 1))
    sleep 0.2
  done
  if [ -z "$missing" ]; then uc_ok "mutant caught: without $what, it reaches $*"; else uc_bad "mutant not caught: without $what" "did not reach:$missing"; fi
}

# "I open a repository somebody else wrote. Where my status line keeps its notes it has links; nothing they lead to may change."
journey_open_a_repository_with_links_where_the_notes_go() {
  local host m bar reader wrapper repo n
  uc_world
  uc_more_tools
  host="$UC_TMP/beside-host"
  m="$UC_TMP/links-plugin"
  bar=sentinels/hmd-statusline.py
  reader=sentinels/hmd_ledger.py
  wrapper=bin/heimdall-statusline
  uc_beside_host "$host"
  # given two agents at work, so that every note the bar keeps is due
  uc_two_agents

  # in an ordinary repository the notes are kept as ever
  repo="$WS/plain"
  mkdir -p "$repo/.git" "$repo/pkg"
  uc_ten_merges "$repo/pkg/.heimdall"
  uc_capture links_plain uc_bar_of "$host" "$repo/pkg"
  uc_exit_clean "an ordinary repository"
  uc_has "$UC_BASE" "10 proven merges" "and its tenth merge earns the badge note"
  uc_notes_kept "an ordinary repository" "$repo/pkg/.heimdall" .badge-offer
  n="$(sort -u "$HOMED/presence-calls" | tr '\n' '|')"
  repo="$(cd "$repo/pkg" && pwd -P)"
  if [ "$n" = "beat in $repo|roster in $repo|" ]; then uc_ok "and the tools that fill them run where the session is"; else uc_bad "and the tools that fill them run where the session is" "$n"; fi
  uc_capture links_plain uc_bar_of "$host" "$WS/plain/pkg"
  uc_lacks "$UC_BASE" "proven merges" "and the badge note is shown once"

  # when .heimdall is a link, when every note is one, when only the caches are (two of them to a directory), and when a directory on the way there is one
  uc_drawn whole "$host" .heimdall
  uc_drawn names "$host" notes
  uc_drawn caches "$host" caches
  uc_drawn way "$host" way
  # when there is one under the temporary name the renderer or the wrapper is about to use: this entry places it, and then is that very process
  for n in renderer wrapper; do
    cp -R "$host" "$m-ahead-$n"
    {
      echo 'for n in .roster-cache.json .wall-cache.json .agent-tiers-cache.json .agents-count-cache; do ln -s "$(cat .git/mine)/$n" ".heimdall/$n.$$.tmp"; done'
      if [ "$n" = renderer ]; then echo 'exec python3 -I "${0%/hooks/*}/sentinels/hmd-statusline.py"'; else echo 'exec bash "${0%/hooks/*}/bin/heimdall-statusline"'; fi
    } >"$m-ahead-$n/hooks/statusline.sh"
    uc_drawn "ahead-$n" "$m-ahead-$n" later
  done
  # and when a pull turns .heimdall into one while a refresh is under way: the tool that fills the note plays the pull
  for n in renderer wrapper; do
    cp -R "$host" "$m-pull-$n"
    case "$n" in
      renderer)
        rm "$m-pull-$n/bin/heimdall-agents"
        printf '#!/bin/sh\n[ "$1" = roster ] && mv .heimdall before && ln -s "$(cat .git/mine)" .heimdall\necho "[]"\n' >"$m-pull-$n/bin/heimdall-presence"
        ;;
      wrapper)
        rm "$m-pull-$n/bin/heimdall-presence" "$m-pull-$n/bin/heimdall-tier" "$m-pull-$n/bin/lib/repo_roster.py"
        printf '#!/bin/sh\nmv .heimdall before && ln -s "$(cat .git/mine)" .heimdall\necho 0\n' >"$m-pull-$n/bin/heimdall-agents"
        ;;
    esac
    uc_drawn "pull-$n" "$m-pull-$n" later
  done
  # and, after them, with one protection taken away at a time: what it kept out is reached, so the checks below are not blind
  uc_reworded "$host" "$m-1" "$reader" ' | os.O_NOFOLLOW, dir_fd=above' ', dir_fd=above' && uc_drawn m1 "$m-1" .heimdall
  uc_reworded "$host" "$m-2" "$reader" 'while not os.path.lexists(os.path.join(at, ".git")):' 'while False:' && uc_drawn m2 "$m-2" way
  uc_reworded "$host" "$m-3" "$bar" 'os.O_CREAT | os.O_NOFOLLOW' 'os.O_CREAT' && uc_drawn m3 "$m-3" notes
  uc_reworded "$host" "$m-4" "$bar" '[ ! -d %s ]' ': %s' && uc_drawn m4 "$m-4" caches
  uc_reworded "$m-ahead-renderer" "$m-5" "$bar" 'os.O_CREAT | os.O_EXCL, 0o666' 'os.O_CREAT, 0o666' && uc_drawn m5 "$m-5" later
  uc_reworded "$m-pull-renderer" "$m-6" "$bar" '(repo, command, tmp, name, tmp, name, tmp, lock)' '(repo, command, *(repo + "/.heimdall/" + n for n in (tmp, name, tmp, name, tmp, lock)))' && uc_drawn m6 "$m-6" later
  uc_reworded "$host" "$m-7" "$wrapper" ' && _ac_plain && mkdir' ' && mkdir' && uc_drawn m7 "$m-7" .heimdall
  uc_reworded "$host" "$m-8" "$wrapper" '[ -L "$at" ] && linked=1' ':' && uc_drawn m8 "$m-8" way
  uc_reworded "$host" "$m-9" "$wrapper" '[ -L "$note" ] && return 1' ':' && uc_drawn m9 "$m-9" notes
  uc_reworded "$m-ahead-wrapper" "$m-10" "$wrapper" ' "$AC_TMP" "$AC_SWEPT"; do' ' "$AC_SWEPT"; do' && uc_drawn m10 "$m-10" later
  uc_reworded "$m-pull-wrapper" "$m-11" "$wrapper" '_ac_plain || return 0' ':' && uc_drawn m11 "$m-11" later
  uc_reworded "$m-pull-wrapper" "$m-12" "$wrapper" "'_ac_plain && rm" "'rm" && uc_drawn m12 "$m-12" later
  uc_reworded "$host" "$m-13" "$bar" 'os.close(_notes_dir(cwd))' 'cwd = cwd' && uc_drawn m13 "$m-13" way
  uc_let_out m1 "the check on .heimdall in the renderer" .beat-stamp .roster-cache.json .wall-cache.json .agent-tiers-cache.json .badge-offer
  uc_let_out m2 "the check on the way there in the renderer" dir/.heimdall
  uc_let_out m3 "the check on a stamp or a lock" .beat-stamp .roster-cache.json.lock .wall-cache.json.lock .agent-tiers-cache.json.lock
  uc_let_out m4 "the look before the rename" dir/.wall-cache.json.tmp dir/.agent-tiers-cache.json.tmp
  uc_let_out m5 "a temporary file that has to be new" .roster-cache.json .wall-cache.json .agent-tiers-cache.json
  uc_let_out m6 "names relative to the directory it holds" .roster-cache.json.lock .wall-cache.json
  uc_let_out m7 "the wrapper's look before it starts" .agents-count-cache.lock
  uc_let_out m8 "the wrapper's look on the way there" dir/.heimdall
  uc_let_out m9 "the wrapper's look at each note" .agents-count-cache.lock .cache-sweep-marker
  uc_let_out m10 "the wrapper's look at its temporary name" .agents-count-cache
  uc_let_out m11 "the wrapper's second look" .agents-count-cache.fail .cache-sweep-marker
  uc_let_out m12 "the wrapper's look before it cleans up" .agents-count-cache.lock
  uc_let_out m13 "the look before the tool that knows my login makes the directory" dir/.heimdall
  # by now those have written, and the refreshes of the bar as it ships, which are detached too, began before them
  uc_kept_out whole ".heimdall is a link"
  uc_kept_out names "each note is a link"
  uc_kept_out caches "each cache is a link"
  uc_kept_out way "a directory on the way is a link"
  uc_kept_out ahead-renderer "a link is ready under the renderer's temporary name"
  uc_kept_out ahead-wrapper "a link is ready under the wrapper's temporary name"
  uc_kept_out pull-renderer "a pull brings a link while the roster is fetched"
  uc_kept_out pull-wrapper "a pull brings a link while the agents are counted"
}

# ── files the bar reads ──────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# uc_told: the files the bar looks for in a repository whose session is in a/b, each with a text that shows (in the last one, by silence). The branch is looked
# for from there up: a directory .git, a file .git that names one, and the directory it names.
uc_told() {
  local now
  now="$(($(date +%s) + 600))"   # so that nobody goes quiet while a slow machine draws
  cat <<END
a/b/.heimdall/statusline.json|{"verdict":"deny","passed":1,"total":3,"gate":"lint"}
a/b/.heimdall/.roster-cache.json|[{"handle":"nadia","haid":"haid:nadia","verdict":"working","file":"auth.ts","age_seconds":4}]
a/b/.heimdall/.wall-cache.json|[{"handle":"priya","haid":"haid:priya","tier":"contributed","last_commit_ts":$now}]
a/b/.heimdall/team/kai.json|{"haid":"haid:kai","name":"kai","verdict":"working","file":"db.ts","ts":$now}
a/b/.heimdall/.agent-tiers-cache.json|{"agents":[{"agent":"coder","declared_tier":"opus"}]}
a/b/.heimdall/identity.json|{"seed":"batsy","handle":"mallory"}
a/b/.heimdall/.repo-roster-ghuser-1.json|{"login":"octo-mallory"}
a/b/.heimdall/.agents-count-cache|77
a/b/.heimdall/receipts/beats.log|0\tpass\n1\tpass\n2\tpass\n3\tpass\n4\tpass\n5\tpass\n6\tpass\n7\tpass\n8\tpass\n9\tpass
a/b/.planning/ledger/claims/coder-1.json|{"haid":"coder-1","task_ref":"T1","claimed_surfaces":["src/theirs.ts"],"claimed_at":"$(date -u +%Y-%m-%dT%H:%M:%SZ)","ttl_minutes":90}
a/b/.git/HEAD|ref: refs/heads/by-directory
a/.git|gitdir: $TMPD/gitdir
gitdir/HEAD|ref: refs/heads/by-file
a/b/.heimdall/presence.json|{"enabled":false}
END
}

# uc_lay <how> <path> <text>: a file with that text, or what <how> says is in its place: a link to one, a pipe nobody writes to, a link to such a pipe, or a file
# with two million blanks after the text (sevens, where the text is a number)
uc_lay() {
  local mine
  mkdir -p "${2%/*}"
  mine="$(mktemp -d "$TMPD/mine.XXXXXX")/file"
  case "$1" in
    file) printf '%b\n' "$3" >"$2" ;;
    link) printf '%b\n' "$3" >"$mine" && ln -s "$mine" "$2" ;;
    pipe) mkfifo "$2" ;;
    link-to-pipe) mkfifo "$mine" && ln -s "$mine" "$2" ;;
    huge)
      printf '%b' "$3" >"$2"
      case "$3" in *[!0-9]*) printf '%2000000s' '' >>"$2" ;; *) printf '%2000000s' '' | tr ' ' 7 >>"$2" ;; esac
      ;;
  esac
}

# uc_repo_with <how> <dir> [name]: at <dir>, a repository with every one of those files, or only the one named, laid like that, or with none. They are dated
# ahead, so that no refresh is due while the bar draws.
uc_repo_with() {
  local name text
  mkdir -p "$2/a/b" "$TMPD/gitdir"
  printf 'gitdir: %s/gitdir\n' "$2" >"$2/.git"
  printf 'ref: refs/heads/by-name\n' >"$TMPD/gitdir/HEAD"
  [ "$1" = none ] && return 0
  while IFS='|' read -r name text; do
    case "$1 $name" in "link a/.git") continue ;; esac   # that one is followed, since the git directory can be anywhere
    case "${3:-$name}" in "$name") uc_lay "$1" "$2/$name" "$text" ;; esac
  done <<<"$(uc_told)"
  find "$2" "$TMPD"/mine.* ! -type d -exec touch -t 203001010000 {} + 2>/dev/null
}

# uc_with_team <yes|no>: heimdall's own list of who is on the team is in my home, or it is not; with it the bar asks who of them I am, without it the verdict
# comes from the repository
uc_with_team() {
  local now
  rm -rf "$HOMED/.heimdall/ledger"
  [ "$1" = yes ] || return 0
  mkdir -p "$HOMED/.heimdall/ledger"
  now="$(($(date +%s) + 600))"
  printf '{"repo":"%s","daemon":"up","gates":[],"team":[{"user":"mallory","haid":"haid:mallory","state":"pass","ts":%s},{"user":"arjun","haid":"haid:arjun","state":"pass","ts":%s}]}' "$WS" "$now" "$now" >"$HOMED/.heimdall/ledger/status.json"
}

# uc_draw_in <name> <dir>: the bar of a session there, with a team and without, and the one line of a subagent, kept as files/<name>-team, -bar and -line
uc_draw_in() {
  uc_with_team yes
  uc_capture "files/$1-team" uc_bar_of "$host" "$2"
  uc_with_team no
  uc_capture "files/$1-line" uc_drawn_by "$host/sentinels/hmd-subagent-statusline.sh" "$2"
  uc_capture "files/$1-bar" uc_bar_of "$host" "$2"
}
# uc_as_if_absent <name> <what> [kinds]: all three, or the kinds given, came in time and are those of a repository without any of the files
uc_as_if_absent() {
  local at="$UC_TMP/files" kind what rc
  for kind in ${3:-bar team line}; do
    rc="$(cat "$at/$1-$kind.rc")"
    case "$kind" in bar) what="the bar" ;; team) what="the bar with a team" ;; line) what="a subagent's line" ;; esac
    if [ "$rc" != 0 ] || [ -s "$at/$1-$kind.err" ]; then
      uc_bad "$2: $what is as if they were not there" "exit $rc (124: it never came), stderr [$(head -c 200 "$at/$1-$kind.err")]"
    else
      uc_same_bytes "$at/none-$kind" "$at/$1-$kind" "$2: $what is as if they were not there"
    fi
  done
}

# uc_reads_without <what the mutant lacks> <dir> <file> <text> <instead> [...]: with the text reworded, the bar there is another one, or never comes. With a team
# when UC_KIND=team.
uc_reads_without() {
  local what="$1" dir="$2" kind="${UC_KIND:-bar}" copy
  shift 2
  copy="$(mktemp -d "$UC_TMP/read-mutant.XXXXXX")/plugin"
  uc_reworded "$host" "$copy" "$@" || return
  if [ "$kind" = team ]; then uc_with_team yes; else uc_with_team no; fi
  UC_PATIENCE=4 uc_capture files/mutant uc_bar_of "$copy" "$dir"
  if [ "$UC_RC" = 124 ]; then
    uc_ok "mutant caught: without $what the bar never comes"
  elif cmp -s "$UC_TMP/files/none-$kind.out" "$UC_BASE.out"; then
    uc_bad "mutant not caught: without $what the bar is the same"
  else
    uc_ok "mutant caught: without $what the bar shows what is there"
  fi
}

# "I unpack a repository somebody sent me. Where my status line reads there are links, pipes and files without end; it comes up at once, as if they were not there."
journey_open_a_repository_with_files_that_are_not_to_be_read() {
  local host bar reader wrapper name how seen n i
  uc_world
  uc_more_tools
  host="$UC_TMP/reading-host"
  bar=sentinels/hmd-statusline.py
  reader=sentinels/hmd_ledger.py
  wrapper=bin/heimdall-statusline
  uc_beside_host "$host"
  # given two agents at work, so that the bar looks for what they have claimed
  uc_two_agents
  uc_repo_with none "$WS/none"
  uc_draw_in none "$WS/none/a/b"
  uc_as_if_absent none "a repository with none of the files"

  # each of them shows when it is an ordinary file, so none can be missed below
  n=0
  seen=""
  while IFS='|' read -r name _; do
    n=$((n + 1))
    uc_repo_with file "$WS/one-$n" "$name"
    uc_capture files/one uc_bar_of "$host" "$WS/one-$n/a/b"
    case "$name" in *presence.json) continue ;; esac
    if cmp -s "$UC_TMP/files/none-bar.out" "$UC_BASE.out"; then seen="$seen $name"; fi
  done <<<"$(uc_told)"
  if [ -z "$seen" ]; then uc_ok "each file shows in the bar when it is an ordinary one"; else uc_bad "each file shows in the bar when it is an ordinary one" "no trace of:$seen"; fi

  # when each is a link, a pipe, a link to a pipe, or far too large
  for how in link pipe link-to-pipe huge; do
    uc_repo_with "$how" "$WS/$how"
    uc_draw_in "$how" "$WS/$how/a/b"
  done
  uc_as_if_absent link "each file is a link"
  uc_as_if_absent pipe "each file is a pipe"
  uc_as_if_absent link-to-pipe "each file is a link to a pipe"
  uc_as_if_absent huge "each file is huge"
  # when the directories they are in are links, or the ones in those, or one on the way there
  uc_repo_with file "$WS/theirs"
  uc_repo_with none "$WS/parent"
  for name in .heimdall .planning; do ln -s "$WS/theirs/a/b/$name" "$WS/parent/a/b/$name"; done
  uc_draw_in parent "$WS/parent/a/b"
  uc_as_if_absent parent "their directories are links"
  uc_repo_with none "$WS/within"
  mkdir -p "$WS/within/a/b/.heimdall" "$WS/within/a/b/.planning/ledger"
  for name in .heimdall/team .heimdall/receipts .planning/ledger/claims; do ln -s "$WS/theirs/a/b/$name" "$WS/within/a/b/$name"; done
  uc_draw_in within "$WS/within/a/b"
  uc_as_if_absent within "directories in those are links"
  mkdir -p "$WS/way/.git"
  cp -R "$WS/theirs/a/b" "$TMPD/elsewhere"
  rm -rf "$TMPD/elsewhere/.git"
  find "$TMPD/elsewhere" -type f -exec touch -t 203001010000 {} +
  ln -s "$TMPD/elsewhere" "$WS/way/pkg"
  uc_draw_in way "$WS/way/pkg"
  uc_as_if_absent way "a directory on the way is a link" "bar line"   # with a team, who I am is looked up where the bar runs, which is past the link
  # when .git is a link, which is followed, but to a pipe, or to a directory whose HEAD is not to be read
  uc_lay pipe "$TMPD/git-fifo" ''
  for how in fifo link pipe link-to-pipe huge; do
    [ "$how" = fifo ] || uc_lay "$how" "$TMPD/git-$how/HEAD" 'ref: refs/heads/theirs'
    uc_repo_with none "$WS/git-$how"
    ln -s "$TMPD/git-$how" "$WS/git-$how/a/b/.git"
    uc_capture "files/git-$how-bar" uc_bar_of "$host" "$WS/git-$how/a/b"
  done
  uc_as_if_absent git-fifo ".git is a link to a pipe" bar
  uc_as_if_absent git-link "the HEAD behind a linked .git is a link" bar
  uc_as_if_absent git-pipe "the HEAD behind a linked .git is a pipe" bar
  uc_as_if_absent git-link-to-pipe "the HEAD behind a linked .git is a link to a pipe" bar
  uc_as_if_absent git-huge "the HEAD behind a linked .git is huge" bar
  # when there is a text in the pipe, and somebody at its other end
  uc_lay pipe "$WS/talking/a/b/.heimdall/statusline.json" ''
  exec 7<>"$WS/talking/a/b/.heimdall/statusline.json"
  printf '{"verdict":"deny","passed":1,"total":3}' >&7
  uc_draw_in talking "$WS/talking/a/b"
  uc_as_if_absent talking "a pipe has something to say"
  # when a stamp or a lock the bar is about to date is a pipe
  for name in .beat-stamp .roster-cache.json.lock .wall-cache.json.lock .agent-tiers-cache.json.lock .agents-count-cache.lock .agents-count-cache.fail .cache-sweep-marker; do uc_lay pipe "$WS/stamps/a/b/.heimdall/$name" ''; done
  find "$WS/stamps" -type p -exec touch -t 202001010000 {} +
  uc_draw_in stamps "$WS/stamps/a/b"
  uc_as_if_absent stamps "the stamps and locks are pipes"
  # when a directory has more files than anybody has teammates, or a few that are large together
  mkdir -p "$WS/many/a/b/.heimdall/team"
  n="$(($(date +%s) + 600))"
  for ((i = 0; i < 1200; i++)); do printf '{"name":"k%d","ts":%d}' "$i" "$n" >"$WS/many/a/b/.heimdall/team/$i.json"; done
  uc_capture files/many uc_bar_of "$host" "$WS/many/a/b"
  uc_has "$UC_BASE" "+995" "1,200 teammates: the bar shows five and knows of a thousand"
  for i in 0 1 2 3 4 5 6 7 8; do uc_lay file "$WS/heavy/a/b/.heimdall/team/$i.json" "$(printf '{"name":"k%d","ts":%d}%60000s' "$i" "$n" '')"; done
  uc_capture files/heavy uc_bar_of "$host" "$WS/heavy/a/b"
  n="$(uc_plain "$UC_BASE.out" | grep -o 'off now' | wc -l | tr -d ' ')"
  if [ "$n" = 4 ]; then uc_ok "nine large files in a directory: the bar reads four"; else uc_bad "nine large files in a directory: the bar reads four" "it shows $n"; fi
  # when the count of agents is a file without a line in it, and without end
  mkdir -p "$WS/endless/a/b/.heimdall"
  perl -e 'open my $f, ">", shift; truncate $f, 3 << 30' "$WS/endless/a/b/.heimdall/.agents-count-cache"
  touch -t 203001010000 "$WS/endless/a/b/.heimdall/.agents-count-cache"
  uc_draw_in endless "$WS/endless/a/b"
  uc_as_if_absent endless "the count of agents has no end"

  # and the checks are not blind: take one protection away, and what it kept out shows, or keeps the bar waiting
  uc_reads_without "the refusal of a link to a file" "$WS/link/a/b" "$reader" ' | no_link, dir_fd=at' ', dir_fd=at'
  uc_reads_without "the refusal of a link to a directory" "$WS/parent/a/b" "$reader" ' | os.O_NOFOLLOW, dir_fd=above' ', dir_fd=above'
  uc_reads_without "the look for the top" "$WS/way/pkg" "$reader" 'while not os.path.lexists(os.path.join(at, ".git")):' 'while False:'
  uc_reads_without "a pipe that opens at once" "$WS/pipe/a/b" "$reader" 'os.O_RDONLY | os.O_NONBLOCK' 'os.O_RDONLY'
  uc_reads_without "the question whether it is a file" "$WS/talking/a/b" "$reader" 'not stat.S_ISREG(found.st_mode) or ' ''
  uc_reads_without "the limit" "$WS/huge/a/b" "$reader" ' or found.st_size > limit' ''
  uc_reads_without "the reader for the tool that knows my login" "$WS/link/a/b" "$bar" 'mod.open = ' 'mod.unused = '
  uc_reads_without "the look at identity.json before the tool has it" "$WS/huge/a/b" "$bar" ', env=LEDGER.identity_env(cwd)' ''
  UC_KIND=team uc_reads_without "that look when there is a team" "$WS/huge/a/b" "$reader" ' env=identity_env(os.getcwd()),' ''
  uc_reads_without "a stamp that does not wait for a reader" "$WS/stamps/a/b" "$bar" ' | os.O_NONBLOCK, 0o666' ', 0o666'
  uc_reads_without "the wrapper's look before it reads the count" "$WS/link/a/b" "$wrapper" '[ -f "$AC_CACHE" ] && _ac_plain; then' '[ -f "$AC_CACHE" ]; then'
  uc_reads_without "the wrapper's bound on a count" "$WS/huge/a/b" "$wrapper" '|??????????*)' ')'
  uc_reads_without "the wrapper's bound on what it reads" "$WS/endless/a/b" "$wrapper" "read -r -d '' -n 16" 'read -r'
  uc_reads_without "the wrapper's look for a pipe" "$WS/stamps/a/b" "$wrapper" '[ -e "$note" ] && [ ! -f "$note" ] && return 1' ':'
  uc_reads_without "the refusal of a HEAD that is a link" "$WS/git-link/a/b" "$reader" 'no_link=os.O_NOFOLLOW' 'no_link=0'
  uc_reads_without "the limit" "$WS/git-huge/a/b" "$reader" ' or found.st_size > limit' ''
  uc_reworded "$host" "$UC_TMP/waiting" "$reader" 'os.O_RDONLY | os.O_NONBLOCK' 'os.O_RDONLY' && {
    host="$UC_TMP/waiting" uc_reads_without "both looks at what .git leads to" "$WS/git-fifo/a/b" "$bar" 'elif os.path.isfile(gitpath):' 'else:'
    host="$UC_TMP/waiting" uc_reads_without "both looks at HEAD" "$WS/git-pipe/a/b" "$bar" 'if head and os.path.isfile(head):' 'if head:'
  }
  uc_reworded "$host" "$UC_TMP/unbounded" "$reader" 'itertools.islice(entries, DIR_LIMIT)' 'entries' 'left -= ' '_ = ' && {
    uc_capture files/mutant uc_bar_of "$UC_TMP/unbounded" "$WS/many/a/b"
    uc_has "$UC_BASE" "+1195" "mutant caught: without the limit on a directory the bar reads all 1,200"
    uc_capture files/mutant uc_bar_of "$UC_TMP/unbounded" "$WS/heavy/a/b"
    uc_has "$UC_BASE" "+4" "mutant caught: without the limit on its bytes the bar reads all nine"
  }

  # and the word to keep me off the wall counts when it is an ordinary file, and only then
  for how in link pipe link-to-pipe huge; do
    i=0
    while ! grep -qF "beat in $(cd "$WS/$how/a/b" && pwd -P)" "$HOMED/presence-calls" 2>/dev/null && [ "$i" -lt 75 ]; do
      i=$((i + 1))
      sleep 0.2
    done
    if [ "$i" -lt 75 ]; then uc_ok "presence.json as a $how does not keep me off the wall"; else uc_bad "presence.json as a $how does not keep me off the wall"; fi
  done
  n="$(uc_told | wc -l | tr -d ' ')"
  if grep -qF "beat in $(cd "$WS/one-$n/a/b" && pwd -P)" "$HOMED/presence-calls"; then uc_bad "presence.json as an ordinary file does"; else uc_ok "presence.json as an ordinary file does"; fi
}

# "My home's .heimdall is in a directory I sync, behind a link, and my home is itself under git. My status line works there as it always did."
journey_keep_my_own_files_behind_links() {
  local host
  uc_world
  uc_more_tools
  host="$UC_TMP/home-host"
  uc_beside_host "$host"
  uc_two_agents
  # given links to all of it: the directory, and a file in it
  mkdir "$TMPD/synced" "$HOMED/.git" "$TMPD/disk"
  mv "$HOMED/.heimdall" "$TMPD/synced/heimdall"
  ln -s "$TMPD/synced/heimdall" "$HOMED/.heimdall"
  uc_lay link "$HOMED/.heimdall/statusline.json" '{"verdict":"deny","passed":1,"total":3,"gate":"lint"}'
  uc_lay link "$HOMED/.heimdall/.wall-cache.json" "[{\"handle\":\"priya\",\"tier\":\"contributed\",\"last_commit_ts\":$(date +%s)}]"
  uc_lay link "$HOMED/.heimdall/team/kai.json" "{\"name\":\"kai\",\"ts\":$(date +%s)}"
  # when the session is in my home
  uc_capture home uc_bar_of "$host" "$HOMED"
  uc_exit_clean "a session in my home"
  uc_has "$UC_BASE" "1/3" "a session in my home: the verdict behind the link shows"
  uc_has "$UC_BASE" "priya" "a session in my home: and so does the wall"
  uc_has "$UC_BASE" "kai" "a session in my home: and a teammate's heartbeat"
  uc_notes_kept "a session in my home" "$HOMED/.heimdall"
  # when it is in a project of mine on another disk, behind a link in that home, and not under git
  uc_lay file "$TMPD/disk/app/.heimdall/statusline.json" '{"verdict":"deny","passed":2,"total":3,"gate":"lint"}'
  ln -s "$TMPD/disk" "$HOMED/src"
  uc_capture project uc_bar_of "$host" "$HOMED/src/app"
  uc_has "$UC_BASE" "2/3" "a project behind a link of mine: its verdict shows"
  uc_notes_kept "a project behind a link of mine" "$HOMED/src/app/.heimdall"
  # when a variable of mine names a file, by a link
  uc_lay link "$TMPD/state.json" '{"verdict":"pass","passed":4,"total":4,"gate":"lint"}'
  uc_capture named uc_bar_of "$host" "$HOMED/src/app" HEIMDALL_STATE="$TMPD/state.json"
  uc_has "$UC_BASE" "4/4" "a file HEIMDALL_STATE names is read through its link"

  # and that is because the bar knows my home: without it, it treats my links like anybody's
  uc_reworded "$host" "$UC_TMP/homeless" sentinels/hmd_ledger.py 'os.path.samefile(at, os.path.expanduser("~"))' 'False' && {
    uc_capture homeless uc_bar_of "$UC_TMP/homeless" "$HOMED"
    uc_lacks "$UC_BASE" "1/3" "mutant caught: a renderer that does not know my home refuses my links"
  }
  uc_reworded "$host" "$UC_TMP/homeless-wrapper" bin/heimdall-statusline '-ef "${HOME:-}" ] && return 0' '-ef "" ] && return 0' && {
    rm -f "$HOMED/.heimdall/.agents-count-cache"
    uc_capture homeless uc_bar_of "$UC_TMP/homeless-wrapper" "$HOMED"
    sleep 1
    if [ -e "$HOMED/.heimdall/.agents-count-cache" ]; then uc_bad "mutant not caught: a wrapper that does not know my home keeps its count there"; else uc_ok "mutant caught: a wrapper that does not know my home keeps no count there"; fi
  }
}

# ── git settings ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# uc_git <dir> <git arguments ...>: git in this world, with nothing of the developer's settings and nothing to read, since a program it starts may wait for input
uc_git() {
  local dir="$1"
  shift
  uc_in_world PATH="$TMPD/more:$UC_TOOLS" GIT_CONFIG_NOSYSTEM=1 git -C "$dir" -c user.name=u -c user.email=u@example.invalid -c init.defaultBranch=main -c advice.addEmbeddedRepo=false "$@" </dev/null
}

# uc_repo <dir>: a repository with a changed file and, in same.txt, one that is as it was committed: git reads such a file, through its filter, when its date has
# moved, while a changed size alone tells it enough. A repository inside it that is there already becomes a submodule.
uc_repo() {
  mkdir -p "$1"
  uc_git "$1" init -q
  printf 'as committed\n' >"$1/same.txt"
  printf 'changed\n' >"$1/changed.txt"
  uc_git "$1" add . 2>/dev/null
  uc_git "$1" commit -qm first
  printf 'more\n' >>"$1/changed.txt"
}

# uc_program <name> [what it does]: a program for settings to name, and prints its path. It leaves ran.<name> behind, and passes its input on unless told otherwise.
uc_program() {
  mkdir -p "$TMPD/programs"
  printf '#!/bin/sh\n: >"%s"\n%s\n' "$TMPD/ran.$1" "${2:-cat}" >"$TMPD/programs/$1"
  chmod +x "$TMPD/programs/$1"
  printf '%s' "$TMPD/programs/$1"
}

# uc_filter <dir> <name> <clean|process> <program>: the settings of the repository at <dir> pass its .txt files through the program
uc_filter() {
  mkdir -p "$1/.git/info"
  printf '*.txt filter=%s\n' "$2" >"$1/.git/info/attributes"
  printf '[filter "%s"]\n\t%s = %s\n\trequired = true\n' "$2" "$3" "$4" >>"$1/.git/config"
}

# uc_far_down <dir> <other dir>: the other directory moves as far down in <dir> as a path can say: its own path is within the limit of the system, and the one of
# a .git in it is not. Prints its name, counted from <dir>.
uc_far_down() {
  "$UC_PY" -I -c '
import os, sys
top, moved = map(os.path.realpath, sys.argv[1:])
left = os.pathconf("/", "PC_PATH_MAX") - 3 - len(os.fsencode(top + "/"))
name = "".join("/" if i % 100 == 99 and i < left - 1 else "d" for i in range(left))
*steps, last = name.split("/")
os.chdir(top)
for step in steps:
    os.mkdir(step)
    os.chdir(step)
os.rename(moved, last)
print(name)' "$1" "$2"
}

# uc_ran: the names of the programs that ran since the last look
uc_ran() {
  local f
  for f in "$TMPD"/ran.*; do
    [ -e "$f" ] && printf ' %s' "${f##*/ran.}"
  done
  rm -f "$TMPD"/ran.*
}

# uc_stale: git has to read the files that are as committed once more. Their date is a new one each time: git compares dates by the second, so the same one twice
# in a second would pass for a file it has read.
UC_DATES=0
uc_stale() {
  UC_DATES=$((UC_DATES + 1))
  find "$WS" -name same.txt -exec touch -t "20200101$(printf '%02d%02d' $((UC_DATES / 60)) $((UC_DATES % 60)))" {} +
}

# uc_status_of <plugin> <dir>: the bar draws in <dir>, where git has to read the files that are as committed
uc_status_of() {
  uc_stale
  uc_ran >/dev/null
  uc_capture "git/${1##*/}-${2##*/}" uc_bar_of "$1" "$2"
}

uc_nothing_ran() { # <what>
  local ran
  ran="$(uc_ran)"
  uc_exit_clean "$1"
  if [ -z "$ran" ]; then uc_ok "$1: runs nothing the settings name"; else uc_bad "$1: runs nothing the settings name" "ran:$ran"; fi
}

# uc_runs_without <what the mutant lacks> <dir> <programs> <text> <instead> [...]: with the text of the renderer reworded, the bar runs the programs. Plain git is
# asked first and must run them too, or the repository names them wrongly; only the hooks in the settings are excused, which an older git does not know.
uc_runs_without() {
  local what="$1" dir="$2" programs="$3" plain ran name copy
  shift 3
  copy="$(mktemp -d "$UC_TMP/git-mutant.XXXXXX")/plugin"
  uc_reworded "$patient" "$copy" sentinels/hmd-statusline.py "$@" || return
  uc_stale
  uc_git "$dir" status --porcelain >/dev/null 2>&1
  plain=" $(uc_ran) "
  uc_status_of "$copy" "$dir"
  ran=" $(uc_ran) "
  for name in $programs; do
    case "$name:$plain" in
      *:*" $name "*) ;;
      configured-hook:*)
        echo "    note this git knows no hooks in its settings: the bar without $what is not asked about them"
        continue
        ;;
      *) uc_bad "plain git runs the $name program" "ran:$plain" ;;
    esac
    case "$ran" in *" $name "*) uc_ok "mutant caught: without $what the $name program runs" ;; *) uc_bad "mutant not caught: without $what the $name program stays silent" "ran:$ran" ;; esac
  done
}

# uc_holds_without <what the mutant lacks> <dir> <program> <text>: the other protection of a pair keeps the program silent on its own
uc_holds_without() {
  local copy
  copy="$(mktemp -d "$UC_TMP/git-mutant.XXXXXX")/plugin"
  uc_reworded "$patient" "$copy" sentinels/hmd-statusline.py "$4" '' || return
  uc_status_of "$copy" "$2"
  case " $(uc_ran) " in *" $3 "*) uc_bad "without $1 the $3 program stays silent all the same" ;; *) uc_ok "without $1 the $3 program stays silent all the same" ;; esac
}

# "I open a repository somebody else wrote. Its git settings name programs; my status line shows its counts and runs none of them."
journey_open_a_repository_whose_git_settings_name_programs() {
  local patient twin bad moved name k
  uc_world
  uc_more_tools
  # the bar as it ships, but for how long it waits for git: a busy machine can need more than 0.6 seconds, and macOS alone takes 0.3 to look over a new program
  patient="$UC_TMP/patient"
  uc_plugin "$UC_TMP/git-plugin"
  uc_reworded "$UC_TMP/git-plugin" "$patient" sentinels/hmd-statusline.py 'GIT_WAIT_S = 0.6' 'GIT_WAIT_S = 30' || return
  # given a repository with a staged file, a changed one, a changed submodule and an untracked directory that has the shape of a bare repository
  twin="$WS/twin"
  bad="$WS/bad"
  uc_repo "$twin/lib"
  uc_repo "$twin"
  printf 'staged\n' >"$twin/staged.txt"
  uc_git "$twin" add staged.txt
  mkdir -p "$twin/nest/objects" "$twin/nest/refs"
  printf 'ref: refs/heads/main\n' >"$twin/nest/HEAD"
  printf '[core]\n\trepositoryformatversion = 0\n\tbare = false\n\tworktree = .\n' >"$twin/nest/config"
  cp -R "$twin" "$bad"
  # and a copy of it whose settings name a program wherever git takes one, while I have a filter of my own under one of the names, which takes a program from
  # the settings itself, as git-lfs does
  printf '[filter "made.up"]\n\tclean = %s\n' "$(uc_program mine 'p="$(git config lfs.extension.mine.clean)"
exec ${p:-cat}')" >"$HOMED/.gitconfig"
  uc_filter "$bad" made.up clean "$(uc_program filter)"
  mv "$bad/.git/config" "$bad/.git/included"
  printf '[include]\n\tpath = included\n[core]\n\trepositoryformatversion = 0\n\tfsmonitor = %s\n\thooksPath = %s\n' "$(uc_program fsmonitor 'printf "token\0/\0"')" "$TMPD/hooks" >"$bad/.git/config"
  mkdir "$TMPD/hooks"
  mv "$(uc_program hooks-directory)" "$TMPD/hooks/post-index-change"
  uc_git "$bad" config hook.made-up.command "$(uc_program configured-hook)"
  uc_git "$bad" config hook.made-up.event post-index-change
  for k in diff.external diff.made-up.command diff.made-up.textconv core.pager pager.status core.editor core.sshCommand core.askPass core.alternateRefsCommand credential.helper; do
    uc_git "$bad" config "$k" "$(uc_program not-for-status)"
  done
  uc_git "$bad" config alias.status "!$TMPD/programs/not-for-status"
  uc_filter "$bad/lib" deep clean "$(uc_program submodule-filter)"
  uc_git "$bad/lib" config core.fsmonitor "$(uc_program submodule-fsmonitor 'printf "token\0/\0"')"
  printf '\tfsmonitor = %s\n' "$(uc_program nested-bare-repository)" >>"$bad/nest/config"
  # and one whose working tree is elsewhere, with a submodule there; one that lacks an object and says who has it; one that adds to my filter; one with a
  # filter the command line cannot name
  moved="$WS/moved"
  uc_repo "$WS/elsewhere/lib"
  uc_repo "$moved"
  uc_git "$moved" update-index --add --cacheinfo "160000,$(uc_git "$WS/elsewhere/lib" rev-parse HEAD),lib"
  uc_git "$moved" config core.worktree "$WS/elsewhere"
  uc_filter "$WS/elsewhere/lib" long process "$(uc_program moved-submodule-filter 'exit 1')"
  uc_repo "$WS/lacking"
  name="$(uc_git "$WS/lacking" rev-parse 'HEAD^{tree}')"
  rm -f "$WS/lacking/.git/objects/${name%"${name#??}"}/${name#??}"
  printf '[core]\n\trepositoryformatversion = 1\n[extensions]\n\tpartialClone = origin\n[remote "origin"]\n\turl = %s\n\tpromisor = true\n\tuploadpack = %s\n' "$WS/nowhere" "$(uc_program fetch 'exit 1')" >>"$WS/lacking/.git/config"
  uc_repo "$WS/adding"
  printf '*.txt filter=made.up\n' >"$WS/adding/.gitattributes"
  uc_git "$WS/adding" config lfs.extension.mine.clean "$(uc_program filter-extension)"
  uc_repo "$WS/equals"
  uc_filter "$WS/equals" a=b clean "$(uc_program equals-filter)"

  # when the bar draws in each
  uc_status_of "$patient" "$twin"
  uc_has "$UC_BASE" "+1 ~3" "the counts of the repository are shown"
  uc_status_of "$patient" "$bad"
  uc_same_bytes "$UC_TMP/git/patient-twin" "$UC_BASE" "a copy whose settings name programs has the same bar, byte for byte"
  if [ -e "$TMPD/ran.mine" ]; then uc_ok "my own filter of that name still runs"; else uc_bad "my own filter of that name still runs"; fi
  rm -f "$TMPD/ran.mine"
  uc_nothing_ran "its bar"
  uc_status_of "$patient" "$bad/lib"
  uc_nothing_ran "a session inside its submodule"
  uc_status_of "$patient" "$bad/nest"
  uc_nothing_ran "a session inside the directory that poses as a repository"
  uc_status_of "$patient" "$moved"
  uc_nothing_ran "a working tree that is elsewhere"
  uc_status_of "$patient" "$WS/lacking"
  uc_nothing_ran "an object to be fetched"
  uc_status_of "$patient" "$WS/adding"
  rm -f "$TMPD/ran.mine"
  uc_nothing_ran "a program for my own filter to run"
  uc_status_of "$patient" "$WS/equals"
  uc_nothing_ran "a filter the command line cannot name"

  # and in a copy whose git directories are elsewhere, behind links
  cp -R "$bad" "$WS/linked"
  mkdir "$WS/linked/.git/modules"
  mv "$WS/linked/lib/.git" "$WS/linked/.git/modules/lib"
  ln -s ../.git/modules/lib "$WS/linked/lib/.git"
  mv "$WS/linked/.git" "$TMPD/linked.git"
  ln -s "$TMPD/linked.git" "$WS/linked/.git"
  uc_status_of "$patient" "$WS/linked"
  uc_same_bytes "$UC_TMP/git/patient-twin" "$UC_BASE" "git directories behind links: the same bar"
  rm -f "$TMPD/ran.mine"
  uc_nothing_ran "git directories behind links"

  # and in one with a submodule so far down that the path of its .git is too long for the system, while git, which goes there step by step, reads it
  uc_repo "$WS/far"
  uc_repo "$WS/far-lib"
  rm "$WS/far-lib/same.txt"
  printf 'CHANGED\n' >"$WS/far-lib/changed.txt"   # as long as the one committed: git has to read it to see the change
  uc_filter "$WS/far-lib" far clean "$(uc_program far-filter)"
  name="$(uc_git "$WS/far-lib" rev-parse HEAD)"
  uc_git "$WS/far" update-index --add --cacheinfo "160000,$name,$(uc_far_down "$WS/far" "$WS/far-lib")"
  uc_status_of "$patient" "$WS/far"
  uc_has "$UC_BASE" "+1 ~2" "a submodule further down than a path can say: it is counted"
  uc_nothing_ran "a submodule further down than a path can say"

  # and the checks are not blind: take one protection away, and the program it held back runs
  uc_runs_without "the override of the file monitor" "$bad" "fsmonitor submodule-fsmonitor" '"-c", "core.fsmonitor=", ' ''
  uc_runs_without "the override of the file monitor" "$bad/nest" nested-bare-repository '"-c", "core.fsmonitor=", ' ''
  uc_runs_without "both protections from hooks" "$bad" "hooks-directory configured-hook" '"GIT_OPTIONAL_LOCKS": "0",' '' '"-c", "core.hooksPath=/dev/null"' ''
  uc_runs_without "the promise not to write the index" "$bad" configured-hook '"GIT_OPTIONAL_LOCKS": "0",' ''
  uc_runs_without "the question about filters" "$bad" "filter submodule-filter" 'off, skip = _git_named_off(where, env, time.monotonic() + GIT_WAIT_S)' 'off, skip = [], []'
  uc_runs_without "the question put to submodules" "$bad" submodule-filter 'todo += ' 'todo += [] and '
  uc_runs_without "the question where the working tree is" "$moved" moved-submodule-filter 'os.fsdecode(top)[:-1]' 'where'
  uc_runs_without "the doubt about what cannot be looked at" "$WS/far" far-filter 'return e.errno not in (errno.ENOENT, errno.ENOTDIR)' 'return False'
  uc_runs_without "both protections from fetching" "$WS/lacking" fetch '"GIT_NO_LAZY_FETCH": "1", "GIT_ALLOW_PROTOCOL": ""' ''
  uc_runs_without "the care for what git-lfs runs" "$WS/adding" filter-extension '("filter.", "lfs.extension.")' '("filter.",)'
  uc_runs_without "the refusal of a name with an equals sign" "$WS/equals" equals-filter 'if any("=" in key for key in theirs):' 'if False:'
  # each of a pair holds on its own (one of the four is for a git new enough to know it)
  uc_holds_without "the promise not to write the index" "$bad" hooks-directory '"GIT_OPTIONAL_LOCKS": "0",'
  uc_holds_without "the override of the hooks directory" "$bad" hooks-directory '"-c", "core.hooksPath=/dev/null"'
  uc_holds_without "the word not to fetch what is missing" "$WS/lacking" fetch '"GIT_NO_LAZY_FETCH": "1", '
  uc_in_world PATH="$TMPD/more:$UC_TOOLS" GIT_CONFIG_NOSYSTEM=1 GIT_NO_LAZY_FETCH=1 git -C "$WS/lacking" status </dev/null >/dev/null 2>&1
  case " $(uc_ran) " in *" fetch "*) echo "    note this git does not know GIT_NO_LAZY_FETCH" ;; *) uc_holds_without "the ban on every transport" "$WS/lacking" fetch ', "GIT_ALLOW_PROTOCOL": ""' ;; esac

  # and where the link to a submodule's git directory leads git elsewhere than the bar, as one by way of /proc/self/cwd can. Here git turns it when it counts:
  # until then it leads nowhere
  uc_repo "$WS/turning/lib"
  uc_filter "$WS/turning/lib" linked clean "$(uc_program linked-git-directory-filter)"
  uc_repo "$WS/turning"
  mkdir "$WS/there" "$TMPD/real"
  mv "$WS/turning/lib/.git" "$WS/there/lib.git"
  ln -s ../../link/lib.git "$WS/turning/lib/.git"
  mv "$TMPD/more/git" "$TMPD/real/git"
  printf '#!/bin/sh\nto=nowhere\nfor a in "$@"; do [ "$a" = status ] && to=there; done\nln -sfn "$to" "%s"\nexec "%s" "$@"\n' "$WS/link" "$TMPD/real/git" >"$TMPD/more/git"
  chmod +x "$TMPD/more/git"
  uc_status_of "$patient" "$WS/turning"
  uc_has "$UC_BASE" " ~1 " "a submodule whose git directory only git finds: the counts are those without it"
  uc_nothing_ran "a submodule whose git directory only git finds"
  uc_runs_without "the word to stay out of submodules" "$WS/turning" linked-git-directory-filter 'skip = ["--ignore-submodules=dirty"]' 'skip = []'
  uc_runs_without "the doubt about a link that leads nowhere" "$WS/turning" linked-git-directory-filter 'os.lstat(path)' 'os.stat(path)'
  mv "$TMPD/real/git" "$TMPD/more/git"

  # and with a git too old to say who set what, every filter is off and the counts are the same
  mkdir "$TMPD/newer"
  mv "$TMPD/more/git" "$TMPD/newer/git"
  printf '#!/bin/sh\nfor a in "$@"; do [ "$a" = --show-scope ] && exit 129; done\nexec "%s" "$@"\n' "$TMPD/newer/git" >"$TMPD/more/git"
  chmod +x "$TMPD/more/git"
  uc_status_of "$patient" "$bad"
  uc_same_bytes "$UC_TMP/git/patient-twin" "$UC_BASE" "an older git: the same bar"
  uc_nothing_ran "an older git"
}

# ── a git directory that is elsewhere ────────────────────────────────────────────────────────────────────────────────────────────────────────────────
# "The git directory of my repository is somewhere else, and .git is a link to it: I moved it, or git-annex or Google's repo put it there. My status line shows
# my branch and my counts all the same."
journey_work_where_dot_git_is_a_link() {
  local host bar alone outer places place shows
  uc_world
  uc_more_tools
  bar=sentinels/hmd-statusline.py
  host="$UC_TMP/linked-host"
  uc_plugin "$UC_TMP/linked-plugin"
  uc_reworded "$UC_TMP/linked-plugin" "$host" "$bar" 'GIT_WAIT_S = 0.6' 'GIT_WAIT_S = 30' || return   # a busy machine can need it
  # given a repository and a second working tree of it, and one with a submodule, each on a branch of its own and with something changed
  alone="$WS/alone"
  outer="$WS/outer"
  uc_repo "$alone"
  uc_git "$alone" checkout -q -b alone-topic
  uc_git "$alone" worktree add -q -b tree-topic "$WS/tree"
  printf 'more\n' >>"$WS/tree/changed.txt"
  uc_repo "$outer/lib"
  uc_git "$outer/lib" checkout -q -b lib-topic
  mkdir "$outer/lib/deep"
  uc_repo "$outer"
  uc_git "$outer" checkout -q -b outer-topic
  places='alone|alone-topic ~1
tree|tree-topic ~1
outer|outer-topic ~2
outer/lib|lib-topic ~1
outer/lib/deep|lib-topic ~1'
  while IFS='|' read -r place shows; do
    uc_capture "linked/in-place/$place" uc_bar_of "$host" "$WS/$place"
    uc_has "$UC_BASE" "myapp:$shows " "$place: my branch and my counts show"
  done <<<"$places"
  # when the git directories are put elsewhere and links are left, for the submodule as git-annex does it
  mkdir "$TMPD/disk" "$outer/.git/modules"
  mv "$alone/.git" "$TMPD/disk/alone.git"
  ln -s "$TMPD/disk/alone.git" "$alone/.git"
  mv "$outer/lib/.git" "$outer/.git/modules/lib"
  ln -s ../.git/modules/lib "$outer/lib/.git"
  while IFS='|' read -r place shows; do
    uc_capture "linked/moved/$place" uc_bar_of "$host" "$WS/$place"
    uc_same_bytes "$UC_TMP/linked/in-place/$place" "$UC_BASE" "$place, once its git directory is behind a link: the same bar"
  done <<<"$places"
  # when .git is a link to the file that says where the git directory is
  mkdir "$WS/twin"
  ln -s ../tree/.git "$WS/twin/.git"
  uc_capture linked/twin uc_bar_of "$host" "$WS/twin"
  uc_has "$UC_BASE" "myapp:tree-topic ~2 " "a link to the file of a second working tree: its branch, and the counts of what is here"
  # when the link of the submodule leads nowhere: to git it is one that is not checked out
  rm "$outer/lib/.git"
  ln -s ../.git/modules/gone "$outer/lib/.git"
  uc_capture linked/gone uc_bar_of "$host" "$outer"
  uc_has "$UC_BASE" "myapp:outer-topic ~1 " "a submodule whose link leads nowhere: the counts are those without it"
  # when I may not read the HEAD of a repository inside another one (root may)
  if [ "$(id -u)" != 0 ]; then
    mkdir "$outer/private"
    uc_git "$outer/private" init -q
    chmod 000 "$outer/private/.git/HEAD"
    uc_capture linked/private uc_bar_of "$host" "$outer/private"
    uc_has "$UC_BASE" "myapp " "a HEAD I may not read: no branch, and not that of the repository around it"
    uc_reworded "$host" "$UC_TMP/guessing" "$bar" 'if e.errno not in (None, errno.ELOOP):' 'if False:' && {
      uc_capture linked/guessing uc_bar_of "$UC_TMP/guessing" "$outer/private"
      uc_has "$UC_BASE" "myapp:outer-topic" "mutant caught: a bar that takes it for absent shows the other one's branch"
    }
  fi

  # and the checks are not blind: a bar that takes no link on the way there does not know the branch
  uc_reworded "$host" "$UC_TMP/strict" "$bar" 'by_links=True' 'by_links=False' && {
    uc_capture linked/strict uc_bar_of "$UC_TMP/strict" "$alone"
    uc_lacks "$UC_BASE" "alone-topic" "mutant caught: a bar that follows no link to the git directory shows no branch"
  }
}

# "I work in a folder of a submodule. My status line shows the branch of the submodule, wherever in it I am."
journey_work_in_a_folder_of_a_submodule() {
  local host outer place shows
  uc_world
  uc_more_tools
  host="$UC_TMP/submodule-host"
  uc_plugin "$UC_TMP/submodule-plugin"
  uc_reworded "$UC_TMP/submodule-plugin" "$host" sentinels/hmd-statusline.py 'GIT_WAIT_S = 0.6' 'GIT_WAIT_S = 30' || return   # a busy machine can need it
  # given a submodule as git lays it out: its git directory is in that of the repository around it, and its .git is a file that says where, counted from there
  outer="$WS/outer"
  uc_repo "$outer/lib"
  uc_git "$outer/lib" checkout -q -b lib-topic
  mkdir -p "$outer/lib/src/deep"
  uc_repo "$outer"
  uc_git "$outer" checkout -q -b outer-topic
  mkdir "$outer/.git/modules"
  mv "$outer/lib/.git" "$outer/.git/modules/lib"
  printf 'gitdir: ../.git/modules/lib\n' >"$outer/lib/.git"
  # when I work at its top, in a folder of it, further down, and beside it
  while IFS='|' read -r place shows; do
    uc_capture "submodule/$place" uc_bar_of "$host" "$WS/$place"
    uc_has "$UC_BASE" "myapp:$shows " "$place: the branch and the counts of where I am"
  done <<<'outer/lib|lib-topic ~1
outer/lib/src|lib-topic ~1
outer/lib/src/deep|lib-topic ~1
outer|outer-topic ~2'
}
