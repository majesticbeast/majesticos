# shellcheck shell=bash
# Every terminal opens in fish. Bash stays the login shell, because the desktop
# session, Homebrew and scripts get their setup from it, and fish cannot read that.
#
# This does nothing for scripts, `ssh host command`, the desktop session or root.
# To get bash: type `bash`. To always get bash: touch ~/.config/no-fish
if [ -n "${BASH_VERSION-}" ] && [ -z "${BASH_EXECUTION_STRING-}" ] &&
    [ "${-#*i}" != "$-" ] && [ -t 0 ] && [ -t 1 ] && [ "${TERM-}" != dumb ] &&
    [ -x /usr/bin/fish ] && [ ! -e "${HOME-}/.config/no-fish" ] &&
    [ "$(id -u)" != 0 ] && [ "$(cat "/proc/${PPID}/comm" 2>/dev/null)" != fish ]; then
    if shopt -q login_shell; then
        exec /usr/bin/fish --login
    else
        exec /usr/bin/fish
    fi
fi
