"""Original R15 corrections. Units are seconds, studs and intrinsic XYZ degrees."""
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation
from scipy.interpolate import CubicHermiteSpline, PchipInterpolator
from scipy.optimize import least_squares
import struct, hashlib, zstandard, base64

HERE=Path(__file__).resolve().parent
speed,period=2.5,1.12
V=np.array
def R(x=0,y=0,z=0):
    return Rotation.from_euler("XYZ",[x,y,z],degrees=True).as_matrix()

# Measured R15 attachments in parent order. The hip pivot is 2 studs above grade.
parents=[-1,0,1,1,3,4,1,6,7,0,9,10,0,12,13]
offsets=[[0,0,0],[0,.2,0],[0,.8,0]]
centres=[[0,.2,0],[0,.8,0],[0,.521,-.062]]
sizes=[[1,.2,.5],[1,.8,.5],[.6,.601,.6]]
for side in [-1,1]:
    offsets.extend([[side,.563,0],[0,-.334,0],[0,-.501,0]])
    centres.extend([[side*.5,-.394,0],[0,-.259,0],[0,-.125,0]])
    sizes.extend([[.5,.584,.5],[.5,.526,.5],[.5,.15,.5]])
for side in [-1,1]:
    offsets.extend([[side*.5,-.2,0],[0,-.401,0],[0,-.547,0]])
    centres.extend([[0,-.421,0],[0,-.379,0],[0,.102,0]])
    sizes.extend([[.5,.608,.5],[.5,.597,.5],[.5,.15,.5]])
def fk(mats):
    pos=[]; axes=[]; bottom=[]
    for i,p in enumerate(parents):
        m=mats[i] if p<0 else axes[p]@mats[i]
        origin=np.zeros(3) if p<0 else pos[p]+axes[p]@offsets[i]
        center=origin+m@centres[i]
        pos.append(center);axes.append(m)
        bottom.append(center[1]-(.601 if i==2 else abs(m[1])@sizes[i]))
    return V(pos),V(axes),V(bottom)

def encode(t,poses):
    m=V([m for m,xyz in poses])
    q=Rotation.from_matrix(m.reshape(-1,3,3)).as_quat().reshape(len(t),15,4)
    for i in range(1,len(t)):
        q[i,(q[i]*q[i-1]).sum(axis=1)<0]*=-1
    xyz=np.zeros((len(t),15,3))
    xyz[:,0]=[v for m,v in poses]
    raw=np.rint(np.concatenate([xyz*8192,q*32767],axis=2))
    assert abs(raw).max()<=32767
    blob=struct.pack('<HH',len(t),32767)+t.astype('<f4').tobytes()+raw.astype('<i2').tobytes()
    return blob,base64.b64encode(zstandard.ZstdCompressor(level=12).compress(blob)).decode()

# Quiet load, rise, balanced apex, then a held descent. No apex clip swap.
def pose(root,spine,neck,arms,legs,twist=0,bank=0):
    m=[R(root,twist,bank),R(spine,-twist*.7),R(neck)]
    for side,(a,b,w,out) in zip([-1,1],arms):
        m.extend([R(a,side*5,side*out),R(b),R(w,0,side*3)])
    for side,(a,b,d) in zip([-1,1],legs):
        m.extend([R(a,-side*4,side*6),R(b),R(d)])
    return V(m)
def fromrow(row):
    x,y,z,*a=row
    return pose(x,y,z,[a[:4],a[4:8]],[a[8:11],a[11:14]],*a[14:])
