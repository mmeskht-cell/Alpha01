from pathlib import Path
import hashlib, json, struct
base = Path('game/assets/art')
counts = {'rx3':115,'rx32_surfaces':25,'rx33_surfaces':13,'rx34_counter':5,'rx35':3}
report = {}
for group,count in counts.items():
    root = base / group
    entries = json.loads((root/'manifest.json').read_text())['assets']
    assert len(entries)==count, group
    names = {e.get('path',k) for k,e in entries.items()}
    assert len(names)==count and names=={p.relative_to(root).as_posix() for p in root.rglob('*.png')},group
    for k,e in entries.items():
        name=e.get('path',k)
        data=(root/name).read_bytes()
        assert hashlib.sha256(data).hexdigest()==e['sha256'],(group,name)
        assert data[:8].hex()=='89504e470d0a1a0a',(group,name)
        expected=e.get('size',e.get('pixels'))
        if isinstance(expected,list) and len(expected)==2:
            assert struct.unpack('>II',data[16:24])==tuple(expected),(group,name)
    report[group]={'verified':count}
    print('ORIGINAL_ART_OK',group,count,flush=True)
Path('evidence/original-art.json').write_text(json.dumps(report,indent=2))
