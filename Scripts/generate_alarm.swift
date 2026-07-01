// Generates a ~20s alarm chime WAV (16-bit PCM mono, 44.1kHz) for prayer notifications.
// Usage: swift Scripts/generate_alarm.swift <output.wav>
import Foundation

guard CommandLine.arguments.count >= 2 else {
    FileHandle.standardError.write(Data("Usage: generate_alarm.swift <output.wav>\n".utf8))
    exit(1)
}
let outPath = CommandLine.arguments[1]

let sampleRate = 44100.0
let total = 20.0
let count = Int(sampleRate * total)
var samples = [Int16](repeating: 0, count: count)

let cycle = 3.0                       // a chime every 3 seconds
let notes = [587.33, 783.99, 1046.50] // D5, G5, C6 — a calm ascending chime
let noteStartGap = 0.18
let noteDuration = 0.9
let amplitude = 0.28

func envelope(_ t: Double) -> Double {
    let attack = 0.01
    if t < 0 { return 0 }
    if t < attack { return t / attack }
    return exp(-3.2 * (t - attack))   // bell-like exponential decay
}

for i in 0 ..< count {
    let t = Double(i) / sampleRate
    let phase = t.truncatingRemainder(dividingBy: cycle)
    var value = 0.0
    for (index, freq) in notes.enumerated() {
        let tIn = phase - Double(index) * noteStartGap
        if tIn >= 0, tIn < noteDuration {
            let env = envelope(tIn)
            let fundamental = sin(2.0 * .pi * freq * tIn)
            let harmonic = 0.3 * sin(2.0 * .pi * freq * 2.0 * tIn)
            value += env * (fundamental + harmonic)
        }
    }
    let clamped = max(-1.0, min(1.0, value * amplitude))
    samples[i] = Int16(clamped * 32767.0)
}

var data = Data()
func appendString(_ s: String) { data.append(contentsOf: s.utf8) }
func appendU32(_ v: UInt32) { var x = v.littleEndian; withUnsafeBytes(of: &x) { data.append(contentsOf: $0) } }
func appendU16(_ v: UInt16) { var x = v.littleEndian; withUnsafeBytes(of: &x) { data.append(contentsOf: $0) } }

let dataSize = UInt32(samples.count * 2)
appendString("RIFF")
appendU32(36 + dataSize)
appendString("WAVE")
appendString("fmt ")
appendU32(16)
appendU16(1)                          // PCM
appendU16(1)                          // mono
appendU32(UInt32(sampleRate))
appendU32(UInt32(sampleRate) * 2)     // byte rate
appendU16(2)                          // block align
appendU16(16)                         // bits per sample
appendString("data")
appendU32(dataSize)
samples.withUnsafeBufferPointer { buffer in
    buffer.baseAddress!.withMemoryRebound(to: UInt8.self, capacity: buffer.count * 2) { bytes in
        data.append(bytes, count: buffer.count * 2)
    }
}

try! data.write(to: URL(fileURLWithPath: outPath))
print("Wrote \(outPath): \(data.count) bytes, \(total)s")
