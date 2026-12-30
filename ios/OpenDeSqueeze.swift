import SwiftUI
import UIKit
import AVFoundation
import AVKit
import CoreMedia
import UniformTypeIdentifiers

@_silgen_name("ods_output_width")
func odsWidth(_ width: UInt64, _ factor: UInt64, _ preserve: Bool) -> UInt64
@_silgen_name("ods_output_height")
func odsHeight(_ height: UInt64, _ factor: UInt64, _ preserve: Bool) -> UInt64
#if BLOOD_UI_NATIVE
@_silgen_name("ods_resample_u8")
func odsResample(_ src: UnsafePointer<UInt8>, _ srcLen: Int, _ dst: UnsafeMutablePointer<UInt8>, _ dstLen: Int,
                 _ sw: UInt64, _ sh: UInt64, _ ss: UInt64, _ dw: UInt64, _ dh: UInt64, _ ds: UInt64, _ channels: UInt64) -> Int32
#endif

private enum ConversionError: LocalizedError {
    case invalidImage, unsupportedMedia, dimensions, noVideo, unsupportedHDR, unsupportedExport, incompleteExport, audioLost
    var errorDescription: String? {
        switch self {
        case .invalidImage: return "Invalid or unreadable image."
        case .unsupportedMedia: return "Unsupported input type."
        case .dimensions: return "Output dimensions exceed this preview's limits. Choose a smaller factor or Preserve width."
        case .noVideo: return "No video track found."
        case .unsupportedHDR: return "HDR / wide-gamut video preservation is not supported by this preview; the original is unchanged."
        case .unsupportedExport: return "This device does not offer the requested video export format."
        case .incompleteExport: return "Export did not finish."
        case .audioLost: return "Export did not preserve the source audio tracks; no result was published."
        }
    }
}

private enum ImageFormat: String, CaseIterable, Identifiable, Sendable {
    case png, jpeg
    var id: Self { self }
    var fileExtension: String { self == .jpeg ? "jpg" : "png" }
}
private enum MovieFormat: String, CaseIterable, Identifiable, Sendable {
    case mp4, mov
    var id: Self { self }
    var avType: AVFileType { self == .mp4 ? .mp4 : .mov }
}

private struct Options: Sendable {
    let factor: Double
    let preserveHeight: Bool
    let imageFormat: ImageFormat
    let movieFormat: MovieFormat
    var quality: Double = 0.95
}
private struct Input: Identifiable, Sendable {
    let id: UUID
    let name: String
    let url: URL
    let movie: Bool
}
private struct Output: Identifiable {
    let id = UUID()
    let name: String
    let url: URL
    let movie: Bool
}

private enum Converter {
    static func outputSize(width: Int, height: Int, options: Options, video: Bool) throws -> (Int, Int) {
        guard width >= 2, height >= 2, width <= 16_384, height <= 16_384,
              options.factor.isFinite, options.factor >= 1.01, options.factor <= 3 else { throw ConversionError.dimensions }
        let factor = UInt64((options.factor * 1000).rounded())
        var w = odsWidth(UInt64(width), factor, options.preserveHeight)
        var h = odsHeight(UInt64(height), factor, options.preserveHeight)
        // 4:2:0 encoders require even dimensions. Round down by at most one pixel
        // (the encoder output is verified). Blood itself supplies even-aligned geometry.
        if video { w -= w % 2; h -= h % 2 }
        guard w >= 2 && h >= 2 && w <= 8192 && h <= 8192 && w * h <= 40_000_000 else {
            throw ConversionError.dimensions
        }
        return (Int(w), Int(h))
    }

