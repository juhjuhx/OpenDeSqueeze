import SwiftUI
import UIKit
import UniformTypeIdentifiers

@_silgen_name("ods_output_width")
func odsWidth(_ width: UInt64, _ factor: UInt64, _ preserve: Bool) -> UInt64
@_silgen_name("ods_output_height")
func odsHeight(_ height: UInt64, _ factor: UInt64, _ preserve: Bool) -> UInt64

@main struct OpenDeSqueezeApp: App {
    var body: some Scene { WindowGroup { ConverterView() } }
}

struct ConverterView: View {
    @State private var image: UIImage?
    @State private var result: UIImage?
    @State private var factor = 1.33
    @State private var preserve = false
    @State private var importing = false
    @State private var status = "Choose a photo"
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Button("Open photo") { importing = true }
                    if let preview = result ?? image {
                        Image(uiImage: preview).resizable().scaledToFit()
                    }
                    Text(String(format: "%.2fx", factor))
                    Slider(value: $factor, in: 1.01...3, step: 0.01)
                    Toggle("Preserve height", isOn: $preserve)
                    Button("De-squeeze") { convert() }.disabled(image == nil)
                    if let result, let data = result.pngData() {
                        ShareLink(item: Image(uiImage: result), preview: SharePreview("OpenDeSqueeze", image: Image(uiImage: result)))
                        Text("PNG: \(data.count / 1024) KB")
                    }
                    Text(status).font(.footnote)
                }.padding()
            }.navigationTitle("OpenDeSqueeze")
        }.fileImporter(isPresented: $importing, allowedContentTypes: [.image]) { selection in
            do {
                let url = try selection.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                guard let loaded = UIImage(data: try Data(contentsOf: url)) else { status = "Invalid image"; return }
                image = loaded
                result = nil
                status = "Ready"
            } catch { status = error.localizedDescription }
        }
    }
    func convert() {
        guard let image else { return }
        let w = odsWidth(UInt64(image.size.width * image.scale), UInt64((factor * 1000).rounded()), preserve)
        let h = odsHeight(UInt64(image.size.height * image.scale), UInt64((factor * 1000).rounded()), preserve)
        guard w >= 2, h >= 2, w * h <= 40_000_000 else { status = "Unsupported output dimensions"; return }
        let size = CGSize(width: CGFloat(w), height: CGFloat(h))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        result = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        status = "\(w) × \(h)"
    }
}
