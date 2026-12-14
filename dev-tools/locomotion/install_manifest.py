"""Write full raw URLs for the Studio scripts changed since the locomotion ticket."""
from pathlib import Path
import csv, subprocess, sys
base='36b0e84808fcc7dd815a9977b3e1aeb07b09e900'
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
# Reinstalled after the cloud session restored a pre-integration copy.
rows.append([3,'ServerScriptService','InventoryService','Script','Restore',
             'https://raw.githubusercontent.com/AimJax/Saint-Mercer/'+rev+'/ServerScriptService/InventoryService.server.lua'])
assert len(rows)==19
with out.open('w',newline='') as f:
    writer=csv.writer(f)
    writer.writerow(['order','parent','instance','class','operation','raw_url'])
    writer.writerows(sorted(rows))