air=[
 [0,-3,-2,4, -9,27,-4,7,-4,24,-4,7, 17,-30,13, 12,-22,10,1,0],
 [.105,-8,-5,9, -19,31,-5,10,2,34,-6,9, 33,-55,8,13,-32,4,3,0],
 [.29,-6,-6,9, -6,44,-7,16,20,41,-6,13, 44,-65,6,17,-48,7,4,1],
 [.46,-3,-5,5, 6,40,-6,21,16,40,-7,19, 32,-52,11,15,-37,7,2,1],
 [.68,-5,-4,4, 2,34,-5,24,6,31,-5,22, 17,-32,11,10,-23,7,1,0],
 [.9,-5,-4,4, 0,32,-5,23,4,31,-5,22, 15,-29,10,9,-21,7,1,0]]
def spline(rows):
    a=V(rows)
    return PchipInterpolator(a[:,0],a[:,1:])
flight=spline(air)
def jump(t):
    return fromrow(flight(t)),[0,-.055*np.sin(np.pi*t/.9)**2,0]
def fall(t):
    a=flight(.9)
    a[3]+=2*np.sin(2*np.pi*t)
    a[7]-=1.5*np.sin(2*np.pi*t)
    a[1]+=.7*np.sin(2*np.pi*t)
    return fromrow(a),[0,0,0]

def grounded(m):
    return m,[0,-2-min(fk(m)[2])+.007,0]
def landing(t):
    u=np.sin(np.pi*t/.46)**2
    return grounded(pose(-5-12*u,-4-8*u,4+9*u,[(2-13*u,33+6*u,-6,21-10*u),(5-12*u,31+7*u,-5,20-9*u)],
                        [(15+35*u,-29-45*u,19+22*u),(9+35*u,-21-44*u,17+20*u)],1))

# Each diagonal pair alternates a load stroke and a lifted return.
# Hermite end tangents oppose root travel during support.
sweep=CubicHermiteSpline([0,.13,.37,.5,.63,.87,1],[0,.13,.12,0,-.12,-.13,0],[1,1,-.76,-1.16,-.76,1,1])
def crawl(t,dx,dz):
    phase=t/period
    q=phase*np.pi*2
    sway=.05*np.cos(q)
    lift=.022*(1-np.cos(q*2))
    origin=V([sway,.745+lift,0])
    m=[R(-87,1.8*np.sin(q),.7*np.cos(q)),R(10,-2*np.sin(q),-.7*np.cos(q)),R(44,2*np.sin(q))]
    shoulder=m[0]@[0,.4,0]
    thorax=m[0]@m[1]
    for side in [-1,1]:
        u=(phase+(.5 if side>0 else 0))%1
        reach=float(sweep(u))*period*speed
        h=np.sin(np.pi*np.clip((u-.13)/.74,0,1))**2
        base=origin+shoulder+thorax@[side,1.363,0]
        goal=V([side*1.23-dx*reach,.677+.26*h,-2.985-dz*reach])
        def arm(v):
            upper=thorax@R(*v[:3])
            lower=upper@R(v[3])
            elbow=base+upper@[side*.5,-.728,0]
            wrist=elbow+lower@[0,-.76,0]
            hand=wrist+lower@[0,-.125,0]
            return upper,lower,elbow,hand
        initial=V([98,side*29,side*16,70])
        def cost(v):
            upper,lower,e,b=arm(v)
            floor=V([e[1]+(upper@[0,.334,0])[1]-abs(upper[1])@sizes[3],
                     e[1]+(lower@[0,-.259,0])[1]-abs(lower[1])@sizes[4],
                     b[1]-abs((lower@R(-4))[1])@sizes[5]])
            return np.concatenate([(b-goal)*[1,1,1],(v-initial)*.00075,
                                   np.minimum(0,floor-.01)*1.35,[(e[1]-.68-.12*h)*.35,lower[1,1]*.4]])
        sol=least_squares(cost,initial,bounds=([48,-68,-65,8],[170,68,65,125]),max_nfev=23).x
        m.extend([R(*sol[:3]),R(sol[3]),R(-4)])
    for side in [-1,1]:
        u=(phase+(.5 if side<0 else 0))%1
        w=float(sweep(u))*5.9
        liftleg=np.sin(np.pi*np.clip((u-.13)/.74,0,1))**2
        drive=-dz*w+dx*w*side*.54
        travel=float(sweep(u))*period*speed
        goal=V([side*.80-dx*travel,.72+.18*liftleg,1.31-dz*travel])
        leg=V([72-9*drive,35-12*drive,72+2*drive,-71+28*drive,21+6*drive])
        def joints(v):
            return [R(v[0],-side*v[1],side*v[2]),R(v[3]),R(v[4],side*6)]
        def costleg(v):
            world=m[0]
            pivot=origin+world@[side*.5,0,0]
            floors=[]
            for i,mat in enumerate(joints(v),9):
                world=world@mat
                part=pivot+world@centres[i]
                floors.append(part[1]-abs(world[1])@sizes[i])
                if i<11: pivot=part+world@offsets[i+1]
            return np.r_[(v-leg)*.0015,np.minimum(0,V(floors)-.015)*2,
                         1.8*(min(floors)-.009-.048*liftleg),(part-goal)*[.95,.45,1]]
        m.extend(joints(least_squares(costleg,leg,bounds=([25,5,35,-128,-12],[110,84,105,-10,60]),max_nfev=15).x))
    return V(m),origin-[0,2,0]

