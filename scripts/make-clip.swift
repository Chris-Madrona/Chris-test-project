// Usage: make-clip <recording.mp4> <output folder>
// Turns a screen recording into clip.mp4 and clip.gif, shortening the waits where nothing moves.
// The GIF exists because GitHub plays it inside a comment, which it won't do for a linked video.
import AVFoundation
import CoreImage
import ImageIO
import UniformTypeIdentifiers

let framesPerSecond = 10
let longestPause = 8 // frames
let gifStep = 2 // The GIF keeps every second frame.
let maxGifFrames = 225 // 45 seconds. A longer clip plays faster in the GIF, so the ending is never lost.
let clipWidth = 480

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("make-clip: \(message)\n".utf8))
    exit(1)
}

guard CommandLine.arguments.count == 3 else { fail("usage: make-clip <recording.mp4> <output folder>") }
let asset = AVURLAsset(url: URL(filePath: CommandLine.arguments[1]))
let folder = URL(filePath: CommandLine.arguments[2], directoryHint: .isDirectory)
guard let track = try await asset.loadTracks(withMediaType: .video).first else { fail("no video track") }

func context(width: Int, height: Int, gray: Bool = false) -> CGContext {
    let made = gray
        ? CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                    space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
        : CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
                        | CGBitmapInfo.byteOrder32Little.rawValue)
    guard let made else { fail("could not create a drawing context") }
    return made
}

func scaled(_ image: CGImage, width: Int) -> CGImage {
    let height = Int((Double(image.height) / Double(image.width) * Double(width) / 2).rounded()) * 2
    let target = context(width: width, height: height)
    target.interpolationQuality = .medium
    target.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    guard let result = target.makeImage() else { fail("could not scale a frame") }
    return result
}

// A tiny grayscale copy, used to tell whether anything moved. A blinking text cursor covers only a few
// of its pixels, so it doesn't count.
func fingerprint(_ image: CGImage) -> [UInt8] {
    let target = context(width: 64, height: 138, gray: true)
    target.interpolationQuality = .medium
    target.draw(image, in: CGRect(x: 0, y: 0, width: 64, height: 138))
    guard let data = target.data else { fail("could not read a frame") }
    return Array(UnsafeRawBufferPointer(start: data, count: 64 * 138))
}

func moved(_ a: [UInt8], _ b: [UInt8]) -> Bool {
    zip(a, b).lazy.filter { abs(Int($0) - Int($1)) > 10 }.prefix(10).count == 10
}

let reader = try AVAssetReader(asset: asset)
// Frames are shrunk as they're decoded, which is much faster than handling them at full size.
let size = try await track.load(.naturalSize)
let clipHeight = Int((size.height / size.width * Double(clipWidth) / 2).rounded()) * 2
let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: clipWidth, kCVPixelBufferHeightKey as String: clipHeight,
])
output.alwaysCopiesSampleData = false
reader.add(output)
guard reader.startReading() else { fail("could not read the recording") }

let ciContext = CIContext()
var writer: (AVAssetWriter, AVAssetWriterInput, AVAssetWriterInputPixelBufferAdaptor)?
var gifFrames: [CGImage] = []
var written = 0

@MainActor func startWriter(for image: CGImage) throws {
    let made = try AVAssetWriter(outputURL: folder.appending(path: "clip.mp4"), fileType: .mp4)
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: image.width, AVVideoHeightKey: image.height,
    ])
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: image.width, kCVPixelBufferHeightKey as String: image.height,
    ])
    made.add(input)
    guard made.startWriting() else { fail("could not start the clip") }
    made.startSession(atSourceTime: .zero)
    writer = (made, input, adaptor)
}

@MainActor func write(_ image: CGImage) async throws {
    if writer == nil { try startWriter(for: image) }
    guard let (_, input, adaptor) = writer, let pool = adaptor.pixelBufferPool else { fail("no pixel buffers") }
    while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(5)) }
    var buffer: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
    guard let buffer else { fail("no pixel buffer") }
    ciContext.render(CIImage(cgImage: image), to: buffer)
    guard adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(written), timescale: CMTimeScale(framesPerSecond)))
    else { fail("could not write a frame") }
    if written % gifStep == 0 { gifFrames.append(scaled(image, width: 270)) }
    written += 1
}

// The simulator only records a frame when the screen changes, so walk through time in even steps
// and use whichever frame was showing.
var tick = 0
var pause = 0
var showing: CVPixelBuffer?
var lastPrint: [UInt8]?

@MainActor func advance(to time: Double) async throws {
    guard let showing, Double(tick) / Double(framesPerSecond) < time else { return }
    let source = CIImage(cvPixelBuffer: showing)
    guard let image = ciContext.createCGImage(source, from: source.extent) else { return }
    let print = fingerprint(image)
    while Double(tick) / Double(framesPerSecond) < time {
        tick += 1
        let changed = lastPrint.map { moved($0, print) } ?? true
        pause = changed ? 0 : pause + 1
        if pause <= longestPause {
            try await write(image)
            lastPrint = print
        }
    }
}

while let sample = output.copyNextSampleBuffer() {
    let time = CMSampleBufferGetPresentationTimeStamp(sample).seconds
    guard let pixels = CMSampleBufferGetImageBuffer(sample), time.isFinite else { continue }
    try await advance(to: time)
    showing = pixels
}
guard reader.status == .completed else { fail("the recording is incomplete") }
try await advance(to: try await asset.load(.duration).seconds)

guard let (made, input, _) = writer else { fail("the recording is empty") }
input.markAsFinished()
await made.finishWriting()
guard made.status == .completed else { fail("could not finish the clip") }

if gifFrames.count > maxGifFrames {
    let last = gifFrames.count - 1
    gifFrames = (0..<maxGifFrames).map { gifFrames[$0 * last / (maxGifFrames - 1)] }
}
let gifURL = folder.appending(path: "clip.gif")
guard let gif = CGImageDestinationCreateWithURL(gifURL as CFURL, UTType.gif.identifier as CFString, gifFrames.count, nil)
else { fail("could not create the GIF") }
CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
let delay = Double(gifStep) / Double(framesPerSecond)
for (index, frame) in gifFrames.enumerated() {
    // Hold the last frame so it's clear where the loop restarts.
    let seconds = index == gifFrames.count - 1 ? 2 : delay
    CGImageDestinationAddImage(gif, frame, [kCGImagePropertyGIFDictionary: [
        kCGImagePropertyGIFDelayTime: seconds, kCGImagePropertyGIFUnclampedDelayTime: seconds,
    ]] as CFDictionary)
}
guard CGImageDestinationFinalize(gif) else { fail("could not write the GIF") }
print("\(folder.lastPathComponent): \(written / framesPerSecond)s clip")
