// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
import CoreAudio
import Foundation

// Lo que la app consulta de macOS. Solo dos cosas se pueden CAMBIAR desde aquí (el volumen de la Mac en el
// auxiliar y cuál salida está elegida), y únicamente cuando se pica el botón que lo dice.
enum Salida {
    /// La salida de 3.5 mm de las Mac con Apple Silicon. Aparece al conectar algo y desaparece al quitarlo.
    static var uid = "BuiltInHeadphoneOutputDevice"         // solo las pruebas la cambian
    static let sistema = AudioObjectID(kAudioObjectSystemObject)

    static func auxiliar() -> AudioObjectID { motor_dispositivo(uid as CFString) }
    static func elegida() -> AudioObjectID { hal(sistema, kAudioHardwarePropertyDefaultOutputDevice, inicial: AudioObjectID(0)) ?? 0 }
    static func tasa(_ d: AudioObjectID) -> Double { hal(d, kAudioDevicePropertyNominalSampleRate, inicial: 0.0) ?? 0 }
    static func volumen(_ d: AudioObjectID) -> Float { hal(d, kAudioDevicePropertyVolumeScalar, .salida, inicial: Float(1)) ?? 1 }
    static func callada(_ d: AudioObjectID) -> Bool { (hal(d, kAudioDevicePropertyMute, .salida, inicial: UInt32(0)) ?? 0) != 0 }
    static func nombre(_ d: AudioObjectID) -> String {
        guard let s = hal(d, kAudioObjectPropertyName, inicial: Optional<Unmanaged<CFString>>.none) ?? nil else { return "otra salida" }
        return s.takeRetainedValue() as String
    }

    static func ponerVolumen(_ d: AudioObjectID, _ v: Float) { poner(d, kAudioDevicePropertyVolumeScalar, .salida, v) }
    static func quitarSilencio(_ d: AudioObjectID) { poner(d, kAudioDevicePropertyMute, .salida, UInt32(0)) }
    static func elegir(_ d: AudioObjectID) { poner(sistema, kAudioHardwarePropertyDefaultOutputDevice, .global, d) }

    enum Ambito { case global, salida
        var valor: AudioObjectPropertyScope { self == .global ? kAudioObjectPropertyScopeGlobal : kAudioObjectPropertyScopeOutput } }

    private static func hal<T>(_ o: AudioObjectID, _ s: AudioObjectPropertySelector, _ a: Ambito = .global, inicial: T) -> T? {
        var d = AudioObjectPropertyAddress(mSelector: s, mScope: a.valor, mElement: kAudioObjectPropertyElementMain)
        var v = inicial, n = UInt32(MemoryLayout<T>.size)
        let e = withUnsafeMutablePointer(to: &v) { AudioObjectGetPropertyData(o, &d, 0, nil, &n, $0) }
        return e == noErr ? v : nil
    }
    private static func poner<T>(_ o: AudioObjectID, _ s: AudioObjectPropertySelector, _ a: Ambito, _ valor: T) {
        var d = AudioObjectPropertyAddress(mSelector: s, mScope: a.valor, mElement: kAudioObjectPropertyElementMain)
        var v = valor
        withUnsafePointer(to: &v) { _ = AudioObjectSetPropertyData(o, &d, 0, nil, UInt32(MemoryLayout<T>.size), $0) }
    }
}

/// Aviso de que algo cambió en Core Audio. Se da de baja solo al soltarlo.
final class Escucha {
    private let objeto: AudioObjectID
    private var direccion: AudioObjectPropertyAddress
    private let bloque: AudioObjectPropertyListenerBlock

    init(_ objeto: AudioObjectID, _ s: AudioObjectPropertySelector,
         _ a: Salida.Ambito = .global, _ aviso: @escaping () -> Void) {
        self.objeto = objeto
        direccion = AudioObjectPropertyAddress(mSelector: s, mScope: a.valor, mElement: kAudioObjectPropertyElementMain)
        bloque = { _, _ in aviso() }
        AudioObjectAddPropertyListenerBlock(objeto, &direccion, .main, bloque)
    }
    deinit { AudioObjectRemovePropertyListenerBlock(objeto, &direccion, .main, bloque) }
}
