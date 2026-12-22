// pacecheck <audio file> [real word count]: runs a recording through the same logic as the app.
import AVFoundation
import PaceCore

let args = CommandLine.arguments
guard args.count > 1 else { print("usage: pacecheck <audio file> [word count]"); exit(1) }
let file = try AVAudioFile(forReading: URL(fileURLWithPath: args[1]))
let detector = PaceDetector(sampleRate: file.processingFormat.sampleRate)
let coach = Coach(limit: Rules.limit)
let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 1024)!
var shown = false, firstCue: Double?, cueTime = 0.0, before = 0.0
while file.framePosition < file.length {
    try file.read(into: buffer, frameCount: 1024)
    detector.process(UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)))
    coach.update(time: detector.time, pace: detector.wordsPerMinute, silence: detector.silence)
    if coach.tooFast { cueTime += detector.time - before; if firstCue == nil { firstCue = detector.time } }
    before = detector.time
}
let est = Double(detector.syllableCount) / PaceDetector.syllablesPerWord / detector.time * 60
var line = String(format: "estimated %.0f wpm", est)
if args.count > 2, let words = Double(args[2]) { line += String(format: ", real %.0f", words / detector.time * 60) }
line += String(format: " | cue up %.0f%% of the time", cueTime / detector.time * 100)
if let firstCue { line += String(format: ", first at %.1fs", firstCue) }
print(line)
