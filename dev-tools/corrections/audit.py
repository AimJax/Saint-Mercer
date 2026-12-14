"""Read Studio PostSimulation logs. Local rotation steps are geodesic degrees."""
import csv,sys,statistics,math
from pathlib import Path
root=Path(__file__).resolve().parent

def report(name):
    with (root/(name+'.csv')).open() as f:
        rows=list(csv.DictReader(f))
    keys=list(rows[0])[27:43]
    assert len(keys)==16 and all(len(r)==44 and None not in r for r in rows)
    print(name,len(rows),'median Hz',round(1/statistics.median(float(b['time'])-float(a['time']) for a,b in zip(rows,rows[1:]))))
    def summary(label,group):
        if not group:return
        print(label, 'frames',len(group), 'max step',*(k+'='+str(max(float(r[k]) for r in group)) for k in keys))
    summary('all',rows)
    if name in ('before','trial','after','final','build402'):
        onset=next(float(r['time']) for r in rows if r['state']=='Jumping')
        summary('stationary jump',[r for r in rows if 0<=float(r['time'])-onset<1.2])
    prone=[r for r in rows if r['prone']=='1']
    summary('prone',prone)
    speed=[float(r['speed']) for r in prone if float(r['speed'])>.2]
    if speed:print('prone moving median',statistics.median(speed),'peak including entry',max(speed))
    for role in sorted({r['role'] for r in rows if r['role'].startswith('Crawl')}):
        a=[(p,q) for p,q in zip(rows,rows[1:]) if p['role']==q['role']==role and min(float(p['speed']),float(q['speed']))>.2]
        for limb in ['lh','rh','elbow','shin']:
            delta=lambda p,q:math.hypot(*(float(p[limb+k])-float(q[limb+k]) for k in 'XZ'))
            samples=[delta(p,q) for p,q in a if max(float(p[limb+'Y']),float(q[limb+'Y']))<96.98]
            if samples: print(role,limb,len(samples),'low sample median world step',round(statistics.median(samples),4))
if __name__=='__main__':
    for name in sys.argv[1:] or ['before','build402','stress','repeat','fixed','ads','ledge','high']: report(name)
