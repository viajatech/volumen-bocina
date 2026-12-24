// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
#import <Foundation/Foundation.h>
#import <CoreAudio/AudioHardwareTapping.h>
#import <CoreAudio/CATapDescription.h>
#include <mach/mach.h>
#include <mach/mach_time.h>
#include <math.h>
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
#include "motor.h"
#include "dsp.h"

// ACTIVO    el original está callado y sale el amplificado. Así se arranca siempre: medido en el lazo
//           virtual, es la única secuencia que no pierde ni una muestra al empezar a sonar algo.
// SUELTO    vigilante: alguien suena pero nos llegan puros ceros (falta el permiso, falla del sistema).
//           Se suelta el original para que la app nunca deje muda a la Mac.
// PIDIENDO  volvió a llegar sonido estando suelto: el ayudante calla el original y pasa a ACTIVO.
enum { ACTIVO, SUELTO, PIDIENDO };

#ifndef SEG_REPOSO
#define SEG_REPOSO 20.0                     // en silencio y sin nadie sonando: soltar el audio (deja dormir a la Mac)
#endif
#define SEG_SIN_PRUEBA 1.5                  // ceros con alguien sonando, si nunca ha llegado sonido
#define SEG_CON_PRUEBA 8.0                  // lo mismo, si ya sabemos que sí llega (casi siempre es una pausa)

struct Motor {
    AudioObjectID disp, tap, agregado;
    AudioDeviceIOProcID proc;
    CATapDescription *desc;
    double fs;
    int canales;
    Dsp dsp;
    semaphore_t aviso;                      // el hilo de audio despierta al ayudante
    pthread_t ayudante;
    bool hay_ayudante;
    pthread_mutex_t cerrojo;                // protege tap/desc entre el ayudante y motor_revisar
    _Atomic bool  salir, probado;           // `probado`: alguna vez llegó sonido, o sea que hay permiso
    _Atomic int   estado;
    _Atomic float ganancia, nivel, pico, reduccion;
    _Atomic uint64_t ciclos, silencio;      // `silencio`: cuadros seguidos en cero
    _Atomic uint64_t ultimo;                // hora del último bloque (mach)
    _Atomic uint32_t tropiezos;
};

// ───────────────────────────── consultas ─────────────────────────────
static OSStatus leer(AudioObjectID o, AudioObjectPropertySelector s, AudioObjectPropertyScope a, UInt32 n, void *v) {
    AudioObjectPropertyAddress d = {s, a, kAudioObjectPropertyElementMain};
    return AudioObjectGetPropertyData(o, &d, 0, NULL, &n, v);
}
static NSData *lista(AudioObjectID o, AudioObjectPropertySelector s, AudioObjectPropertyScope a) {
    AudioObjectPropertyAddress d = {s, a, kAudioObjectPropertyElementMain}; UInt32 n = 0;
    if (AudioObjectGetPropertyDataSize(o, &d, 0, NULL, &n) || !n) return nil;
    NSMutableData *b = [NSMutableData dataWithLength:n];
    if (AudioObjectGetPropertyData(o, &d, 0, NULL, &n, b.mutableBytes)) return nil;
    b.length = n; return b;
}
static AudioObjectID yo(void) {
    pid_t p = getpid(); AudioObjectID o = 0; UInt32 n = sizeof o;
    AudioObjectPropertyAddress d = {kAudioHardwarePropertyTranslatePIDToProcessObject, kAudioObjectPropertyScopeGlobal, 0};
    AudioObjectGetPropertyData(kAudioObjectSystemObject, &d, sizeof p, &p, &n, &o); return o;
}
AudioObjectID motor_dispositivo(CFStringRef uid) {
    AudioObjectID o = 0; UInt32 n = sizeof o;
    AudioObjectPropertyAddress d = {kAudioHardwarePropertyTranslateUIDToDevice, kAudioObjectPropertyScopeGlobal, 0};
    if (AudioObjectGetPropertyData(kAudioObjectSystemObject, &d, sizeof uid, &uid, &n, &o)) return 0;
    return o;
}
bool motor_alguien_suena(AudioObjectID disp) { @autoreleasepool {
    const AudioObjectID mio = yo();
    NSData *ps = lista(kAudioObjectSystemObject, kAudioHardwarePropertyProcessObjectList, kAudioObjectPropertyScopeGlobal);
    const AudioObjectID *p = ps.bytes;
    for (NSUInteger i = 0; i < ps.length / sizeof *p; i++) {
        UInt32 suena = 0;
        if (p[i] == mio || leer(p[i], kAudioProcessPropertyIsRunningOutput, kAudioObjectPropertyScopeGlobal, 4, &suena) || !suena) continue;
        NSData *ds = lista(p[i], kAudioProcessPropertyDevices, kAudioObjectPropertyScopeOutput);
        const AudioObjectID *d = ds.bytes;
        for (NSUInteger k = 0; k < ds.length / sizeof *d; k++) if (d[k] == disp) return true;
    }
    return false;
}}

