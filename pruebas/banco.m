// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
// banco — corre el motor de la app sobre un dispositivo y reporta. uso: banco UID ganancia segundos [si-libre]
// con «si-libre» no arranca si alguien ya está oyendo algo en ese dispositivo
#import <Foundation/Foundation.h>
#include <mach/mach_time.h>
#include "../fuente/motor.h"
int main(int c, char **v) { @autoreleasepool {
    if (c < 4) return 2;
    setvbuf(stdout, NULL, _IOLBF, 0);
    if (c > 4 && motor_alguien_suena(motor_dispositivo((__bridge CFStringRef)@(v[1])))) { puts("ocupada"); return 3; }
    mach_timebase_info_data_t b; mach_timebase_info(&b); double k = 1e-6 * b.numer / b.denom; OSStatus e;
    uint64_t t0 = mach_absolute_time(); Motor *m = motor_crear((__bridge CFStringRef)@(v[1]), atof(v[2]), &e);
    if (!m) { printf("motor: error %d\n", (int)e); return 1; }
    printf("motor listo en %.0f ms (hora %.1f)\n", (mach_absolute_time() - t0) * k, mach_absolute_time() * k);
    bool a = false; double fin = atof(v[3]); NSDate *d = NSDate.date; double rev = 0;
    while (-d.timeIntervalSinceNow < fin) { @autoreleasepool {
        [NSThread sleepForTimeInterval:0.02]; MotorLectura l = motor_leer(m);
        if (l.amplificando != a) { a = l.amplificando; printf("  [%.1f] %s\n", mach_absolute_time() * k, a ? "amplificando" : "en espera"); }
        if (-d.timeIntervalSinceNow - rev > 1) { rev += 1; motor_revisar(m); }
    }}
    MotorLectura l = motor_leer(m); printf("ciclos=%llu tropiezos=%u nivel=%.3f reduccion=%.2f fs=%.0f\n", l.ciclos, l.tropiezos, l.nivel, l.reduccion, l.fs);
    motor_destruir(m); return 0;
}}
