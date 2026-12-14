"""Read exported PostSimulation CSV. No visual verdicts from contact proxies."""
from pathlib import Path
import csv, math, sys

def percentile(a,p):
    return round(sorted(a)[int((len(a)-1)*p)],4) if a else None

def analyze(path):
    rows=list(csv.DictReader(path.open()))
    assert len(rows)>40
    # Match events by commanded speed, independent of lead-in or key injection delays.
    events=[r for i,r in enumerate(rows) if i and r['target']!=rows[i-1]['target']]
    assert [int(r['target']) for r in events]==[14,0,7,14,22,6,22,14,7,0]
    onset=[float(r['time']) for r in events]
    onset.append(next(float(r['time']) for r in rows if r['lean']!='0'))
    def window(label,start,end):
        change=[]; knees=[]; torso=[]; travel=[]; feet=[]; widths=[]
        for prev,cur in zip(rows,rows[1:]):
            time=float(cur['time'])
            if not start<=time<end: continue
            delta=lambda k:float(cur[k])-float(prev[k])
            widths.append(delta('time'))
            change.append(abs(delta('pelvisY')-delta('ry')))
            knees.append(abs(delta('kneeX')))
            torso.append(abs(delta('waistZ')))
            for foot in ['right','left']:
                if max(float(r[foot+'Y']) for r in (prev,cur))<96.39+.075:
                    feet.append(math.hypot(delta(foot+'X'),delta(foot+'Z')))
            travel.append(delta('rz'))
        return [path.stem,label,len(change),len(feet),percentile(widths,.5),percentile(feet,.5),percentile(feet,.95),percentile(change,1),percentile(knees,1),percentile(torso,1)]
    for name,event,a,b in [('jog start',0,0,.4),('jog',0,.4,1.18),('jog stop',1,0,.4),
                           ('walk',2,.22,.93),('walk to jog',3,0,.55),('jog to sprint',4,0,.5),
                           ('sprint to crouch',5,-.04,.6),('crouch',5,.63,1.18),('crouch to sprint',6,-.04,.62),
                           ('downshift',7,0,1.2),('release',9,0,.5),('lean switches',10,0,1.28)]:
        yield window(name,onset[event]+a,onset[event]+b)

if __name__=='__main__':
    d=Path(__file__).resolve().parent
    w=csv.writer(sys.stdout,lineterminator='\n')
    w.writerow('run,window,frames,nearFloorPairs,dtMedian,footMedian,footP95,pelvisMax,kneeMax,waistRollMax'.split(','))
    for n in (sys.argv[1:] or ['old','pass2','final','retest','delivery']):
        w.writerows(analyze(d/(n+'.csv')))
