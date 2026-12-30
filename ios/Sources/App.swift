import SwiftUI
import UniformTypeIdentifiers
import CoreImage
import ImageIO
import AVFoundation

@main struct OpenDeSqueezeApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}
struct ContentView: View {
    @State private var inputs: [URL] = []
    @State private var outputs: [URL] = []
    @State private var factor = 1.33
    @State private var preserveWidth = true
    @State private var importing = false
    @State private var busy = false
    @State private var status = ""
    var body: some View {
        NavigationStack {
            Form {
                Button("Import photos and videos") { importing = true }.disabled(busy)
                Text("\(inputs.count) selected")
                Picker("Preset", selection: $factor) {
                    ForEach([1.33, 1.5, 1.55, 1.8, 2.0], id: \.self) { Text(String(format: "%.2f×", $0)).tag($0) }
                    if ![1.33, 1.5, 1.55, 1.8, 2.0].contains(factor) { Text("Custom").tag(factor) }
                }
                Slider(value: $factor, in: 1.01...3, step: 0.01)
                Text(String(format: "%.2f×", factor))
                Toggle("Preserve width", isOn: $preserveWidth)
                Button("Export batch") { run() }.disabled(busy || inputs.isEmpty)
                if busy { ProgressView() }
                Text(status)
                ForEach(outputs, id: \.self) { url in ShareLink(item: url) { Text(url.lastPathComponent) } }
            }.navigationTitle("OpenDeSqueeze")
            .fileImporter(isPresented: $importing, allowedContentTypes: [.image, .movie], allowsMultipleSelection: true) { result in
                do { inputs = try result.get(); status = "" } catch { status = error.localizedDescription }
            }
        }
    }
    private func run() {
        busy = true; outputs = []
        let files = inputs, f = factor, width = preserveWidth
        Task {
            var failures: [String] = []
            for file in files {
                do {
                    let result = try await Task.detached { try await Processor.export(file, factor: f, width: width) }.value
                    outputs.append(result)
                } catch { failures.append(file.lastPathComponent + ": " + error.localizedDescription) }
                status = "\(outputs.count) exported; \(failures.count) failed\n" + failures.joined(separator: "\n")
            }
            busy = false
        }
    }
}
enum Processor {
    static func export(_ url: URL, factor: Double, width: Bool) async throws -> URL {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let type = UTType(filenameExtension: url.pathExtension)
        if type?.conforms(to: .image) == true {
            guard let image = CIImage(contentsOf: url, options: [.applyOrientationProperty: true]) else { throw CocoaError(.fileReadCorruptFile) }
            let size = Geometry.output(image.extent.size, factor: factor, preserveWidth: width)
            let scaled = image.transformed(by: CGAffineTransform(translationX: -image.extent.minX, y: -image.extent.minY)).transformed(by: CGAffineTransform(scaleX: size.width / image.extent.width, y: size.height / image.extent.height))
            let out = dir.appendingPathComponent("desqueezed.png")
            try CIContext().writePNGRepresentation(of: scaled, to: out, format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!)
            return out
        }
        let asset = AVURLAsset(url: url)
        guard let track = try await asset.loadTracks(withMediaType: .video).first else { throw CocoaError(.fileReadCorruptFile) }
        let descriptions = try await track.load(.formatDescriptions)
        for desc in descriptions {
            let transfer = CMFormatDescriptionGetExtension(desc, extensionKey: kCMFormatDescriptionExtension_TransferFunction) as? String ?? ""
            if transfer.contains("2084") || transfer.contains("HLG") || transfer.contains("2100") { throw NSError(domain: "OpenDeSqueeze", code: 1, userInfo: [NSLocalizedDescriptionKey: "HDR video is not validated"]) }
        }
        let natural = try await track.load(.naturalSize)
        let transform = try await track.load(.preferredTransform)
        let bounds = CGRect(origin: .zero, size: natural).applying(transform)
        let size = Geometry.output(bounds.size, factor: factor, preserveWidth: width)
        let composition = AVMutableVideoComposition()
        composition.renderSize = size
        let fps = try await track.load(.nominalFrameRate)
        composition.frameDuration = CMTime(value: 1000, timescale: Int32(max(1, fps > 0 ? fps : 30) * 1000))
        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = CMTimeRange(start: .zero, duration: try await asset.load(.duration))
        let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: track)
        layer.setTransform(transform.concatenating(CGAffineTransform(translationX: -bounds.minX, y: -bounds.minY)).concatenating(CGAffineTransform(scaleX: size.width / bounds.width, y: size.height / bounds.height)), at: .zero)
        instruction.layerInstructions = [layer]
        composition.instructions = [instruction]
        guard let session = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHighestQuality) else { throw CocoaError(.featureUnsupported) }
        let out = dir.appendingPathComponent("desqueezed.mp4")
        session.videoComposition = composition
        session.outputURL = out
        session.outputFileType = .mp4
        await session.export()
        guard session.status == .completed else { throw session.error ?? CocoaError(.fileWriteUnknown) }
        return out
    }
}
