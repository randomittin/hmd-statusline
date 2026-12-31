#!/usr/bin/env bash
# tests/use_cases/run.sh -- the `use-cases` check of .heimdall/repo-checks.json: what a person does with the bar, run through the repo's real entry points.
#
#   bash tests/use_cases/run.sh [text]      every journey, or only the journeys whose name contains the text
#
# The journeys (one per thing a user comes to the bar for; the list is the suite's spec, see README.md):
#   fresh session first glance                  I open Claude Code in a new repository and look at the bar
#   the host sends garbage                      before the session has data, or with a broken payload: one brand line, never an error
#   work a while and watch the context fill     42% is the carried golden; the end of the bar turns gold past 70% and red past 90%
#   shrink the terminal                         a 48-cell bar and a one-line 30-cell bar, the carried goldens, no word cut in half
#   the same bar on every terminal              4 widths x truecolor / 256 / 16 colours = the 12 carried density goldens
#   see my teammates on the wall                names and states, +N when they do not fit, never me, and the one who went quiet is gone
#   run parallel agents and see each one        the swarm block lists live agents only; one agent alone changes nothing
#   subagent progress rows                      one faint row per running subagent under the transcript
#   cursor user                                 Cursor's width wins over a stale COLUMNS; a nameless model is labelled Cursor
#   python is missing                           the bar prints [ heimdall ] and exits 0
#   install wires the bar into claude code      registered, then current, and the command written draws the bar
#   install keeps the statusline i already have mine is never replaced
#   install wires the bar into cursor ...       registered, current, unregistered; the Cursor login is never touched
#   cursor install keeps the statusline ...     mine is never replaced or removed
#   settings i broke by hand ...                left byte for byte, one line naming the file, exit 1
#   settings empty or with a byte order mark    still get the bar, nothing lost
#   settings i link from my dotfiles ...        the link stays, the file behind it is updated
#   settings i protected ...                    read-only, unreadable or in a locked directory: not replaced
#   settings of cursor keep my login ...        the same for ~/.cursor/cli-config.json, register and unregister
#   show my sigil                               3 sizes x 3 colour classes = the 9 carried sigil goldens
#   give my sigil a png avatar                  a real PNG, the same bytes every time
#   a repository that ships python of its own   its stand-ins for the standard library are never imported, whatever is run from inside it
#   a repository with links where notes go      nothing they lead to is written, and the bar still draws
#   a repository whose git settings name programs  its counts are shown and none of the programs runs
#   a repository with files not to be read      links, pipes and huge files where the bar reads: it comes at once, and as if they were not there
#   my own files behind links                   a session in my home, whose .heimdall is a link, draws and keeps its notes as ever
#   .git is a link                              git-annex, Google's repo, or I moved it: the branch and the counts are those of a .git in its place
#   a folder of a submodule                     the branch is that of the submodule, wherever in it I am, and not that of the repository around it
#   names that steer the terminal               in directories, branches, notes, agents, tasks: they are read, without what a terminal would obey
#   names in every script                       accents, joiners, wide letters, right to left: shown as they are written
#
# Hermetic: no network, no heimdall, a frozen clock, a new HOME per journey (lib.sh). Exit 0 when every journey passes, 1 when one fails, 2 when it cannot run.
set -u
UC_RUN_DIR="$(cd "$(dirname "$0")" && pwd)" || exit 2
# shellcheck source=lib.sh
. "$UC_RUN_DIR/lib.sh"
for journey_file in "$UC_RUN_DIR"/journeys/*.sh; do
  # shellcheck source=/dev/null
  . "$journey_file"
done
uc_init || exit 2

filter="${1:-}"
journeys=0
assertions=0
failed=0
names="$(compgen -A function | grep '^journey_' | sort)"
for fn in $names; do
  case "$fn" in *"$filter"*) ;; *) continue ;; esac
  journeys=$((journeys + 1))
  printf '\n%s\n' "journey: $(printf '%s' "${fn#journey_}" | tr '_' ' ')"
  rm -f "$UC_TMP/result"
  (
    trap uc_stop_sleepers EXIT
    "$fn"
    printf '%s %s\n' "$UC_PASS" "$UC_FAIL" >"$UC_TMP/result"
  )
  if [ -f "$UC_TMP/result" ]; then
    read -r passed bad <"$UC_TMP/result"
  else
    passed=0
    bad=1
    echo "    FAIL the journey stopped before it finished"
  fi
  assertions=$((assertions + passed + bad))
  failed=$((failed + bad))
done

printf '\nuse-cases: %s journeys, %s checks, %s failed\n' "$journeys" "$assertions" "$failed"
if [ "$journeys" -eq 0 ]; then
  echo "use-cases: no journey is named like '$filter'" >&2
  exit 2
fi
[ "$failed" -eq 0 ]
