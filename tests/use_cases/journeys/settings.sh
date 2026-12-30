#!/usr/bin/env bash
# shellcheck disable=SC2154 # the variables and helpers below come from lib.sh, which run.sh sources first
# Journeys of a settings file that is not a tidy one. What a person has in it is theirs: a file the registrars cannot read is left byte for byte and
# they say so, and one they can rewrite stays the kind of file it was (a symlink stays a link, the permissions stay).

uc_claude_registrar() { uc_capture "$1" uc_in_world HEIMDALL_STATUSLINE_SETTINGS="$2" bash "$REPO/bin/heimdall-statusline-register" "${3:-register}"; }
uc_cursor_registrar() { uc_capture "$1" uc_in_world HEIMDALL_CURSOR_CLI_CONFIG="$2" bash "$REPO/bin/heimdall-statusline-register-cursor" "${3:-register}"; }
uc_mode() { "$UC_PY" -c 'import os, sys; print("%o" % (os.stat(sys.argv[1]).st_mode & 0o7777))' "$1"; }
uc_rc_is() { if [ "$UC_RC" = "$1" ]; then uc_ok "$2"; else uc_bad "$2" "exit $UC_RC, stderr [$(head -c 200 "$UC_BASE.err")]"; fi; }
uc_is_link() { if [ -L "$1" ]; then uc_ok "$2"; else uc_bad "$2"; fi; }

# uc_refused <file> <copy> <what>: the last run failed in one line naming the file, and left it byte for byte with nothing lying beside it
uc_refused() {
  local lines
  if [ "$UC_RC" -ne 0 ]; then uc_ok "$3: it exits non-zero"; else uc_bad "$3: it exits non-zero" "exit $UC_RC"; fi
  uc_says "$UC_BASE" skipped "$3: it says skipped"
  lines="$(wc -l <"$UC_BASE.err" | tr -d ' ')"
  if [ "$lines" = 1 ] && grep -qF -- "$1" "$UC_BASE.err"; then uc_ok "$3: one line names the file"; else uc_bad "$3: one line names the file" "$(cat "$UC_BASE.err")"; fi
  uc_file_unchanged "$1" "$2" "$3: the file is byte for byte as I left it"
  if [ -z "$(find "$HOMED" -name '.*.tmp')" ]; then uc_ok "$3: no temporary file is left behind"; else uc_bad "$3: no temporary file is left behind"; fi
}

# "I edited my Claude Code settings by hand and slipped: the next session must not replace them with the bar's two entries."
journey_settings_i_broke_by_hand_are_never_rewritten() {
  local settings broken n=0
  uc_world
  settings="$HOMED/.claude/settings.json"
  mkdir -p "$HOMED/.claude"
  # given, in turn: a trailing comma, a comment, a list where an object belongs, bytes that are not UTF-8
  for broken in '{"theme":"dark","env":{"A":"1"},}' $'// my notes\n{"theme":"dark"}' '["not","an","object"]' $'{"theme":"\xff"}'; do
    n=$((n + 1))
    printf '%s' "$broken" >"$settings"
    cp "$settings" "$UC_TMP/broken.before"
    # when a session starts
    uc_claude_registrar "broken$n" "$settings"
    # then
    uc_refused "$settings" "$UC_TMP/broken.before" "broken settings $n"
    uc_claude_registrar "broken$n-status" "$settings" status
    uc_says "$UC_BASE" skipped "status does not promise to register into broken settings $n"
  done
  # and once I have mended the file, the bar is wired and what I had is still there
  printf '{"theme":"dark"}' >"$settings"
  uc_claude_registrar mended "$settings"
  uc_says "$UC_BASE" registered "once mended, the bar is registered"
  uc_json_is "$settings" theme dark "and my theme is still there"
}

