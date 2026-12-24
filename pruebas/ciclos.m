// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
// ciclos — crea y suelta el motor N veces y revisa que no quede nada. uso: ciclos UID N
#import <Foundation/Foundation.h>
#include <mach/mach.h>
#include "../fuente/motor.h"
static double mb(void) { task_vm_info_data_t i; mach_msg_type_number_t n = TASK_VM_INFO_COUNT; task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&i, &n); return i.phys_footprint / 1048576.0; }
static int cuenta(AudioObjectPropertySelector s) { UInt32 n = 0; AudioObjectPropertyAddress a = {s, kAudioObjectPropertyScopeGlobal, 0}; AudioObjectGetPropertyDataSize(1, &a, 0, NULL, &n); return n / 4; }
static int puertos(void) { mach_port_name_array_t a; mach_port_type_array_t t; mach_msg_type_number_t na, nt; if (mach_port_names(mach_task_self(), &a, &na, &t, &nt)) return -1; vm_deallocate(mach_task_self(), (vm_address_t)a, na * sizeof *a); vm_deallocate(mach_task_self(), (vm_address_t)t, nt * sizeof *t); return na; }
int main(int c, char **v) { @autoreleasepool { int N = atoi(v[2]), mal = 0; CFStringRef u = (__bridge CFStringRef)@(v[1]); int d0 = cuenta(kAudioHardwarePropertyDevices), t0 = cuenta(kAudioHardwarePropertyTapList); double m0 = 0; int p0 = 0; NSDate *f = NSDate.date;
    for (int k = 0; k < N; k++) { @autoreleasepool { OSStatus e; Motor *m = motor_crear(u, 2, &e); if (!m) { mal++; continue; } usleep(40000); motor_revisar(m); motor_leer(m); motor_destruir(m); } if (k == 9) { m0 = mb(); p0 = puertos(); } }
    usleep(300000); printf("%d ciclos en %.1f s, fallidos %d\n", N, -f.timeIntervalSinceNow, mal);
    printf("memoria: %.1f MB tras 10 ciclos, %.1f MB al final · puertos: %d y %d\n", m0, mb(), p0, puertos());
    printf("dispositivos %d→%d, taps %d→%d\n", d0, cuenta(kAudioHardwarePropertyDevices), t0, cuenta(kAudioHardwarePropertyTapList)); } }
