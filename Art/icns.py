from pathlib import Path
from struct import pack
from sys import argv
src=Path(argv[1])
def atom(name,data):
    return name.encode('ascii')+pack('>I',len(data)+8)+data
mapping={16:('icp4','ic11'),32:('icp5','ic12'),128:('ic07','ic13'),256:('ic08','ic14'),512:('ic09','ic10')}
icons=b''.join(atom(name,(src/f"icon_{n}x{n}{suffix}.png").read_bytes()) for n,types in mapping.items() for suffix,name in zip(('', '@2x'),types))
Path(argv[2]).write_bytes(atom('icns',icons))
