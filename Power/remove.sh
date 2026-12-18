#!/bin/sh
set -eu
export PATH=/usr/bin:/bin:/usr/sbin:/sbin LC_ALL=C
label=app.lidline.power
file=/Library/LaunchDaemons/app.lidline.power.plist
[ "$(/usr/bin/id -u)" = 0 ] && [ "$(/usr/bin/uname -s)" = Darwin ] || exit 11
[ -f "$file" ] || exit 0
[ ! -L "$file" ] && [ "$(/usr/libexec/PlistBuddy -c 'Print :Label' "$file")" = "$label" ] || exit 13
if /bin/launchctl print "system/$label" >/dev/null 2>&1; then
    /bin/launchctl bootout "system/$label"
fi
/usr/bin/pmset -a disablesleep 0
/bin/rm -f "$file"
