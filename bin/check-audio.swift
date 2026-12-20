import AVFoundation

func check(_ path: String) throws {
    let file = try AVAudioFile(forReading: URL(fileURLWithPath: path))
    guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 16384),
          let samples = buffer.floatChannelData else {
        throw ValidationError("cannot decode samples")
    }
    var audible = false
    var frames: AVAudioFramePosition = 0
    while frames < file.length {
        try file.read(into: buffer)
        if buffer.frameLength == 0 { break }
        frames += AVAudioFramePosition(buffer.frameLength)
        if !audible {
            for channel in 0..<Int(file.processingFormat.channelCount) {
                let data = UnsafeBufferPointer(start: samples[channel], count: Int(buffer.frameLength))
                if data.contains(where: { abs($0) > 0.001 }) { audible = true; break }
            }
        }
    }
    guard audible else { throw ValidationError("empty or silent audio") }
    guard frames >= file.length else { throw ValidationError("incomplete audio") }
}

struct ValidationError: Error, CustomStringConvertible {
    let description: String
    init(_ description: String) { self.description = description }
}

for path in CommandLine.arguments.dropFirst() {
    do {
        try check(path)
    } catch {
        print("Audio check failed for \(path): \(error)")
        exit(1)
    }
}
print("Decoded \(CommandLine.arguments.count - 1) audio files.")
