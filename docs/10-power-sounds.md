# Your own power-on and power-off sounds

LG plays a short chime when the TV turns on and another when it turns off. Both
are plain sound files on the TV, so you can swap them for any clip you like.
On our TVs the turn-on sound is the organ entrance from Interstellar's
"Cornfield Chase", and the turn-off sound is that track's final chord.
Tested on the 43UQ7070ZUD (webOS 7.6).

This repo ships the hook and a converter, but no audio. Bring your own clip.

## How it works

- The chimes are `/usr/share/audiod/systemsounds/power-on-ondemand.pcm` and
  `power-off-ondemand.pcm`. `audiod` reads them fresh each time it plays them
  ("on demand"). The format is raw audio, 16-bit little-endian, mono, 44.1 kHz,
  with no header. LG's own power-on chime is about 2 seconds.
- `/usr` is read-only, so the hook `hooks/73-powersound-k` bind-mounts your
  files from `/var/lib/webosbrew/powersound-k/` over LG's at every boot. LG's
  files never change.
- Because the files load on demand, the new sound plays on the next power-on
  or power-off. No restart is needed.
- The **TV Power On/Off Sound** setting must be on (Settings → Accessibility on
  most models). The sound follows the TV volume.

## Setup

1. Cut and convert your clip. You need `ffmpeg` on your computer. Give the
   start time and length in seconds. 5–7 seconds works well.

   ```sh
   scripts/make_powersound.sh my-clip.mp3 41.2 6.8 power-on
   scripts/make_powersound.sh my-clip.mp3 118.0 6.5 power-off
   ```

   Each run writes `power-on-ondemand.pcm` or `power-off-ondemand.pcm` and
   prints its sha256. You only need the ones you want to replace.

2. Copy the files and the hook to the TV, then run the hook once:

   ```sh
   ssh root@<tv-ip> mkdir -p /var/lib/webosbrew/powersound-k
   scp -O power-*-ondemand.pcm root@<tv-ip>:/var/lib/webosbrew/powersound-k/
   scp -O hooks/73-powersound-k root@<tv-ip>:/var/lib/webosbrew/init.d/
   ssh root@<tv-ip> 'chmod +x /var/lib/webosbrew/init.d/73-powersound-k && /var/lib/webosbrew/init.d/73-powersound-k'
   ```

3. Check that the TV now loads your file. The two sums should match:

   ```sh
   ssh root@<tv-ip> sha256sum /var/lib/webosbrew/powersound-k/power-on-ondemand.pcm /usr/share/audiod/systemsounds/power-on-ondemand.pcm
   ```

To swap a sound later, copy the new `.pcm` into `powersound-k/`, then remount
so the TV picks up the new file (a copy tool that replaces the file instead of
overwriting it in place leaves the old one mounted):

```sh
ssh root@<tv-ip> 'umount /usr/share/audiod/systemsounds/power-on-ondemand.pcm; /var/lib/webosbrew/init.d/73-powersound-k'
```

## Limits

- After a full cold start (the TV was unplugged), LG's chime can play once,
  before the boot hooks run. Normal remote power-ons use your sound.
- A long turn-off sound may be cut short when the panel powers down. Keep it
  short, or trim the end.
- The file must be exactly this format. A clip with the wrong sample rate plays
  too fast or too slow. A stereo clip plays at half speed with a lower pitch.

## Undo

Delete `/var/lib/webosbrew/init.d/73-powersound-k` and reboot, or run
`umount /usr/share/audiod/systemsounds/power-on-ondemand.pcm` (and the same for
`power-off`) for an instant undo.
