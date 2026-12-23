// pacecheck <audio file> [real word count] [others file]: runs a recording through the same logic as the app.
import AVFoundation
import PaceCore

let args = CommandLine.arguments
guard args.count > 1 else { print("usage: pacecheck <audio file> [word count] [others file]"); exit(1) }
let file = try AVAudioFile(forReading: URL(fileURLWithPath: args[1]))
let detector = PaceDetector(sampleRate: file.processingFormat.sampleRate)
let coach = Coach(range: .named(ProcessInfo.processInfo.environment["RANGE"]))
let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 1024)!
let othersFile = args.count > 3 ? try AVAudioFile(forReading: URL(fileURLWithPath: args[3])) : nil
let gate = SpeakerGate()
var skipped = 0.0
var pulse = VoicePulse(), pulses: [Double] = []
var mostRed = 0.0, biggest = 0.0
var firstCue: Double?, cueTime = 0.0, before = 0.0
while file.framePosition < file.length {
    try file.read(into: buffer, frameCount: 1024)
    let samples = UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength))
    var othersLevel = -120.0
    if let othersFile, othersFile.framePosition < othersFile.length {
        let other = AVAudioPCMBuffer(pcmFormat: othersFile.processingFormat, frameCapacity: 1024)!
        try othersFile.read(into: other, frameCount: 1024)
        othersLevel = SpeakerGate.decibels(UnsafeBufferPointer(start: other.floatChannelData![0], count: Int(other.frameLength)))
    }
    let duration = Double(samples.count) / file.processingFormat.sampleRate
    if gate.isYou(mic: SpeakerGate.decibels(samples), others: othersLevel, duration: duration) { detector.process(samples) }
    else { detector.skip(duration); skipped += duration }
    pulse.update(detector.silence < 0.1 ? detector.voice : 0, duration: duration)
    pulses.append(pulse.value)
    coach.update(time: detector.time, recent: detector.recentWordsPerMinute,
                         latest: detector.latestWordsPerMinute, steady: detector.wordsPerMinute, silence: detector.silence)
    mostRed = max(mostRed, coach.tilt)
    biggest = max(biggest, coach.surge)
    if coach.tooFast { cueTime += detector.time - before; if firstCue == nil { firstCue = detector.time } }
    before = detector.time
}
let est = Double(detector.syllableCount) / PaceDetector.syllablesPerWord / detector.time * 60
var line = String(format: "estimated %.0f wpm", est)
if args.count > 2, let words = Double(args[2]) { line += String(format: ", real %.0f", words / detector.time * 60) }
line += String(format: " | cue up %.0f%% of the time", cueTime / detector.time * 100)
if let firstCue { line += String(format: ", first at %.1fs", firstCue) }
if othersFile != nil { line += String(format: " | treated as others %.0f%%", skipped / detector.time * 100) }
line += String(format: " | reddest %.0f%%, grown %.0f%%", mostRed * 100, biggest * 100)
pulses.sort()
line += String(format: " | pulse low %.2f, typical %.2f, high %.2f", pulses[pulses.count / 20], pulses[pulses.count / 2], pulses[pulses.count * 19 / 20])
print(line)
