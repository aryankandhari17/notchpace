# Notchpace

The bottom of the MacBook notch glows and breathes with your voice during calls. When you go too fast, "Slow down" appears below it.

## Use

- It starts by itself when another app uses the microphone (Zoom, Teams, Meet in a browser, FaceTime). Turn this off in the menu bar menu.
- **Listen Now** starts it by hand.
- **Preview** shows every state without the mic.
- **Glow Settings…** opens sliders for the glow, the balloon and the "Slow down" font. Changes show at once and are remembered.

On track, the whole edge glows sage green. As you speed up, the glow swells into the right corner like a balloon and turns red. Slow does the same in the left corner, in dark blue.

## Pace rules

| Pace, pauses included | What you see |
|---|---|
| 120 to 150 words a minute | Sage green glow along the whole edge |
| Under 120 | Glow swells in the left corner, dark blue |
| 150 to 160 | Glow swells in the right corner, red |
| Over 160 | "Slow down" |

- [Adobe's presentation guide](https://www.adobe.com/uk/express/learn/blog/how-many-words-for-a-presentation) and similar guides put a clear presentation at about 120 to 150.
- [University of Melbourne](https://students.unimelb.edu.au/academic-skills/resources/communicating-in-class/presentations/speaking-clearly) puts comfortable listening at about 150 to 160.
- Pauses count in your favour. [A 2022 study](https://pmc.ncbi.nlm.nih.gov/articles/PMC8874014) found longer pauses make speech sound slower, and suggests about 0.6 seconds as a training target.

These figures came from search summaries of those pages. They are common guidance, not one proven ideal. Change the limit under **Tell Me to Slow Down**.

## Will other people see it?

- Sharing one window or one app: no.
- Sharing the entire screen: assume yes. The app asks macOS to hide it, but macOS 15.4 and later ignore that for current capture methods, and Apple offers no replacement.
- Sharing a second display: no, it stays on the laptop's notch.

## Limits

- Pace is an estimate from counting syllables, calibrated on synthetic voices.
- Use headphones. Otherwise other people's voices from your speakers count as yours.
- Audio is measured in memory and dropped. Nothing is recorded, transcribed or sent.

## Build

`./build.sh` makes `dist/Notchpace.app` and a zip for another Mac (Apple silicon or Intel, macOS 14.2 or later).

`swift run -c release pacecheck recording.wav` runs the pace logic on a recording.
