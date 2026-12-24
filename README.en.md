<picture>
  <source media="(max-width: 767px)" srcset="https://raw.githubusercontent.com/viajatech/volumen-bocina/main/docs/img/en/portada-movil.svg">
  <img alt="Volumen Bocina. Worn-out volume button? Turn your speaker up from the Mac. By David Ruiz Duarte and Claude." src="docs/img/en/portada.svg" width="100%">
</picture>

<p align="center">
  <img alt="macOS 14.4 or newer" src="https://img.shields.io/badge/macOS-14.4%2B-FFB224?style=for-the-badge&logo=apple&logoColor=white&labelColor=1B1B1E">
  <img alt="Apple Silicon" src="https://img.shields.io/badge/Apple_Silicon-FF9A21?style=for-the-badge">
  <img alt="Made with Swift and C" src="https://img.shields.io/badge/Swift_%2B_C-FF7A1F?style=for-the-badge&logo=swift&logoColor=white">
  <a href="LICENSE"><img alt="License: commercial use allowed, with credit" src="https://img.shields.io/badge/commercial_use-yes%2C_with_credit-FF5A2B?style=for-the-badge&labelColor=1B1B1E"></a>
</p>

<p align="center">
  <b><a href="https://github.com/viajatech/volumen-bocina/releases/latest">⬇️ Download the app</a></b> &nbsp;·&nbsp;
  <a href="#how-it-works">How it works</a> &nbsp;·&nbsp;
  <a href="#license">License and credits</a> &nbsp;·&nbsp;
  <a href="README.md">Español</a>
</p>

**Volumen Bocina** ("speaker volume" in Mexican Spanish) turns up a speaker connected by **aux cable** past the Mac's
100 %. It was born because a speaker's buttons wore out: volume up ended up turning it down, and the Mac was already at
its maximum. The app's interface is in Spanish.

- 🔊 **Up to 600 %**, with a limiter that keeps the sound from crackling.
- 🎯 **It only touches the aux output.** MacBook speakers, HDMI, Bluetooth and USB sound the same as always.
- 🧩 **No drivers, no changed settings.** Quit it and everything is back to how it was.
- 🔒 **No internet.** It doesn't record, store or send anything.
- 🎧 **It asks before turning up** if you unplug and plug something back in: it could be headphones.

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/viajatech/volumen-bocina/main/docs/img/subiendo-oscuro.webp"><img alt="The window at 245 %, turning the speaker up." src="docs/img/subiendo-claro.webp" width="270"></picture>
  <picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/viajatech/volumen-bocina/main/docs/img/pregunta-oscuro.webp"><img alt="After plugging something back in, it asks whether it is your speaker: yes at 350 %, or leave it normal." src="docs/img/pregunta-claro.webp" width="270"></picture>
  <picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/viajatech/volumen-bocina/main/docs/img/tope-oscuro.webp"><img alt="At 600 % it warns that this audio is already at the ceiling." src="docs/img/tope-claro.webp" width="270"></picture>
</p>

## 🚀 Install

### Option 1: download it

