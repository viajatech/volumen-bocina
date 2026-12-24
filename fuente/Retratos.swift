// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
import AppKit
import SwiftUI

/// Se cree siempre la ventana activa, para que los controles salgan con su color aunque nadie la esté usando.
private final class VentanaActiva: NSWindow {
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }
    @objc(hasKeyAppearance) func conLlave() -> Bool { true }
    @objc(_hasActiveAppearance) func activa() -> Bool { true }
    @objc(_hasActiveControls) func controles() -> Bool { true }
}
private final class AppActiva: NSApplication { override var isActive: Bool { true } }

/// Dibuja la ventana en cada estado a PNG, fuera de pantalla y sin tocar el audio.
func retratar(en carpeta: URL) {
    _ = AppActiva.shared
    let casos: [(String, Modelo)] = [
        ("1-normal", Modelo(muestra: .lista)),
        ("2-subiendo", Modelo(muestra: .lista, 245, amplificando: true, nivel: 0.35)),
        ("3-al-limite", Modelo(muestra: .lista, 600, amplificando: true, alTope: true, nivel: 0.55)),
        ("4-sin-bocina", Modelo(muestra: .sinBocina, 245)),
        ("5-permiso", Modelo(muestra: .faltaPermiso(negado: false), 100)),
        ("6-permiso-negado", Modelo(muestra: .faltaPermiso(negado: true), 100)),
        ("7-por-confirmar", Modelo(muestra: .porConfirmar, 350)),
        ("8-mac-baja", Modelo(muestra: .lista, 170, volumenMac: 0.6, amplificando: true, nivel: 0.2)),
        ("9-otra-salida", Modelo(muestra: .lista, 170, otraSalida: "Altavoces del MacBook Air")),
        ("10-apagado", Modelo(muestra: .lista, 295, encendido: false)),
    ]
    try? FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
    for (tema, ap) in [("oscuro", NSAppearance.Name.darkAqua), ("claro", .aqua)] {
        for (n, m) in casos {
            let v = NSHostingView(rootView: AnyView(Vista(m: m).padding(.top, 32).background(Paleta(tema == "oscuro" ? .dark : .light).fondo))); v.appearance = NSAppearance(named: ap)
            let w = VentanaActiva(contentRect: .init(x: -9000, y: -9000, width: 372, height: 600), styleMask: [.borderless], backing: .buffered, defer: false)
            w.appearance = v.appearance; w.contentView = v; w.setContentSize(v.fittingSize); v.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.12))
            guard let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(v.bounds.width * 2), pixelsHigh: Int(v.bounds.height * 2), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { continue }
            r.size = v.bounds.size; v.cacheDisplay(in: v.bounds, to: r)
            try? r.representation(using: .png, properties: [:])?.write(to: carpeta.appendingPathComponent("\(n)-\(tema).png"))
        }
    }
    print("retratos listos")
}
