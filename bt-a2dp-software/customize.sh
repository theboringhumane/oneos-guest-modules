# Bluetooth A2DP through the vendor's Bluetooth audio module (software session).
# Sourced by the module installer: MODPATH, ui_print, abort and set_perm are its.
#
# Nothing of the vendor's is shipped: the patched policy is made here, from the
# audio policy file this phone has.

hal=""
for f in /vendor/lib64/hw/audio.bluetooth.default.so /vendor/lib/hw/audio.bluetooth.default.so; do
    [ -f "$f" ] && { hal=$f; break; }
done
[ -n "$hal" ] || abort "! This phone's vendor has no Bluetooth audio module (audio.bluetooth.default.so)"

made=0
for src in /vendor/etc/audio/sku_*_qssi/audio_policy_configuration.xml; do
    [ -f "$src" ] || continue
    if grep -q 'bt_a2dp_software' "$src"; then
        abort "! $src is already patched: remove this module, restart, then install it again"
    fi
    dst=$MODPATH/system$src
    mkdir -p "${dst%/*}" || abort "! could not create ${dst%/*}"
    awk -f "$MODPATH/patch_policy.awk" "$src" > "$dst"
    rc=$?
    if [ "$rc" = 0 ] && [ -s "$dst" ] && [ "$(grep -c '<module name="bluetooth"' "$dst")" = 1 ]; then
        set_perm "$dst" 0 0 0644 u:object_r:vendor_configs_file:s0
        ui_print "- ${src#/vendor/etc/audio/}: A2DP moved to the vendor's Bluetooth module"
        made=$((made + 1))
        continue
    fi
    rm -f "$dst"
    rmdir -p "${dst%/*}" 2>/dev/null
    case "$rc" in
        3) ui_print "- ${src#/vendor/etc/audio/}: no A2DP outputs on the primary module, left alone" ;;
        4) ui_print "- ${src#/vendor/etc/audio/}: another module already plays A2DP, left alone" ;;
        *) ui_print "- ${src#/vendor/etc/audio/}: not a layout this knows (code $rc), left alone" ;;
    esac
done

[ "$made" -gt 0 ] || abort "! No audio policy here puts A2DP on the primary module: this module is not for this phone"

ui_print "- A2DP hardware offload is turned off while the module is on (system.prop)"
ui_print "- Restart the system, then connect your headphones again"
