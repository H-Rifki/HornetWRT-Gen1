# HornetWRT SSH dashboard login
case "$-" in
    *i*)
        if [ -n "${SSH_TTY:-}" ] && [ -z "${FAILSAFE:-}" ] &&
            [ ! -e /tmp/.failsafe ] && [ -t 0 ] && [ -t 1 ] &&
            [ -x /usr/bin/hornet-dashboard ]; then
            /usr/bin/hornet-dashboard --status || :
        fi
        ;;
esac
