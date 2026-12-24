// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
// duplex — toca un tono y graba el lazo del MISMO dispositivo desde el primer bloque (como dar play).
// uso: duplex UID Hz dBFS segundos_tono segundos_total salida.f32
#import <Foundation/Foundation.h>
#import <CoreAudio/CoreAudio.h>
#include <math.h>
static double F, P; static float A; static long NT, k0, N, M; static float *B;
static OSStatus io(AudioObjectID d, const AudioTimeStamp *n, const AudioBufferList *i, const AudioTimeStamp *it, AudioBufferList *o, const AudioTimeStamp *ot, void *c) {
    int fr = 0;
    if (o && o->mNumberBuffers) { float *x = o->mBuffers[0].mData; int ch = o->mBuffers[0].mNumberChannels; fr = o->mBuffers[0].mDataByteSize / 4 / ch;
        for (int k = 0; k < fr; k++) { float v = k0 + k < NT ? A * sin(F) : 0; F += P; if (F > 2 * M_PI) F -= 2 * M_PI; for (int q = 0; q < ch; q++) x[k * ch + q] = v; } k0 += fr; }
    if (i && i->mNumberBuffers && i->mBuffers[0].mData) { const float *x = i->mBuffers[0].mData; int ch = i->mBuffers[0].mNumberChannels, f = i->mBuffers[0].mDataByteSize / 4 / ch; for (int k = 0; k < f && N < M; k++) B[N++] = x[k * ch]; }
    return 0; }
int main(int c, char **v) { @autoreleasepool { CFStringRef u = (__bridge CFStringRef)@(v[1]); AudioObjectID d = 0; UInt32 n = 4; AudioObjectPropertyAddress a = {kAudioHardwarePropertyTranslateUIDToDevice, kAudioObjectPropertyScopeGlobal, 0}; AudioObjectGetPropertyData(1, &a, sizeof u, &u, &n, &d);
    P = 2 * M_PI * atof(v[2]) / 48000; A = powf(10, atof(v[3]) / 20); NT = atof(v[4]) * 48000; double tot = atof(v[5]); M = tot * 48000 + 48000; B = calloc(M, 4);
    AudioDeviceIOProcID p; AudioDeviceCreateIOProcID(d, io, NULL, &p); OSStatus e = AudioDeviceStart(d, p); if (e) { printf("start %d\n", (int)e); return 1; } [NSThread sleepForTimeInterval:tot]; AudioDeviceStop(d, p); AudioDeviceDestroyIOProcID(d, p); FILE *f = fopen(v[6], "wb"); fwrite(B, 4, N, f); fclose(f); } }
