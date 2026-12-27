import Foundation
import CoreGraphics
import ImageIO
import Vision

func decode(_ path: String) throws -> [String: Any] {
    guard let source=CGImageSourceCreateWithURL(URL(fileURLWithPath:path) as CFURL,nil),
          let image=CGImageSourceCreateImageAtIndex(source,0,nil) else {
        throw NSError(domain:"SpanNativeDisplay",code:1,userInfo:[NSLocalizedDescriptionKey:"Native screen decode failed"])
    }
    // Actual screen is decoded once; a reduced raster only feeds local OCR.
    // Original simctl PNG is never altered or replaced in the evidence archive.
    let scale = min(1.0, 700.0 / Double(image.width))
    let ow = max(1,Int(Double(image.width)*scale))
    let oh = max(1,Int(Double(image.height)*scale))
    let context=CGContext(data:nil,width:ow,height:oh,bitsPerComponent:8,bytesPerRow:ow*4,
        space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.interpolationQuality = .high
    context.draw(image,in:CGRect(x:0,y:0,width:CGFloat(ow),height:CGFloat(oh)))
    let request=VNRecognizeTextRequest()
    request.recognitionLevel = .fast
    request.recognitionLanguages=["en-US"]
    request.usesLanguageCorrection=false
    request.usesCPUOnly=true
    try VNImageRequestHandler(cgImage:context.makeImage()!,options:[:]).perform([request])
    let lines:[[String:Any]]=(request.results ?? []).compactMap { observation in
        guard let candidate=observation.topCandidates(1).first else { return nil }
        let r=observation.boundingBox
        return ["text":candidate.string,"confidence":candidate.confidence,
                "bounds":[r.minX,1-r.maxY,r.maxX,1-r.minY]]
    }
    let width=120,height=260
    var pixels=[UInt8](repeating:0,count:width*height*4)
    pixels.withUnsafeMutableBytes { buffer in
       let c=CGContext(data:buffer.baseAddress,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,
          space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
       c.interpolationQuality = .high
       c.draw(image,in:CGRect(x:0,y:0,width:CGFloat(width),height:CGFloat(height)))
    }
    return ["widthPx":image.width,"heightPx":image.height,"lines":lines,
            "samples":Data(pixels).base64EncodedString(),"ocrRasterWidthPx":ow,"ocrRasterHeightPx":oh,
            "visionRevision":request.revision,"visionRecognitionLevel":"fast","visionUsesCPUOnly":true]
}
while let path=readLine() {
    do {
        let data=try JSONSerialization.data(withJSONObject:decode(path))
        FileHandle.standardOutput.write(data)
        FileHandle.standardOutput.write(Data([10]))
    } catch {
        let data=try! JSONSerialization.data(withJSONObject:["error":String(describing:error)])
        FileHandle.standardOutput.write(data)
        FileHandle.standardOutput.write(Data([10]))
    }
}
