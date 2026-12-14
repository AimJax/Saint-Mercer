"""Generate a QA-only mapping. Never promote a replacement over AnimationConfig."""
from pathlib import Path
import csv, re
here=Path(__file__).resolve().parent
def read(name):
    with (here/name).open(encoding='utf-8-sig') as f:
        return list(csv.DictReader(f))
registry=read('registry.csv')
existing={r['published'] for r in registry if r['published']}
names={r['clip'] for r in registry if r['clip'].startswith('SM_')}
mapping={}
for row in read('uploads.csv'):
    key,asset,owner=[row[k].strip() for k in ('clip','asset_id','creator_id')]
    if key not in names or key in mapping or owner!='4782403146':
        raise ValueError('Unknown, duplicate or wrong creator: '+key)
    if not re.fullmatch('[1-9][0-9]{5,18}',asset) or asset in existing or asset in mapping.values():
        raise ValueError('Invalid or reused ID: '+asset)
    mapping[key]=asset
dest=here.parents[1]/'ReplicatedStorage'/'MotionUploads.lua'
dest.write_text('-- Generated QA overrides only.\nreturn {\n'+''.join(
    f'\t{k}="{v}",\n' for k,v in sorted(mapping.items()))+'}\n')
print(len(mapping),'QA mappings')