# "My settings file is empty, or an editor saved it with a byte-order mark: I still get the bar, and lose nothing."
journey_settings_empty_or_with_a_byte_order_mark_still_get_the_bar() {
  local settings content n=0
  uc_world
  settings="$HOMED/.claude/settings.json"
  mkdir -p "$HOMED/.claude"
  for content in '' $'\n  \n'; do
    n=$((n + 1))
    printf '%s' "$content" >"$settings"
    uc_claude_registrar "empty$n" "$settings"
    uc_rc_is 0 "an empty file is no error ($n)"
    uc_says "$UC_BASE" registered "the bar is registered into it ($n)"
    uc_json_has "$settings" statusLine.command "hooks/statusline.sh" "the file now names the bar ($n)"
  done
  printf '\357\273\277{"theme":"dark","env":{"A":"1"}}' >"$settings"
  uc_claude_registrar bom "$settings"
  uc_says "$UC_BASE" registered "a file with a byte-order mark is read and the bar registered"
  uc_json_is "$settings" theme dark "my theme survives"
  uc_json_is "$settings" env.A 1 "and my environment"
}

# "I keep settings.json in my dotfiles and link to it: installing updates the file behind the link, and the link stays."
journey_settings_i_link_from_my_dotfiles_stay_linked() {
  local settings target
  uc_world
  settings="$HOMED/.claude/settings.json"
  target="$HOMED/dotfiles/claude.json"
  mkdir -p "$HOMED/.claude" "$HOMED/dotfiles"
  printf '{"theme":"dark"}' >"$target"
  chmod 644 "$target"
  ln -s ../dotfiles/claude.json "$settings"
  uc_claude_registrar linked "$settings"
  uc_says "$UC_BASE" registered "the bar is registered"
  uc_is_link "$settings" "settings.json is still a link"
  uc_json_has "$target" statusLine.command "hooks/statusline.sh" "the file in my dotfiles names the bar"
  uc_json_is "$target" theme dark "and keeps my theme"
  if [ "$(uc_mode "$target")" = 644 ]; then uc_ok "with the permissions it had"; else uc_bad "with the permissions it had" "$(uc_mode "$target")"; fi
  # a link whose file is not written yet
  rm "$target"
  uc_claude_registrar dangling "$settings"
  uc_says "$UC_BASE" registered "a link to a file not written yet gets that file"
  uc_is_link "$settings" "and settings.json is still a link"
  uc_json_has "$target" statusLine.command "hooks/statusline.sh" "written where the link points"
  # and a broken file behind the link is left alone
  printf '{"theme":' >"$target"
  cp "$target" "$UC_TMP/linked.before"
  uc_claude_registrar linked-broken "$settings"
  uc_refused "$settings" "$UC_TMP/linked.before" "a broken file behind the link"
  uc_is_link "$settings" "the link is still a link"
}

# "I made settings.json read-only, or sudo left it unreadable to me: it is not replaced."
journey_settings_i_protected_are_not_replaced() {
  local settings
  uc_world
  settings="$HOMED/.claude/settings.json"
  mkdir -p "$HOMED/.claude"
  printf '{"theme":"dark"}' >"$settings"
  cp "$settings" "$UC_TMP/ro.before"
  chmod 444 "$settings"
  uc_claude_registrar ro "$settings"
  uc_refused "$settings" "$UC_TMP/ro.before" "a read-only file"
  if [ "$(uc_mode "$settings")" = 444 ]; then uc_ok "it is still read-only"; else uc_bad "it is still read-only" "$(uc_mode "$settings")"; fi
  uc_claude_registrar ro-status "$settings" status
  uc_says "$UC_BASE" skipped "status does not promise to write it"
  chmod 600 "$settings"
  uc_claude_registrar rw "$settings"
  uc_says "$UC_BASE" registered "once writable, the bar is registered"
  chmod 400 "$settings"
  uc_claude_registrar ro-current "$settings"
  uc_says "$UC_BASE" current "read-only and already registered: nothing to write"
  uc_rc_is 0 "and nothing to complain about"
  [ "$(id -u)" != 0 ] || return 0 # root reads every file
  chmod 600 "$settings"
  printf '{"theme":"dark"}' >"$settings"
  cp "$settings" "$UC_TMP/unreadable.before"
  chmod 000 "$settings"
  uc_claude_registrar unreadable "$settings"
  chmod 600 "$settings"
  uc_refused "$settings" "$UC_TMP/unreadable.before" "a file I may not read"
  # a file I may write in a directory I may not: the replacement cannot be made
  cp "$settings" "$UC_TMP/locked.before"
  chmod 555 "$HOMED/.claude"
  uc_claude_registrar locked "$settings"
  chmod 755 "$HOMED/.claude"
  uc_refused "$settings" "$UC_TMP/locked.before" "a file in a locked directory"
}

