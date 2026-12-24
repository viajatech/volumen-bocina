// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
// Dibuja el ícono de la app a 1024 px. uso: icono salida.png
import AppKit
import SwiftUI

let ambar = Color(red: 1.0, green: 0.698, blue: 0.141), naranja = Color(red: 1.0, green: 0.478, blue: 0.122), rojo = Color(red: 1.0, green: 0.255, blue: 0.180)

struct Icono: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 186, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.27), Color(white: 0.085)], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 186, style: .continuous).strokeBorder(LinearGradient(colors: [.white.opacity(0.28), .white.opacity(0.03)], startPoint: .top, endPoint: .bottom), lineWidth: 5))
                .frame(width: 824, height: 824).shadow(color: .black.opacity(0.35), radius: 18, y: 12)
            Circle().trim(from: 0, to: 0.75).stroke(.white.opacity(0.10), style: .init(lineWidth: 66, lineCap: .round)).rotationEffect(.degrees(135)).frame(width: 600, height: 600)
            Circle().trim(from: 0, to: 0.75)
                .stroke(AngularGradient(stops: [.init(color: ambar, location: 0), .init(color: ambar, location: 0.25), .init(color: naranja, location: 0.5), .init(color: rojo, location: 0.75), .init(color: rojo, location: 0.87), .init(color: ambar, location: 0.88)], center: .center), style: .init(lineWidth: 66, lineCap: .round))
                .rotationEffect(.degrees(135)).frame(width: 600, height: 600).shadow(color: naranja.opacity(0.45), radius: 26)
            Circle().fill(Color(white: 0.045)).frame(width: 478, height: 478)
            Circle().fill(RadialGradient(colors: [Color(white: 0.30), Color(white: 0.115)], center: .init(x: 0.5, y: 0.36), startRadius: 8, endRadius: 236)).frame(width: 436, height: 436)
            Circle().strokeBorder(.white.opacity(0.07), lineWidth: 4).frame(width: 362, height: 362)
            Capsule().fill(.white).frame(width: 214, height: 58)
            Capsule().fill(.white).frame(width: 58, height: 214)
        }
        .frame(width: 1024, height: 1024)
    }
}
MainActor.assumeIsolated {
    let r = ImageRenderer(content: Icono()); r.scale = 1
    let png = NSBitmapImageRep(cgImage: r.cgImage!).representation(using: .png, properties: [:])!
    try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
}
