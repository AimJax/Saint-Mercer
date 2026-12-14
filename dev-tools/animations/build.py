"""Run from repository root. Read-only inputs in sibling production folders."""
import base64,csv,hashlib,json,re,struct,xml.etree.ElementTree as ET
from pathlib import Path
from collections import Counter
import numpy as np
from scipy.spatial.transform import Rotation
import zstandard as zstd
out=Path('dev-tools/animations')
read=lambda p:list(csv.DictReader(p.open(encoding='utf-8-sig')))
orig,exp=[Path('..')/x for x in ('OriginalAnimationLibrary','TacticalAnimationExpansion')]
audit={r['clip']:r for r in read(exp/'Audit1x.csv')}
config=Path('ReplicatedStorage/AnimationConfig.lua').read_text()
ids=dict(re.findall(r'(\w+) = \{Id = "(\d+)"',config))
rows=[]
packs={}
chunks={}
names='LowerTorso UpperTorso Head LeftUpperArm LeftLowerArm LeftHand RightUpperArm RightLowerArm RightHand LeftUpperLeg LeftLowerLeg LeftFoot RightUpperLeg RightLowerLeg RightFoot'.split()
def prop(x,n):return x.find('Properties/*[@name="%s"]'%n).text
def pack(x):
    frames=x.findall('Item[@class="Keyframe"]')
    times=[]; data=[]; markers=[]
    for f in frames:
        t=float(prop(f,'Time')); times.append(t)
        poses={}
        for p in f.iter('Item'):
            if p.get('class')=='KeyframeMarker': markers.append([prop(p,'Name'),t])
            if p.get('class')=='Pose' and float(prop(p,'Weight')):
                assert prop(p,'EasingStyle')=='0' and prop(p,'Weight')=='1'
                poses[prop(p,'Name')]=[float(v.text) for v in p.find('Properties/CoordinateFrame')]
        if not data: mask=[n for n in names if n in poses]
        assert set(mask)==set(poses)
        data.extend(poses[n] for n in mask)
    assert times[0]==0 and min(np.diff(times))>0
    mat=np.array(data)
    q=Rotation.from_matrix(mat[:,3:].reshape(-1,3,3)).as_quat(canonical=True)
    values=np.hstack((mat[:,:3]*8192,q*32767))
    assert np.max(abs(values))<=32767
    b=struct.pack('<HH',len(times),sum(1<<names.index(n) for n in mask))+np.array(times,dtype='<f4').tobytes()+np.rint(values).astype('<i2').tobytes()
    return b,markers,mask,times[-1]
def key(x):return prop(x,'Name')
timing=['CrouchWalk','CrouchBackward','WalkBackward','AimCrouchStrafeLeft','StrafeLeft','WalkForwardLeft','WalkBackwardLeft','AimCrouchStrafeRight','StrafeRight','WalkForwardRight','WalkBackwardRight']
def trigger(k,g):
    if re.search('Reload|Inspect|DryFire|Pack|Handoff|Bandage|Medkit|OneHand|Carry|RifleShoot|Vault|Mantle|StepUp|StepDown|Stumble|Guard|Punch|Block|Fists|Flinch|HitSide|^(Walk|Jog)(Start|Stop)|^ProneAim(Long)?$',k):return 'QA select'
    if 'Shoot' in k:return 'SMWeaponFire confirmed'
    if 'Lean' in k:return 'QA select'
    if g=='Items' or k in ('Pickup','Drop','ArmorEquip','ArmorRemove','ArmorInsert','FlashlightUse','FlashlightRaise'):return 'successful inventory mutation'
    if 'Draw' in k or 'Holster' in k:return 'dedicated slot transfer'
    if 'Hit' in k:return 'confirmed victim region'
    if 'Prone' in k or 'Crawl' in k:return 'SMProne + movement/aim'
    if re.search('Pistol|Revolver|Rifle',k):return 'held profile + stance'
    if 'Land' in k or 'Recover' in k:return 'Landed + drop'
    if g in ('Water','Seated','Air'):return 'Humanoid state'
    return 'gait / direction / stance'
