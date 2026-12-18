#!/bin/sh
# Runs as a launchd job. No networking, configuration files or user input.
export PATH=/usr/bin:/bin:/usr/sbin:/sbin LC_ALL=C
umask 077
mode=unknown
lid=No
ticks=0
restore() {
    if [ "$mode" != 0 ]; then /usr/bin/pmset -a disablesleep 0; fi
}
trap restore EXIT
trap 'exit 0' HUP INT TERM
while :; do
    desired=0
    if info=$(/usr/bin/pmset -g batt 2>/dev/null); then
        case "$info" in
            "Now drawing from 'AC Power'"*)
                if printf '%s\n' "$info" | /usr/bin/awk -F'%' '
                    /InternalBattery/ && NF>1 {
                        sub(/^.*[^0-9]/,"",$1)
                        if ($1+0>=15 && $1+0<=100) ok=1
                    }
                    END {exit !ok}
                '; then desired=1; fi ;;
        esac
    fi
    if [ "$mode" != "$desired" ] || [ "$ticks" -ge 10 ]; then
        ticks=0
        actual=$(/usr/bin/pmset -g | /usr/bin/awk '$1=="SleepDisabled"{print $2;exit}')
        if [ "${actual:-unknown}" != "$desired" ] || { [ "$mode" = 1 ] && [ "$desired" = 0 ]; }; then
            mode=unknown
            if /usr/bin/pmset -a disablesleep "$desired"; then mode=$desired; fi
        else
            mode=$desired
        fi
    fi
    if [ "$mode" = 1 ]; then
        if /usr/sbin/ioreg -r -k AppleClamshellState -d 1 | /usr/bin/grep -Eq '"AppleClamshellState" *= *Yes'; then
            if [ "$lid" != Yes ]; then /usr/bin/pmset displaysleepnow; fi
            lid=Yes
        else
            lid=No
        fi
    else
        lid=No
    fi
    ticks=$((ticks+1))
    /bin/sleep 3
done
