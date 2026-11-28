# Android Auto as a privileged system app, from this phone's own stub APK.
# Sourced by the module installer: MODPATH, ui_print, abort and
# set_perm_recursive are its.
#
# The APK is Google's and is not shipped here. It is copied from the phone:
#   1. One UI's /product, seen through the host's init (a OneOS guest system)
#   2. Download/AndroidAutoStub.apk in internal storage, if you put one there

PKG=com.google.android.projection.gearhead
NAME=AndroidAutoStub

dst=$MODPATH/system/product/priv-app/$NAME

# Already there, and not from an earlier run of this installer.
if [ -f "/product/priv-app/$NAME/$NAME.apk" ] && [ ! -f "$dst/$NAME.apk" ]; then
    abort "! This system already has $NAME in product/priv-app: the module is not needed"
fi

apk=""
for f in "/proc/1/root/product/priv-app/$NAME/$NAME.apk" "/data/media/0/Download/$NAME.apk"; do
    [ -f "$f" ] && [ "$(head -c 2 "$f" 2>/dev/null)" = PK ] && { apk=$f; break; }
done
[ -n "$apk" ] || abort "! No $NAME.apk found. Copy it from One UI's /product/priv-app/$NAME/ to Download/$NAME.apk and install again"

mkdir -p "$dst" && cp "$apk" "$dst/$NAME.apk" || abort "! could not copy $apk"
set_perm_recursive "$MODPATH/system" 0 0 0755 0644
ui_print "- $NAME.apk copied from $apk"

if ! grep -rqs "$PKG" /product/etc/permissions /system/etc/permissions /system_ext/etc/permissions; then
    ui_print "- Note: no privapp-permissions entry for $PKG in this system;"
    ui_print "  Android Auto may still lack its privileged permissions"
fi

ui_print "- Restart the system, then install or update Android Auto from the Play Store"