// ───────────────────────────── hilo de audio ─────────────────────────────
// Aquí no se pide memoria, no hay candados ni Objective-C.
static OSStatus bloque(AudioObjectID a, const AudioTimeStamp *ahora, const AudioBufferList *ent, const AudioTimeStamp *te,
                       AudioBufferList *sal, const AudioTimeStamp *ts, void *ctx) {
    (void)a; (void)te; (void)ts;
    Motor *m = ctx;
    atomic_fetch_add_explicit(&m->ciclos, 1, memory_order_relaxed);
    atomic_store_explicit(&m->ultimo, ahora->mHostTime, memory_order_relaxed);
    for (UInt32 b = 0; b < sal->mNumberBuffers; b++)
        if (sal->mBuffers[b].mData) memset(sal->mBuffers[b].mData, 0, sal->mBuffers[b].mDataByteSize);
    if (!ent || !ent->mNumberBuffers || !sal->mNumberBuffers) return 0;

    // El tap es siempre el último flujo de entrada del agregado (los del dispositivo van antes).
    const AudioBuffer *in = &ent->mBuffers[ent->mNumberBuffers - 1];
    AudioBuffer *out = &sal->mBuffers[0];
    const int ci = (int)in->mNumberChannels, co = (int)out->mNumberChannels;
    if (!in->mData || !out->mData || ci < 1 || co < 1) return 0;
    const int fi = (int)(in->mDataByteSize / sizeof(float)) / ci, fo = (int)(out->mDataByteSize / sizeof(float)) / co;
    const int n = fi < fo ? fi : fo;

    const float *x = in->mData;
    bool hay = false;
#ifndef PRUEBA_CIEGO
    for (int k = 0; k < n * ci; k++) if (x[k] != 0) { hay = true; break; }
#endif
    if (hay) { atomic_store_explicit(&m->silencio, 0, memory_order_relaxed); atomic_store_explicit(&m->probado, true, memory_order_relaxed); }
    else     atomic_fetch_add_explicit(&m->silencio, (uint64_t)n, memory_order_relaxed);

    int e = atomic_load_explicit(&m->estado, memory_order_acquire);
    if (e == SUELTO && hay) {
        atomic_store_explicit(&m->estado, PIDIENDO, memory_order_release);
        semaphore_signal(m->aviso);
        return 0;
    }
    if (e != ACTIVO) return 0;

    DspMedida r = dsp_procesar(&m->dsp, x, ci, out->mData, co, n, atomic_load_explicit(&m->ganancia, memory_order_relaxed));
    float niv = atomic_load_explicit(&m->nivel, memory_order_relaxed), k = r.energia_sal > niv ? 0.5f : 0.12f;
    atomic_store_explicit(&m->nivel, niv + (r.energia_sal - niv) * k, memory_order_relaxed);
    if (r.pico_sal > atomic_load_explicit(&m->pico, memory_order_relaxed)) atomic_store_explicit(&m->pico, r.pico_sal, memory_order_relaxed);
    float rd = atomic_load_explicit(&m->reduccion, memory_order_relaxed);
    atomic_store_explicit(&m->reduccion, rd + (r.reduccion - rd) * 0.1f, memory_order_relaxed);
    return 0;
}

// ───────────────────────────── callar / soltar el original ─────────────────────────────
static OSStatus silenciar(Motor *m, bool callar) {
    CATapMuteBehavior q = callar ? CATapMutedWhenTapped : CATapUnmuted;
    if (m->desc.muteBehavior == q) return 0;
    m->desc.muteBehavior = q;
    AudioObjectPropertyAddress d = {kAudioTapPropertyDescription, kAudioObjectPropertyScopeGlobal, kAudioObjectPropertyElementMain};
    CATapDescription *t = m->desc;
    OSStatus e = AudioObjectSetPropertyData(m->tap, &d, 0, NULL, sizeof t, (void *)&t);
    if (e) m->desc.muteBehavior = callar ? CATapUnmuted : CATapMutedWhenTapped;
    return e;
}
static void *ayudante(void *ctx) {
    Motor *m = ctx;
    pthread_setname_np("volumen-bocina.ayudante");
    pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0);
    for (;;) {
        semaphore_wait(m->aviso);
        if (atomic_load(&m->salir)) return NULL;
        @autoreleasepool {
            pthread_mutex_lock(&m->cerrojo);
            if (atomic_load(&m->estado) == PIDIENDO) {
                dsp_iniciar(&m->dsp, m->fs, m->canales, 1);      // entra desde el volumen normal, sin brinco
                bool bien = silenciar(m, true) == 0;
                atomic_store_explicit(&m->estado, bien ? ACTIVO : SUELTO, memory_order_release);
                if (!bien) usleep(200000);
            }
            pthread_mutex_unlock(&m->cerrojo);
        }
    }
}
static OSStatus sobrecarga(AudioObjectID o, UInt32 n, const AudioObjectPropertyAddress *d, void *ctx) {
    (void)o; (void)n; (void)d; atomic_fetch_add(&((Motor *)ctx)->tropiezos, 1); return 0;
}
static const AudioObjectPropertyAddress SOBRE = {kAudioDeviceProcessorOverload, kAudioObjectPropertyScopeGlobal, kAudioObjectPropertyElementMain};