    static func photo(_ input: URL, output: URL, options: Options) throws {
        guard let image = UIImage(contentsOfFile: input.path), let cg = image.cgImage else {
            throw ConversionError.invalidImage
        }
        let rotated = [.left, .right, .leftMirrored, .rightMirrored].contains(image.imageOrientation)
        let width = rotated ? cg.height : cg.width
        let height = rotated ? cg.width : cg.height
        let (w, h) = try outputSize(width: width, height: height, options: options, video: false)
#if BLOOD_UI_NATIVE
        let result = try bloodPhoto(image, width: width, height: height, w: w, h: h, opaque: options.imageFormat == .jpeg)
#else
        let size = CGSize(width: w, height: h)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.preferredRange = .standard
        format.opaque = options.imageFormat == .jpeg
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let result = renderer.image { ctx in
            if format.opaque {
                UIColor.black.setFill()
                ctx.cgContext.fill(CGRect(origin: .zero, size: size))
            }
            image.draw(in: CGRect(origin: .zero, size: size))
        }
#endif
        guard let bytes = options.imageFormat == .png ? result.pngData() : result.jpegData(compressionQuality: options.quality),
              !bytes.isEmpty else { throw ConversionError.invalidImage }
        try bytes.write(to: output, options: .atomic)
    }

#if BLOOD_UI_NATIVE
    // Decode/upright using UIKit; convert CGContext premultiplied pixels to the
    // straight-alpha ABI used by Blood, then restore premultiplication for CGImage.
    static func bloodPhoto(_ image: UIImage, width: Int, height: Int, w: Int, h: Int, opaque: Bool) throws -> UIImage {
        guard width * height <= 20_000_000, w * h <= 20_000_000,
              let space = CGColorSpace(name: CGColorSpace.sRGB) else { throw ConversionError.dimensions }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.preferredRange = .standard
        format.opaque = opaque
        let size = CGSize(width: width, height: height)
        let upright = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            if opaque { UIColor.black.setFill(); ctx.cgContext.fill(CGRect(origin: .zero, size: size)) }
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        guard let cg = upright.cgImage else { throw ConversionError.invalidImage }
        let bitmap = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        var src = [UInt8](repeating: 0, count: width * height * 4)
        let decoded = src.withUnsafeMutableBytes { bytes -> Bool in
            guard let ctx = CGContext(data: bytes.baseAddress, width: width, height: height,
                                      bitsPerComponent: 8, bytesPerRow: width * 4, space: space, bitmapInfo: bitmap) else { return false }
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard decoded else { throw ConversionError.invalidImage }
        for i in stride(from: 0, to: src.count, by: 4) {
            let a = Int(src[i+3])
            if a > 0 && a < 255 {
                for k in 0..<3 { src[i+k] = UInt8(min(255, (Int(src[i+k]) * 255 + a/2) / a)) }
            }
        }
        var dst = [UInt8](repeating: 0, count: w * h * 4)
        let result = src.withUnsafeBufferPointer { input in
            dst.withUnsafeMutableBufferPointer { output in
                odsResample(input.baseAddress!, input.count, output.baseAddress!, output.count,
                            UInt64(width), UInt64(height), UInt64(width * 4), UInt64(w), UInt64(h), UInt64(w * 4), 4)
            }
        }
        guard result == 1 else { throw ConversionError.invalidImage }
        for i in stride(from: 0, to: dst.count, by: 4) {
            let a = Int(dst[i+3])
            for k in 0..<3 { dst[i+k] = UInt8((Int(dst[i+k]) * a + 127) / 255) }
        }
        guard let provider = CGDataProvider(data: Data(dst) as CFData),
              let output = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
                                    space: space, bitmapInfo: CGBitmapInfo(rawValue: bitmap), provider: provider,
                                    decode: nil, shouldInterpolate: false, intent: .defaultIntent) else { throw ConversionError.invalidImage }
        return UIImage(cgImage: output, scale: 1, orientation: .up)
    }
#endif

