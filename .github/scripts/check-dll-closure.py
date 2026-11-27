# SPDX-License-Identifier: GPL-2.0-or-later
"""校验 MSI collect 目录的 DLL 依赖闭包（存在性 + 入口点）。

遍历目录内所有 .exe/.dll 的 PE 导入表：
  1. 被导入的 DLL 必须在 collect 目录内或 C:\\Windows\\System32
     （api-ms-/ext-ms- 虚拟契约除外）；
  2. 对 collect 目录内的 DLL，按名导入的函数必须真实存在于对方导出表
     （run11 教训：KF6Archive 按 xz 5.8.4 构建需要 lzma_lzip_decoder，
     包里却是 xz 5.2.3 的 liblzma——DLL 在、入口点不在，0xC0000139）。

不用 pefile：其导出解析有 MAX_SYMBOL_EXPORT_COUNT=8192 上限，Qt6Core
这种 8400+ 导出的 DLL 会被截断误报，故用 struct 手工解析。

用法: python check-dll-closure.py <collect-dir>
"""
import os
import struct
import sys

SYSTEM32 = os.path.join(os.environ.get("SystemRoot", r"C:\Windows"), "System32")


def parse_pe(path):
    """返回 (exports:set[str], imports:list[(dll_lower, name|None)])。非 PE 文件返回 None。"""
    with open(path, "rb") as fh:
        data = fh.read()
    if data[:2] != b"MZ":
        return None
    pe_off = struct.unpack_from("<I", data, 0x3C)[0]
    if data[pe_off:pe_off + 4] != b"PE\0\0":
        return None
    coff = pe_off + 4
    nsec = struct.unpack_from("<H", data, coff + 2)[0]
    opt = coff + 20
    magic = struct.unpack_from("<H", data, opt)[0]
    dd_off = opt + (112 if magic == 0x20B else 96)
    exp_rva = struct.unpack_from("<I", data, dd_off)[0]
    imp_rva = struct.unpack_from("<I", data, dd_off + 8)[0]
    sec_off = opt + struct.unpack_from("<H", data, coff + 16)[0]
    secs = []
    for i in range(nsec):
        o = sec_off + 40 * i
        vsize, vaddr, rsize, roff = struct.unpack_from("<IIII", data, o + 8)
        secs.append((vaddr, max(vsize, rsize), roff))

    def r2o(rva):
        for vaddr, size, roff in secs:
            if vaddr <= rva < vaddr + size:
                return roff + rva - vaddr
        return None

    def cstr(o):
        return data[o:data.index(b"\0", o)].decode(errors="replace")

    exports = set()
    if exp_rva:
        eo = r2o(exp_rva)
        nnames = struct.unpack_from("<I", data, eo + 24)[0]
        addr_names = struct.unpack_from("<I", data, eo + 32)[0]
        no = r2o(addr_names)
        for i in range(nnames):
            exports.add(cstr(r2o(struct.unpack_from("<I", data, no + 4 * i)[0])))

    imports = []
    if imp_rva:
        io = r2o(imp_rva)
        fmt, sz = ("<Q", 8) if magic == 0x20B else ("<I", 4)
        ordflag = 1 << (63 if magic == 0x20B else 31)
        while True:
            _oft, _ts, _fwd, name_rva, ft = struct.unpack_from("<IIIII", data, io)
            if name_rva == 0:
                break
            dll = cstr(r2o(name_rva)).lower()
            to = r2o(_oft or ft)
            while True:
                val = struct.unpack_from(fmt, data, to)[0]
                if val == 0:
                    break
                if not (val & ordflag):
                    imports.append((dll, cstr(r2o(val & 0x7FFFFFFF) + 2)))
                to += sz
            io += 20
    return exports, imports


def main() -> int:
    stage = sys.argv[1]
    pes = {}      # 文件名 -> imports
    exports = {}  # dll 名(小写) -> 导出集合（stage 内）
    for root, _dirs, files in os.walk(stage):
        for f in files:
            if not f.lower().endswith((".dll", ".exe")):
                continue
            parsed = parse_pe(os.path.join(root, f))
            if parsed is None:
                continue
            exp, imp = parsed
            pes[f] = imp
            if f.lower().endswith(".dll"):
                exports[f.lower()] = exp

    sys_exports_cache = {}

    def system_has(dll, name):
        if name is None:
            return os.path.exists(os.path.join(SYSTEM32, dll))
        if dll not in sys_exports_cache:
            path = os.path.join(SYSTEM32, dll)
            parsed = parse_pe(path) if os.path.exists(path) else None
            sys_exports_cache[dll] = parsed[0] if parsed else None
        exp = sys_exports_cache[dll]
        return exp is not None and name in exp

    missing_dll = {}
    missing_entry = {}
    for f, imps in pes.items():
        for dll, name in imps:
            if dll.startswith(("api-ms-", "ext-ms-")):
                continue
            if dll in exports:
                if name is not None and name not in exports[dll]:
                    missing_entry.setdefault((dll, name), set()).add(f)
            elif not system_has(dll, name):
                if os.path.exists(os.path.join(SYSTEM32, dll)):
                    missing_entry.setdefault((dll, name), set()).add(f)
                else:
                    missing_dll.setdefault(dll, set()).add(f)

    rc = 0
    if missing_dll:
        print("::error::缺失 DLL（stage 与 System32 都没有）：")
        for dll, users in sorted(missing_dll.items()):
            print(f"  {dll}  <- 被 {', '.join(sorted(users)[:5])} 引用")
        rc = 1
    if missing_entry:
        print("::error::入口点缺失（DLL 在但导出表没有该函数，版本不匹配）：")
        for (dll, name), users in sorted(missing_entry.items()):
            print(f"  {dll}!{name}  <- 被 {', '.join(sorted(users)[:5])} 引用")
        rc = 1
    if rc == 0:
        print(f"DLL closure OK（{len(pes)} 个 PE，含入口点校验）")
    return rc


if __name__ == "__main__":
    sys.exit(main())
