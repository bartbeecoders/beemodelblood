#!/usr/bin/env python3
"""What a film waits for: reads what BEE_TIMES=1 wrote to stderr while BeeModel made one, and says how long each step takes a frame.
    BEE_TIMES=1 build/beemodel fur --do "run render.film path=/tmp/f.mp4 end=40 quality=Final device=GPU replace=true" 2>times; tools/film_times.py times
The first two frames don't count: there the card gets all of the scene."""
import sys,re
from collections import defaultdict
ev=[(int(a),float(b)) for a,b in re.findall(r'@(\d+) ([\d.]+)',open(sys.argv[1],errors='ignore').read())]
fr=[];cur=None
for k,t in ev:
    if k==1:
        if cur: fr.append(cur)
        cur=[]
    if cur is not None: cur.append((k,t))
fr=fr[2:]
names={1:'go to frame',2:'letters, copy, fur, blur',3:'wait for card thread + plan + send',4:'rays+grain on card',9:'wait copy',5:'fetch',6:'take+show',7:'develop+letters',8:'write+loop'}
tot=defaultdict(float)
for a,b in zip(fr,fr[1:]):
    seq=a+[(0,b[0][1])]
    for (k,t),(k2,t2) in zip(seq,seq[1:]): tot[k]+=t2-t
n=max(len(fr)-1,1); S=sum(tot.values())
print('frames',n,'total ms/frame %.1f'%(S/n))
for k in [1,2,3,4,9,5,6,7,8]: print('%-38s %8.1f'%(names[k],tot[k]/n))