    static func movie(_ input: URL, output: URL, options: Options) async throws {
        let asset = AVURLAsset(url: input)
        let tracks = try await asset.loadTracks(withMediaType: .video)
        guard tracks.count == 1, let track = tracks.first else { throw ConversionError.noVideo }
        let inputAudio = try await asset.loadTracks(withMediaType: .audio)
        let descriptions = try await track.load(.formatDescriptions)
        for description in descriptions {
            let extensions = CMFormatDescriptionGetExtensions(description) as NSDictionary?
            let transfer = extensions?[kCMFormatDescriptionExtension_TransferFunction] as? String ?? ""
            let primaries = extensions?[kCMFormatDescriptionExtension_ColorPrimaries] as? String ?? ""
            if transfer.contains("2084") || transfer.contains("HLG") || transfer.contains("2100")
                || primaries.contains("2020") || primaries.contains("P3") {
                throw ConversionError.unsupportedHDR
            }
        }
        let natural = try await track.load(.naturalSize)
        let preferred = try await track.load(.preferredTransform)
        let display = try VideoGeometry.displaySize(naturalSize: natural, preferred: preferred)
        let (w, h) = try outputSize(width: Int(display.width.rounded()), height: Int(display.height.rounded()),
                                    options: options, video: true)
        let plan = try VideoGeometry.plan(naturalSize: natural, preferred: preferred, outputWidth: w, outputHeight: h)
        let duration = try await asset.load(.duration)
        guard duration.isNumeric, CMTimeCompare(duration, .zero) > 0 else { throw ConversionError.unsupportedMedia }
        let frameRate = try await track.load(.nominalFrameRate)
        guard frameRate.isFinite, frameRate > 0, frameRate <= 120 else { throw ConversionError.unsupportedMedia }
        let minFrameDuration = try await track.load(.minFrameDuration)
        let frameDuration = minFrameDuration.isNumeric && CMTimeCompare(minFrameDuration, .zero) > 0
            ? minFrameDuration : CMTime(seconds: 1.0 / Double(frameRate), preferredTimescale: 60_000)
        let composition = AVMutableVideoComposition()
        composition.renderSize = CGSize(width: plan.width, height: plan.height)
        composition.frameDuration = frameDuration
        let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: track)
        layer.setTransform(plan.transform, at: .zero)
        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = CMTimeRange(start: .zero, duration: duration)
        instruction.layerInstructions = [layer]
        composition.instructions = [instruction]
        guard let exporter = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHighestQuality),
              exporter.supportedFileTypes.contains(options.movieFormat.avType) else { throw ConversionError.unsupportedExport }
        exporter.videoComposition = composition
        exporter.outputURL = output
        exporter.outputFileType = options.movieFormat.avType
        exporter.shouldOptimizeForNetworkUse = false
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            exporter.exportAsynchronously { continuation.resume() }
        }
        guard exporter.status == .completed else { throw exporter.error ?? ConversionError.incompleteExport }
        let produced = AVURLAsset(url: output)
        guard let videoTrack = try await produced.loadTracks(withMediaType: .video).first else { throw ConversionError.incompleteExport }
        let resultSize = try await videoTrack.load(.naturalSize)
        let resultTransform = try await videoTrack.load(.preferredTransform)
        let resultDisplay = try VideoGeometry.displaySize(naturalSize: resultSize, preferred: resultTransform)
        guard Int(resultDisplay.width.rounded()) == w, Int(resultDisplay.height.rounded()) == h else {
            throw ConversionError.incompleteExport
        }
        let outputAudio = try await produced.loadTracks(withMediaType: .audio)
        guard outputAudio.count >= inputAudio.count else { throw ConversionError.audioLost }
    }
}

@main struct OpenDeSqueezeApp: App {
    var body: some Scene { WindowGroup { ConverterView() } }
}

