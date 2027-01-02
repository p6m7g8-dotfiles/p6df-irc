# shellcheck shell=bash

main() {
    local script="$1"
    shift

    # dependencies: dotfiles root, or cloned inside the module folder (CI)
    local root
    root=$(cd "$(dirname "$script")/.." && pwd)
    local dfz="${P6_DFZ_SRC_P6M7G8_DOTFILES_DIR:-$root/..}"
    local common="$dfz/p6common"
    [ -d "$common/lib" ] || common="$root/p6common"
    local tmuxmod="$dfz/p6df-tmux"
    [ -d "$tmuxmod/lib" ] || tmuxmod="$root/p6df-tmux"

    . "$common/lib/_bootstrap.sh"
    p6_bootstrap "$common"
    . "$common/conf/prod/return.sh"

    . "$tmuxmod/lib/cmd.sh"
    . "$tmuxmod/lib/session.sh"
    . "$root/init.zsh"
    . "$root/lib/irc.sh"

    local tmp
    tmp=$(mktemp -d "${TMPDIR:-/tmp}/p6t.XXXXXX") || exit 1
    [ -n "$tmp" ] && [ -d "$tmp" ] || { echo "no temp dir" >&2; exit 1; }

    p6_test_setup "8"

    p6_test_start "deps"
    (
        p6df::modules::irc::deps
        # shellcheck disable=SC2154 # ModuleDeps is set by deps
        p6_test_assert_contains "${ModuleDeps[*]}" "p6m7g8-dotfiles/p6df-tmux" "deps has p6df-tmux"
        p6_test_assert_not_contains "${ModuleDeps[*]}" "p6df-shell" "deps has no p6df-shell"
        p6_test_assert_eq "$([ -e "$root/lib/cmd.sh" ] && echo y)" "" "lib/cmd.sh is gone"
    )
    p6_test_finish

    p6_test_start "aliases"
    (
        p6df::modules::irc::aliases::init "irc" "$root"
        local a target ok=""
        for a in p6_irc p6_irc_attach p6_irc_init; do
            target=$(alias "$a" | sed "s/^[^=]*=//; s/^['\"]//; s/['\"]\$//")
            type "$target" >/dev/null 2>&1 && ok="$ok $a"
        done
        p6_test_assert_eq "$ok" " p6_irc p6_irc_attach p6_irc_init" "each alias resolves to a function"
    )
    p6_test_finish

    p6_test_start "run"
    (
        local stub="$tmp/stub"
        mkdir -p "$stub" || exit 1

        # stub tmux: record args, fail on attach when STUB_FAIL_ATTACH=1
        printf '%s\n' '#!/bin/sh' \
            'echo "$*" >>"$STUB_LOG"' \
            'if [ "$1" = attach ] && [ "$STUB_FAIL_ATTACH" = 1 ]; then exit 1; fi' \
            'exit 0' >"$stub/tmux"
        chmod +x "$stub/tmux"

        export PATH="$stub:$PATH"
        export STUB_LOG="$tmp/log"

        : >"$STUB_LOG"
        STUB_FAIL_ATTACH=0 p6df::modules::irc::cmd
        p6_test_assert_eq "$(cat "$STUB_LOG")" "attach -d -t irc" "cmd: attaches when session exists"

        : >"$STUB_LOG"
        STUB_FAIL_ATTACH=1 p6df::modules::irc::cmd
        p6_test_assert_eq "$(cat "$STUB_LOG")" "attach -d -t irc
new -s irc irssi" "cmd: creates session when attach fails"

        : >"$STUB_LOG"
        p6df::modules::irc::attach
        p6_test_assert_eq "$(cat "$STUB_LOG")" "attach -d -t irc" "attach"

        : >"$STUB_LOG"
        p6df::modules::irc::start
        p6_test_assert_eq "$(cat "$STUB_LOG")" "new -s irc irssi" "start"
    )
    p6_test_finish

    p6_test_teardown
    rm -rf "$tmp"
}

main "$0" "$@"
