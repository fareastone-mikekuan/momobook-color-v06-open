# 解除 Rockchip 官方 rk356x_usbplug_v1.17.bin 的 32MiB 讀取上限
#
# 原廠 usbplug 對 LBA >= 0x10000（32MiB）的讀取會跳去把緩衝區填成 0xCC，
# 導致讀不出 boot_a / boot_b。這裡只改 8 個位元組：
#   offset 0xa0a4、0xa1a4 的 b.hs（超限分支）→ AArch64 NOP (1f 20 03 d5)
#
# 用法：python patch_usbplug.py rk356x_usbplug_v1.17.bin rk356x_usbplug_v1.17_nolimit.bin
# 輸入檔請自行從 github.com/rockchip-linux/rkbin 下載（bin/rk35/），本專案不轉散布 Rockchip 的二進位檔。
#   https://github.com/rockchip-linux/rkbin/raw/3e288fe814e059dd06833495f845cab04ac20a5c/bin/rk35/rk356x_usbplug_v1.17.bin
import hashlib, sys

SRC_SHA256 = "4038b7857b840f539760decc0daf1601b8ff61cc17798101e93b11128a7f333e"
OUT_SHA256 = "56d59b1cb32129a0f2516a4a6e04fa7baa7a108673bbfcd15e732a56e1031053"
OFFSETS = (0xA0A4, 0xA1A4)
NOP = bytes.fromhex("1f2003d5")

src, out = sys.argv[1:3]
d = bytearray(open(src, "rb").read())
h = hashlib.sha256(d).hexdigest()
if h != SRC_SHA256:
    sys.exit(f"輸入檔不是官方 rk356x_usbplug_v1.17.bin（sha256={h}），停止。")

for off in OFFSETS:
    ins = int.from_bytes(d[off:off + 4], "little")
    # b.cond 的編碼：0x54 開頭、bit4=0；cond=0b0010 是 HS(CS)
    if (ins & 0xFF000010) != 0x54000000 or (ins & 0xF) != 0x2:
        sys.exit(f"0x{off:x} 不是預期的 b.hs 指令（0x{ins:08x}），停止。")
    d[off:off + 4] = NOP

h = hashlib.sha256(d).hexdigest()
if h != OUT_SHA256:
    sys.exit(f"輸出雜湊不符（{h}），停止。")
open(out, "wb").write(d)
print("OK", out, h)
