// Extracts frames from a video into PNGs at a target fps.
// Usage: extract_frames <video> <outDir> <fps>
import AVFoundation
import AppKit

let args = CommandLine.arguments
guard args.count == 4, let fps = Double(args[3]) else {
    FileHandle.standardError.write("usage: extract_frames <video> <outDir> <fps>\n".data(using: .utf8)!)
    exit(2)
}
let inURL = URL(fileURLWithPath: args[1])
let outDir = URL(fileURLWithPath: args[2])
try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

let asset = AVURLAsset(url: inURL)
guard let track = asset.tracks(withMediaType: .video).first else { print("no video track"); exit(1) }
let dur = CMTimeGetSeconds(asset.duration)
let count = max(1, Int(dur * fps))

let gen = AVAssetImageGenerator(asset: asset)
gen.appliesPreferredTrackTransform = true
gen.requestedTimeToleranceBefore = .zero
gen.requestedTimeToleranceAfter = .zero
_ = track

var written = 0
for i in 0..<count {
    let t = CMTime(seconds: Double(i) / fps, preferredTimescale: 600)
    guard let cg = try? gen.copyCGImage(at: t, actualTime: nil) else { continue }
    let rep = NSBitmapImageRep(cgImage: cg)
    guard let png = rep.representation(using: .png, properties: [:]) else { continue }
    let name = String(format: "raw_%04d.png", i)
    try? png.write(to: outDir.appendingPathComponent(name))
    written += 1
}
print("extracted \(written) frames at \(fps)fps")
