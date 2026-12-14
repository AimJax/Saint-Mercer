"""Report the largest sampled step and the movement during full-weight jog plants."""
import csv, math
from pathlib import Path

here=Path(__file__).resolve().parent
for name in ['edgeFinal','armsFinal','posture','delivery']:
    with (here/(name+'.csv')).open() as f:
        rows=list(csv.DictReader(f))
    print(name,len(rows),'frames')
    for label,cols in [('knee',('kneeX',)),('pelvis',('pelvisY','ry')),('focus',('focusY','ry'))]:
        def delta(a,b):
            change=[float(a[k])-float(b[k]) for k in cols]
            return abs(change[0]-sum(change[1:]))
        print(label,max((round(delta(a,b),4),b['time']) for a,b in zip(rows,rows[1:])))
    if name!='delivery': continue
    for foot,mid in [('right',0),('left',.5)]:
        points=[]
        for r in rows:
            phase,jog,low,lean=map(float,r['phase_jog_crouch_lean'].split('|'))
            if abs((phase-mid+.5)%1-.5)*.72<.058 and jog==1 and low==0 and 13.9<float(r['speed'])<14.1:
                points.append(tuple(float(r[foot+k]) for k in 'XZ'))
            elif points:
                if len(points)>=5:
                    print(foot,len(points),'samples, max departure from first',round(max(math.dist(points[0],p) for p in points),4))
                points=[]
