// SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
// Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
// Generador de prueba: seno a nivel fijo hacia un dispositivo (por UID). uso: tono UID Hz dBFS segundos
#import <Foundation/Foundation.h>
#import <CoreAudio/CoreAudio.h>
#include <math.h>
typedef struct { double fase, paso; float amp; } T;
static OSStatus io(AudioObjectID d,const AudioTimeStamp*n,const AudioBufferList*i,const AudioTimeStamp*it,AudioBufferList*o,const AudioTimeStamp*ot,void*c){ T*t=c; for(UInt32 b=0;b<o->mNumberBuffers;b++){ float*x=o->mBuffers[b].mData; UInt32 ch=o->mBuffers[b].mNumberChannels, fr=o->mBuffers[b].mDataByteSize/4/ch; double f=t->fase; for(UInt32 k=0;k<fr;k++){ float v=t->amp*sin(f); f+=t->paso; if(f>2*M_PI) f-=2*M_PI; for(UInt32 q=0;q<ch;q++) x[k*ch+q]=v; } if(b==o->mNumberBuffers-1) t->fase=f; } return 0; }
int main(int c,char**v){ @autoreleasepool{ if(c<5) return 2; CFStringRef u=(__bridge CFStringRef)@(v[1]); AudioObjectID d=0; UInt32 n=4; AudioObjectPropertyAddress a={kAudioHardwarePropertyTranslateUIDToDevice,kAudioObjectPropertyScopeGlobal,0}; AudioObjectGetPropertyData(1,&a,sizeof u,&u,&n,&d); if(!d){puts("sin dispositivo");return 1;}
 Float64 sr=48000; n=8; AudioObjectPropertyAddress s={kAudioDevicePropertyNominalSampleRate,kAudioObjectPropertyScopeGlobal,0}; AudioObjectGetPropertyData(d,&s,0,NULL,&n,&sr); static T t; t.paso=2*M_PI*atof(v[2])/sr; t.amp=powf(10,atof(v[3])/20); AudioDeviceIOProcID p; AudioDeviceCreateIOProcID(d,io,&t,&p); OSStatus e=AudioDeviceStart(d,p); if(e){printf("start %d\n",(int)e);return 1;} [NSThread sleepForTimeInterval:atof(v[4])]; AudioDeviceStop(d,p); AudioDeviceDestroyIOProcID(d,p); }}
