"""Write full raw URLs for the Studio scripts changed since the locomotion ticket."""
from pathlib import Path
import csv, subprocess, sys
base='cf235378b077087b87b936ac37af8a7fdcf7b0f9'
def git(*args):
    return subprocess.check_output(['git',*args],text=True).strip()
rev=git('rev-parse',sys.argv[1]+'^{commit}')
out=Path(sys.argv[2])
rows=[]
for line in git('diff','--name-status',base,rev,'--','*.lua').splitlines():
    status,path=line.split('\t')
    name=path.split('.')[0].split('/')[-1]
    parent=path.rsplit('/',1)[0].replace('/','.')
    instance='LocalScript' if '.client.' in path else 'Script' if '.server.' in path else 'ModuleScript'
    action={'M':'Replace','A':'Create','D':'Delete'}[status]
    order=1 if 'Part' in name else 2 if instance=='ModuleScript' else 3 if instance=='Script' else 4
    rows.append([order,parent,name,instance,action,'https://raw.githubusercontent.com/AimJax/Saint-Mercer/'+rev+'/'+path])
assert len(rows)==27
with out.open('w',newline='') as f:
    writer=csv.writer(f)
    writer.writerow(['order','parent','instance','class','operation','raw_url'])
    writer.writerows(sorted(rows))
