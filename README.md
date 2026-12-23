# Notchpace

The bottom of the MacBook notch glows and breathes with your voice during calls. When you go too fast, "Slow down" appears below it.

## Use

- It starts by itself when another app uses the microphone (Zoom, Teams, Meet in a browser, FaceTime). Turn this off in the menu bar menu.
- **Listen Now** starts it by hand.
- **Preview** shows every state without the mic.
- **Ignore Other People's Voices** measures only you on a call. It needs the System Audio Recording permission, and uses only the loudness.

On track, the whole edge glows sage green. As you speed up, the glow swells into the right corner like a balloon and turns red. Slow does the same in the left corner, in dark blue.

## Pace rules

Pick an **Acceptable Range** in the menu. Pauses count, and every range has 10 words of slack on both sides.

| Range | Words a minute | Red starts to build above |
|---|---|---|
| Narrow | 120 to 150 | 160 |
| Standard (default) | 120 to 175 | 185 |
| Wide | 120 to 185 | 195 |

Inside the range the whole edge glows sage green. Above it, red starts to show after about 2 seconds and fills up in about 2 seconds on Standard (2 to 6 on the others, faster the further over you are). Then "Slow down" appears, and the red and the text keep growing smoothly for up to 6 more seconds, wider and further down, to a fixed maximum. It shrinks as soon as you stop talking and is green again in about 3 seconds. Staying slow turns the left corner dark blue, without text.

The slack is there because small changes are normal: [listeners need about a 5% change in tempo to notice it](https://cspeech.ucd.ie/rppw/rppw10/quene/abstract.html), about 7 words a minute at 145.

One fast sentence is normal, so it does not react to that:

- A rush is judged on your last 4 seconds, starting 2 seconds after you begin talking. Slowness, and rushing just over the range, are judged on the last 20 seconds.
- [Miller, Grosjean and Lomanto (1984)](https://www.degruyterbrill.com/document/doi/10.1159/000261728/html) found pace varies a lot even within one sentence, and [a study of read speech](https://revistas.gel.org.br/rg/article/view/1810) found it takes about 9 seconds to settle. Spontaneous speech takes longer.
- "Slow down" rests for 4 seconds before it can show again.

- [Adobe's presentation guide](https://www.adobe.com/uk/express/learn/blog/how-many-words-for-a-presentation) and similar guides put a clear presentation at about 120 to 150.
- [University of Melbourne](https://students.unimelb.edu.au/academic-skills/resources/communicating-in-class/presentations/speaking-clearly) puts comfortable listening at about 150 to 160.
- [A 2017 study](https://research.chalmers.se/en/publication/547664) measured lectures at about 145 and TED talks at about 169, so Standard, at up to 175, leaves room for a lively pace.
- Pauses count in your favour. [A 2022 study](https://pmc.ncbi.nlm.nih.gov/articles/PMC8874014) found longer pauses make speech sound slower, and suggests about 0.6 seconds as a training target.

These figures came from search summaries of those pages. They are common guidance, not one proven ideal.

## Will other people see it?

- Sharing one window or one app: no.
- Sharing the entire screen: assume yes. The app asks macOS to hide it, but macOS 15.4 and later ignore that for current capture methods, and Apple offers no replacement.
- Sharing a second display: no, it stays on the laptop's notch.

## Limits

- Pace is an estimate from counting syllables, calibrated on synthetic voices.
- It tells you apart from people on the call, not from people in the same room. Music counts as other people. Talking quietly over someone may be missed.
- Audio is measured in memory and dropped. Nothing is recorded, transcribed or sent.

## Build

`./build.sh` makes `dist/Notchpace.app` and a zip for another Mac (Apple silicon or Intel, macOS 14.2 or later).

`swift run -c release pacecheck recording.wav` runs the pace logic on a recording.
