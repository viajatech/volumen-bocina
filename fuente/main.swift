// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
import AppKit
import SwiftUI

final class Delegado: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    let modelo = Modelo()
    private var ventana: NSWindow!
    private var barra: NSStatusItem!
    private var suscripcion: Any?
    private var monitor: Any?
    private var rueda = 0.0

    func applicationDidFinishLaunching(_ n: Notification) {
        NSApp.mainMenu = menuPrincipal()
        ventana = crearVentana(modelo)
        ventana.delegate = self
        ventana.setFrameAutosaveName("principal")
        if !ventana.setFrameUsingName("principal") { ventana.center() }

        barra = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        barra.button?.imagePosition = .imageLeading
        let menu = NSMenu(); menu.delegate = self; barra.menu = menu

        modelo.pedirVentana = { [weak self] in self?.ventana.orderFrontRegardless() }
        suscripcion = modelo.objectWillChange.sink { [weak self] in DispatchQueue.main.async { self?.pintarBarra() } }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .scrollWheel]) { [weak self] e in self?.atender(e) ?? e }
        modelo.arrancar()
        pintarBarra()
        // --discreta: para pruebas, se asoma sin quitarle el teclado a lo que se esté usando.
        if CommandLine.arguments.contains("--discreta") { ventana.orderFrontRegardless() } else { mostrar(nil) }
    }
    func applicationWillTerminate(_ n: Notification) { modelo.cerrar() }
    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows v: Bool) -> Bool { mostrar(nil); return false }
    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }
    func windowDidChangeOcclusionState(_ n: Notification) { modelo.ventanaVisible = ventana.occlusionState.contains(.visible) }

    @objc func mostrar(_ s: Any?) { NSApp.activate(ignoringOtherApps: true); ventana.makeKeyAndOrderFront(nil) }
    @objc func subir(_ s: Any?) { modelo.subir() }
    @objc func bajar(_ s: Any?) { modelo.bajar() }
    @objc func alternar(_ s: Any?) { modelo.alternar() }

    /// Flechas, + y − del teclado, y la rueda del mouse o dos dedos sobre la ventana.
    private func atender(_ e: NSEvent) -> NSEvent? {
        guard e.window === ventana else { return e }
        if e.type == .scrollWheel {
            guard modelo.puedeAjustar, e.momentumPhase == [] else { return nil }
            // Un paso por muesca de la rueda, o por cada 40 puntos con dos dedos; dedos hacia arriba = más fuerte.
            rueda += (e.isDirectionInvertedFromDevice ? -1 : 1) * Double(e.scrollingDeltaY) / (e.hasPreciseScrollingDeltas ? 40 : 1)
            if abs(rueda) >= 1 { rueda > 0 ? modelo.subir() : modelo.bajar(); rueda = 0 }
            return nil
        }
        guard e.modifierFlags.intersection([.command, .control, .option]).isEmpty else { return e }
        switch (e.keyCode, e.charactersIgnoringModifiers) {
        case (126, _), (124, _), (_, "+"), (_, "="): modelo.subir(); return nil
        case (125, _), (123, _), (_, "-"): modelo.bajar(); return nil
        default: return e
        }
    }

    private func pintarBarra() {
        let activo = modelo.estado == .lista && modelo.encendido && modelo.porcentaje > Modelo.minimo
        let img = NSImage(systemSymbolName: activo ? "hifispeaker.fill" : "hifispeaker", accessibilityDescription: "Volumen Bocina")
        img?.isTemplate = true
        barra.button?.image = img
        barra.button?.title = activo ? " \(Int(modelo.porcentaje)) %" : modelo.estado == .porConfirmar ? " ?" : ""
        barra.button?.toolTip = "Volumen Bocina"
    }

    func menuNeedsUpdate(_ m: NSMenu) {
        m.removeAllItems()
        let fila = NSHostingView(rootView: FilaMenu(m: modelo)); fila.frame.size = NSSize(width: 236, height: 46)
        let item = NSMenuItem(); item.view = fila; m.addItem(item)
        m.addItem(.separator())
        let a = m.addItem(withTitle: modelo.encendido ? "Volver al volumen normal" : "Encender el refuerzo", action: #selector(alternar(_:)), keyEquivalent: "")
        a.target = self; a.isEnabled = modelo.puedeAjustar && modelo.porcentaje > Modelo.minimo
        m.addItem(withTitle: "Abrir Volumen Bocina", action: #selector(mostrar(_:)), keyEquivalent: "").target = self
        m.addItem(.separator())
        m.addItem(withTitle: "Salir (el sonido queda normal)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        m.autoenablesItems = false
    }

    private func menuPrincipal() -> NSMenu {
        let raiz = NSMenu()
        func sub(_ t: String, _ f: (NSMenu) -> Void) { let i = NSMenuItem(), m = NSMenu(title: t); f(m); i.submenu = m; raiz.addItem(i) }
        sub("Volumen Bocina") { m in
            m.addItem(withTitle: "Acerca de Volumen Bocina", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
            m.addItem(.separator())
            m.addItem(withTitle: "Ocultar Volumen Bocina", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
            m.addItem(.separator())
            m.addItem(withTitle: "Salir de Volumen Bocina", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        }
        sub("Volumen") { m in
            m.addItem(withTitle: "Subir", action: #selector(subir(_:)), keyEquivalent: "+").target = self
            m.addItem(withTitle: "Bajar", action: #selector(bajar(_:)), keyEquivalent: "-").target = self
            m.addItem(withTitle: "Encender o apagar el refuerzo", action: #selector(alternar(_:)), keyEquivalent: "r").target = self
        }
        sub("Ventana") { m in
            m.addItem(withTitle: "Cerrar", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
            m.addItem(withTitle: "Minimizar", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
            m.addItem(withTitle: "Mostrar Volumen Bocina", action: #selector(mostrar(_:)), keyEquivalent: "1").target = self
        }
        return raiz
    }
}

/// − 250 % + dentro del menú de la barra: no se cierra al picarle, así se puede subir varias veces.
struct FilaMenu: View {
    @ObservedObject var m: Modelo
    var body: some View {
        HStack(spacing: 10) {
            boton("minus", "Bajar", m.porcentaje > Modelo.minimo) { m.bajar() }
            Text(m.puedeAjustar ? "\(Int(m.encendido ? m.porcentaje : 100)) %" : m.descripcion)
                .font(.system(size: m.puedeAjustar ? 17 : 12, weight: .semibold, design: .rounded)).monospacedDigit().frame(maxWidth: .infinity)
            boton("plus", "Subir", m.porcentaje < Modelo.maximo) { m.subir() }
        }.padding(.horizontal, 14).frame(width: 236, height: 46)
    }
    private func boton(_ s: String, _ n: String, _ a: Bool, _ f: @escaping () -> Void) -> some View {
        Button(action: f) { Image(systemName: s).font(.system(size: 14, weight: .bold)).frame(width: 40, height: 30).background(Capsule().fill(.primary.opacity(0.10))).contentShape(Capsule()) }
            .buttonStyle(.plain).buttonRepeatBehavior(.enabled).disabled(!a || !m.puedeAjustar).opacity(a && m.puedeAjustar ? 1 : 0.35).accessibilityLabel("\(n) el volumen de la bocina")
    }
}

func crearVentana(_ m: Modelo) -> NSWindow {
    let v = NSWindow(contentRect: .zero, styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView], backing: .buffered, defer: true)
    v.title = "Volumen Bocina"
    v.titlebarAppearsTransparent = true
    v.isMovableByWindowBackground = false
    v.isReleasedWhenClosed = false
    v.collectionBehavior = [.fullScreenNone]
    let c = NSHostingController(rootView: Vista(m: m)); c.sizingOptions = [.preferredContentSize]
    v.contentViewController = c
    v.setContentSize(c.view.fittingSize)
    return v
}

if let i = CommandLine.arguments.firstIndex(of: "--retratos"), CommandLine.arguments.count > i + 1 {
    retratar(en: URL(fileURLWithPath: CommandLine.arguments[i + 1]))       // para revisar el diseño sin abrir nada en pantalla
    exit(0)
}

// Dos copias a la vez se amplificarían una a la otra: la segunda solo trae al frente a la primera.
if let id = Bundle.main.bundleIdentifier,
   let otra = NSRunningApplication.runningApplications(withBundleIdentifier: id).first(where: { $0.processIdentifier != getpid() && !$0.isTerminated }) {
    otra.activate(); exit(0)
}

let delegado = Delegado()
NSApplication.shared.delegate = delegado
NSApplication.shared.setActivationPolicy(CommandLine.arguments.contains("--discreta") ? .accessory : .regular)
NSApplication.shared.run()
