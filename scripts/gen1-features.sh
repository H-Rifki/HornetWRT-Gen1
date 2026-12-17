#!/usr/bin/env bash
set -euo pipefail
root=${1:-immortalwrt}
test -d "$root/files"
overlay="$root/files"
feed_url="https://raw.githubusercontent.com/Zairifki/HornetWRT-Gen1/packages-gen1/6.12.112-f5c9faae9eaf6a408c665bc3d6f7d8ba"
mkdir -p "$overlay/etc/opkg" "$overlay/etc/uci-defaults" "$overlay/etc/init.d" "$overlay/etc/rc.d" "$overlay/usr/bin"
printf 'src/gz hornetwrt_gen1 %s\n' "$feed_url" > "$overlay/etc/opkg/distfeeds.conf"

cat > "$overlay/etc/uci-defaults/99-hornet-gen1" <<'EOF'
#!/bin/sh
# Apply only on the supported board. Do not copy a modem model or port.
[ "$(cat /tmp/sysinfo/board_name 2>/dev/null)" = 'arcadyan,aw1000' ] || exit 0
if uci -q get qmodem.main >/dev/null; then
    if ! uci -q get qmodem.main.enable_usb_scan >/dev/null; then
        uci set qmodem.main.enable_usb_scan='1'
    fi
    if ! uci -q get qmodem.main.enable_pcie_scan >/dev/null; then
        uci set qmodem.main.enable_pcie_scan='1'
    fi
    uci commit qmodem
fi
# Replace stale distribution feeds retained across a sysupgrade.
printf '%s\n' 'src/gz hornetwrt_gen1 https://raw.githubusercontent.com/Zairifki/HornetWRT-Gen1/packages-gen1/6.12.112-f5c9faae9eaf6a408c665bc3d6f7d8ba' > /etc/opkg/distfeeds.conf
exit 0
EOF
chmod 0755 "$overlay/etc/uci-defaults/99-hornet-gen1"
cat > "$overlay/etc/init.d/hornet-modem-boot" <<'EOF'
#!/bin/sh /etc/rc.common
START=21
start() {
    [ "$(cat /tmp/sysinfo/board_name 2>/dev/null)" = 'arcadyan,aw1000' ] || return 0
    for name in red:phone red:signal; do
        led="/sys/class/leds/$name"
        [ -w "$led/trigger" ] || continue
        printf '%s\n' heartbeat > "$led/trigger" 2>/dev/null || true
    done
}
EOF
chmod 0755 "$overlay/etc/init.d/hornet-modem-boot"
ln -sfn ../init.d/hornet-modem-boot "$overlay/etc/rc.d/S21hornet-modem-boot"

# Reimplement the status worker around the QModem RPC interface instead of
# depending on modeminfo.settings.comm (which the Gen1 Modem Info no longer has).
cat > "$overlay/usr/bin/led-status.sh" <<'EOF'
#!/bin/sh
[ "$(cat /tmp/sysinfo/board_name 2>/dev/null)" = 'arcadyan,aw1000' ] || exit 0
led() {
    local p="/sys/class/leds/$1" mode="$2"
    [ -w "$p/brightness" ] || return 0
    case "$mode" in
        blink) printf '%s\n' heartbeat > "$p/trigger" 2>/dev/null || true ;;
        on|off)
            printf '%s\n' none > "$p/trigger" 2>/dev/null || true
            if [ "$mode" = on ]; then
                cat "$p/max_brightness" > "$p/brightness" 2>/dev/null || true
            else
                printf '%s\n' 0 > "$p/brightness" 2>/dev/null || true
            fi
            ;;
    esac
}
enabled() { [ "$(uci -q get "5g-led.station.enable_$1" || echo 1)" = 1 ]; }
color() {
    local group="$1" shade="$2" state="${3:-on}"
    led "red:$group" off; led "green:$group" off; led "blue:$group" off
    case "$shade" in
        yellow) led "red:$group" "$state"; led "green:$group" "$state" ;;
        red|green|blue) led "$shade:$group" "$state" ;;
    esac
}
# One bounded read-only query; QModem selects the vendor and AT port.
json="$(ubus -t 10 call modem_ctrl info 2>/dev/null)" || json='{}'
modem_ok="$(printf '%s' "$json" | jq -r 'any(.info[]?.modem_info[]?; ((.value // "") | tostring | length) > 0)' 2>/dev/null)"
mode="$(printf '%s' "$json" | jq -r '[.info[]?.modem_info[]? | select((.key // "") == "network_mode" or (.key // "") == "Network Type") | .value] | join(" ")' 2>/dev/null)"
sinr="$(printf '%s' "$json" | jq -r '[.info[]?.modem_info[]? | select((.key // "" | ascii_downcase) == "sinr") | .value | tonumber?] | last // empty' 2>/dev/null)"
rsrp="$(printf '%s' "$json" | jq -r '[.info[]?.modem_info[]? | select((.key // "" | ascii_downcase) == "rsrp") | .value | tonumber?] | last // empty' 2>/dev/null)"
if enabled power; then led green:power on; else led green:power off; fi
if enabled phone; then
    if [ "$modem_ok" = true ]; then color phone green; else color phone red blink; fi
