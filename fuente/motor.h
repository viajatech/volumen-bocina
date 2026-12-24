// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
// motor.h — toma el sonido que va a UN dispositivo de salida, lo amplifica y lo devuelve al mismo.
//
// Usa los «process taps» de Core Audio (macOS 14.2+): nada se instala, no hay drivers y no se cambia
// ningún ajuste del sistema. Todo vive dentro del proceso: si la app se cierra o se cae, macOS suelta
// el sonido original en ese instante.
#ifndef MOTOR_H
#define MOTOR_H
#include <CoreAudio/CoreAudio.h>
#include <CoreFoundation/CoreFoundation.h>
#include <stdbool.h>
#include <stdint.h>

typedef struct Motor Motor;

typedef struct {
    bool     corriendo;     // Core Audio está pidiendo audio
    bool     amplificando;  // llega sonido y sale amplificado (el original está callado)
    bool     sin_senal;     // alguien suena pero nunca nos ha llegado nada: casi seguro falta el permiso
    float    nivel;         // energía de salida, 0…1
    float    pico;          // pico de salida desde la lectura anterior, 0…1
    float    reduccion;     // cuánto frena el limitador: 1 = nada, 0.5 = la mitad
    double   fs;
    uint64_t ciclos;        // bloques atendidos
    uint32_t tropiezos;     // sobrecargas que avisó Core Audio
} MotorLectura;

// Crea el tap y queda en espera: arranca solo cuando alguna app suene en `uid`. NULL si falla (ver *error).
Motor *_Nullable motor_crear(CFStringRef _Nonnull uid, float ganancia, OSStatus *_Nullable error);
void motor_destruir(Motor *_Nullable m);
void motor_ganancia(Motor *_Nonnull m, float ganancia);
MotorLectura motor_leer(Motor *_Nonnull m);

// Llamar ~1 vez por segundo: si lleva rato en silencio y nadie más suena, suelta el audio para que
// la Mac pueda dormirse, y vuelve a quedar en espera.
void motor_revisar(Motor *_Nonnull m);

// Abre el audio un instante, sin callar nada, para que macOS muestre su aviso de permiso. Tarda ~1 s.
void motor_provocar_permiso(CFStringRef _Nonnull uid);

// Ayudas de consulta (no cambian nada).
AudioObjectID motor_dispositivo(CFStringRef _Nonnull uid);                 // 0 si no está conectado
bool motor_alguien_suena(AudioObjectID dispositivo);                       // otro proceso, no nosotros
#endif
