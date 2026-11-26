import re,sys
from pathlib import Path
lines=Path(sys.argv[1]).read_text().splitlines()
classes=[m.groups() for l in lines if (m:=re.fullmatch(r'(\S+) -> (\S+):',l))]
changed=sum(a!=b for a,b in classes)
assert classes and changed, 'No class obfuscation detected'
print(f'R8 class mappings: {len(classes)}; renamed: {changed}; ratio {changed/len(classes):.1%} (not Play DEX metric)')