# Reference-plane studies. No root physics or gameplay mechanics.
roll_curve=spline([
 [0,-5,-5,5, 6,35,-5,17, 0,32,-5,14, 18,-32,17,12,-25,18,0,0],
 [.16,-38,-28,-13,65,34,-8,13,52,37,-8,16,90,-117,42,71,-98,35,-8,-9],
 [.32,-94,-51,-37,16,99,-7,15,7,112,-9,18,118,-136,31,109,-130,30,-26,-32],
 [.50,-174,-59,-44,-12,90,-6,14,-5,105,-8,14,125,-140,22,121,-137,26,-25,-38],
 [.7,-268,-42,-25,25,79,-4,16,27,78,-6,19,99,-135,21,113,-127,28,-14,-23],
 [.91,-345,-27,-4,42,51,-4,12,32,41,-5,10,76,-116,40,82,-108,37,0,-3],
 [1.21,-363,-2,4,-9,27,-4,7,-4,24,-4,7,17,-30,16,12,-22,13,1,0]])
bank=PchipInterpolator([0,.115,.22,.32,.5,.61,.76,1.21],[0,0,33,83,84,32,0,0])
tuck=PchipInterpolator([0,.115,.245,.31,.48,.55,.65,.79,1.21],[0,0,49,33,32,50,27,0,0])
def roll(t):
    m=fromrow(roll_curve(t))
    m[0]=R(0,0,float(bank(t)))@m[0]
    m[3]=m[3]@R(0,0,float(tuck(t)))
    return grounded(m)

def roll_timing():
    # Spend more of the cycle transferring load between shoulder and back.
    from scipy.ndimage import gaussian_filter1d
    t=np.linspace(0,1.21,365)
    poses=[roll(x) for x in t]
    m=V([m for m,v in poses])
    angle=Rotation.from_matrix((m[1:]@m[:-1].transpose(0,1,3,2)).reshape(-1,3,3)).magnitude()
    cost=np.maximum.reduce([np.diff(t)*.72,abs(np.diff([v[1] for m,v in poses]))/6.5,
                            angle.reshape(-1,15).max(axis=1)/9])
    timing=np.r_[0,np.cumsum(gaussian_filter1d(cost,3))]
    return PchipInterpolator(timing*1.48/timing[-1],t)

def ladder(t,off):
    u=t*t*(3-2*t)
    reach=np.sin(np.pi*t)
    if off:
        return pose(-6-23*reach,-8,10,[(146-150*u,29,0,10),(112-112*u,47-25*u,0,8)],
                    [(58+42*reach-50*u,-87+65*u,27),(15+43*reach,-29-44*reach,14)],-10*reach),[0,1.1*u,-.86*u]
    return pose(-4-9*reach,-5,6+19*u,[(4+141*u,27+4*u,-4,12),(73*reach+96*u,23+19*u,0,8)],
                [(8+49*u,-20-62*u,13+14*u),(9,-19-13*u,11)],6*reach),[0,.42*u,-.52*u]
