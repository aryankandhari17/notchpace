import CoreAudio
import Foundation

/// Knows a call is on because another app is using the microphone. Needs no permission.
enum CallWatcher {
    static func appsUsingMic() -> [String] {
        var address = property(kAudioHardwarePropertyProcessObjectList)
        var size: UInt32 = 0
        let system = AudioObjectID(kAudioObjectSystemObject)
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &ids) == noErr else { return [] }

        return ids.compactMap { id in
            guard number(id, kAudioProcessPropertyIsRunningInput) == 1,
                  number(id, kAudioProcessPropertyPID) != UInt32(getpid()) else { return nil }
            let name = bundleID(id)
            if name.hasPrefix("com.apple."), !appleCallApps.contains(where: { name.hasPrefix($0) }) { return nil }
            return name
        }
    }

    // macOS services (Siri, media controls) hold the mic without a call, so only Apple's call apps count.
    private static let appleCallApps = ["com.apple.FaceTime", "com.apple.avconferenced", "com.apple.TelephonyUtilities",
                                        "com.apple.mobilephone", "com.apple.Safari", "com.apple.WebKit"]

    private static func property(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal,
                                   mElement: kAudioObjectPropertyElementMain)
    }

    private static func number(_ id: AudioObjectID, _ selector: AudioObjectPropertySelector) -> UInt32 {
        var address = property(selector), value: UInt32 = 0, size: UInt32 = 4
        return AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr ? value : 0
    }

    private static func bundleID(_ id: AudioObjectID) -> String {
        var address = property(kAudioProcessPropertyBundleID)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr, let value else { return "" }
        return value.takeRetainedValue() as String
    }
}
