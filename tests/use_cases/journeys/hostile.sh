#!/usr/bin/env bash
# shellcheck disable=SC2154 # the variables and helpers below come from lib.sh, which run.sh sources first
# The journey of a repository that is not to be trusted: it ships python of its own, under the names the standard library uses.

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
