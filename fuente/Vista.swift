// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
import SwiftUI

struct Paleta {
    let oscuro: Bool
    init(_ e: ColorScheme) { oscuro = e == .dark }
    private func g(_ o: Double, _ c: Double) -> Color { Color(white: oscuro ? o : c) }
    var fondo: LinearGradient { LinearGradient(colors: oscuro ? [Color(red: 0.125, green: 0.129, blue: 0.141), Color(red: 0.070, green: 0.072, blue: 0.080)]
                                                              : [Color(red: 0.965, green: 0.957, blue: 0.945), Color(red: 0.900, green: 0.886, blue: 0.866)], startPoint: .top, endPoint: .bottom) }
    var bisel: LinearGradient { LinearGradient(colors: [g(0.235, 1.0), g(0.115, 0.83)], startPoint: .top, endPoint: .bottom) }
    var filo: Color { oscuro ? .white.opacity(0.10) : .black.opacity(0.10) }
    var pista: Color { oscuro ? .white.opacity(0.11) : .black.opacity(0.11) }
    var hule: Color { g(0.055, 0.70) }
    var cono: RadialGradient { RadialGradient(colors: [g(0.20, 0.97), g(0.105, 0.80)], center: .init(x: 0.5, y: 0.38), startRadius: 4, endRadius: 92) }
    var texto: Color { oscuro ? .white.opacity(0.96) : .black.opacity(0.88) }
    var tenue: Color { oscuro ? .white.opacity(0.66) : .black.opacity(0.62) }
    var tarjeta: Color { oscuro ? .white.opacity(0.065) : .white.opacity(0.62) }
    static let ambar = Color(red: 1.0, green: 0.698, blue: 0.141), naranja = Color(red: 1.0, green: 0.478, blue: 0.122), rojo = Color(red: 1.0, green: 0.255, blue: 0.180)
}

struct Vista: View {
    @ObservedObject var m: Modelo
    @Environment(\.colorScheme) private var esquema

    var body: some View {
        let p = Paleta(esquema)
        VStack(spacing: 0) {
            ZStack(alignment: .bottom) {
                Cono(m: m, p: p).padding(.bottom, 52)
                HStack {
                    BotonPaso(signo: "minus", nombre: "Bajar", principal: false, p: p, activo: m.puedeAjustar && m.porcentaje > Modelo.minimo) { m.bajar() }
                    Spacer()
                    BotonPaso(signo: "plus", nombre: "Subir", principal: true, p: p, activo: m.puedeAjustar && m.porcentaje < Modelo.maximo) { m.subir() }
                }
                Text(m.descripcion).font(.system(size: 13, weight: .medium)).foregroundStyle(p.tenue)
                    .multilineTextAlignment(.center).lineLimit(2).frame(width: 176, height: 38)
                    .padding(.bottom, 6)
            }
            .frame(width: 316, height: 324)
            .padding(.top, 8)

            Tarjeta(m: m, p: p).padding(.top, 18)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Refuerzo").font(.system(size: 13, weight: .semibold)).foregroundStyle(p.texto)
                    Text("Apágalo para comparar con lo normal").font(.system(size: 12)).foregroundStyle(p.tenue)
                }
                Spacer()
                Toggle("Refuerzo", isOn: Binding(get: { m.encendido && m.porcentaje > Modelo.minimo }, set: { _ in m.alternar() }))
                    .labelsHidden().toggleStyle(.switch).tint(Paleta.naranja)
                    .disabled(!m.puedeAjustar || m.porcentaje <= Modelo.minimo)
            }
            .padding(.horizontal, 4).padding(.top, 14)
        }
        .padding(.horizontal, 28).padding(.bottom, 22)
        .frame(width: 372)
        .background(p.fondo.ignoresSafeArea())      // el fondo llega hasta arriba; el contenido respeta la barra del título
    }
}

/// La bocina: el cono se gira como una perilla y late con lo que está sonando.
struct Cono: View {
    @ObservedObject var m: Modelo
    let p: Paleta
    @Environment(\.accessibilityReduceMotion) private var quieto
    @State private var anterior: Double?
    private let lado = 272.0, arco = 0.75