struct ConverterView: View {
    @State private var inputs: [Input] = []
    @State private var outputs: [Output] = []
    @State private var factor = 1.33
    @State private var preserve = true
    @State private var imageFormat = ImageFormat.png
    @State private var movieFormat = MovieFormat.mp4
    @State private var importing = false
    @State private var busy = false
    @State private var status = "Choose photos or videos"
    @State private var sessionDir: URL?
    var body: some View {
#if BLOOD_UI_NATIVE
        BloodNativeSurface(selection: inputs.isEmpty ? "" : "\(inputs.count) selected",
                           status: status, busy: busy)
            .fileImporter(isPresented: $importing, allowedContentTypes: [.image, .movie], allowsMultipleSelection: true) { load($0) }
            .onReceive(NotificationCenter.default.publisher(for: .init("ODSNativeBloodCommand"))) { notification in
                guard let command = notification.userInfo?["command"] as? NSNumber else { return }
                if command.uint32Value == 1, !busy {
                    importing = true
                } else if command.uint32Value == 2, !busy {
                    guard let payload = notification.userInfo?["payload"] as? String else {
                        status = "Invalid Blood export request"; return
                    }
                    do { convert(override: try BloodExportRequest.parse(payload, containsMovie: inputs.contains { $0.movie })) }
                    catch { status = error.localizedDescription }
                }
            }
            .sheet(isPresented: $showResults) {
                if !outputs.isEmpty {
                    ShareResults(urls: outputs.map(\.url))
                }
            }
#else
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Button("Open photos or videos…") { importing = true }.buttonStyle(.borderedProminent).disabled(busy)
                    Text("\(inputs.count) selected").font(.headline)
                    ForEach(inputs) { input in
                        Label(input.name, systemImage: input.movie ? "film" : "photo")
                            .lineLimit(1)
                    }
                    if let input = inputs.first, !input.movie,
                       let image = UIImage(contentsOfFile: input.url.path) {
                        Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 240)
                            .accessibilityLabel("Original photo")
                    }
                    HStack {
                        Text("Anamorphic factor")
                        Spacer()
                        Text(String(format: "%.2fx", factor)).monospacedDigit()
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                        ForEach([1.33, 1.5, 1.55, 1.8, 2.0, 2.35], id: \.self) { preset in
                            Button(String(format: "%.2f", preset)) { factor = preset }
                                .buttonStyle(.bordered)
                        }
                        }
                    }.disabled(busy)
                    Slider(value: $factor, in: 1.01...3, step: 0.01).disabled(busy)
                    Toggle("Preserve height (expand width)", isOn: $preserve).disabled(busy)
                    Picker("Photo output", selection: $imageFormat) {
                        ForEach(ImageFormat.allCases) { Text($0.rawValue.uppercased()).tag($0) }
                    }.disabled(busy)
                    Picker("Video container", selection: $movieFormat) {
                        ForEach(MovieFormat.allCases) { Text($0.rawValue.uppercased()).tag($0) }
                    }.disabled(busy)
                    Text("SDR preview. Video is re-encoded at its source frame cadence; output may be CFR. Blood aligns output dimensions down to even pixels. Originals remain unchanged.")
                        .font(.caption).foregroundStyle(.secondary)
                    Button("De-squeeze batch") { convert() }.buttonStyle(.borderedProminent)
                        .disabled(inputs.isEmpty || busy)
                    if busy { ProgressView() }
                    Text(status).font(.footnote).textSelection(.enabled)
                    ForEach(outputs) { output in
                        VStack(alignment: .leading) {
                            Text(output.name).font(.subheadline)
                            if output.movie {
                                VideoPlayer(player: AVPlayer(url: output.url)).frame(height: 220)
                            } else if let image = UIImage(contentsOfFile: output.url.path) {
                                Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 240)
                            }
                            ShareLink(item: output.url) { Label("Save or share file", systemImage: "square.and.arrow.up") }
                        }
                    }
                    if !outputs.isEmpty {
                        ShareLink(items: outputs.map(\.url)) { Label("Share all successful outputs", systemImage: "square.and.arrow.up.on.square") }
                    }
                }.padding()
            }.navigationTitle("OpenDeSqueeze")
        }.fileImporter(isPresented: $importing, allowedContentTypes: [.image, .movie], allowsMultipleSelection: true) { selection in
            load(selection)
        }
#endif
    }

#if BLOOD_UI_NATIVE
    @State private var showResults = false
