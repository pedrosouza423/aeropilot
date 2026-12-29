import AgentCore
import CoreGraphics
import Foundation
import ScreenCaptureKit

/// Imagem bruta do display principal, sem as janelas do AeroPilot, com cursor.
public struct RawCapture {
    public var image: CGImage
    public var displayID: UInt32
    public var originPt: ScreenPoint
    public var sizePt: PointSize
    public init(image: CGImage, displayID: UInt32, originPt: ScreenPoint, sizePt: PointSize) {
        self.image = image
        self.displayID = displayID
        self.originPt = originPt
        self.sizePt = sizePt
    }
}

/// Origem da imagem. O real usa ScreenCaptureKit; os testes usam uma imagem sintética (sem capturar a tela).
public protocol DisplayCapturing: Sendable {
    func captureMainDisplay() async throws -> RawCapture
}

/// ScreenCaptureKit: display principal, escala 1 (pontos), `showsCursor`, excluindo o próprio processo
/// (painel, balões e alertas do AeroPilot nunca entram na imagem).
public struct SCKDisplayCapturer: DisplayCapturing {
    public init() {}

    public func captureMainDisplay() async throws -> RawCapture {
        let content: SCShareableContent
        do {
            content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        } catch {
            throw PerceptionError.permissionDenied
        }
        let mainID = CGMainDisplayID()
        guard let display = content.displays.first(where: { $0.displayID == mainID }) else {
            throw PerceptionError.unavailable
        }
        let me = ProcessInfo.processInfo.processIdentifier
        let own = content.applications.filter { $0.processID == me }
        let filter = SCContentFilter(display: display, excludingApplications: own, exceptingWindows: [])
        let config = SCStreamConfiguration()
        config.width = display.width      // pontos: escala 1, não Retina
        config.height = display.height
        config.showsCursor = true
        config.capturesAudio = false
        let image: CGImage
        do {
            image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
        } catch {
            throw PerceptionError.unavailable
        }
        let bounds = CGDisplayBounds(mainID)
        return RawCapture(
            image: image, displayID: mainID,
            originPt: ScreenPoint(x: bounds.origin.x, y: bounds.origin.y),
            sizePt: PointSize(width: bounds.width, height: bounds.height))
    }
}

/// `ScreenPerceiving` da F0: checa permissão e app bloqueado ANTES de pedir qualquer imagem ao backend
/// e de novo DEPOIS (a imagem é descartada se um app bloqueado assumiu o primeiro plano no meio da captura).
public struct ScreenCaptureKitCapturer: ScreenPerceiving {
    private let backend: any DisplayCapturing
    private let appGuard: BlockedAppGuard
    private let hasPermission: @Sendable () -> Bool

    public init(appGuard: BlockedAppGuard,
                backend: any DisplayCapturing = SCKDisplayCapturer(),
                hasPermission: @escaping @Sendable () -> Bool = { CGPreflightScreenCaptureAccess() }) {
        self.appGuard = appGuard
        self.backend = backend
        self.hasPermission = hasPermission
    }

    public func capture() async throws -> Screenshot {
        guard hasPermission() else { throw PerceptionError.permissionDenied }
        if let name = appGuard.blockedForegroundName() { throw PerceptionError.blockedApp(name: name) }
        let raw = try await backend.captureMainDisplay()
        if let name = appGuard.blockedForegroundName() { throw PerceptionError.blockedApp(name: name) }
        do {
            return try ImageEncoding.screenshot(from: raw.image, displayID: raw.displayID,
                                                originPt: raw.originPt, sizePt: raw.sizePt)
        } catch {
            throw PerceptionError.unavailable
        }
    }

    /// Zoom entra com o T08.
    public func zoom(region: PixelRect, in geometry: DisplayGeometry) async throws -> Screenshot {
        throw PerceptionError.unsupported("Zoom")
    }
}
