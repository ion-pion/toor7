# mkdisk.py OUT [ESP_MB] [sectors per cluster]: a disk as Fedora Server makes it: GPT, 1 = EFI (FAT32), 2 = /boot, 3 = LVM; 2 and 3 full of known bytes
import sys,struct,zlib,os,subprocess,uuid
out=sys.argv[1]; esp=int(sys.argv[2]) if len(sys.argv)>2 else 600; spc=sys.argv[3] if len(sys.argv)>3 else None
S=2048; big=int(os.environ.get("GB","2"))*1024; a=2048; b=a+esp*S; c=b+1024*S; d=c+(big-esp-1024-2)*S; tot=big*S
f=open(out,'wb'); f.truncate(tot*512); f.close(); f=open(out,'r+b')
T={'efi':'C12A7328-F81F-11D2-BA4B-00A0C93EC93B','lin':'0FC63DAF-8483-4772-8E79-3D69D8477DE4','lvm':'E6D6D379-F507-44C2-A23C-238F2A3DF928'}
P=[(T['efi'],a,b-1,'EFI System Partition'),(T['lin'],b,c-1,''),(T['lvm'],c,d-1,'')]
E=b''.join(uuid.UUID(t).bytes_le+uuid.uuid4().bytes_le+struct.pack('<QQQ',x,y,0)+n.encode('utf-16le').ljust(72,b'\0') for t,x,y,n in P).ljust(128*128,b'\0')
g=uuid.uuid4().bytes_le
def hdr(me,alt,ent):
    h=struct.pack('<8sIIIIQQQQ16sQIII',b'EFI PART',0x10000,92,0,0,me,alt,34,tot-34,g,ent,128,128,zlib.crc32(E)); return (h[:16]+struct.pack('<I',zlib.crc32(h))+h[20:]).ljust(512,b'\0')
f.seek(446); f.write(struct.pack('<B3sB3sII',0,b'\0\2\0',0xee,b'\xff\xff\xff',1,tot-1)); f.seek(510); f.write(b'\x55\xaa'); f.write(hdr(1,tot-1,2)); f.write(E); f.seek((tot-33)*512); f.write(E); f.write(hdr(tot-1,1,tot-33))
f.seek(b*512); r=os.urandom(1<<20)
for i in range(80): f.write(r)
f.close()
subprocess.run(['mkfs.vfat','-F',os.environ.get('FATT','32')]+(['-s',spc] if spc else [])+['--offset',str(a),'-n','EFI',out,str(esp*1024)],check=True,stdout=subprocess.DEVNULL)
