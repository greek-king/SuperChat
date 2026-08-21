import CoreImage.CIFilterBuiltins
import UIKit

enum QRCodeGenerator {
    static func image(for payload: IdentityPayload, size: CGFloat = 260) -> UIImage? {
        guard let jsonData = try? JSONEncoder().encode(payload) else { return nil }
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = jsonData
        filter.correctionLevel = "M"

        guard let outputImage = filter.outputImage else { return nil }
        let scaleX = size / outputImage.extent.width
        let scaleY = size / outputImage.extent.height
        let transformed = outputImage.transformed(by: .init(scaleX: scaleX, y: scaleY))

        guard let cgImage = context.createCGImage(transformed, from: transformed.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
