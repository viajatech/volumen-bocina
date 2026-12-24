// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
import AppKit

// Permiso de «grabación de audio del sistema»: sin él, macOS entrega puro silencio y no avisa.
// Apple no tiene función pública para consultarlo, así que se usa la interna de TCC, buscada en tiempo de
// ejecución: si un día desaparece, `estado()` da .desconocido y queda de respaldo el vigilante del motor.
enum Permiso {
    enum Estado { case dado, negado, sinPreguntar, desconocido }

    private static let servicio = "kTCCServiceAudioCapture" as CFString
    private static let tcc = dlopen("/System/Library/PrivateFrameworks/TCC.framework/Versions/A/TCC", RTLD_NOW)
    private typealias Consultar = @convention(c) (CFString, CFDictionary?) -> Int32
    private typealias Pedir = @convention(c) (CFString, CFDictionary?, @escaping @convention(block) (Bool) -> Void) -> Void

    static func estado() -> Estado {
        guard let tcc, let f = dlsym(tcc, "TCCAccessPreflight") else { return .desconocido }
        switch unsafeBitCast(f, to: Consultar.self)(servicio, nil) {
        case 0: return .dado
        case 1: return .negado
        case 2: return .sinPreguntar
        default: return .desconocido
        }
    }

    /// Muestra el aviso de macOS. Si no se puede pedir, contesta `true` y será el propio motor quien lo dispare.
    static func pedir(_ listo: @escaping (Bool) -> Void) {
        guard let tcc, let f = dlsym(tcc, "TCCAccessRequest") else { return listo(true) }
        unsafeBitCast(f, to: Pedir.self)(servicio, nil) { dado in DispatchQueue.main.async { listo(dado) } }
    }

    static func abrirAjustes() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
    }
}