# "My Cursor config holds my login: whatever state it is in, installing and removing the bar never costs me it."
journey_settings_of_cursor_keep_my_login_whatever_state_they_are_in() {
  local cfg target
  uc_world
  cfg="$HOMED/.cursor/cli-config.json"
  mkdir -p "$HOMED/.cursor" "$HOMED/dotfiles"
  # given a config with a slip in it
  printf '{"authInfo":{"email":"asha@example.com"},}' >"$cfg"
  cp "$cfg" "$UC_TMP/cursor.before"
  uc_cursor_registrar cursor-broken "$cfg"
  uc_refused "$cfg" "$UC_TMP/cursor.before" "installing into a broken config"
  uc_cursor_registrar cursor-broken-remove "$cfg" unregister
  uc_refused "$cfg" "$UC_TMP/cursor.before" "removing from a broken config"
  uc_cursor_registrar cursor-broken-status "$cfg" status
  uc_says "$UC_BASE" skipped "status agrees there is nothing it can do"
  # one saved with a byte-order mark
  printf '\357\273\277{"authInfo":{"email":"asha@example.com"}}' >"$cfg"
  uc_cursor_registrar cursor-bom "$cfg"
  uc_says "$UC_BASE" registered "a config with a byte-order mark is read"
  uc_json_is "$cfg" authInfo.email asha@example.com "and my login is still there"
  # a read-only one that already has the bar
  chmod 400 "$cfg"
  cp "$cfg" "$UC_TMP/cursor.ro"
  uc_cursor_registrar cursor-ro "$cfg"
  uc_says "$UC_BASE" current "read-only and already wired: nothing to write"
  uc_cursor_registrar cursor-ro-remove "$cfg" unregister
  uc_refused "$cfg" "$UC_TMP/cursor.ro" "removing from a read-only config"
  # an empty one
  chmod 600 "$cfg"
  : >"$cfg"
  uc_cursor_registrar cursor-empty-remove "$cfg" unregister
  uc_says "$UC_BASE" not-registered "an empty config has nothing to remove"
  uc_rc_is 0 "which is no error"
  uc_cursor_registrar cursor-empty "$cfg"
  uc_says "$UC_BASE" registered "an empty config gets the bar"
  # and one linked from my dotfiles
  target="$HOMED/dotfiles/cursor.json"
  printf '{"authInfo":{"email":"asha@example.com"}}' >"$target"
  chmod 600 "$target"
  rm "$cfg"
  ln -s "$target" "$cfg"
  uc_cursor_registrar cursor-linked "$cfg"
  uc_json_is "$target" statusLine.command "$REPO/bin/heimdall-statusline" "the file behind the link is wired"
  uc_cursor_registrar cursor-linked-remove "$cfg" unregister
  uc_says "$UC_BASE" unregistered "and unwired again"
  uc_is_link "$cfg" "the link is still a link"
  uc_json_is "$target" authInfo.email asha@example.com "my login is still there"
  if [ "$(uc_mode "$target")" = 600 ]; then uc_ok "and the file is still mine alone to read"; else uc_bad "and the file is still mine alone to read" "$(uc_mode "$target")"; fi
}