def vehicle(t,out):
    v=1-t/1.32 if out else t/1.32
    u=v*v*(3-2*v)
    swing=np.sin(np.pi*v)
    lead=np.sin(np.pi*min(1,v*1.5))
    m=pose(-4+10*u-29*swing,-5-13*swing,7+12*swing,
                [(36*swing+19*u,22+39*u,-4,9+29*swing),(47*u,24+33*swing,-5,8)],
                [(9+79*u+51*lead,-20-72*u-25*lead,13),(11+77*u,-22-68*u-23*swing,11)],-32*swing,7*swing)
    return m,[.95*u,max(-.92*u-.17*swing,-2-min(fk(m)[2])+.005),.51*u]

def produce():
    records=[]
    def emit(role,sec,fn,loop=False,live=True,category="Air"):
        t=np.linspace(0,sec,round(sec*60)+1)
        poses=[fn(x) for x in t]
        if loop: assert np.allclose(poses[0][0],poses[-1][0],atol=1e-4)
        if role.startswith('Crawl'):
            from scipy.ndimage import gaussian_filter1d
            # Project smoothed matrix channels back to SO(3) and close exactly.
            smooth=gaussian_filter1d(V([m for m,v in poses[:-1]]),2.05,axis=0,mode="wrap")
            for i,(m,v) in enumerate(poses):
                a,_,b=np.linalg.svd(smooth[i%len(smooth)])
                m[:]=a@b
        raw,blob=encode(t,poses)
        M=V([m for m,v in poses])
        step=Rotation.from_matrix((M[1:]@M[:-1].transpose(0,1,3,2)).reshape(-1,3,3)).magnitude()
        print(role,"max angular step",round(np.rad2deg(step.max()),2))
        clearance=V([fk(m)[2]+xyz[1]+2 for m,xyz in poses])
        print(role,len(t),"min Y",np.round(clearance.min(axis=0),2),"max grade gap",round(clearance.min(axis=1).max(),3))
        if role.startswith('Crawl'):
            assert clearance.min()>-.06 and clearance.min(axis=1).max()<.095
            assert np.rad2deg(step.max())<14
        if role=='LandingRoll':
            assert clearance[:,2].min()>.2 and abs(clearance.min(axis=1)-.007).max()<1e-5
            assert abs(np.diff([v[1] for m,v in poses])).max()<.18
            print("roll head",round(clearance[:,2].min(),4),"peak delta",round(abs(np.diff([v[1] for m,v in poses])).max(),3))
        records.append(dict(role=role,clip='SM_'+role+'_CorrectionsV2',seconds=sec,loop=loop,category=category,
                            speed=speed if role.startswith('Crawl') else '',status='packed hook' if live else 'preview',
                            motion=hashlib.sha256(raw).hexdigest(),data=blob))
    emit("JumpFlight",.9,jump)
    emit("FistsFall",1,fall,True)
    emit("Touchdown",.46,landing)
    for k,x,z in [('Forward',0,-1),('Backward',0,1),('Left',-1,0),('Right',1,0)]:
        emit('Crawl'+k,period,lambda t:crawl(t,x,z),True,True,'Prone')
    timing=roll_timing()
    emit('LandingRoll',1.48,lambda t:roll(float(timing(t))),False,False)
    for out in [False,True]:
        emit('LadderDismount' if out else 'LadderMount',1,lambda t:ladder(t,out),False,False,'Traversal')
        emit('VehicleExit' if out else 'VehicleEnter',1.32,lambda t:vehicle(t,out),False,False,'Vehicle')
    return records
if __name__=='__main__': produce()
