import subprocess,struct,os,glob
P=['/usr/lib/x86_64-linux-gnu/libavcodec.so.60.31.102','/usr/lib/x86_64-linux-gnu/libx264.so.164']
D=[(p,open(p,'rb').read()) for p in P]
def find(name,b):
    o=[]
    for p,d in D:
        i=d.find(b)
        while i>=0 and len(o)<8: o.append((os.path.basename(p),i)); i=d.find(b,i+1)
    print(name,o); return o
s8=lambda *a: struct.pack('%db'%len(a),*a)
u16=lambda *a: struct.pack('<%dH'%len(a),*a)
u32=lambda *a: struct.pack('<%dI'%len(a),*a)
if __name__=='__main__':
    find('cabacI',s8(20,-15,2,54,3,74,20,-15,2,54,3,74,-28,127,-23,104,-6,53,-1,54,7,51))
    find('cabacPB0',s8(23,33,23,2,21,0,1,9,0,49,-37,118))
    find('cotok_len',bytes([1,0,0,0,6,2,0,0,8,6,3,0,9,8,7,5]))
    find('cotok_len32',u32(1,0,0,0,6,2,0,0,8,6,3,0))
    find('cdc_len',bytes([2,0,0,0,6,1,0,0,6,6,3,0,6,7,7,6,6,8,8,7]))
    find('tz_len',bytes([1,3,3,4,4,5,5,6,6,7,7,8,8,9,9,9]))
    find('run_len',bytes([1,1]+[0]*14+[1,2,2]))
    find('lps',bytes([128,176,208,240,128,167,197,227]))
    find('aac bits1',bytes([11,9,11,10,7,10,11,9,11,10,7,10,7,5,7]))
    find('aac codes1',u16(0x7f8,0x1f1,0x7fd,0x3f5,0x068,0x3f0))
    find('aac sfbits',bytes([18,18,18,18,19,19,19,19,19,19]))
    find('aac sfcode',u32(0x3ffe8,0x3ffe6,0x3ffe7,0x3ffe5,0x7fff5))
    find('swb48',u16(0,4,8,12,16,20,24,28,32,36,40,48,56,64,72,80,88,96,108,120,132,144,160))
