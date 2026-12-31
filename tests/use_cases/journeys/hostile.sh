#!/usr/bin/env bash
# shellcheck disable=SC2154 # the variables and helpers below come from lib.sh, which run.sh sources first
# The journeys of a repository that is not to be trusted: it ships python of its own under the names the standard library uses, links where the
# status line keeps its notes, and git settings that name programs.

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

# uc_payload_in <dir>: the statusLine JSON of a session working in <dir>
uc_payload_in() {
  printf '{"workspace":{"current_dir":"%s","project_dir":"%s","repo":{"name":"myapp","branch":"main"}},"model":{"display_name":"Opus 4.8"},"context_window":{"used_percentage":42},"session_id":"s1"}' "$1" "$1"
}

# uc_bar_of <plugin> <dir>: Claude Code draws the bar of the plugin at <plugin> for a session in <dir>, with nothing remembered from an earlier one; the tools
# the tools directory lacks are beside it (uc_more_tools)
uc_bar_of() {
  local scratch
  scratch="$(mktemp -d "$TMPD/s.XXXXXX")"
  (cd "$2" && uc_payload_in "$2" | uc_in_world PATH="$TMPD/more:$UC_TOOLS" PWD="$2" HMD_NOW=7 HMD_STATUSLINE_TMP="$scratch" COLUMNS=124 COLORTERM=truecolor HMD_HAID=rj GIT_CONFIG_NOSYSTEM=1 bash "$1/hooks/statusline.sh")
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

# uc_beside_host <dir>: the plugin with stand-ins for the heimdall tools it refreshes its notes with; the presence one says where it was run
uc_beside_host() {
  uc_plugin "$1"
  mkdir "$1/bin/lib"
  printf 'print("[]")\n' >"$1/bin/lib/repo_roster.py"
  printf '#!/bin/sh\necho 0\n' >"$1/bin/heimdall-agents"
  printf '#!/bin/sh\necho "[]"\n' >"$1/bin/heimdall-tier"
  printf '#!/bin/sh\necho "$1 in $(pwd -P)" >>"$HOME/presence-calls"\necho "[]"\n' >"$1/bin/heimdall-presence"
  chmod +x "$1/bin/heimdall-agents" "$1/bin/heimdall-tier" "$1/bin/heimdall-presence"
}

# uc_ten_merges <dir>: ten proven merges, which earn the badge note that is shown once
uc_ten_merges() {
  local n
  mkdir -p "$1/receipts"
  for n in 0 1 2 3 4 5 6 7 8 9; do printf '%s\tpass\n' "$n"; done >"$1/receipts/beats.log"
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
  local host m bar wrapper repo n i p1 p2 missing
  uc_world
  uc_more_tools
  host="$UC_TMP/beside-host"
  m="$UC_TMP/links-plugin"
  bar=sentinels/hmd-statusline.py
  wrapper=bin/heimdall-statusline
  uc_beside_host "$host"
  # given two agents at work, so that every note the bar keeps is due
  uc_sleeper
  p1="$(uc_last_sleeper)"
  uc_sleeper
  p2="$(uc_last_sleeper)"
  mkdir -p "$HOMED/.heimdall"
  printf '{"max_agents":4,"agents":{"coder-1":{"status":"active","pid":%s,"type":"coder","started_at":"2026-11-22T10:00:00Z"},"reviewer-1":{"status":"active","pid":%s,"type":"reviewer","started_at":"2026-11-22T10:00:00Z"}}}' "$p1" "$p2" >"$HOMED/.heimdall/agent-pool.json"

  # in an ordinary repository the notes are kept as ever
  repo="$WS/plain"
  mkdir -p "$repo/.git" "$repo/pkg"
  uc_ten_merges "$repo/pkg/.heimdall"
  uc_capture links_plain uc_bar_of "$host" "$repo/pkg"
  uc_exit_clean "an ordinary repository"
  uc_has "$UC_BASE" "10 proven merges" "and its tenth merge earns the badge note"
  missing=""
  for n in .beat-stamp .roster-cache.json .wall-cache.json .agent-tiers-cache.json .agents-count-cache .badge-offer; do
    i=0
    while [ ! -f "$repo/pkg/.heimdall/$n" ] && [ "$i" -lt 100 ]; do
      sleep 0.1
      i=$((i + 1))
    done
    [ -f "$repo/pkg/.heimdall/$n" ] || missing="$missing $n"
  done
  if [ -z "$missing" ]; then uc_ok "and its notes are kept in it"; else uc_bad "and its notes are kept in it" "missing:$missing"; fi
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
  uc_reworded "$host" "$m-1" "$bar" ' | os.O_NOFOLLOW, dir_fd=above' ', dir_fd=above' && uc_drawn m1 "$m-1" .heimdall
  uc_reworded "$host" "$m-2" "$bar" 'while not os.path.lexists(os.path.join(top, ".git")):' 'while False:' && uc_drawn m2 "$m-2" way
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

  # and the checks are not blind: take one protection away, and the program it held back runs
  uc_runs_without "the override of the file monitor" "$bad" "fsmonitor submodule-fsmonitor" '"-c", "core.fsmonitor=", ' ''
  uc_runs_without "the override of the file monitor" "$bad/nest" nested-bare-repository '"-c", "core.fsmonitor=", ' ''
  uc_runs_without "both protections from hooks" "$bad" "hooks-directory configured-hook" '"GIT_OPTIONAL_LOCKS": "0",' '' '"-c", "core.hooksPath=/dev/null"' ''
  uc_runs_without "the promise not to write the index" "$bad" configured-hook '"GIT_OPTIONAL_LOCKS": "0",' ''
  uc_runs_without "the question about filters" "$bad" "filter submodule-filter" 'off = _git_named_off(where, env, time.monotonic() + GIT_WAIT_S)' 'off = []'
  uc_runs_without "the question put to submodules" "$bad" submodule-filter 'todo += ' 'todo += [] and '
  uc_runs_without "the question where the working tree is" "$moved" moved-submodule-filter 'os.fsdecode(top)[:-1]' 'where'
  uc_runs_without "both protections from fetching" "$WS/lacking" fetch '"GIT_NO_LAZY_FETCH": "1", "GIT_ALLOW_PROTOCOL": ""' ''
  uc_runs_without "the care for what git-lfs runs" "$WS/adding" filter-extension '("filter.", "lfs.extension.")' '("filter.",)'
  uc_runs_without "the refusal of a name with an equals sign" "$WS/equals" equals-filter 'if any("=" in key for key in theirs):' 'if False:'
  # each of a pair holds on its own (one of the four is for a git new enough to know it)
  uc_holds_without "the promise not to write the index" "$bad" hooks-directory '"GIT_OPTIONAL_LOCKS": "0",'
  uc_holds_without "the override of the hooks directory" "$bad" hooks-directory '"-c", "core.hooksPath=/dev/null"'
  uc_holds_without "the word not to fetch what is missing" "$WS/lacking" fetch '"GIT_NO_LAZY_FETCH": "1", '
  uc_in_world PATH="$TMPD/more:$UC_TOOLS" GIT_CONFIG_NOSYSTEM=1 GIT_NO_LAZY_FETCH=1 git -C "$WS/lacking" status </dev/null >/dev/null 2>&1
  case " $(uc_ran) " in *" fetch "*) echo "    note this git does not know GIT_NO_LAZY_FETCH" ;; *) uc_holds_without "the ban on every transport" "$WS/lacking" fetch ', "GIT_ALLOW_PROTOCOL": ""' ;; esac

  # and with a git too old to say who set what, every filter is off and the counts are the same
  mkdir "$TMPD/newer"
  mv "$TMPD/more/git" "$TMPD/newer/git"
  printf '#!/bin/sh\nfor a in "$@"; do [ "$a" = --show-scope ] && exit 129; done\nexec "%s" "$@"\n' "$TMPD/newer/git" >"$TMPD/more/git"
  chmod +x "$TMPD/more/git"
  uc_status_of "$patient" "$bad"
  uc_same_bytes "$UC_TMP/git/patient-twin" "$UC_BASE" "an older git: the same bar"
  uc_nothing_ran "an older git"
}
