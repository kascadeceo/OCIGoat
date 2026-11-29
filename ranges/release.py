"""Reproducible full-source archive of this PUBLIC checkout's tracked files."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import zipfile

def files(root):
 output=subprocess.check_output(['git','ls-files','-z'],cwd=root)
 result=[]
 for item in output.split(b'\0'):
  if not item:continue
  path=Path(item.decode());full=root/path
  if any(x in path.parts for x in ['.git','.terraform','node_modules','.venv','.ranges','.release']):raise ValueError('Private/generated directory is tracked: '+str(path))
  if full.is_symlink() or not full.is_file():raise ValueError('Expected regular source file: '+str(path))
  if path.name=='terraform.tfvars' or path.suffix in ['.tfstate','.tfplan','.pem','.key'] or path.name.startswith('.env'):raise ValueError('Sensitive file is tracked: '+str(path))
  result.append(path)
 for required in ['modules/module-1/main.tf','modules/module-2/main.tf','modules/module-1/src/backend/func.py','modules/module-1/src/frontend/package.json','modules/module-2/src/src/login.php','attack-manuals/module-1/01-Reflected XSS.md','attack-manuals/module-2/01-SQL Injection.md','scripts/destroy.sh']:
  if Path(required) not in result:raise ValueError('Missing full-range feature: '+required)
 return sorted(result)
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--output',type=Path,required=True);a=p.parse_args()
 root=Path(__file__).resolve().parents[1];selected=files(root)
 a.output.parent.mkdir(parents=True,exist_ok=True)
 manifest={str(path):hashlib.sha256((root/path).read_bytes()).hexdigest() for path in selected}
 with zipfile.ZipFile(a.output,'w',compression=zipfile.ZIP_DEFLATED) as z:
  for path in selected:
   info=zipfile.ZipInfo('ocigoat/'+path.as_posix(),date_time=(1980,1,1,0,0,0));info.compress_type=zipfile.ZIP_DEFLATED;info.external_attr=(0o100755 if (root/path).stat().st_mode&0o111 else 0o100644)<<16
   z.writestr(info,(root/path).read_bytes())
  z.writestr(zipfile.ZipInfo('ocigoat/ARCHIVE_MANIFEST.json',date_time=(1980,1,1,0,0,0)),json.dumps(manifest,sort_keys=True,indent=2)+'\n')
 print(json.dumps({'files':len(selected),'sha256':hashlib.sha256(a.output.read_bytes()).hexdigest()}))
if __name__=='__main__':main()
