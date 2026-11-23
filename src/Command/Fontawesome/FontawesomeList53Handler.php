<?php
/**
 * moosh2 — Moodle Shell
 *
 * @copyright  2012 onwards Tomasz Muras
 * @license    http://www.gnu.org/copyleft/gpl.html GNU GPL v3 or later
 */

namespace Moosh2\Command\Fontawesome;

/**
 * Moodle 5.3 moved Font Awesome out of theme_boost into lib/bundles/fontawesome,
 * which sits in the project root above public/ ($CFG->root).
 */
class FontawesomeList53Handler extends FontawesomeList52Handler
{
    protected function variablesScssPath(): string
    {
        global $CFG;
        return $CFG->root . '/lib/bundles/fontawesome/scss/_variables.scss';
    }
}