    static func fraccion(_ v: Double) -> Double { log(v / Modelo.minimo) / log(Modelo.maximo / Modelo.minimo) }
    static func valor(_ f: Double) -> Double { Modelo.minimo * pow(Modelo.maximo / Modelo.minimo, min(max(f, 0), 1)) }

    var body: some View {
        let f = Self.fraccion(m.porcentaje), vivo = m.estado == .lista && m.encendido && f > 0
        ZStack {
            Circle().fill(p.bisel).overlay(Circle().strokeBorder(p.filo, lineWidth: 1))
                .shadow(color: .black.opacity(p.oscuro ? 0.5 : 0.18), radius: 16, y: 9)
            anillo(f, vivo)
            Circle().fill(p.hule).frame(width: 196, height: 196)
            Circle().strokeBorder(p.filo, lineWidth: 1).frame(width: 196, height: 196)
            Latido(medidor: m.medidor, p: p, activo: vivo && !quieto)
            centro
        }
        .frame(width: lado, height: lado)
        .contentShape(Circle())
        .gesture(DragGesture(minimumDistance: 1).onChanged(girar).onEnded { _ in anterior = nil })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Volumen de la bocina")
        .accessibilityValue(m.puedeAjustar ? "\(Int(m.porcentaje)) por ciento, \(m.descripcion)" : m.descripcion)
        .accessibilityAdjustableAction { $0 == .increment ? m.subir() : m.bajar() }
    }

    private func anillo(_ f: Double, _ vivo: Bool) -> some View {
        let grueso = StrokeStyle(lineWidth: 13, lineCap: .round)
        return ZStack {
            Circle().trim(from: 0, to: arco).stroke(p.pista, style: grueso)
            if f > 0 {
                Circle().trim(from: 0, to: max(arco * f, 0.001))
                    .stroke(AngularGradient(stops: [.init(color: Paleta.ambar, location: 0), .init(color: Paleta.ambar, location: arco * 0.36),
                                                    .init(color: Paleta.naranja, location: arco * 0.66), .init(color: Paleta.rojo, location: arco),
                                                    .init(color: Paleta.rojo, location: 0.87), .init(color: Paleta.ambar, location: 0.88)], center: .center), style: grueso)
                    .saturation(vivo ? 1 : 0).opacity(vivo ? 1 : 0.35)
            }
            ForEach(Modelo.pasos, id: \.self) { v in
                let t = Self.fraccion(v)
                Circle().fill(t <= f + 0.001 && f > 0 ? Color.black.opacity(0.38) : p.tenue.opacity(0.55)).frame(width: 3.5, height: 3.5)
                    .offset(x: 116).rotationEffect(.degrees(360 * arco * t))
            }
        }
        .rotationEffect(.degrees(135)).frame(width: 232, height: 232)
        .animation(quieto ? nil : .snappy(duration: 0.22), value: m.porcentaje)
    }

    @ViewBuilder private var centro: some View {
        if m.puedeAjustar {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(Int(m.encendido ? m.porcentaje : 100))").font(.system(size: 60, weight: .semibold, design: .rounded)).monospacedDigit()
                Text("%").font(.system(size: 24, weight: .semibold, design: .rounded)).foregroundStyle(p.tenue)
            }
            .foregroundStyle(p.texto)
            .contentTransition(.numericText(value: m.porcentaje)).animation(quieto ? nil : .snappy(duration: 0.2), value: m.porcentaje)
        } else {
            Image(systemName: m.icono).font(.system(size: 52, weight: .regular)).foregroundStyle(p.tenue)
        }
    }

    private func girar(_ g: DragGesture.Value) {
        guard m.puedeAjustar else { return }
        let x = g.location.x - lado / 2, y = g.location.y - lado / 2
        guard hypot(x, y) > 24 else { return }                          // muy al centro el ángulo no dice nada
        var a = atan2(y, x) * 180 / .pi - 135; if a < 0 { a += 360 }
        var f = a / 270
        if f > 1 { f = f > 1.167 ? 0 : 1 }                              // el hueco de abajo pertenece al extremo más cercano
        if let v = anterior, abs(f - v) > 0.5 { f = v > 0.5 ? 1 : 0 }   // no brincar de un extremo al otro
        anterior = f
        m.poner((Self.valor(f) / 5).rounded() * 5)
    }
}

