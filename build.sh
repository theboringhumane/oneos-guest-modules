#!/bin/sh
# Packs each module folder into dist/<id>-<version>.zip.
set -eu
cd "$(dirname "$0")"
rm -rf dist && mkdir dist
for m in android-auto-stub bt-a2dp-software; do
    id=$(sed -n 's/^id=//p' "$m/module.prop")
    ver=$(sed -n 's/^version=//p' "$m/module.prop")
    (cd "$m" && zip -q -r -X "../dist/$id-$ver.zip" . -x '.*')
    echo "dist/$id-$ver.zip"
done