else color phone off; fi
if enabled 5g; then
    case "$mode" in
        *NR5G*|*5G*|*EN-DC*)
            if [ -n "$sinr" ] && [ "$sinr" -ge 25 ] 2>/dev/null; then color 5g green
            elif [ -n "$sinr" ] && [ "$sinr" -ge 20 ] 2>/dev/null; then color 5g blue
            elif [ -n "$sinr" ] && [ "$sinr" -ge 3 ] 2>/dev/null; then color 5g yellow
            else color 5g red blink; fi ;;
        *) color 5g off ;;
    esac
else color 5g off; fi
if enabled mobile_signal; then
    if [ -n "$rsrp" ] && [ "$rsrp" -ge -90 ] 2>/dev/null; then color signal green
    elif [ -n "$rsrp" ] && [ "$rsrp" -ge -105 ] 2>/dev/null; then color signal blue
    elif [ -n "$rsrp" ] && [ "$rsrp" -ge -115 ] 2>/dev/null; then color signal yellow
    elif [ "$modem_ok" = true ]; then color signal red
    else color signal red blink; fi
else color signal off; fi
if enabled internet; then
    if ip route show default 2>/dev/null | grep -q '^default'; then color internet green
    else color internet red; fi
else color internet off; fi
if enabled wifi; then
    if ubus call network.wireless status 2>/dev/null | jq -e 'any(.[]; .up == true)' >/dev/null 2>&1; then color wifi green
    else color wifi off; fi
else color wifi off; fi
exit 0
EOF
chmod 0755 "$overlay/usr/bin/led-status.sh"

# Add a discoverable link to QModem's already-installed, vendor-aware lock UI.
python3 - "$root" <<'PY'
from pathlib import Path
import sys
root=Path(sys.argv[1])
hits=list((root/'package/hornet-local/luci-app-modeminfo').rglob('hornet-modem.js'))
assert len(hits)==1,hits
p=hits[0]
s=p.read_text()
old="E('button',{type:'button',class:'btn',click:draw},_('Refresh')),target"
assert s.count(old)==1
new="E('button',{type:'button',class:'btn',click:draw},_('Refresh')),\n      E('a',{class:'btn',href:L.url('admin/modem/qmodem/modem_debug')},_('Band Lock / Advanced Modem Settings')),target"
p.write_text(s.replace(old,new))
PY
for script in "$overlay/etc/uci-defaults/99-hornet-gen1" "$overlay/etc/init.d/hornet-modem-boot" "$overlay/usr/bin/led-status.sh"; do sh -n "$script"; done
grep -Fq Zairifki/HornetWRT-Gen1 "$overlay/etc/opkg/distfeeds.conf"