/// Lo único que se redibuja 20 veces por segundo, y solo con la ventana a la vista y algo sonando.
struct Latido: View {
    @ObservedObject var medidor: Medidor
    let p: Paleta, activo: Bool
    var body: some View {
        let late = activo ? min(medidor.nivel * 1.6, 1) : 0
        ZStack {
            Circle().fill(p.cono)
            ForEach([150.0, 122.0], id: \.self) { d in Circle().strokeBorder(p.filo.opacity(0.55), lineWidth: 1).frame(width: d, height: d) }
            Circle().fill(RadialGradient(colors: [Paleta.naranja.opacity(0.40 * late), .clear], center: .center, startRadius: 8, endRadius: 89))
        }
        .frame(width: 178, height: 178).scaleEffect(1 + 0.032 * late)
    }
}

struct BotonPaso: View {
    let signo: String, nombre: String, principal: Bool, p: Paleta, activo: Bool, accion: () -> Void
    @State private var encima = false

    var body: some View {
        Button(action: accion) {
            Image(systemName: signo).font(.system(size: 25, weight: .bold))
                .foregroundStyle(principal ? Color.black.opacity(0.82) : p.texto)
                .frame(width: 64, height: 64)
                .background(Circle().fill(principal ? AnyShapeStyle(LinearGradient(colors: [Paleta.ambar, Paleta.naranja], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(p.bisel)))
                .overlay(Circle().strokeBorder(principal ? Color.white.opacity(0.25) : p.filo, lineWidth: 1))
                .brightness(encima && activo ? 0.05 : 0)
                .shadow(color: .black.opacity(p.oscuro ? 0.45 : 0.18), radius: 7, y: 4)
                .contentShape(Circle())
        }
        .buttonStyle(Hundir()).buttonRepeatBehavior(.enabled)
        .opacity(activo ? 1 : 0.38).disabled(!activo)
        .onHover { encima = $0 }
        .help("\(nombre) el volumen de la bocina").accessibilityLabel("\(nombre) el volumen de la bocina")
    }
    struct Hundir: ButtonStyle {
        func makeBody(configuration c: Configuration) -> some View { c.label.scaleEffect(c.isPressed ? 0.93 : 1).animation(.easeOut(duration: 0.09), value: c.isPressed) }
    }
}

/// Un solo aviso a la vez, el más importante, con su botón.
struct Tarjeta: View {
    @ObservedObject var m: Modelo
    let p: Paleta

    var body: some View {
        let n = m.nota
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: n.icono).font(.system(size: 15, weight: .semibold)).foregroundStyle(n.alerta ? Paleta.naranja : p.tenue).frame(width: 20).padding(.top, 1)
                VStack(alignment: .leading, spacing: 3) {
                    Text(n.titulo).font(.system(size: 13, weight: .semibold)).foregroundStyle(p.texto)
                    Text(n.texto).font(.system(size: 12)).foregroundStyle(p.tenue).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            if !n.botones.isEmpty {
                HStack(spacing: 8) {
                    ForEach(n.botones.indices, id: \.self) { i in
                        let b = n.botones[i]
                        Button(b.titulo, action: b.accion).buttonStyle(Pastilla(p: p, principal: i == 0))
                    }
                }.padding(.leading, 30)
            }
        }
        .padding(.horizontal, 13).frame(maxWidth: .infinity, minHeight: 114, maxHeight: 114, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.tarjeta))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(p.filo.opacity(0.7), lineWidth: 1))
    }
    struct Pastilla: ButtonStyle {
        let p: Paleta, principal: Bool
        func makeBody(configuration c: Configuration) -> some View {
            c.label.font(.system(size: 12, weight: .semibold)).lineLimit(1)
                .foregroundStyle(principal ? Color.black.opacity(0.84) : p.texto)
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(Capsule().fill(principal ? AnyShapeStyle(Paleta.ambar) : AnyShapeStyle(p.pista)))
                .opacity(c.isPressed ? 0.75 : 1).contentShape(Capsule())
        }
    }
}

