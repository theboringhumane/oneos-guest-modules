# OneOS guest modules

Two small KernelSU-style modules for a guest system started by the OneOS
dual-boot app (`com.fahadali.oneos`) on a Samsung phone. Each fixes one thing
that did not work for me in Nothing OS on a Galaxy S24 Ultra.

| Module | Fixes |
|---|---|
| `android_auto_stub` | Android Auto refuses to connect: "communication error 22 … Android Auto was not pre-installed on this device" |
| `bt_a2dp_software` | Bluetooth headphones connect but play no sound |

Neither module ships any Google, Samsung or Qualcomm file. Both build what they
need on the phone, from files the phone already has.

## Tested on

- Galaxy S24 Ultra (SM-S928B, SM8650), One UI host, Android 17
- Guest image `nothingos5-metroid`, OneOS 0.5.x, guest root enabled

Nothing else has been tried. The installers check what they need and stop with
a message when the phone does not match.

**The ZIP installers have not been run end to end.** On my phone both modules
were put in place by hand. What was checked: the policy patch gives the same
ports and routes as the file that plays on my phone, with the phone's own
busybox `awk`, and the stub is readable from where the installer looks for it.
If an installer fails, the guest starts without the module; please open an
issue with the message it printed.

## Install

1. Download the ZIP from the [releases](../../releases) page.
2. In the guest system, open the KernelSU app, go to Modules, and install the ZIP.
3. Restart the guest system.

To undo, remove the module in the same screen and restart.

## android_auto_stub

Android Auto only talks to a car when it is a system app. One UI ships a small
`AndroidAutoStub.apk` in `/product/priv-app` for that; a guest image may not.

The installer copies the stub from One UI's `/product` (or from
`Download/AndroidAutoStub.apk` if you put it there) into the module, which
mounts it at `product/priv-app/AndroidAutoStub` in the guest.

After the restart, install Android Auto again from the Play Store; it installs
as an update to the system app. Then give it notification access and the
permissions it asks for.

What I did, and the only order tried: uninstall Android Auto, install the
module, restart, install Android Auto again. A sideloaded copy (`adb install`)
worked too, but Android's "restricted settings" blocked its notification
access until that was allowed by hand.

The guest image needs a `privapp-permissions` entry for
`com.google.android.projection.gearhead`. The installer says so if it finds none.

## bt_a2dp_software

Symptom, in `logcat`, on every write while music plays:

```
PAL: Bluetooth: a2dp start requested when a2dp source stream is failed to open
PAL: StreamPCM: start: Rx device start failed with status -38
```

The guest's audio policy puts the Bluetooth A2DP outputs on the `primary` audio
module, which wants a hardware-offload A2DP session that never becomes ready.

The module does two things:

- patches a copy of `/vendor/etc/audio/sku_*_qssi/audio_policy_configuration.xml`
  so the A2DP outputs sit on a `bluetooth` module of their own, played by the
  vendor's `audio.bluetooth.default.so`
- sets `persist.bluetooth.a2dp_offload.disabled=true` while it is on, so the
  Bluetooth stack opens a software A2DP session

The phone then encodes the audio itself, which costs a little battery.

Only media playback was checked. Calls over Bluetooth were not.

## Build

```bash
./build.sh
```

The ZIPs land in `dist/`.

## License

MIT. Not affiliated with OneOS, Google, Samsung, Nothing or Qualcomm.
