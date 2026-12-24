// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
// Prueba la lógica de la app con una «bocina falsa»: un dispositivo privado que solo existe en este proceso,
// montado sobre el virtual de Teams. Se conecta y desconecta de verdad para Core Audio, sin tocar ninguna bocina.
import AppKit
import CoreAudio

@main struct Prueba {
    static var fallas = 0
    static func ok(_ n: String, _ c: Bool, _ extra: String = "") { if !c { fallas += 1 }; print((c ? "  ✓ " : "  ✗ ") + n + (extra.isEmpty ? "" : "  (\(extra))")) }
    static func esperar(_ s: Double) { RunLoop.main.run(until: Date().addingTimeInterval(s)) }
    static func hasta(_ s: Double, _ c: () -> Bool) -> Bool { let f = Date().addingTimeInterval(s); while Date() < f { if c() { return true }; esperar(0.05) }; return c() }

    static var falsa = AudioObjectID(0)
    static func conectar() {
        let d: [String: Any] = [kAudioAggregateDeviceNameKey: "bocina falsa", kAudioAggregateDeviceUIDKey: "vb-bocina-falsa", kAudioAggregateDeviceIsPrivateKey: 1,
            kAudioAggregateDeviceMainSubDeviceKey: "MSLoopbackDriverDevice_UID", kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: "MSLoopbackDriverDevice_UID"]]]
        let e = AudioHardwareCreateAggregateDevice(d as CFDictionary, &falsa); if e != 0 { print("no se pudo crear la falsa: \(e)") }
    }
    static func desconectar() { AudioHardwareDestroyAggregateDevice(falsa); falsa = 0 }

    static func main() {
        setvbuf(stdout, nil, _IOLBF, 0); _ = NSApplication.shared
        UserDefaults.standard.set(245.0, forKey: "porcentaje")
        Salida.uid = "vb-bocina-falsa"
        let m = Modelo(); var pidioVentana = 0; m.pedirVentana = { pidioVentana += 1 }

        print("Conectar y desconectar")
        m.arrancar(); esperar(0.4)
        ok("sin nada conectado no hace nada", m.estado == .sinBocina && !m.puedeAjustar)
        conectar()
        ok("al conectar por primera vez queda lista", hasta(2) { m.estado == .lista }, "\(m.estado)")
        ok("recuerda el nivel guardado", m.porcentaje == 245)
        ok("no pregunta la primera vez", pidioVentana == 0)
        desconectar()
        ok("al desconectar se apaga", hasta(2) { m.estado == .sinBocina }, "\(m.estado)")
        esperar(1); conectar()
        ok("al reconectar PREGUNTA antes de subir (podrían ser audífonos)", hasta(2) { m.estado == .porConfirmar }, "\(m.estado)")
        ok("y enseña la ventana una vez", pidioVentana == 1, "\(pidioVentana)")
        m.subir(); ok("mientras pregunta, el + no hace nada", m.porcentaje == 245)
        m.esMiBocina(); ok("«Sí» regresa al nivel de antes", m.estado == .lista && m.porcentaje == 245)
        desconectar(); _ = hasta(2) { m.estado == .sinBocina }; esperar(1); conectar(); _ = hasta(2) { m.estado == .porConfirmar }
        m.dejarNormal(); ok("«Dejar normal» deja el volumen en 100 %", m.estado == .lista && m.porcentaje == 100)
        desconectar(); _ = hasta(2) { m.estado == .sinBocina }; esperar(1); conectar(); _ = hasta(2) { m.estado != .sinBocina }
        ok("si estaba en 100 % no pregunta nada", m.estado == .lista)

        print("Botones")
        for _ in 0..<20 { m.subir() }; ok("el + llega a 600 % y ahí se queda", m.porcentaje == 600)
        for _ in 0..<20 { m.bajar() }; ok("el − llega a 100 % y ahí se queda", m.porcentaje == 100)
        m.subir(); ok("un + desde lo normal da 120 %", m.porcentaje == 120)
        m.alternar(); ok("el interruptor apaga sin olvidar el nivel", !m.encendido && m.porcentaje == 120)
        m.subir(); ok("y picar + lo vuelve a encender", m.encendido && m.porcentaje == 145)

        print("Maltrato: 200 cambios al azar en 4 segundos")
        var g = SystemRandomNumberGenerator()
        for _ in 0..<200 { switch Int.random(in: 0..<6, using: &g) { case 0: m.alternar(); case 1: m.subir(); case 2: m.bajar(); case 3: m.poner(.random(in: 0...900, using: &g)); case 4: m.actualizar(); default: m.poner(100) }; esperar(0.02) }
        m.poner(300); esperar(0.6)
        ok("sigue viva y en su lugar", m.estado == .lista && m.porcentaje == 300 && m.encendido)
        let t = Date(); m.cerrar(); ok("cierra rápido", Date().timeIntervalSince(t) < 1.5, String(format: "%.0f ms", Date().timeIntervalSince(t) * 1000))
        desconectar(); UserDefaults.standard.removeObject(forKey: "porcentaje")
        print(fallas == 0 ? "TODO BIEN" : "\(fallas) FALLAS"); exit(fallas == 0 ? 0 : 1)
    }
}
