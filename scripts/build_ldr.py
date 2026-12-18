# 打包 RK3566 用的「無限制」RAM-only loader（LDR／NEWIDB 格式）
#
# 用法：python build_ldr.py <模板 loader> <DDR bin> <修補後 usbplug> <輸出檔>
#   模板：radxa/rkbin 的 rk356x_spl_loader_v1.25.114.bin（只借用它的 LDR 外框與 UsbHead）
#         https://github.com/radxa/rkbin/raw/220af00f0c52952ab493442c1463bcccfb3c5718/bin/rk35/rk356x_spl_loader_v1.25.114.bin
#   DDR ：rockchip-linux/rkbin 的 rk3566_ddr_1056MHz_v1.26.bin
#   usbplug：patch_usbplug.py 的輸出
# 預期輸出 sha256：9b3920976b8f73afaa441ef1ff11da97edfdedd681026a5bcef3412c96ef573c
# 這個 loader 只載入到 RAM、不寫 eMMC。
#
# 以官方 LDR(NEWIDB) loader 為模板，換入官方 DDR + 修補 usbplug，重建 RKNS UsbHead 雜湊與檔案 CRC32
import struct, sys, hashlib
tmpl, ddr_p, plug_p, out = sys.argv[1:5]
T=[]
for i in range(256):
    c=i<<24
    for _ in range(8): c=((c<<1)^0x04C10DB7)&0xffffffff if c&0x80000000 else (c<<1)&0xffffffff
    T.append(c)
def crc32(b):
    a=0
    for x in b: a=((a<<8)&0xffffffff)^T[(a>>24)^x]
    return a
d=bytearray(open(tmpl,'rb').read())
assert d[:4]==b'LDR ' and crc32(d[:-4])==struct.unpack('<I',d[-4:])[0]; print('template CRC ok')
def ents(off,cnt):
    r=[]
    for k in range(cnt):
        eo=off+k*0x39; name=d[eo+5:eo+45].decode('utf-16le').rstrip('\0')
        doff,dsz,dly=struct.unpack('<III',d[eo+45:eo+57]); r.append((name,eo,doff,dsz))
    return r
e471=ents(struct.unpack('<I',d[0x1a:0x1e])[0],d[0x19]); e472=ents(struct.unpack('<I',d[0x20:0x24])[0],d[0x1f])
(hn,_,hoff,hsz),(dn,deo,doff,dsz)=e471; (pn,peo,poff,psz)=e472[0]
assert hn=='UsbHead' and hsz==2048
def put(eo,off,size,blob,newname):
    assert len(blob)<=size, (newname,len(blob),size)
    d[off:off+size]=blob+b'\0'*(size-len(blob))
    nm=newname.encode('utf-16le')[:40]; d[eo+5:eo+45]=nm+b'\0'*(40-len(nm))
ddr=open(ddr_p,'rb').read(); plug=open(plug_p,'rb').read()
put(deo,doff,dsz,ddr,'rk3566_ddr_1056MHz_v1.26')
put(peo,poff,psz,plug,'rk356x_usbplug_v1.17_nolimit')
h=bytearray(d[hoff:hoff+2048])
# 映像表：0x78 起每筆 0x58；offset/size 以 512 sectors（相對 UsbHead 起點）
for i,(off,size) in enumerate(((doff,dsz),(poff,psz))):
    b=0x78+i*0x58
    o,s=struct.unpack('<HH',h[b:b+4])
    assert o*512==off-hoff and s*512==size, ('layout',i,o,s)
    h[b+0x18:b+0x38]=hashlib.sha256(d[off:off+size]).digest()
h[0x600:0x620]=hashlib.sha256(h[:0x600]).digest()
d[hoff:hoff+2048]=h
d[-4:]=struct.pack('<I',crc32(d[:-4]))
open(out,'wb').write(d)
# ---- 驗證 ----
v=open(out,'rb').read(); vh=v[hoff:hoff+2048]
assert crc32(v[:-4])==struct.unpack('<I',v[-4:])[0]
assert v[doff:doff+len(ddr)]==ddr and v[poff:poff+len(plug)]==plug
for i,(off,size) in enumerate(((doff,dsz),(poff,psz))):
    assert vh[0x78+i*0x58+0x18:0x78+i*0x58+0x38]==hashlib.sha256(v[off:off+size]).digest()
assert vh[0x600:0x620]==hashlib.sha256(vh[:0x600]).digest()
assert v[poff+0xa0a4:poff+0xa0a8]==bytes.fromhex('1f2003d5') and v[poff+0xa1a4:poff+0xa1a8]==bytes.fromhex('1f2003d5')
print('ALL CHECKS PASS; entries:',[e[0] for e in ents(struct.unpack('<I',v[0x1a:0x1e])[0],v[0x19])+ents(struct.unpack('<I',v[0x20:0x24])[0],v[0x1f])])
print('sha256',hashlib.sha256(v).hexdigest())