1. Get the `.zip` from the [latest release](https://github.com/viajatech/volumen-bocina/releases/latest) and open it.
2. Move **Volumen Bocina** to the desktop or to Applications and open it.
3. macOS will stop it the first time, because it doesn't carry Apple's paid signature. Click **Done**, open
   **System Settings → Privacy & Security**, scroll down to **Security** and click **Open Anyway**.

### Option 2: build it on your Mac

It takes a few seconds and skips the warning in step 3. It only needs Apple's tools (`xcode-select --install`), not Xcode.

```bash
git clone https://github.com/viajatech/volumen-bocina.git
cd volumen-bocina
./construir.sh ~/Desktop
```

## 🎚️ Use it

1. Plug in the speaker, open the app and click **Dar permiso → Allow**. macOS calls it "record your system audio"
   because that is the only way to take the sound and turn it up.
2. Play something and turn it up with **+**, by turning the cone, with the arrow keys or with the scroll wheel.

Closing the window doesn't turn it off: it stays in the menu bar with its own **−** and **+**. To turn it off, choose
**Salir** (Quit).

> [!IMPORTANT]
> **Recording your screen with the Mac's audio?** Turn off the **Refuerzo** (Boost) switch first. Otherwise the
> recording picks up both the original and the boosted sound, and you hear it twice.

<a id="how-it-works"></a>

## ⚙️ How it works

<picture>
  <source media="(max-width: 767px)" srcset="https://raw.githubusercontent.com/viajatech/volumen-bocina/main/docs/img/en/como-funciona-movil.svg">
  <img alt="Five-step diagram: what's playing in your apps is captured and the original muted, multiplied 1 to 6 times, contained under the ceiling, and comes out louder over the same cable. Other outputs never go through here." src="docs/img/en/como-funciona.svg" width="100%">
</picture>

1. **What's playing.** Music, videos, games: whatever your apps send to the aux output.
2. **Captured.** macOS hands that sound to the app (through Core Audio *process taps*) and mutes the original, so you
   don't hear it twice.
3. **Multiplied.** From ×1 to ×6, whatever the cone says. In red, what would go over the ceiling and crackle.
4. **Contained.** A limiter sees every hit coming 4 milliseconds ahead and lowers it just enough to fit. Quiet parts get
   the full boost; loud ones stay at the ceiling.
5. **Comes out louder** over the same cable, about 25 milliseconds later. You won't notice it in a video.

Those waves aren't decoration: they are the real output of the app's limiter.

It all lives only while the app is open. If you quit it, or if it crashes, macOS undoes the connection by itself and the
normal sound is back in less than a tenth of a second.

## 📈 How much louder?

<picture>
  <source media="(max-width: 767px)" srcset="https://raw.githubusercontent.com/viajatech/volumen-bocina/main/docs/img/en/ganancia-movil.svg">
  <img alt="Chart of decibels gained by level. At 600 %, quiet audio gains 15.4 dB, almost three times as loud; songs and voice that are already loud gain 8 to 9 dB, almost twice as loud." src="docs/img/en/ganancia.svg" width="100%">
</picture>

It depends on how loud the audio already is, because the Mac's output has a physical ceiling. A quiet video has plenty of
room to go up; a song that is already loud, not so much. The app tells you when you reach that point.

| Level | How it sounds |
|---|---|
| 100&nbsp;% | Normal: the app doesn't touch the sound |
| Up to 200&nbsp;% | Louder and clean |
| 200 to 400&nbsp;% | Much louder |
| 400 to 600&nbsp;% | At the limit: it can sound harsh |

<details>
<summary><b>The measurements, in numbers</b></summary>
<br>

Decibels gained (LUFS) after passing real audio through [`fuente/dsp.c`](fuente/dsp.c). To the ear, +10 dB feels roughly
twice as loud.

| Audio | Started at (LUFS) | 150&nbsp;% | 200&nbsp;% | 300&nbsp;% | 400&nbsp;% | 600&nbsp;% |
|---|---|---|---|---|---|---|
| Quiet | −26.0 | +3.5 | +6.0 | +9.5 | +12.0 | **+15.4** |
| Voice | −16.0 | +3.5 | +5.5 | +7.4 | +8.4 | **+9.4** |
| Song 1 | −13.5 | +3.5 | +5.3 | +6.7 | +7.4 | **+8.2** |
| Song 2 | −14.0 | +3.5 | +6.0 | +7.2 | +7.8 | **+8.5** |

</details>

## 🔒 Your privacy

The permission it asks for sounds scary, so check it yourself: the code has no network functions at all and never saves
audio. The sound comes in, gets multiplied, goes out through the cable and is forgotten. The only thing it remembers is
the level you chose.

## 🧭 What it doesn't do

- **It doesn't fix the speaker.** It sends it a stronger signal; its worn-out button and internal volume stay the same.
- **It doesn't work with Bluetooth, USB or HDMI**, on purpose: it only handles the 3.5 mm output.
- **It isn't meant for headphones.** macOS can't tell headphones from a speaker on that output. Take care of your ears.
- **It hasn't been tested on every Mac.** It was tested on an M3 MacBook Air with macOS 27.2. If you use it on another
  one, please say so in [Issues](https://github.com/viajatech/volumen-bocina/issues): it really helps.

## 🛠️ For developers

Names and comments in the code are in Spanish.

```
fuente/dsp.c          gain, limiter and soft clipper (plain C, no dependencies)
fuente/motor.m        process tap + private aggregate device, watchdog and idle mode
fuente/Modelo.swift   states: no speaker, permission needed, to be confirmed, ready
fuente/Vista.swift    the window (SwiftUI)
fuente/main.swift     the app and the menu bar item (AppKit)
pruebas/              autoprueba.sh runs every test in ~40 s without making a sound
herramientas/         the icon and the images in this README
```

`./construir.sh` builds the app and `pruebas/autoprueba.sh` tests it. The tests loop audio through the virtual device that
Microsoft Teams installs, so they measure the real final mix without any speaker playing.

<details>
<summary><b><i>Process tap</i> traps we already measured for you</b></summary>
<br>

- **Without permission there is no error: you get zeros.** If the app already muted the original, the Mac goes silent.
  That's why there is a watchdog: if someone is playing and only zeros arrive, it releases the original in 1.5 s.
- **Start with the original already muted** (`CATapMutedWhenTapped`) and with `kAudioAggregateDeviceTapAutoStartKey`. It
  is the only sequence that loses nothing at the start. Changing the mute on a running tap adds two ~20 ms gaps.
- **`kAudioSubTapDriftCompensationKey` at 0** when the tap and the output are the same device: they share a clock, and at
  1 it adds about 0.3 dB of ripple.
- **Open audio keeps the Mac awake.** After 20 s of silence the app lets go and waits.
- **Rebuilding loses the permission**, because the ad hoc signature is tied to the program's exact fingerprint. Fix it
  with `tccutil reset AudioCapture com.jettrendy.volumen-bocina` and allow it again.
- **Two open copies amplify each other.** The app prevents it; when testing with `pruebas/banco`, quit the app.
- **From the Terminal, the app uses the Terminal's permission.** To test its own, launch it with `open`.

</details>

<a id="license"></a>

## 📜 License and credits

**Use it, change it, even sell it: commercial use is allowed.** The only condition is visible credit to those who made
it and to this repository. Copy and paste:

```
Based on Volumen Bocina, by David Ruiz Duarte and Claude (Anthropic's AI)
https://github.com/viajatech/volumen-bocina
```

One place is enough: your "About" window, the download page, your README or your video's description. Using the app as it
is asks nothing of you. The full text is in [LICENSE](LICENSE) (Spanish, with an English translation).

- **David Ruiz Duarte** ([viajatech](https://viajatech.com)): the idea, the speaker with the worn-out buttons and the listening tests.
- **Claude** (Opus 5.6, [Anthropic](https://www.anthropic.com)'s AI): the code, the design and the measurements.

<sub>Independent project: neither Apple nor Anthropic sponsors or endorses it.</sub>

---

<h3 align="center">⭐ Was it useful? Give it a star</h3>
<p align="center">It means a lot, and it helps more people with an equally stubborn speaker find it.</p>
