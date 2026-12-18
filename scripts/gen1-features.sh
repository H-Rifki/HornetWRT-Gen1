#!/usr/bin/env bash
set -euo pipefail
root=${1:-immortalwrt}
test -d "$root/files"
overlay="$root/files"
feed_url="https://raw.githubusercontent.com/H-Rifki/HornetWRT-Gen1/packages-gen1/6.12.112-f5c9faae9eaf6a408c665bc3d6f7d8ba"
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
printf '%s\n' 'src/gz hornetwrt_gen1 https://raw.githubusercontent.com/H-Rifki/HornetWRT-Gen1/packages-gen1/6.12.112-f5c9faae9eaf6a408c665bc3d6f7d8ba' > /etc/opkg/distfeeds.conf
exit 0
EOF
chmod 0755 "$overlay/etc/uci-defaults/99-hornet-gen1"
# Install original Gen1 front-panel and SSH integration without altering package manifest.
assets="$(cd "$(dirname "${BASH_SOURCE[0]}")/gen1-overlay" && pwd)"
mkdir -p "$overlay/etc/profile.d"
install -m 0755 "$assets/98-hornet-wifi" "$overlay/etc/uci-defaults/98-hornet-wifi"
install -m 0755 "$assets/led-status.sh" "$overlay/usr/bin/led-status.sh"
install -m 0755 "$assets/led-status" "$overlay/etc/init.d/led-status"
install -m 0755 "$assets/hornet-modem-boot" "$overlay/etc/init.d/hornet-modem-boot"
rm -f "$overlay/etc/rc.d/S21hornet-modem-boot"
ln -sfn ../init.d/led-status "$overlay/etc/rc.d/S35led-status"
install -m 0755 "$assets/hornet-dashboard" "$overlay/usr/bin/hornet-dashboard"
install -m 0644 "$assets/99-hornet-dashboard.sh" "$overlay/etc/profile.d/99-hornet-dashboard.sh"
# OpenWrt's standard login banner, with no external branding or ASCII art.
printf 'HornetWRT Gen1 25.12\n' > "$overlay/etc/banner"
for f in "$assets/"*; do sh -n "$f"; done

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
grep -Fq H-Rifki/HornetWRT-Gen1 "$overlay/etc/opkg/distfeeds.conf"
