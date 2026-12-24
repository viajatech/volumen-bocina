// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
import AppKit
import CoreAudio
import os

let bitacora = Logger(subsystem: "com.jettrendy.volumen-bocina", category: "app")

/// Nivel en vivo, aparte del modelo para no redibujar toda la ventana 20 veces por segundo.
final class Medidor: ObservableObject { @Published var nivel = 0.0 }

final class Modelo: ObservableObject {
    enum Estado: Equatable {
        case sinBocina
        case faltaPermiso(negado: Bool)
        case porConfirmar       // se volvió a conectar algo: podrían ser audífonos, así que primero se pregunta
        case lista
    }

    static let minimo = 100.0, maximo = 600.0
    static let pasos = [100.0, 120, 145, 170, 205, 245, 295, 350, 420, 500, 600]    // cada uno, ~1.6 dB más

    @Published private(set) var estado = Estado.sinBocina
    @Published private(set) var porcentaje = 100.0
    @Published private(set) var encendido = true
    @Published private(set) var volumenMac: Float = 1
    @Published private(set) var macCallada = false
    @Published private(set) var otraSalida: String?
    @Published private(set) var fallo: String?
    @Published private(set) var amplificando = false
    @Published private(set) var alTope = false
    let medidor = Medidor()

    /// La app avisa cuando conviene enseñar la ventana (se reconectó algo y hay que confirmar).
    var pedirVentana: () -> Void = {}
    var ventanaVisible = false { didSet { if ventanaVisible != oldValue { ajustarReloj() } } }

    private var aux = AudioObjectID(0)
    private var escuchas: [Escucha] = [], escuchasAux: [Escucha] = []
    private var observadores: [NSObjectProtocol] = []
    private var seFue: Date?, porConfirmar = false
    private var dormida = false, despertando = false
    private var pendiente = false, intentos = 0

    private let cola = DispatchQueue(label: "volumen-bocina.motor", qos: .userInitiated)
    private var motor: OpaquePointer?                   // solo se toca dentro de `cola`
    private var hayMotor = false
    private var apagar: DispatchWorkItem?
    private var reloj: Timer?, cuenta = 0

    // MARK: arranque y cierre