struct Nota { var icono: String, titulo: String, texto: String, alerta = false, botones: [(titulo: String, accion: () -> Void)] = [] }

extension Modelo {
    var icono: String {
        switch estado { case .sinBocina: return "hifispeaker"; case .faltaPermiso: return "lock.fill"; case .porConfirmar: return "questionmark"; case .lista: return "hifispeaker.fill" }
    }
    var descripcion: String {
        switch estado {
        case .sinBocina: return "Sin bocina conectada"
        case .faltaPermiso: return "Falta un permiso"
        case .porConfirmar: return "¿Es tu bocina?"
        case .lista:
            if !encendido || porcentaje <= Self.minimo { return "Volumen normal\nde la Mac" }
            if porcentaje <= 200 { return "Más fuerte,\nsonido limpio" }
            if porcentaje <= 400 { return "Mucho más fuerte" }
            return "Al límite:\npuede sonar áspero"
        }
    }
    var nota: Nota {
        if let f = fallo { return Nota(icono: "exclamationmark.triangle.fill", titulo: "No pude subir el volumen", texto: f + " Tu sonido normal sigue igual.", alerta: true, botones: [("Reintentar", reintentar)]) }
        switch estado {
        case .sinBocina:
            return Nota(icono: "cable.connector", titulo: "Conecta la bocina con el cable auxiliar", texto: "Mientras no haya nada conectado, la app no toca el sonido.")
        case .faltaPermiso(false):
            return Nota(icono: "lock.fill", titulo: "Solo falta tu permiso", texto: "macOS te lo va a pedir como «grabar audio». La app no graba ni envía nada.", alerta: true, botones: [("Dar permiso", pedirPermiso)])
        case .faltaPermiso(true):
            return Nota(icono: "lock.fill", titulo: "El permiso está apagado", texto: "En Ajustes, enciende Volumen Bocina en la lista de grabación de audio.", alerta: true, botones: [("Abrir Ajustes", Permiso.abrirAjustes)])
        case .porConfirmar:
            return Nota(icono: "headphones", titulo: "Conectaste algo al auxiliar", texto: "Si son audífonos, déjalo normal para cuidar tus oídos.", alerta: true, botones: [("Sí, a \(Int(porcentaje)) %", esMiBocina), ("Dejar normal", dejarNormal)])
        case .lista: break
        }
        if let o = otraSalida { return Nota(icono: "arrow.triangle.branch", titulo: "El sonido sale por otro lado", texto: "La Mac está usando «\(o)».", alerta: true, botones: [("Usar la bocina", usarBocina)]) }
        if macCallada { return Nota(icono: "speaker.slash.fill", titulo: "La Mac está en silencio", texto: "Por eso no se oye nada en la bocina.", alerta: true, botones: [("Quitar silencio", macAlMaximo)]) }
        if volumenMac < 0.985 { return Nota(icono: "speaker.wave.2.fill", titulo: "La Mac está al \(Int((volumenMac * 100).rounded())) %", texto: "Súbela primero: suena más limpio que reforzar.", alerta: true, botones: [("Poner la Mac al 100 %", macAlMaximo)]) }
        if alTope { return Nota(icono: "gauge.with.dots.needle.100percent", titulo: "Este audio ya está al tope", texto: "Ya viene grabado fuerte. Subirle más casi no se va a notar; con audio bajito sí.") }
        if encendido && porcentaje > Self.minimo { return Nota(icono: "hifispeaker.fill", titulo: amplificando ? "Subiendo el volumen de tu bocina" : "Lista: subirá lo que suene", texto: "Solo en la bocina del cable auxiliar. Las bocinas de la MacBook no se tocan.") }
        return Nota(icono: "hifispeaker.fill", titulo: "Bocina conectada", texto: "Pica el + para subirle. Las bocinas de la MacBook no se tocan.")
    }
}