#endif

    private func load(_ selection: Result<[URL], Error>) {
        do {
            let urls = try selection.get()
            guard !urls.isEmpty else { return }
            let dir = FileManager.default.temporaryDirectory
                .appendingPathComponent("OpenDeSqueeze-" + UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            var copied: [Input] = []
            do {
                for url in urls {
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    let kind = try url.resourceValues(forKeys: [.contentTypeKey]).contentType
                    let movie = kind?.conforms(to: .movie) == true
                    guard movie || kind?.conforms(to: .image) == true else { throw ConversionError.unsupportedMedia }
                    let id = UUID()
                    let destination = dir.appendingPathComponent(id.uuidString, isDirectory: true)
                    try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: false)
                    let copy = destination.appendingPathComponent(url.lastPathComponent)
                    try FileManager.default.copyItem(at: url, to: copy)
                    copied.append(Input(id: id, name: url.lastPathComponent, url: copy, movie: movie))
                }
            } catch {
                try? FileManager.default.removeItem(at: dir)
                throw error
            }
            if let previous = sessionDir { try? FileManager.default.removeItem(at: previous) }
            sessionDir = dir
            inputs = copied
            outputs = []
            status = "Ready • \(inputs.count) files"
        } catch { status = error.localizedDescription }
    }

    private func convert(override: Options? = nil) {
        guard !busy, !inputs.isEmpty, let dir = sessionDir else { return }
        busy = true
        let options = override ?? Options(factor: factor, preserveHeight: preserve, imageFormat: imageFormat, movieFormat: movieFormat)
        let jobs = inputs
        let resultDir = dir.appendingPathComponent(UUID().uuidString, isDirectory: true)
        outputs = []
        Task { @MainActor in
            defer { busy = false }
            do { try FileManager.default.createDirectory(at: resultDir, withIntermediateDirectories: true) }
            catch { status = error.localizedDescription; return }
            var failures: [String] = []
            for (index, input) in jobs.enumerated() {
                status = "Processing \(index + 1)/\(jobs.count): \(input.name)"
                let base = URL(fileURLWithPath: input.name).deletingPathExtension().lastPathComponent
                let ext = input.movie ? options.movieFormat.rawValue : options.imageFormat.fileExtension
                let output = resultDir.appendingPathComponent("\(index + 1)-\(base)-desqueezed.\(ext)")
                do {
                    if input.movie {
                        try await Converter.movie(input.url, output: output, options: options)
                    } else {
                        try await Task.detached { try Converter.photo(input.url, output: output, options: options) }.value
                    }
                    outputs.append(Output(name: output.lastPathComponent, url: output, movie: input.movie))
                } catch {
                    try? FileManager.default.removeItem(at: output)
                    failures.append("\(input.name): \(error.localizedDescription)")
                }
            }
            status = "\(outputs.count)/\(jobs.count) exported" + (failures.isEmpty ? "" : "\n" + failures.joined(separator: "\n"))
#if BLOOD_UI_NATIVE
            if jobs.contains(where: { $0.movie }) { status += "\nVideo bitrate is selected by AVFoundation, not forced to 16 Mbps." }
#endif
#if BLOOD_UI_NATIVE
            showResults = !outputs.isEmpty
#endif
        }
    }
}

#if BLOOD_UI_NATIVE
// The SwiftUI system wrappers only provide Files and share sheets. The application's
// controls are rendered/handled by the shared Blood state machine and ui.ios.Surface.
private struct BloodExportRequest {
    struct Invalid: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }
    static func parse(_ payload: String, containsMovie: Bool) throws -> Options {
        let fields = payload.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
        guard fields.count == 8, let factor = Int(fields[0]), (1010...3000).contains(factor),
              ["0", "1"].contains(fields[1]), let quality = Int(fields[3]), (80...100).contains(quality),
              ["AUTO", "AVC", "HEVC", "AV1"].contains(fields[4]),
              let bitrate = Int(fields[5]), bitrate > 0,
              ["0", "1"].contains(fields[6]), ["0", "1"].contains(fields[7]) else {
            throw Invalid(message: "Invalid Blood export options; no files changed.")
        }
        let format: ImageFormat
        switch fields[2] {
        case "PNG": format = .png
        case "JPEG": format = .jpeg
        case "WEBP": throw Invalid(message: "WebP output is not supported by this iOS adapter.")
        default: throw Invalid(message: "Unsupported photo format.")
        }
        // AVAssetExportSession does not promise a selectable encoder/bitrate or HDR preservation.
        // Never pretend an unsupported selection was honored.
        if containsMovie && (fields[4] != "AUTO" || bitrate != 16 || fields[6] != "1" || fields[7] != "0") {
            throw Invalid(message: "iOS video preview supports AUTO codec, platform bitrate (16 Mbps control default), audio retained, SDR only.")
        }
        return Options(factor: Double(factor) / 1000, preserveHeight: fields[1] == "1",
                       imageFormat: format, movieFormat: .mp4, quality: Double(quality) / 100)
    }
}

private struct BloodNativeSurface: UIViewControllerRepresentable {
    let selection: String
    let status: String
    let busy: Bool
    final class Coordinator {
        var last: [UInt32: String] = [:]
    }
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIViewController(context: Context) -> BloodViewController {
        BloodViewController(snapshotURL: FileManager.default.temporaryDirectory
            .appendingPathComponent("ODS-Blood-no-snapshot"))
    }
    func updateUIViewController(_ controller: BloodViewController, context: Context) {
        for (code, payload) in [(UInt32(101), selection), (UInt32(102), status), (UInt32(103), busy ? "1" : "0")] {
            if context.coordinator.last[code] == payload { continue }
            controller.postExternalCode(code, payload: Data(payload.utf8))
            context.coordinator.last[code] = payload
        }
    }
}

private struct ShareResults: UIViewControllerRepresentable {
    let urls: [URL]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: urls, applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
#endif