// ───────────────────────────── vida del motor ─────────────────────────────
static OSStatus crear_agregado(CFStringRef uid, CATapDescription *tap, bool esperar, AudioObjectID *salida) {
    NSDictionary *g = @{
        @kAudioAggregateDeviceNameKey: @"Volumen Bocina",
        @kAudioAggregateDeviceUIDKey: [@"com.jettrendy.volumen-bocina." stringByAppendingString:NSUUID.UUID.UUIDString],
        @kAudioAggregateDeviceMainSubDeviceKey: (__bridge NSString *)uid,
        @kAudioAggregateDeviceIsPrivateKey: @1,                 // solo existe para este proceso
        @kAudioAggregateDeviceIsStackedKey: @0,
        @kAudioAggregateDeviceTapAutoStartKey: @(esperar),      // espera, sin gastar, a que algo suene
        @kAudioAggregateDeviceSubDeviceListKey: @[@{@kAudioSubDeviceUIDKey: (__bridge NSString *)uid}],
        @kAudioAggregateDeviceTapListKey: @[@{@kAudioSubTapUIDKey: tap.UUID.UUIDString,
                                              @kAudioSubTapDriftCompensationKey: @0}],   // mismo reloj: copia exacta
    };
    return AudioHardwareCreateAggregateDevice((__bridge CFDictionaryRef)g, salida);
}
Motor *motor_crear(CFStringRef uid, float ganancia, OSStatus *error) { @autoreleasepool {
    OSStatus e = 0; Motor *m = calloc(1, sizeof *m);
    semaphore_create(mach_task_self(), &m->aviso, SYNC_POLICY_FIFO, 0); pthread_mutex_init(&m->cerrojo, NULL);
    atomic_store(&m->ganancia, ganancia); atomic_store(&m->reduccion, 1);

    m->disp = motor_dispositivo(uid);
    const AudioObjectID mio = yo();
    if (!m->disp || !mio) { e = kAudioHardwareBadDeviceError; goto mal; }   // sin excluirnos habría eco: mejor no arrancar

    m->desc = [[CATapDescription alloc] initExcludingProcesses:@[@(mio)] andDeviceUID:(__bridge NSString *)uid withStream:0];
    m->desc.name = @"Volumen Bocina"; m->desc.privateTap = YES; m->desc.muteBehavior = CATapMutedWhenTapped;
    if ((e = AudioHardwareCreateProcessTap(m->desc, &m->tap))) goto mal;

    AudioStreamBasicDescription f = {0};
    if ((e = leer(m->tap, kAudioTapPropertyFormat, kAudioObjectPropertyScopeGlobal, sizeof f, &f))) goto mal;
    if (f.mFormatID != kAudioFormatLinearPCM || !(f.mFormatFlags & kAudioFormatFlagIsFloat) || f.mBitsPerChannel != 32) { e = kAudioDeviceUnsupportedFormatError; goto mal; }
    m->fs = f.mSampleRate; m->canales = (int)f.mChannelsPerFrame;

    if ((e = crear_agregado(uid, m->desc, true, &m->agregado))) goto mal;
    // Si ya hay algo sonando, entra desde el volumen normal y sube suave; si no, listo al nivel pedido.
    dsp_iniciar(&m->dsp, m->fs, m->canales, motor_alguien_suena(m->disp) ? 1 : ganancia);
    if ((e = AudioDeviceCreateIOProcID(m->agregado, bloque, m, &m->proc))) goto mal;
    AudioObjectAddPropertyListener(m->agregado, &SOBRE, sobrecarga, m);
    if (pthread_create(&m->ayudante, NULL, ayudante, m)) { e = kAudioHardwareUnspecifiedError; goto mal; }
    m->hay_ayudante = true;
    if ((e = AudioDeviceStart(m->agregado, m->proc))) goto mal;
    if (error) *error = 0;
    return m;
mal:
    if (error) *error = e;
    motor_destruir(m);
    return NULL;
}}