for folder in (orig,exp):
    for p in (folder/'Packs').glob('*.rbxmx'):
        for x in ET.parse(p).iter('Item'):
            if x.get('class')=='KeyframeSequence':
                assert key(x) not in packs
                packs[key(x)]=(p.name,pack(x))
    for i,r in enumerate(read(folder/'manifest.csv')):
        clip=r.get('candidate',r.get('clip'))
        if not clip:continue
        k=r.get('key',clip[3:-11])
        if folder==exp and i<11:k=timing[i]
        g=r.get('category',r.get('group'))
        path=folder/'Individual'/(clip+'.rbxmx')
        x=ET.parse(path).getroot().find('Item')
        b,m,mask,sec=pack(x)
        assert key(x)==clip and (b,m,mask,sec)==packs[clip][1],clip
        assert abs(sec-float(r['seconds']))<.001 and prop(x,'Loop').lower()==r['loop'].lower()
        assert int(prop(x,'Priority'))==['Idle','Movement','Action','Action2','Action3','Action4'].index(r['priority'])
        t=trigger(k,g)
        speed=audit.get(k,{}).get('reference') or (r.get('mean_speed_1x') if k.startswith('Crawl') else '')
        if g=='Timing': speed=r['note'].split()[0]
        status='preview' if t=='QA select' else 'preserve fallback' if k in ids and g!='Timing' else 'packed hook'
        if k in timing and folder==orig:status='superseded'
        if k.startswith('AimCrouchStrafe'):status='preview'
        if k in ('PistolAim','PistolShoot','Walk','Sprint','Idle','CrouchIdle','Jump','Fall','Land','Climb','AimStrafeLeft','AimStrafeRight'):status='preview'
        if 'Lean' in k or k.startswith('Crawl') or k in ('Ascent','LandSoft','RecoverSoft','FistsFall'):status='preview'
        if 'RevolverDraw'==k or 'RevolverHolster'==k:status='preview'
        # Retain the authored studies for F8 without giving them joint ownership.
        if k in ('Jog','CrouchEnter','CrouchExit','WalkToJog','JogToWalk','JogToSprint','SprintToJog') or re.fullmatch(r'(Prone)?Turn(Left|Right)\d*|.*Lean(Left|Right)(Switch|Enter|Exit)',k):
            status='preview'
        if status=='preview'  or status=='superseded':t='QA select'
        sha=hashlib.sha256(b).hexdigest()
        chunks[clip]=base64.b64encode(zstd.ZstdCompressor(level=12).compress(b)).decode()
        rows.append(dict(clip=clip,role=k,category=g,source=str(path.relative_to('..').as_posix()),pack=packs[clip][0],
            sha256=hashlib.sha256(path.read_bytes()).hexdigest(),motion=sha,provenance=folder.name,
            stance='prone' if re.search('Crawl|Prone',k) else 'crouch' if 'Crouch' in k else 'stand' if 'Standing' in k else 'context',
            gait=g if g in ('Air','Water','Seated') else next((a for a in ('Crawl','Jog','Sprint','Walk','Strafe','Idle','Climb','Move','Turn') if a in k),'pose'),
            priority=r['priority'],loop=r['loop']=='True',seconds=sec,markers=json.dumps(m),mask=' '.join(mask),speed=speed or '',published='',trigger=t,status=status,test='XML + pack match; Studio rig sampled 0/50/99%; visual pending'))
assert len(rows)==len(packs)==len(chunks)==215
assert len(ids)==25
for r in read(orig/'manifest.csv'):
    k=r['key']
    if k in ids:
        assert ids[k]==r['existing_id']
        rows.append(dict(clip='Existing_'+k,role=k,category='Published',source='ReplicatedStorage/AnimationConfig.lua',provenance=r['provenance'] if r['category']=='Protected' else 'prior config',priority=r['priority'],loop=r['loop']=='True',markers=r['markers'],speed=r['config_speed'],published=ids[k],trigger=trigger(k,r['category']),status='preserved',test='Studio rig loaded; creator 4782403146; visual pending',stance='crouch' if 'Crouch' in k else 'context',gait=k))
assert len(rows)==215+len(ids)
protected=read(exp/'Protected1x.csv')
assert len(protected)==8
for r in rows[215:]:
    r['local_reference']=''
    for prev in protected:
        if prev['clip'].removeprefix('SM_')==r['role'].removeprefix('Aim'):
            r['seconds']=prev['seconds']
            r['local_reference']=('AnimationConversion/SM_CrouchStrafes.rbxmx' if 'Strafe' in r['role'] else 'WeaponAnimations/'+prev['clip']+'.rbxmx')
            assert any(key(x)==prev['clip'] for x in ET.parse(Path('..')/r['local_reference']).iter('Item') if x.get('class')=='KeyframeSequence')
