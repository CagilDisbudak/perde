import AVFoundation
import AppKit
import VideoToolbox

enum Prepare {
    static func temporal(_ url: URL) throws -> Bool {
        let data = try Data(contentsOf: url, options: .alwaysMapped)
        return ["tscl", "tsas"].allSatisfy {
            data.range(of: Data(("sgpd\u{1}\0\0\0" + $0).utf8), options: .backwards) != nil
        }
    }
    // A standalone saver only needs a silent movie, so it also works without
    // a temporal-layer HEVC encoder. Preserve the source orientation and timing.
    static func forSaver(_ m: Movie, to file: URL) async throws {
        if m.included {
            try FileManager.default.copyItem(at: m.url, to: file)
            return
        }
        let asset = AVURLAsset(url: m.url)
        let timeline = AVMutableComposition()
        guard let input = try await asset.loadTracks(withMediaType: .video).first,
            let output = timeline.addMutableTrack(
                withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)
        else {
            throw PerdeError("Ekran koruyucu için video bulunamadı.")
        }
        try output.insertTimeRange(try await input.load(.timeRange), of: input, at: .zero)
        output.preferredTransform = try await input.load(.preferredTransform)
        guard let job = AVAssetExportSession(asset: timeline, presetName: AVAssetExportPresetPassthrough),
            job.supportedFileTypes.contains(.mov)
        else { throw PerdeError("Video MOV biçimine aktarılamıyor.") }
        job.outputURL = file
        job.outputFileType = .mov
        await withTaskCancellationHandler(operation: { await job.export() }, onCancel: { job.cancelExport() })
        try Task.checkCancellation()
        guard job.status == .completed else {
            throw job.error ?? PerdeError("Ekran koruyucu videosu oluşturulamadı.")
        }
    }
    static func prepare(_ m: Movie, to file: URL, progress: @escaping (Double) -> Void) async throws {
        if m.included && (try? temporal(m.url)) == true {
            try FileManager.default.copyItem(at: m.url, to: file)
            progress(1)
            return
        }
        let asset = AVURLAsset(url: m.url)
        guard let track = try await asset.loadTracks(withMediaType: .video).first else {
            throw PerdeError("Video parçası bulunamadı.")
        }
        let (size, matrix) = try await track.load(.naturalSize, .preferredTransform)
        let duration = try await asset.load(.duration)
        let box = CGRect(origin: .zero, size: size).applying(matrix)
        let longest = max(box.width, box.height)
        guard longest > 0 && min(box.width, box.height) >= 16 else {
            throw PerdeError("Video boyutları desteklenmiyor.")
        }
        let factor = min(1, 3840 / longest)
        let width = Int(box.width * factor) / 2 * 2
        let height = Int(box.height * factor) / 2 * 2
        guard min(width, height) >= 16 else { throw PerdeError("Video çok dar.") }
        let movie = AVMutableVideoComposition()
        movie.frameDuration = CMTime(value: 1, timescale: 30)
        movie.renderSize = CGSize(width: width, height: height)
        let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: track)
        let transform = matrix.concatenating(CGAffineTransform(translationX: -box.minX, y: -box.minY))
            .concatenating(CGAffineTransform(scaleX: factor, y: factor))
        layer.setTransform(transform, at: .zero)
        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = CMTimeRange(start: .zero, duration: duration)
        instruction.layerInstructions = [layer]
        movie.instructions = [instruction]
        let reader = try AVAssetReader(asset: asset)
        let out = AVAssetReaderVideoCompositionOutput(
            videoTracks: [track],
            videoSettings: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
            ])
        out.videoComposition = movie
        out.alwaysCopiesSampleData = false
        guard reader.canAdd(out) else { throw PerdeError("Video dönüştürücü bu dosyayı okuyamadı.") }
        reader.add(out)

        let writer = try AVAssetWriter(outputURL: file, fileType: .mov)
        let comp: [String: Any] = [
            AVVideoProfileLevelKey: kVTProfileLevel_HEVC_Main10_AutoLevel,
            AVVideoAverageBitRateKey: min(32_000_000, max(2_000_000, width * height * 4)),
            AVVideoMaxKeyFrameIntervalKey: 120,
            AVVideoExpectedSourceFrameRateKey: 30,
            kVTCompressionPropertyKey_BaseLayerFrameRate as String: 3.75,
        ]
        let settings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.hevc,
            AVVideoWidthKey: width, AVVideoHeightKey: height, AVVideoCompressionPropertiesKey: comp,
        ]
        guard writer.canApply(outputSettings: settings, forMediaType: .video) else {
            throw PerdeError("Bu Mac gerekli HEVC biçimini desteklemiyor.")
        }
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
        guard writer.canAdd(input) else { throw PerdeError("HEVC kodlayıcısı başlatılamadı.") }
        writer.add(input)
        guard reader.startReading() else { throw reader.error ?? PerdeError("Okuma başlatılamadı.") }
        defer { if reader.status == .reading { reader.cancelReading() } }
        guard writer.startWriting() else { throw writer.error ?? PerdeError("Kodlama başlatılamadı.") }
        writer.startSession(atSourceTime: .zero)
        defer { if writer.status == .writing { writer.cancelWriting() } }
        var count = 0
        while reader.status == .reading {
            try Task.checkCancellation()
            if writer.status != .writing { throw writer.error ?? PerdeError("Dönüştürme kesildi.") }
            guard input.isReadyForMoreMediaData else {
                try await Task.sleep(nanoseconds: 3_000_000)
                continue
            }
            let more: Bool = try autoreleasepool {
                guard let sample = out.copyNextSampleBuffer() else { return false }
                guard input.append(sample) else { throw writer.error ?? PerdeError("Bir kare yazılamadı.") }
                if count % 8 == 0 {
                    progress(min(0.99, CMSampleBufferGetPresentationTimeStamp(sample).seconds / m.length))
                }
                count += 1
                return true
            }
            if !more { break }
        }
        guard reader.status == .completed && count > 0 else {
            throw reader.error ?? PerdeError("Dosyanın sonuna ulaşılamadı.")
        }
        input.markAsFinished()
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? PerdeError("MOV dosyası kaydedilemedi.") }
        guard try temporal(file) else {
            throw PerdeError("HEVC zaman katmanları oluşturulamadı. Ekran koruyucu seçeneğini deneyebilirsin.")
        }
        progress(1)
    }
    static func thumbnail(_ m: Movie) async throws -> Data {
        let gen = AVAssetImageGenerator(asset: AVURLAsset(url: m.url))
        gen.appliesPreferredTrackTransform = true
        gen.maximumSize = NSSize(width: 640, height: 640)
        let cg = try await gen.image(at: .zero).image
        guard let bytes = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) else {
            throw PerdeError("Küçük resim oluşturulamadı.")
        }
        return bytes
    }
}
