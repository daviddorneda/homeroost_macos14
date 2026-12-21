# Sourced by the scripts that act on the signed-in user's homed.
#
# homed is a per-user LaunchAgent in gui/<uid>. The Mac app runs install.sh and
# uninstall.sh as root through an administrator prompt, where `id -u` is 0 and
# $HOME is root's, so the user has to be found explicitly.
#
# Order: HOMEROOST_TARGET_UID (set by the app), the caller's own uid when not
# root, SUDO_UID, then the owner of the console. Root itself is refused.
#
# Sets TARGET_UID, TARGET_USER and TARGET_HOME.

resolve_target_user() {
  local uid="${HOMEROOST_TARGET_UID:-}"
  if [[ -z "$uid" ]]; then
    if [[ "$(id -u)" -ne 0 ]]; then
      uid="$(id -u)"
    elif [[ -n "${SUDO_UID:-}" ]]; then
      uid="${SUDO_UID}"
    else
      uid="$(stat -f %u /dev/console)"
    fi
  fi

  if ! [[ "$uid" =~ ^[0-9]+$ ]] || [[ "$uid" -eq 0 ]]; then
    echo "ERROR: could not find the signed-in user (got uid '${uid}'). Sign in on this Mac and try again." >&2
    return 1
  fi

  local name home
  if ! name="$(id -un "$uid" 2>/dev/null)"; then
    echo "ERROR: no user with uid ${uid}." >&2
    return 1
  fi
  home="$(dscl . -read "/Users/${name}" NFSHomeDirectory 2>/dev/null | awk '{print $2}')"
  if [[ -z "$home" || ! -d "$home" ]]; then
    echo "ERROR: could not find the home folder of ${name}." >&2
    return 1
  fi
  if ! launchctl print "gui/${uid}" >/dev/null 2>&1; then
    echo "ERROR: ${name} has no GUI session (gui/${uid}). Sign in on this Mac and try again." >&2
    return 1
  fi

  TARGET_UID="$uid"
  TARGET_USER="$name"
  TARGET_HOME="$home"
  echo "[homeroost] Target user: ${TARGET_USER} (uid ${TARGET_UID}, gui/${TARGET_UID}); running as uid $(id -u)"
}

# Runs a command as the target user, with sudo only when the script runs as root.
as_target_user() {
  if [[ "$(id -u)" -eq 0 ]]; then
    sudo -u "${TARGET_USER}" -H "$@"
  else
    "$@"
  fi
}
