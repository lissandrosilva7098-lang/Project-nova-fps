import ctypes as c, sys
from pathlib import Path, PurePosixPath
a=c.CDLL('libarchive.so.13')
def f(name,restype,*args):
 fn=getattr(a,name);fn.restype=restype;fn.argtypes=args;return fn
ptr=c.c_void_p;i=c.c_int; cp=c.c_char_p; sz=c.c_size_t
archive=f('archive_read_new',ptr)()
f('archive_read_support_filter_all',i,ptr)(archive)
f('archive_read_support_format_all',i,ptr)(archive)
open_archive=f('archive_read_open_filename',i,ptr,cp,sz)
neg=f('archive_error_string',cp,ptr)
assert open_archive(archive,sys.argv[1].encode(),65536)==0,neg(archive)
head=f('archive_read_next_header',i,ptr,c.POINTER(ptr))
name=f('archive_entry_pathname',cp,ptr)
kind=f('archive_entry_filetype',i,ptr)
length=f('archive_entry_size',c.c_longlong,ptr)
read=f('archive_read_data',c.c_ssize_t,ptr,ptr,sz)
uid=f('archive_entry_hardlink',cp,ptr)
sl=f('archive_entry_symlink',cp,ptr)
buf=c.create_string_buffer(1<<20)
out=Path(sys.argv[2]).resolve() if len(sys.argv)>2 else None
while True:
  e=ptr()
  rc=head(archive,c.byref(e))
  if rc==1:break
  assert rc>=-20,(rc,neg(archive))
  raw=name(e).decode('utf-8')
  path=PurePosixPath(raw.replace(chr(92),'/'))
  assert not path.is_absolute() and '..' not in path.parts and ':' not in raw
  assert not uid(e) and not sl(e)
  print(length(e),path)
  if not out or kind(e)==0o040000:continue
  assert kind(e)==0o100000
  target=out.joinpath(*path.parts)
  assert target.resolve().is_relative_to(out)
  target.parent.mkdir(parents=True,exist_ok=True)
  with target.open('wb') as w:
   while True:
    got=read(archive,buf,len(buf))
    if got==0:break
    assert got>0,(got,neg(archive),path)
    w.write(buf.raw[:got])
f('archive_read_free',i,ptr)(archive)