    func arrancar() {
        let g = UserDefaults.standard.double(forKey: "porcentaje")
        porcentaje = g >= Self.minimo && g <= Self.maximo ? g : Self.minimo
        escuchas = [
            Escucha(Salida.sistema, kAudioHardwarePropertyDevices) { [weak self] in self?.programar() },
            Escucha(Salida.sistema, kAudioHardwarePropertyDefaultOutputDevice) { [weak self] in self?.programar() },
            Escucha(Salida.sistema, kAudioHardwarePropertyServiceRestarted) { [weak self] in self?.reconstruir("se reinició Core Audio") },
        ]
        let c = NSWorkspace.shared.notificationCenter
        observadores = [
            c.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
                self?.dormida = true; self?.despertando = true; self?.soltar()
            },
            c.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
                self?.dormida = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self?.actualizar() }
                DispatchQueue.main.asyncAfter(deadline: .now() + 6) { self?.despertando = false }
            },
        ]
        actualizar()
    }

    /// Suelta todo antes de salir: el sonido normal regresa en ese instante.
    func cerrar() {
        apagar?.cancel(); reloj?.invalidate(); escuchas = []; escuchasAux = []
        let listo = DispatchSemaphore(value: 0)
        cola.async { [self] in motor_destruir(motor); motor = nil; listo.signal() }
        _ = listo.wait(timeout: .now() + 2)     // si Core Audio no contesta, igual se sale: al morir el proceso todo se suelta
    }

    // MARK: acciones de la ventana y del menú

    var puedeAjustar: Bool { estado == .lista }
    func subir() { if let p = Self.pasos.first(where: { $0 > porcentaje + 0.5 }) { poner(p) } }
    func bajar() { if let p = Self.pasos.last(where: { $0 < porcentaje - 0.5 }) { poner(p) } }

    func poner(_ p: Double) {
        guard puedeAjustar else { return }
        porcentaje = min(max(p.rounded(), Self.minimo), Self.maximo)
        if porcentaje > Self.minimo { encendido = true }
        UserDefaults.standard.set(porcentaje, forKey: "porcentaje")
        intentos = 0
        ajustarMotor()
    }
    func alternar() { guard puedeAjustar else { return }; encendido.toggle(); intentos = 0; ajustarMotor() }
    func esMiBocina() { porConfirmar = false; actualizar() }
    func dejarNormal() { porConfirmar = false; porcentaje = Self.minimo; UserDefaults.standard.set(porcentaje, forKey: "porcentaje"); actualizar() }
    func pedirPermiso() {
        Permiso.pedir { [weak self] dado in
            guard let self else { return }
            let e = Permiso.estado()
            bitacora.notice("permiso: \(dado), estado \(String(describing: e), privacy: .public)")
            // Si la petición directa no mostró nada, que lo pregunte el propio Core Audio al abrir el audio.
            if e == .sinPreguntar || (e == .desconocido && !dado) { self.cola.async { motor_provocar_permiso(Salida.uid as CFString) } }
            self.actualizar()
        }
    }
    func usarBocina() { if aux != 0 { Salida.elegir(aux) } }
    func macAlMaximo() { if aux != 0 { Salida.quitarSilencio(aux); Salida.ponerVolumen(aux, 1) } }
    func reintentar() { fallo = nil; intentos = 0; reconstruir("a mano") }

    // MARK: estado real del sistema

    /// Junta en una sola pasada las ráfagas de avisos de Core Audio.
    private func programar() {
        guard !pendiente else { return }
        pendiente = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in self?.pendiente = false; self?.actualizar() }
    }

    func actualizar() {
        let d = Salida.auxiliar()
        if d != aux {
            let habia = aux != 0
            aux = d
            escuchasAux = d == 0 ? [] : [
                Escucha(d, kAudioDevicePropertyVolumeScalar, .salida) { [weak self] in self?.programar() },
                Escucha(d, kAudioDevicePropertyMute, .salida) { [weak self] in self?.programar() },
                Escucha(d, kAudioDevicePropertyNominalSampleRate) { [weak self] in self?.reconstruir("cambió la frecuencia") },
            ]
            if habia { soltar(); if seFue == nil { seFue = Date() } }
            if d != 0, let t = seFue {
                seFue = nil
                // Un parpadeo de Core Audio o despertar la Mac no cuentan como «se conectó otra cosa».
                porConfirmar = porcentaje > Self.minimo && encendido && !despertando && Date().timeIntervalSince(t) > 0.7
                if porConfirmar { pedirVentana() }
            }
            bitacora.notice("auxiliar \(d == 0 ? "vacío" : "conectado", privacy: .public), por confirmar: \(self.porConfirmar)")
        }

        if d == 0 { estado = .sinBocina }
        else {
            switch Permiso.estado() {
            case .negado: estado = .faltaPermiso(negado: true)
            case .sinPreguntar: estado = .faltaPermiso(negado: false)
            case .dado, .desconocido: estado = porConfirmar ? .porConfirmar : .lista
            }
            volumenMac = Salida.volumen(d); macCallada = Salida.callada(d)
            let e = Salida.elegida()
            otraSalida = e == d || e == 0 ? nil : Salida.nombre(e)
        }
        ajustarMotor()
        ajustarReloj()
    }

    // MARK: motor

    private func ajustarMotor() {
        let g = Float(porcentaje / 100)
        apagar?.cancel(); apagar = nil
        if estado == .lista && encendido && g > 1.005 && !dormida {
            hayMotor = true
            cola.async { [self] in
                if let m = motor { motor_ganancia(m, g); return }
                var e: OSStatus = 0
                motor = motor_crear(Salida.uid as CFString, g, &e)
                let codigo = motor == nil ? (e == 0 ? -1 : e) : 0
                DispatchQueue.main.async { self.creado(codigo) }
            }
        } else if hayMotor {
            // Baja suave a volumen normal y suelta el audio un poco después: así se puede comparar sin cortes.
            cola.async { [self] in if let m = motor { motor_ganancia(m, 1) } }
            let t = DispatchWorkItem { [weak self] in self?.soltar() }
            apagar = t
            DispatchQueue.main.asyncAfter(deadline: .now() + (estado == .lista ? 2.5 : 0), execute: t)
        }
        ajustarReloj()
    }

    private func creado(_ codigo: OSStatus) {
        if codigo == 0 { fallo = nil; intentos = 0; bitacora.notice("motor listo a \(Int(self.porcentaje)) %"); return }
        hayMotor = false
        intentos += 1
        bitacora.error("motor: error \(codigo), intento \(self.intentos)")
        if intentos < 4 { DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in self?.actualizar() } }
        else { fallo = "macOS no me dejó tomar el sonido (código \(codigo))." }
    }

    private func soltar() {
        apagar?.cancel(); apagar = nil
        hayMotor = false; amplificando = false; alTope = false; medidor.nivel = 0
        cola.async { [self] in motor_destruir(motor); motor = nil }
        ajustarReloj()
    }

    private func reconstruir(_ motivo: String) {
        bitacora.notice("reconstruir: \(motivo, privacy: .public)")
        soltar(); aux = 0; seFue = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in self?.actualizar() }
    }

    // MARK: reloj (medidor, reposo y espera del permiso)

    private func ajustarReloj() {
        let esperaPermiso: Bool = { if case .faltaPermiso = estado { return true }; return false }()
        let ritmo: Double? = hayMotor ? (ventanaVisible ? (amplificando ? 1.0 / 20 : 0.25) : 1) : (esperaPermiso ? 1.5 : nil)
        guard ritmo != reloj?.timeInterval else { return }
        reloj?.invalidate(); reloj = nil; cuenta = 0
        guard let ritmo else { return }
        let t = Timer(timeInterval: ritmo, repeats: true) { [weak self] _ in self?.tic(ritmo) }
        t.tolerance = ritmo * 0.2
        RunLoop.main.add(t, forMode: .common); reloj = t
    }

    private func tic(_ ritmo: Double) {
        guard hayMotor else { if Permiso.estado() == .dado { actualizar() }; return }
        cuenta += 1
        let cadaSegundo = Double(cuenta) * ritmo >= 1
        if cadaSegundo { cuenta = 0 }
        cola.async { [self] in
            guard let m = motor else { return }
            if cadaSegundo { motor_revisar(m) }
            let l = motor_leer(m)
            DispatchQueue.main.async { self.leido(l, cadaSegundo) }
        }
    }

    private func leido(_ l: MotorLectura, _ cadaSegundo: Bool) {
        guard hayMotor else { return }
        let n = ventanaVisible && l.amplificando ? Double(l.nivel) : 0
        if abs(n - medidor.nivel) > 0.004 || (n == 0 && medidor.nivel != 0) { medidor.nivel = n }
        if amplificando != l.amplificando { amplificando = l.amplificando; bitacora.notice("amplificando: \(l.amplificando)"); ajustarReloj() }
        guard cadaSegundo else { return }
        // Medido con música fuerte: de aquí en adelante cada paso da menos de medio dB. Con margen para que no parpadee.
        let tope = l.amplificando && l.reduccion < (alTope ? 0.68 : 0.58)
        if alTope != tope { alTope = tope }
        if l.sin_senal, Permiso.estado() != .dado { soltar(); estado = .faltaPermiso(negado: true); ajustarReloj() }
    }

    // MARK: para retratar la ventana sin tocar el audio

    init() {}
    init(muestra estado: Estado, _ porcentaje: Double = 100, encendido: Bool = true, volumenMac: Float = 1, otraSalida: String? = nil,
         amplificando: Bool = false, alTope: Bool = false, nivel: Double = 0) {
        self.estado = estado; self.porcentaje = porcentaje; self.encendido = encendido; self.volumenMac = volumenMac
        self.otraSalida = otraSalida; self.amplificando = amplificando; self.alTope = alTope; medidor.nivel = nivel
    }
}