for r in rows[:215]: r['local_reference']=('ReplicatedStorage.MotionData.'+r['role'] if r['status']=='packed hook' else 'ServerStorage.AnimationArchive.'+r['clip'])
assert sum(bool(r['local_reference']) for r in rows[215:])==8
chosen={r['role']:r['clip'] for r in rows if r['status'] in ('packed hook','preserved')}
chosen.update({r['role']:r['clip'] for r in rows if r['status']=='packed hook'})
for r in rows:
    r['chosen']=chosen.get(r['role'],'QA only')
    if r['role'].startswith('Fists'): r['chosen']='QA only'
    if r['role']=='FistsFall': r['chosen']='SM_FistsFall_OriginalV1 (QA)'
    r['rate']=.9 if r['clip'].startswith('Existing_AimCrouchStrafe') else .65 if r['clip']=='Existing_CrouchWalk' else 1
    r['gameplay']='unverified'
    if r['status']!='packed hook' and r['status']!='preserved': r['gameplay']='not selected'
    elif r['role'] in ('CrawlForward','CrawlBackward','CrawlLeft','CrawlRight','ProneExitToCrouch','SitDown','StandUp','ProneRevolverAimEnter','ProneRevolverShoot','ProneRevolverAimExit','CrouchedLeanRightEnter','CrouchedLeanRight','CrouchedLeanRightRevolverShoot','CrouchExit','RifleDraw','RifleHolster','FlashlightRaise','FlashlightUse','SeatedIdle','SwimBreaststroke','LandHard','ArmorInsert','Climb','ProneIdle','ProneEnterFromStand','ProneExitToStand','LandSoft','StandingLeanRight','WalkToJog'):r['gameplay']='Studio observed role / track'
    elif r['role'] in ('ArmorEquip',):r['gameplay']='Studio confirmed cue'
    if r['role']=='Jog': r['chosen']='SM_JogV2'
    if r['role']=='CrouchWalk' and r['published']: r['trigger']='aim blend fallback only'
import runpy
runpy.run_path('dev-tools/locomotion/jog.py',run_name='__main__')
jog=Path('ReplicatedStorage/JogV2.lua')
rows.insert(215,dict(clip='SM_JogV2',role='JogV2',category='Travel',source='dev-tools/locomotion/jog.py',
    pack=jog.name,sha256=hashlib.sha256(jog.read_bytes()).hexdigest(),
    provenance='Original V2',stance='stand',gait='Jog',priority='Movement',loop=True,seconds=.72,
    markers=json.dumps([['LeftFootstep',.302],['RightFootstep',.662]]),mask=' '.join(names),
    speed=14,rate=1,published='',trigger='measured speed blend',status='live blend',
    test='support FK and Studio Play, see locomotion traces',gameplay='Studio moving character at 14',
    chosen='SM_JogV2',local_reference='ReplicatedStorage.JogV2.data'))
new=runpy.run_path('dev-tools/corrections/generate.py')['produce']()
for candidate in new:
    clip=candidate['clip']
    chunks[clip]=candidate.pop('data')
    role=candidate['role']
    active=candidate['status']=='packed hook'
    for old in rows:
        if old['role']==role and active:old['chosen']=clip
    rows.append(dict(**candidate,source='dev-tools/corrections/generate.py',
        sha256=hashlib.sha256(Path('dev-tools/corrections/generate.py').read_bytes()).hexdigest(),
        provenance='Original corrections',stance='prone' if role.startswith('Crawl') else 'context',
        gait=candidate['category'],priority='Movement',markers='[]',mask=' '.join(names),published='',
        trigger='measured travel' if candidate['speed'] else 'air state' if active else 'QA select',
        test='see corrections audit',rate=1,chosen=clip,gameplay='runtime' if active else 'preview only',
        local_reference='ReplicatedStorage.MotionData.'+role if active else 'ServerStorage.AnimationArchive.'+clip))
with (out/'registry.csv').open('w',newline='') as f:
    w=csv.DictWriter(f,fieldnames=rows[0]);w.writeheader();w.writerows(rows)
print(Counter(r['status'] for r in rows),len(set(r['motion'] for r in rows[:215])))
for prefix,qa in [('ReplicatedStorage',False),('ServerStorage',True)]:
    folder=Path(prefix);folder.mkdir(exist_ok=True)
    group=[r for r in rows if r['clip'] in chunks if (r['status']!='packed hook')==qa]
    index=1
    section=''
    loader='local result={}\n'
    for r in group+[None]:
        if not r or len(section)+len(chunks[r['clip']])+100>178000 or (not qa and len(section)>62000):
            name=('ArchivePart' if qa else 'MotionPart')+str(index)
            (folder/(name+'.lua')).write_text('return {\n'+section+'}\n')
            loader+='for k,v in require(script.Parent:WaitForChild("'+name+'")) do result[k]=v end\n'
            index+=1
            section=''
        if r:section+='\t%s="%s",\n'%(r['clip'] if qa else r['role'],chunks[r['clip']])
    (folder/('AnimationArchive.lua' if qa else 'MotionData.lua')).write_text(loader+'return result\n')
Path('ReplicatedStorage/MotionContacts.lua').write_text('return {\n'+''.join('\t%s={%s},\n'%(r['role'],','.join('{%s,"%s"}'%(t,n.removesuffix('step')) for n,t in json.loads(r['markers']) if n in ('LeftFootstep','RightFootstep'))) for r in rows if r['status']=='packed hook' and 'Footstep' in r['markers'])+'}\n')
Path('ReplicatedStorage/MotionIndex.lua').write_text('return {\n'+''.join('\t{"%s","%s","%s","%s","%s",%s,"%s",%s},\n'%(r['clip'],r['role'],r['category'],r['status'],r['published'],str(r['loop']).lower(),r['priority'],r['speed'] or 0) for r in rows)+'}\n')