void motor_destruir(Motor *m) { @autoreleasepool {
    if (!m) return;
    if (m->agregado) {
        AudioObjectRemovePropertyListener(m->agregado, &SOBRE, sobrecarga, m);
        if (m->proc) { AudioDeviceStop(m->agregado, m->proc); AudioDeviceDestroyIOProcID(m->agregado, m->proc); }
        AudioHardwareDestroyAggregateDevice(m->agregado);
    }
    if (m->hay_ayudante) { atomic_store(&m->salir, true); semaphore_signal(m->aviso); pthread_join(m->ayudante, NULL); }
    if (m->tap) AudioHardwareDestroyProcessTap(m->tap);
    pthread_mutex_destroy(&m->cerrojo);
    semaphore_destroy(mach_task_self(), m->aviso);
    m->desc = nil;                                              // que ARC lo suelte antes del free
    free(m);
}}

static OSStatus callado(AudioObjectID a, const AudioTimeStamp *t, const AudioBufferList *e, const AudioTimeStamp *te, AudioBufferList *s, const AudioTimeStamp *ts, void *c) {
    for (UInt32 b = 0; b < s->mNumberBuffers; b++) if (s->mBuffers[b].mData) memset(s->mBuffers[b].mData, 0, s->mBuffers[b].mDataByteSize);
    return 0;
}
void motor_provocar_permiso(CFStringRef uid) { @autoreleasepool {
    CATapDescription *t = [[CATapDescription alloc] initExcludingProcesses:@[@(yo())] andDeviceUID:(__bridge NSString *)uid withStream:0];
    t.name = @"Volumen Bocina"; t.privateTap = YES;             // sin callar el original
    AudioObjectID tap = 0, ag = 0; AudioDeviceIOProcID p = NULL;
    if (AudioHardwareCreateProcessTap(t, &tap)) return;
    if (!crear_agregado(uid, t, false, &ag)) {
        if (!AudioDeviceCreateIOProcID(ag, callado, NULL, &p) && !AudioDeviceStart(ag, p)) { usleep(700000); AudioDeviceStop(ag, p); }
        if (p) AudioDeviceDestroyIOProcID(ag, p);
        AudioHardwareDestroyAggregateDevice(ag);
    }
    AudioHardwareDestroyProcessTap(tap);
}}

void motor_ganancia(Motor *m, float g) { atomic_store(&m->ganancia, g < 1 ? 1 : g > 8 ? 8 : g); }

static bool corriendo(Motor *m) {
    UInt32 r = 0; leer(m->agregado, kAudioDevicePropertyDeviceIsRunning, kAudioObjectPropertyScopeGlobal, 4, &r); return r != 0;
}
MotorLectura motor_leer(Motor *m) {
    static double s_por_tic; if (!s_por_tic) { mach_timebase_info_data_t b; mach_timebase_info(&b); s_por_tic = 1e-9 * b.numer / b.denom; }
    const uint64_t u = atomic_load(&m->ultimo), h = mach_absolute_time();
    const bool vivo = u && (h < u || (double)(h - u) * s_por_tic < 0.3);
    MotorLectura l = { .corriendo = vivo, .amplificando = vivo && atomic_load(&m->estado) == ACTIVO && (double)atomic_load(&m->silencio) < 0.5 * m->fs,
        .sin_senal = vivo && atomic_load(&m->estado) == SUELTO && !atomic_load(&m->probado), .nivel = vivo ? sqrtf(atomic_load(&m->nivel)) : 0,
        .pico = atomic_exchange(&m->pico, 0), .reduccion = atomic_load(&m->reduccion), .fs = m->fs, .ciclos = atomic_load(&m->ciclos), .tropiezos = atomic_load(&m->tropiezos) };
    return l;
}
void motor_revisar(Motor *m) {
    const double seg = (double)atomic_load(&m->silencio) / m->fs;
    if (seg < SEG_SIN_PRUEBA) return;
    const bool otro = motor_alguien_suena(m->disp);
    if (otro && atomic_load(&m->estado) == ACTIVO && seg > (atomic_load(&m->probado) ? SEG_CON_PRUEBA : SEG_SIN_PRUEBA)) {
        pthread_mutex_lock(&m->cerrojo);
        if (silenciar(m, false) == 0) atomic_store(&m->estado, SUELTO);
        pthread_mutex_unlock(&m->cerrojo);
    } else if (!otro && seg > SEG_REPOSO && corriendo(m)) {
        AudioDeviceStop(m->agregado, m->proc);
        pthread_mutex_lock(&m->cerrojo);
        if (atomic_load(&m->estado) != ACTIVO && silenciar(m, true) == 0) atomic_store(&m->estado, ACTIVO);
        pthread_mutex_unlock(&m->cerrojo);
        atomic_store(&m->silencio, 0); atomic_store(&m->ultimo, 0); atomic_store(&m->nivel, 0);
        AudioDeviceStart(m->agregado, m->proc);             // queda en espera; no bloquea el reposo
    }
}
