// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
// espia — mide lo que SALE de un proceso (por pid), sin silenciarlo. uso: espia pid segundos
#import <Foundation/Foundation.h>
#import <CoreAudio/CoreAudio.h>
#import <CoreAudio/AudioHardwareTapping.h>
#import <CoreAudio/CATapDescription.h>
#include <math.h>
static float P; static double E; static long N, Z;
static OSStatus io(AudioObjectID d, const AudioTimeStamp *n, const AudioBufferList *i, const AudioTimeStamp *it, AudioBufferList *o, const AudioTimeStamp *ot, void *c) {
    if (!i || !i->mNumberBuffers) return 0; const AudioBuffer *b = &i->mBuffers[i->mNumberBuffers - 1]; const float *x = b->mData; if (!x) return 0;
    for (UInt32 k = 0; k < b->mDataByteSize / 4; k++) { float v = fabsf(x[k]); if (v > P) P = v; E += v * v; N++; Z += v > 0; } return 0; }
int main(int c, char **v) { @autoreleasepool { pid_t p = atoi(v[1]); AudioObjectID o = 0; UInt32 n = 4; AudioObjectPropertyAddress q = {kAudioHardwarePropertyTranslatePIDToProcessObject, kAudioObjectPropertyScopeGlobal, 0}; AudioObjectGetPropertyData(1, &q, 4, &p, &n, &o); if (!o) { puts("ese proceso no usa audio"); return 1; }
    CATapDescription *t = [[CATapDescription alloc] initStereoMixdownOfProcesses:@[@(o)]]; t.privateTap = YES; AudioObjectID tap = 0, ag = 0; AudioHardwareCreateProcessTap(t, &tap);
    NSDictionary *g = @{@kAudioAggregateDeviceNameKey: @"espia", @kAudioAggregateDeviceUIDKey: [@"espia-" stringByAppendingString:NSUUID.UUID.UUIDString], @kAudioAggregateDeviceIsPrivateKey: @1, @kAudioAggregateDeviceTapListKey: @[@{@kAudioSubTapUIDKey: t.UUID.UUIDString}]};
    OSStatus e = AudioHardwareCreateAggregateDevice((__bridge CFDictionaryRef)g, &ag); AudioDeviceIOProcID io_; AudioDeviceCreateIOProcID(ag, io, NULL, &io_); e = AudioDeviceStart(ag, io_); [NSThread sleepForTimeInterval:atof(v[2])]; AudioDeviceStop(ag, io_); AudioDeviceDestroyIOProcID(ag, io_); AudioHardwareDestroyAggregateDevice(ag); AudioHardwareDestroyProcessTap(tap);
    printf("espia (%d): pico %.2f dBFS, rms %.2f dBFS, con sonido el %.0f%%\n", (int)e, 20 * log10f(P + 1e-12f), 10 * log10(E / (N + 1) + 1e-24), N ? 100. * Z / N : 0); } }
