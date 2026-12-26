import AppKit
import CoreGraphics
import ImageIO
import Vision

guard CommandLine.arguments.count == 2,
      let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
    fatalError("Native screenshot decode failed")
}
let request = VNRecognizeTextRequest()
request.recognitionLevel = .accurate
request.recognitionLanguages = ["en-US"]
request.usesLanguageCorrection = false
try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
let lines: [[String: Any]] = (request.results ?? []).compactMap { observation in
    guard let candidate = observation.topCandidates(1).first else { return nil }
    let r = observation.boundingBox
    return ["text": candidate.string, "confidence": candidate.confidence,
            "bounds": [r.minX, 1-r.maxY, r.maxX, 1-r.minY]]
}
let width = 120, height = 260
var pixels = [UInt8](repeating: 0, count: width * height * 4)
pixels.withUnsafeMutableBytes { buffer in
    let context = CGContext(data: buffer.baseAddress, width: width, height: height,
        bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.interpolationQuality = .high
    context.draw(image, in: CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)))
}
let result: [String: Any] = ["widthPx": image.width, "heightPx": image.height,
    "lines": lines, "samples": Data(pixels).base64EncodedString()]
let encoded = try JSONSerialization.data(withJSONObject: result)
print(String(decoding: encoded, as: UTF8.self))
