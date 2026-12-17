#!/usr/bin/env bash
set -euo pipefail
root="$(realpath "${1:-immortalwrt}")"
out="$(realpath -m "${2:-gen1-package-feed}")"
dir="$out/6.12.112-f5c9faae9eaf6a408c665bc3d6f7d8ba"
mkdir -p "$dir"
test -f "$root/key-build"
test -f "$root/key-build.pub"
test -x "$root/staging_dir/host/bin/usign"
test -x "$root/staging_dir/host/bin/mkhash"
# Only IPKs produced by this exact build. No imported feeds or private keys.
while IFS= read -r -d '' pkg; do
    dest="$dir/${pkg##*/}"
    if [ -f "$dest" ]; then
        cmp -s "$pkg" "$dest" || { echo "Conflicting IPK name: ${pkg##*/}"; exit 1; }
    else
        ln "$pkg" "$dest" 2>/dev/null || cp "$pkg" "$dest"
    fi
done < <(find "$root/bin/targets/qualcommax/ipq807x/packages" "$root/bin/packages/aarch64_cortex-a53" -type f -name '*.ipk' -print0)
test "$(find "$dir" -maxdepth 1 -type f -name '*.ipk' | wc -l)" -gt 100
(
  cd "$dir"
  export MKHASH="$root/staging_dir/host/bin/mkhash"
  "$root/scripts/ipkg-make-index.sh" . > Packages.manifest
  grep -vE '^(Maintainer|LicenseFiles|Source|SourceName|Require|SourceDateEpoch)' Packages.manifest > Packages
  case "$(((64 + $(stat -L -c%s Packages)) % 128))" in 110|111) printf '\n\n' >> Packages;; esac
  gzip -9nc Packages > Packages.gz
  "$root/staging_dir/host/bin/usign" -S -m Packages -s "$root/key-build" -x Packages.sig
  "$root/staging_dir/host/bin/usign" -V -m Packages -p "$root/key-build.pub" -x Packages.sig
  gzip -t Packages.gz
  cp "$root/key-build.pub" hornet-gen1.pub
  sha256sum Packages Packages.gz Packages.sig hornet-gen1.pub > INDEX-SHA256SUMS
  grep -q '^Package: kmod-qca-nss-drv$' Packages
  grep -q '^Package: qmodem$' Packages
  grep -q '^Package: luci-app-modeminfo$' Packages
  printf 'Indexed IPKs: %s\n' "$(grep -c '^Package: ' Packages)"
)
