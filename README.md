<picture>
  <source media="(max-width: 767px)" srcset="https://raw.githubusercontent.com/viajatech/volumen-bocina/main/docs/img/portada-movil.svg">
  <img alt="Volumen Bocina. ¿Se gastó el botón de tu bocina? Súbele desde la Mac. Por David Ruiz Duarte y Claude." src="docs/img/portada.svg" width="100%">
</picture>

<p align="center">
  <img alt="macOS 14.4 o más nuevo" src="https://img.shields.io/badge/macOS-14.4%2B-FFB224?style=for-the-badge&logo=apple&logoColor=white&labelColor=1B1B1E">
  <img alt="Apple Silicon" src="https://img.shields.io/badge/Apple_Silicon-FF9A21?style=for-the-badge">
  <img alt="Hecha en Swift y C" src="https://img.shields.io/badge/Swift_%2B_C-FF7A1F?style=for-the-badge&logo=swift&logoColor=white">
  <a href="LICENSE"><img alt="Licencia: uso comercial permitido, con crédito" src="https://img.shields.io/badge/uso_comercial-s%C3%AD%2C_con_cr%C3%A9dito-FF5A2B?style=for-the-badge&labelColor=1B1B1E"></a>
</p>

<p align="center">
  <b><a href="https://github.com/viajatech/volumen-bocina/releases/latest">⬇️ Descargar la app</a></b> &nbsp;·&nbsp;
  <a href="#como-funciona">Cómo funciona</a> &nbsp;·&nbsp;
  <a href="#licencia">Licencia y créditos</a> &nbsp;·&nbsp;
  <a href="README.en.md">English</a>
</p>

**Volumen Bocina** le sube el volumen a la bocina conectada por **cable auxiliar** más allá del 100 % de la Mac.
Nació porque a una bocina se le gastaron los botones: el de subir acababa bajando, y la Mac ya estaba al máximo.

- 🔊 **Hasta 600 %**, con un limitador que cuida que el sonido no truene.
- 🎯 **Solo toca la salida auxiliar.** Las bocinas de la MacBook, HDMI, Bluetooth y USB suenan igual que siempre.
- 🧩 **Sin drivers y sin cambiar tus ajustes.** La cierras y todo queda como antes.
- 🔒 **Sin internet.** No graba, no guarda y no envía nada.
- 🎧 **Pregunta antes de subir** si desconectas y vuelves a conectar algo: podrían ser audífonos.

<p align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/viajatech/volumen-bocina/main/docs/img/subiendo-oscuro.webp"><img alt="La ventana al 245 %: «Subiendo el volumen de tu bocina»." src="docs/img/subiendo-claro.webp" width="270"></picture>
  <picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/viajatech/volumen-bocina/main/docs/img/pregunta-oscuro.webp"><img alt="Al reconectar algo pregunta: «¿Es tu bocina?», con los botones «Sí, a 350 %» y «Dejar normal»." src="docs/img/pregunta-claro.webp" width="270"></picture>
  <picture><source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/viajatech/volumen-bocina/main/docs/img/tope-oscuro.webp"><img alt="Al 600 % avisa: «Este audio ya está al tope»." src="docs/img/tope-claro.webp" width="270"></picture>
</p>

## 🚀 Instalar

### Opción 1: descargarla

