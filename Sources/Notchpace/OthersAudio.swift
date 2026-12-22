import CoreAudio
import Foundation
import PaceCore

/// How loud the sound this Mac is playing is, which on a call is the other people.
/// Only the level is kept. Without the System Audio Recording permission it reads as silence.
final class OthersAudio {
    private var tap = AudioObjectID(kAudioObjectUnknown)
    private var device = AudioObjectID(kAudioObjectUnknown)
    private var proc: AudioDeviceIOProcID?
    private let queue = DispatchQueue(label: "notchpace.others")
    private let lock = NSLock()
    private var current = -120.0
    private var updated = Date.distantPast
    private(set) var slices = 0     // how many pieces of sound have arrived, for the --others test

    var level: Double {
        lock.lock(); defer { lock.unlock() }
        return Date().timeIntervalSince(updated) < 0.3 ? current : -120
    }

    @discardableResult
    func start() -> Bool {
        guard proc == nil else { return true }
        let description = CATapDescription(monoGlobalTapButExcludeProcesses: [])
        description.name = "Notchpace"
        description.isPrivate = true
        description.muteBehavior = .unmuted
        var status = AudioHardwareCreateProcessTap(description, &tap)
        guard status == noErr else { return fail("tap", status) }

        let settings: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Notchpace",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: description.uuid.uuidString]],
        ]
        status = AudioHardwareCreateAggregateDevice(settings as CFDictionary, &device)
        guard status == noErr else { return fail("device", status) }

        status = AudioDeviceCreateIOProcIDWithBlock(&proc, device, queue) { [weak self] _, input, _, _, _ in
            guard let self else { return }
            var loudest = -120.0
            for buffer in UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input)) {
                guard let data = buffer.mData else { continue }
                let count = Int(buffer.mDataByteSize) / MemoryLayout<Float>.size
                let samples = UnsafeBufferPointer(start: data.assumingMemoryBound(to: Float.self), count: count)
                loudest = max(loudest, SpeakerGate.decibels(samples))
            }
            self.lock.lock()
            // Keep the peak briefly: these slices are shorter than the mic's.
            self.current = max(loudest, self.current - 1)
            self.updated = Date()
            self.slices += 1
            self.lock.unlock()
        }
        guard status == noErr else { return fail("reader", status) }
        status = AudioDeviceStart(device, proc)
        guard status == noErr else { return fail("start", status) }
        return true
    }

    func stop() {
        if let proc {
            AudioDeviceStop(device, proc)
            AudioDeviceDestroyIOProcID(device, proc)
        }
        proc = nil
        if device != kAudioObjectUnknown { AudioHardwareDestroyAggregateDevice(device); device = kAudioObjectUnknown }
        if tap != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tap); tap = kAudioObjectUnknown }
    }

    private func fail(_ step: String, _ status: OSStatus) -> Bool {
        NSLog("Notchpace cannot hear other people's audio (%@ %d)", step, status)
        stop()
        return false
    }
}
