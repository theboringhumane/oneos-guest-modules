# Moves the Bluetooth A2DP output ports of an audio policy file out of the
# "primary" module and into a "bluetooth" module of their own (the vendor's
# audio.bluetooth.default.so, which plays through a software A2DP session).
#
# Usage: awk -f patch_policy.awk audio_policy_configuration.xml > patched.xml
# Nothing is printed unless the whole file was handled. Exit codes:
#   3  the primary module has no A2DP output ports (nothing to do)
#   4  another module already has A2DP output ports
#   5  no </modules> line to add the module before

function a2dp_out(s) {
    return s ~ /type="AUDIO_DEVICE_OUT_BLUETOOTH_A2DP(_HEADPHONES|_SPEAKER)?"/
}
function attr(s, name,    p) {
    p = name "=\"[^\"]*\""
    if (match(s, p)) return substr(s, RSTART + length(name) + 2, RLENGTH - length(name) - 3)
    return ""
}
function out(s) { buf[++n] = s }

BEGIN {
    BLOCK = \
"        <!-- bt_a2dp_software: Bluetooth A2DP through the vendor's Bluetooth audio\n" \
"             module (audio.bluetooth.default.so, software A2DP session) -->\n" \
"        <module name=\"bluetooth\" halVersion=\"2.0\">\n" \
"            <mixPorts>\n" \
"                <mixPort name=\"a2dp output\" role=\"source\"/>\n" \
"            </mixPorts>\n" \
"            <devicePorts>\n" \
"                <devicePort tagName=\"BT A2DP Out\" type=\"AUDIO_DEVICE_OUT_BLUETOOTH_A2DP\" role=\"sink\">\n" \
"                    <profile name=\"\" format=\"AUDIO_FORMAT_PCM_16_BIT\"\n" \
"                             samplingRates=\"44100,48000,88200,96000\"\n" \
"                             channelMasks=\"AUDIO_CHANNEL_OUT_STEREO\"/>\n" \
"                </devicePort>\n" \
"                <devicePort tagName=\"BT A2DP Headphones\" type=\"AUDIO_DEVICE_OUT_BLUETOOTH_A2DP_HEADPHONES\" role=\"sink\">\n" \
"                    <profile name=\"\" format=\"AUDIO_FORMAT_PCM_16_BIT\"\n" \
"                             samplingRates=\"44100,48000,88200,96000\"\n" \
"                             channelMasks=\"AUDIO_CHANNEL_OUT_STEREO\"/>\n" \
"                </devicePort>\n" \
"                <devicePort tagName=\"BT A2DP Speaker\" type=\"AUDIO_DEVICE_OUT_BLUETOOTH_A2DP_SPEAKER\" role=\"sink\">\n" \
"                    <profile name=\"\" format=\"AUDIO_FORMAT_PCM_16_BIT\"\n" \
"                             samplingRates=\"44100,48000,88200,96000\"\n" \
"                             channelMasks=\"AUDIO_CHANNEL_OUT_STEREO\"/>\n" \
"                </devicePort>\n" \
"            </devicePorts>\n" \
"            <routes>\n" \
"                <route type=\"mix\" sink=\"BT A2DP Out\" sources=\"a2dp output\"/>\n" \
"                <route type=\"mix\" sink=\"BT A2DP Headphones\" sources=\"a2dp output\"/>\n" \
"                <route type=\"mix\" sink=\"BT A2DP Speaker\" sources=\"a2dp output\"/>\n" \
"            </routes>\n" \
"        </module>\n"
}

{
    line = $0
    # Inside a removed <devicePort>...</devicePort>.
    if (skip) { if (index(line, "</devicePort>")) skip = 0; next }
    # Comments that span lines (a commented-out module, say) pass through as they are.
    if (comment) { out(line); if (line ~ /-->/) comment = 0; next }
    if (line ~ /<!--/ && line !~ /-->/) { comment = 1; out(line); next }

    if (line ~ /<module[ \t]/) mod = attr(line, "name")

    if (line ~ /<devicePort[ \t]/) {
        tag = line
        while (tag !~ />/ && (getline more) > 0) tag = tag "\n" more
        if (a2dp_out(tag)) {
            if (mod == "primary") {
                gone[attr(tag, "tagName")] = 1
                ports++
                if (tag !~ /\/>[ \t]*$/ && !index(tag, "</devicePort>")) skip = 1
                next
            }
            other++
        }
        out(tag)
        next
    }
    if (line ~ /<route[ \t]/) {
        tag = line
        while (tag !~ /\/>/ && (getline more) > 0) tag = tag "\n" more
        if (mod == "primary" && (attr(tag, "sink") in gone)) next
        out(tag)
        next
    }
    if (line ~ /<\/modules>/ && !added) { out(BLOCK); added = 1 }
    out(line)
}

END {
    if (other) exit 4
    if (!ports) exit 3
    if (!added) exit 5
    for (i = 1; i <= n; i++) print buf[i]
}