1. Baja el `.zip` de la [versión más reciente](https://github.com/viajatech/volumen-bocina/releases/latest) y ábrelo.
2. Mueve **Volumen Bocina** al escritorio o a Aplicaciones y ábrela.
3. La primera vez macOS la va a detener, porque no lleva la firma de pago de Apple. Pica **Listo**, abre
   **Ajustes del Sistema → Privacidad y seguridad**, baja hasta **Seguridad** y pica **Abrir de todos modos**.

### Opción 2: armarla en tu Mac

Tarda unos segundos y así no sale el aviso del paso 3. Solo pide las herramientas de Apple (`xcode-select --install`), no Xcode.

```bash
git clone https://github.com/viajatech/volumen-bocina.git
cd volumen-bocina
./construir.sh ~/Desktop
```

## 🎚️ Usarla

1. Conecta la bocina, abre la app y pica **Dar permiso → Permitir**. macOS lo llama «grabar el audio del sistema»
   porque es la única forma de tomar el sonido para subirlo.
2. Pon algo que suene y súbele con el **+**, girando el cono, con las flechas del teclado o con la rueda del mouse.

Cerrar la ventana no la apaga: sigue en la barra de menús con su propio **−** y **+**. Para apagarla, **Salir**.

> [!IMPORTANT]
> **¿Vas a grabar la pantalla con el audio de la Mac?** Apaga antes el interruptor **Refuerzo**. Si no, la grabación
> capta el sonido original y también el reforzado, y se oye doble.

<a id="como-funciona"></a>

## ⚙️ Cómo funciona

<picture>
  <source media="(max-width: 767px)" srcset="https://raw.githubusercontent.com/viajatech/volumen-bocina/main/docs/img/como-funciona-movil.svg">
  <img alt="Diagrama en cinco pasos: lo que suena en tus apps, se toma y se calla el original, se multiplica de 1 a 6 veces, se acomoda sin pasar del tope y sale más fuerte por el mismo cable. Las demás salidas no pasan por aquí." src="docs/img/como-funciona.svg" width="100%">
</picture>

1. **Lo que suena.** Música, videos, juegos: todo lo que tus apps manden a la salida auxiliar.
2. **Se toma.** macOS le entrega ese sonido a la app (con los *process taps* de Core Audio) y calla el original, para
   que no se oiga dos veces.
3. **Se multiplica.** De ×1 a ×6, lo que marque el cono. En rojo, lo que se pasaría del tope y tronaría.
4. **Se acomoda.** Un limitador ve venir cada golpe 4 milésimas de segundo antes y baja lo justo para que quepa. Lo
   bajito sube completo; lo fuerte se queda en el tope.
5. **Sale más fuerte** por el mismo cable, unas 25 milésimas después. En un video no se nota.

Esas ondas no son un adorno: son la salida real del limitador de la app.

Todo vive mientras la app está abierta. Si la cierras, o si se cae, macOS deshace la conexión solo y el sonido normal
regresa en menos de una décima de segundo.

## 📈 ¿Cuánto le sube?

<picture>
  <source media="(max-width: 767px)" srcset="https://raw.githubusercontent.com/viajatech/volumen-bocina/main/docs/img/ganancia-movil.svg">
  <img alt="Gráfica de decibeles ganados según el nivel. Al 600 %, el audio bajito gana 15.4 dB, casi el triple de fuerte; las canciones y la voz que ya vienen fuertes ganan de 8 a 9 dB, casi el doble." src="docs/img/ganancia.svg" width="100%">
</picture>

Depende de qué tan fuerte venga el audio, porque la salida de la Mac tiene un tope físico. Un video bajito tiene mucho
espacio para subir; una canción que ya viene fuerte, no tanto. La app te avisa cuando llegaste a ese punto.

| Nivel | Cómo suena |
|---|---|
| 100&nbsp;% | Normal: la app no toca el sonido |
| Hasta 200&nbsp;% | Más fuerte y limpio |
| De 200 a 400&nbsp;% | Mucho más fuerte |
| De 400 a 600&nbsp;% | Al límite: puede sonar áspero |

<details>
<summary><b>Las mediciones, en números</b></summary>
<br>

Decibeles ganados (LUFS) al pasar audio real por [`fuente/dsp.c`](fuente/dsp.c). Al oído, +10 dB se sienten más o menos
como el doble de fuerte.

| Audio | Cómo venía (LUFS) | 150&nbsp;% | 200&nbsp;% | 300&nbsp;% | 400&nbsp;% | 600&nbsp;% |
|---|---|---|---|---|---|---|
| Bajito | −26.0 | +3.5 | +6.0 | +9.5 | +12.0 | **+15.4** |
| Voz | −16.0 | +3.5 | +5.5 | +7.4 | +8.4 | **+9.4** |
| Canción 1 | −13.5 | +3.5 | +5.3 | +6.7 | +7.4 | **+8.2** |
| Canción 2 | −14.0 | +3.5 | +6.0 | +7.2 | +7.8 | **+8.5** |

</details>

## 🔒 Tu privacidad

El permiso que pide suena fuerte, así que puedes comprobarlo tú: el código no tiene ninguna función de red y tampoco
guarda audio. El sonido entra, se multiplica, sale por el cable y se olvida. Lo único que recuerda es el nivel que
elegiste.

## 🧭 Lo que no hace

- **No repara la bocina.** Le manda una señal más fuerte; su botón gastado y su volumen interno siguen igual.
- **No funciona con Bluetooth, USB ni HDMI**, a propósito: solo atiende la salida de 3.5 mm.
- **No es para audífonos.** macOS no distingue unos audífonos de una bocina en esa salida. Cuida tus oídos.
- **No está probada en todas las Mac.** Se probó en una MacBook Air M3 con macOS 27.2. Si la usas en otra, cuéntalo en
  [Issues](https://github.com/viajatech/volumen-bocina/issues): ayuda mucho saberlo.

## 🛠️ Para quien programa

```
fuente/dsp.c          ganancia, limitador y recorte suave (C puro, sin dependencias)
fuente/motor.m        process tap + dispositivo agregado privado, vigilante y reposo
fuente/Modelo.swift   estados: sin bocina, falta permiso, por confirmar, lista
fuente/Vista.swift    la ventana (SwiftUI)
fuente/main.swift     la app y la barra de menús (AppKit)
pruebas/              autoprueba.sh corre todo en ~40 s y sin que suene nada
herramientas/         el ícono y las imágenes de este README
```

`./construir.sh` arma la app y `pruebas/autoprueba.sh` la prueba. Las pruebas usan como lazo el dispositivo de audio
virtual que instala Microsoft Teams, así que se mide la mezcla final de verdad sin que ninguna bocina suene.

<details>
<summary><b>Trampas de los <i>process taps</i> que ya medimos por ti</b></summary>
<br>

- **Sin permiso no hay error: llegan ceros.** Si la app ya calló el original, la Mac se queda muda. Por eso hay un
  vigilante: si alguien suena y solo llegan ceros, suelta el original en 1.5 s.
- **Arranca con el original ya callado** (`CATapMutedWhenTapped`) y con `kAudioAggregateDeviceTapAutoStartKey`. Es la
  única secuencia que no pierde nada al empezar. Cambiar el silencio con el tap andando mete dos huecos de ~20 ms.
- **`kAudioSubTapDriftCompensationKey` en 0** si el tap y la salida son el mismo dispositivo: comparten reloj, y en 1
  agrega unos 0.3 dB de rizo.
- **El audio abierto no deja dormir a la Mac.** A los 20 s de silencio, la app lo suelta y se queda en espera.
- **Recompilar pierde el permiso**, porque la firma ad hoc se amarra a la huella exacta del programa. Se arregla con
  `tccutil reset AudioCapture com.jettrendy.volumen-bocina` y volviendo a permitir.
- **Dos copias abiertas se amplifican una a la otra.** La app lo impide; al probar con `pruebas/banco`, ciérrala.
- **Desde la Terminal la app usa el permiso de la Terminal.** Para probar el suyo, ábrela con `open`.

</details>

<a id="licencia"></a>

## 📜 Licencia y créditos

**Úsala, modifícala y hasta véndela: el uso comercial está permitido.** La única condición es dar crédito visible a
quienes la hicieron y a este repositorio. Copia y pega:

```
Basado en Volumen Bocina, de David Ruiz Duarte y Claude (IA de Anthropic)
https://github.com/viajatech/volumen-bocina
```

Con ponerlo en un lugar basta: «Acerca de», la página de descarga, tu README o la descripción de tu video. Usar la app
tal cual no te pide nada. El texto completo está en [LICENSE](LICENSE).

- **David Ruiz Duarte** ([viajatech](https://viajatech.com)): la idea, la bocina de los botones gastados y las pruebas de oído.
- **Claude** (Opus 5.6, la IA de [Anthropic](https://www.anthropic.com)): el código, el diseño y las mediciones.

<sub>Proyecto independiente: ni Apple ni Anthropic lo patrocinan o respaldan.</sub>

---

<h3 align="center">⭐ ¿Te sirvió? Regálale una estrella</h3>
<p align="center">Se agradece muchísimo, y ayuda a que la encuentre más gente con una bocina igual de necia.</p>
