#!/bin/sh
# AW1000 Gen1 front panel: RGB 5G/signal; single green power, Wi-Fi, Internet, phone.
[ "$(cat /tmp/sysinfo/board_name 2>/dev/null)" = 'arcadyan,aw1000' ] || exit 0
led() {
    local p="/sys/class/leds/$1" mode="$2" target trigger
    [ -w "$p/brightness" ] || return 0
    case "$mode" in
        blink)
            # Do not reset a running timer on every poll.
            grep -q '\[timer\]' "$p/trigger" 2>/dev/null || {
                echo timer > "$p/trigger" 2>/dev/null || return 0
                echo 500 > "$p/delay_on" 2>/dev/null || :
                echo 500 > "$p/delay_off" 2>/dev/null || :
            } ;;
        on|off)
            grep -q '\[none\]' "$p/trigger" 2>/dev/null || echo none > "$p/trigger" 2>/dev/null || :
            target=0
            [ "$mode" = off ] || target="$(cat "$p/max_brightness")"
            [ "$(cat "$p/brightness")" = "$target" ] || echo "$target" > "$p/brightness" 2>/dev/null || : ;;
    esac
}
enabled() { [ "$(uci -q get "5g-led.station.enable_$1" || echo 1)" = 1 ]; }
rgb() {
    local group="$1" shade="$2" mode="$3" c
    for c in red green blue; do
        case "$shade:$c" in
            red:red|green:green|blue:blue|yellow:red|yellow:green|purple:red|purple:blue|cyan:green|cyan:blue|white:*)
                led "$c:$group" "$mode" ;;
            *) led "$c:$group" off ;;
        esac
    done
}
panel_off() {
    rgb 5g off off; rgb signal off off
    for item in power wifi internet phone; do led "green:$item" off; done
}
boot_animation() {
    [ ! -e /tmp/hornet-panel-boot ] || return 0
    touch /tmp/hornet-panel-boot
    panel_off
    # Three-phase startup animation: RGB colour wave, then panel sweep.
    for shade in blue cyan green yellow purple; do
        rgb 5g "$shade" on
        rgb signal "$shade" on
        sleep 0.15
    done
    panel_off
    for item in power 5g signal wifi internet phone; do
        case "$item" in 5g|signal) rgb "$item" white on ;; *) led "green:$item" on ;; esac
        sleep 0.18
    done
    sleep 0.25
    panel_off
}
refresh() {
    local json mode rsrp modem_ok net wifi_dev
    # Read-only QModem RPC: no AT port guessing, SIM reset or connection changes.
    json="$(ubus -t 6 call modem_ctrl info 2>/dev/null)" || json='{}'
    modem_ok="$(printf '%s' "$json" | jq -r 'any(.info[]?.modem_info[]?; ((.value // "") | tostring | length) > 0)' 2>/dev/null)"
    mode="$(printf '%s' "$json" | jq -r '[.info[]?.modem_info[]? | select((.key // "" | ascii_downcase) | test("network.?mode|network.?type|rat|radio.?access")) | .value | tostring] | join(" ") | ascii_upcase' 2>/dev/null)"
    rsrp="$(printf '%s' "$json" | jq -r '[.info[]?.modem_info[]? | select((.key // "" | ascii_downcase) | test("rsrp")) | .value | tostring | try capture("(?<n>-[0-9]+)").n | tonumber] | last // empty' 2>/dev/null)"
    if enabled power; then led green:power on; else led green:power off; fi
    if enabled 5g; then
        case "$mode" in
            *NSA*|*EN-DC*) rgb 5g blue on ;;
            *SA*|*NR5G*|*5G*) rgb 5g purple on ;;
            *LTE*|*4G*) rgb 5g yellow on ;;
            *) rgb 5g red blink ;;
        esac
    else rgb 5g off off; fi
    if enabled mobile_signal; then
        if [ -n "$rsrp" ] && [ "$rsrp" -ge -95 ] 2>/dev/null; then rgb signal green on
        elif [ -n "$rsrp" ] && [ "$rsrp" -ge -110 ] 2>/dev/null; then rgb signal yellow on
        elif [ -n "$rsrp" ]; then rgb signal red on
        else rgb signal red blink; fi
    else rgb signal off off; fi
    # Green-only internet indicator: lit only after a successful probe.
    if enabled internet; then
        if { ip route show default | grep -q '^default' || ip -6 route show default | grep -q '^default'; } &&
           { ping -c 1 -W 2 1.1.1.1 >/dev/null 2>&1 || ping -c 1 -W 2 8.8.8.8 >/dev/null 2>&1 || ping6 -c 1 -W 2 2606:4700:4700::1111 >/dev/null 2>&1; }; then
            led green:internet on
        else led green:internet blink; fi
    else led green:internet off; fi
    if enabled wifi; then
        wifi_dev="$(ubus -t 3 call network.wireless status 2>/dev/null | jq -r '[.[] | select(.up == true) | .interfaces[]? | select(.config.mode == "ap") | .ifname // empty] | first // empty' 2>/dev/null)"
        if [ -n "$wifi_dev" ] && [ -d "/sys/class/net/$wifi_dev" ]; then
            p=/sys/class/leds/green:wifi
            if [ -w "$p/device_name" ] || grep -qw netdev "$p/trigger" 2>/dev/null; then
                grep -q '\[netdev\]' "$p/trigger" 2>/dev/null || echo netdev > "$p/trigger" 2>/dev/null || :
                if [ -w "$p/device_name" ]; then
                    [ "$(cat "$p/device_name")" = "$wifi_dev" ] || echo "$wifi_dev" > "$p/device_name" 2>/dev/null || :
                    for attr in link tx rx; do [ -w "$p/$attr" ] && echo 1 > "$p/$attr" 2>/dev/null || :; done
                else led green:wifi on; fi
            else led green:wifi on; fi
        elif ubus -t 3 call network.wireless status 2>/dev/null | jq -e 'any(.[]; .up == true)' >/dev/null 2>&1; then led green:wifi on
        else led green:wifi off; fi
    else led green:wifi off; fi
    # If a voice daemon owns the phone LED, leave its live call status intact.
    if ! pidof awvoice-phoned >/dev/null 2>&1; then
        if enabled phone; then
            if [ "$modem_ok" = true ]; then led green:phone on; else led green:phone blink; fi
        else led green:phone off; fi
    fi
}
case "$1" in
    --once) refresh ;;
    --off) panel_off ;;
    --daemon)
        trap 'exit 0' TERM INT
        boot_animation
        while :; do refresh; sleep 8; done ;;
    *) refresh ;;
esac
