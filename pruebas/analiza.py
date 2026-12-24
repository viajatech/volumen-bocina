# SPDX-License-Identifier: LicenseRef-Volumen-Bocina-1.0
# Volumen Bocina — David Ruiz Duarte y Claude (IA de Anthropic) · https://github.com/viajatech/volumen-bocina
"""Analiza una grabación del lazo: nivel por tramos, huecos y brincos. uso: analiza.py archivo.f32 Hz"""
import sys, numpy as np
x=np.fromfile(sys.argv[1],"<f4"); f=float(sys.argv[2]); fs=48000
nz=np.flatnonzero(np.abs(x)>0)
if not len(nz): print("  puro silencio"); sys.exit()
i0=nz[0]; print(f"  suena de {i0/fs*1000:.0f} a {nz[-1]/fs*1000:.0f} ms")
P=int(fs/f); n=(len(x)-i0)//P; e=np.sqrt((x[i0:i0+n*P].reshape(n,P)**2).mean(1))*np.sqrt(2); d=20*np.log10(e+1e-9)
ant=None; ini=0
def tramo(a,b,v): print(f"    +{a*P/fs*1000:7.1f} a +{b*P/fs*1000:7.1f} ms: {v:7.2f} dBFS pico")
q=np.round(d*2)/2; k=0
seg=[]
for j in range(1,n+1):
    if j==n or abs(d[j]-d[j-1])>.35: seg.append((k,j,float(np.median(d[k:j])))); k=j
largos=[s for s in seg if (s[1]-s[0])*P/fs>.04]; cortos=len(seg)-len(largos)
for s in (seg if len(seg)<14 else largos[:14]): tramo(*s)
if len(seg)>=14: print(f"    (y {cortos} tramos cortos de transición)")
z=np.abs(x[i0:nz[-1]]); m=z<1e-7; g=np.flatnonzero(np.diff(np.r_[0,m.astype(int),0])); g=g.reshape(-1,2); g=[(a,b) for a,b in g if b-a>24]; print("  huecos de silencio:", ", ".join(f"{(b-a)/fs*1000:.1f} ms en +{a/fs*1000:.0f}" for a,b in g[:6]) or "ninguno")
