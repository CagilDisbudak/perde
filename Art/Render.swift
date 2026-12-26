import AVFoundation
import AppKit
import Metal
import VideoToolbox

let device = MTLCreateSystemDefaultDevice()!
let queue = device.makeCommandQueue()!
let source = try String(contentsOfFile: "Art/Scenes.metal", encoding: .utf8)
let lib = try device.makeLibrary(source: source, options: nil)
let pipeline = try device.makeComputePipelineState(function: lib.makeFunction(name: "render")!)
let pack = CommandLine.arguments.contains("--pack")
let path = pack ? "Packs/" : "Media/"
let full = pack || CommandLine.arguments.contains("--full")
let w = pack ? 3840 : full ? 1920 : 960
let h = pack ? 2160 : full ? 1080 : 540
let desc = MTLTextureDescriptor.texture2DDescriptor(
    pixelFormat: .bgra8Unorm, width: w, height: h, mipmapped: false)
desc.storageMode = .shared
desc.usage = [.shaderWrite]
let tex = device.makeTexture(descriptor: desc)!
let size = MTLSize(width: w, height: h, depth: 1)
let block = MTLSize(width: 16, height: 16, depth: 1)
let fps = 30
let frames = pack ? 240 : full ? 360 : 1
for (n, id) in (pack ? ["vadi","sakura","sedef","titan","neon"] : ["kuzey", "aksam", "ipek", "yorunge"]).enumerated() {
    let url = URL(fileURLWithPath: path + id + ".mov")
    if full && FileManager.default.fileExists(atPath: url.path) { continue }
    let writer = try AVAssetWriter(
        outputURL: full ? url : URL(fileURLWithPath: "../build/" + UUID().uuidString + ".mov"), fileType: .mov)
    let comp: [String: Any] = [
        AVVideoProfileLevelKey: kVTProfileLevel_HEVC_Main10_AutoLevel, AVVideoExpectedSourceFrameRateKey: fps,
        AVVideoAverageBitRateKey: pack ? 12_000_000 : 6_000_000, AVVideoMaxKeyFrameIntervalKey: 120,
        kVTCompressionPropertyKey_BaseLayerFrameRate as String: 3.75,
    ]
    let input = AVAssetWriterInput(
        mediaType: .video,
        outputSettings: [
            AVVideoWidthKey: w, AVVideoHeightKey: h, AVVideoCodecKey: AVVideoCodecType.hevc,
            AVVideoCompressionPropertiesKey: comp,
        ])
    let ad = AVAssetWriterInputPixelBufferAdaptor(
        assetWriterInput: input,
        sourcePixelBufferAttributes: [
            kCVPixelBufferWidthKey as String: w, kCVPixelBufferHeightKey as String: h,
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        ])
    writer.add(input)
    guard writer.startWriting() else { fatalError(writer.error!.localizedDescription) }
    writer.startSession(atSourceTime: .zero)
    for j in 0..<frames {
        autoreleasepool {
            let cm = queue.makeCommandBuffer()!
            let ce = cm.makeComputeCommandEncoder()!
            var args = SIMD2<Float>(Float(j) * 2 * Float.pi / Float(frames), Float(n + (pack ? 4 : 0)))
            ce.setComputePipelineState(pipeline)
            ce.setTexture(tex, index: 0)
            ce.setBytes(&args, length: 8, index: 0)
            ce.dispatchThreads(size, threadsPerThreadgroup: block)
            ce.endEncoding()
            cm.commit()
            cm.waitUntilCompleted()
            if let error = cm.error { fatalError(error.localizedDescription) }
            while !input.isReadyForMoreMediaData && writer.status == .writing { usleep(1000) }
            var pix: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, ad.pixelBufferPool!, &pix)
            let b = pix!
            CVPixelBufferLockBaseAddress(b, [])
            tex.getBytes(
                CVPixelBufferGetBaseAddress(b)!, bytesPerRow: CVPixelBufferGetBytesPerRow(b),
                from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0)
            CVPixelBufferUnlockBaseAddress(b, [])
            if j == 0 {
                let ci = CIImage(cvPixelBuffer: b)
                let context = CIContext()
                try! context.writeJPEGRepresentation(
                    of: ci, to: URL(fileURLWithPath: full ? path + id + ".jpg" : "../build/" + id + ".jpg"),
                    colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!)
            }
            guard ad.append(b, withPresentationTime: CMTime(value: Int64(j), timescale: Int32(fps))) else {
                fatalError(writer.error!.localizedDescription)
            }
        }
    }
    input.markAsFinished()
    let sem = DispatchSemaphore(value: 0)
    writer.finishWriting { sem.signal() }
    sem.wait()
    print(id, writer.status.rawValue, writer.error as Any)
}
