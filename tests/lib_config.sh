#!/usr/bin/env bash
#
# Read a $CFG value from a Moodle config.php. Anchored to the start of a line, so
# commented examples copied from config-dist.php (which also mention
# $CFG->dataroot and friends) are ignored. Prints the first active value.
#
# Usage: moodle_cfg /path/to/config.php dataroot
#
moodle_cfg() {
    local config="$1" key="$2"
    grep -oP "^\s*\\\$CFG->${key}\s*=\s*['\"]\K[^'\"]+" "$config" 2>/dev/null | head -n 1
}

# Run the mysql/mariadb client against the Moodle database named in config.php,
# with the credentials from config.php. Extra arguments go to the client.
# Requires MOODLE_DIR. Example: moodle_db -N -B -e "SELECT COUNT(*) FROM mdl_user"
moodle_db() {
    local config="$MOODLE_DIR/config.php"
    local client
    client=$(command -v mariadb || command -v mysql)
    "$client" -u"$(moodle_cfg "$config" dbuser)" -p"$(moodle_cfg "$config" dbpass)" \
        -h"$(moodle_cfg "$config" dbhost)" "$@" "$(moodle_cfg "$config" dbname)"
}
