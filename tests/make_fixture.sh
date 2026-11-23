#!/usr/bin/env bash
#
# Build the test fixture for the Moodle at $MOODLE_DIR: reinstall from scratch,
# populate test data, run cron, then dump the database and dataroot into
# tests/test_data_setup_moodleNN/ (NN from the branch in public/version.php).
# Generalises test_data_setup_moodle52/fully_reinstall.sh for any 5.x branch.
#
# DESTRUCTIVE: drops and recreates the Moodle database and empties the dataroot.
# MySQL/MariaDB only, like clear.sh.
#
# Usage: MOODLE_DIR=/var/www/html/moodle53 bash tests/make_fixture.sh
#
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=tests/lib_config.sh
source "$SCRIPT_DIR/lib_config.sh"
: "${MOODLE_DIR:?Set MOODLE_DIR to the Moodle root (the directory holding config.php and public/)}"
PHP="${PHP:-/usr/bin/php}"
WEB_USER="${WEB_USER:-www-data}"
CONFIG_FILE="$MOODLE_DIR/config.php"
BRANCH=$(grep -oP "^\s*\\\$branch\s*=\s*'\K[0-9]+" "$MOODLE_DIR/public/version.php")
VERSION="moodle${BRANCH:0:1}${BRANCH:2:1}"
DB_NAME=$(moodle_cfg "$CONFIG_FILE" dbname); DB_USER=$(moodle_cfg "$CONFIG_FILE" dbuser)
DB_PASS=$(moodle_cfg "$CONFIG_FILE" dbpass); DB_HOST=$(moodle_cfg "$CONFIG_FILE" dbhost)
DATAROOT=$(moodle_cfg "$CONFIG_FILE" dataroot)
FIXTURE="$SCRIPT_DIR/test_data_setup_$VERSION"
echo "=== Building $VERSION fixture from $MOODLE_DIR (db $DB_NAME, dataroot $DATAROOT) ==="

mkdir -p "$FIXTURE"
if [ "$FIXTURE" != "$SCRIPT_DIR/test_data_setup_moodle52" ]; then
    cp "$SCRIPT_DIR/test_data_setup_moodle52/setup_testdata.php" "$FIXTURE/"
    for img in "$SCRIPT_DIR"/common_files/big_image_chickens_frog*.png; do
        ln -sfn "../common_files/$(basename "$img")" "$FIXTURE/$(basename "$img")"
    done
fi

mysql -u"$DB_USER" -p"$DB_PASS" -h"$DB_HOST" <<SQL
DROP DATABASE IF EXISTS \`$DB_NAME\`;
CREATE DATABASE \`$DB_NAME\` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
SQL
sudo find "${DATAROOT:?}" -mindepth 1 -delete

sudo -u "$WEB_USER" "$PHP" "$MOODLE_DIR/admin/cli/install_database.php" \
    --adminuser=admin --adminpass=a --adminemail=admin@example.com \
    --fullname="Moodle Dev" --shortname="$VERSION" --agree-license
sudo -u "$WEB_USER" "$PHP" "$FIXTURE/setup_testdata.php" "$MOODLE_DIR"
sudo -u "$WEB_USER" "$PHP" "$MOODLE_DIR/admin/cli/cron.php" || echo "cron returned non-zero (continuing)"

mysqldump -u"$DB_USER" -p"$DB_PASS" -h"$DB_HOST" "$DB_NAME" | gzip > "$FIXTURE/dump.sql.gz"
sudo rm -rf "$DATAROOT"/sessions/*
# The archive holds a directory named after the fixture, as clear.sh expects.
STAGE=$(mktemp -d); sudo cp -a "$DATAROOT" "$STAGE/$VERSION"
sudo tar czf "$FIXTURE/data.tar.gz" -C "$STAGE" "$VERSION"; sudo rm -rf "$STAGE"
sudo chown "$(id -u):$(id -g)" "$FIXTURE/data.tar.gz"
echo "=== Fixture written to $FIXTURE ==="
ls -l "$FIXTURE/dump.sql.gz" "$FIXTURE/data.tar.gz"
