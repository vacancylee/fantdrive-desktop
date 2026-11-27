# SPDX-License-Identifier: GPL-2.0-or-later
"""校验 MSI collect 目录的 DLL 依赖闭包。

遍历目录内所有 .exe/.dll 的 PE 导入表，每个被导入的 DLL 必须满足其一：
  1. 在 collect 目录内（含子目录）；
  2. 在构建机的 C:\\Windows\\System32（视为系统组件，目标机器同样有）；
  3. 是 api-ms-/ext-ms- 前缀的虚拟契约 DLL。

run8 教训：Qt6Gui.dll 依赖 harfbuzz.dll，收集脚本误拷 harfbuzz-cairo.dll，
装出来 0xC0000135 启动即崩——本脚本在打包前拦住这类问题。

用法: python check-dll-closure.py <collect-dir>
"""
import os
import sys

import pefile

SYSTEM32 = os.path.join(os.environ.get("SystemRoot", r"C:\Windows"), "System32")


def main() -> int:
    stage = sys.argv[1]
    have = set()
    for root, _dirs, files in os.walk(stage):
        for f in files:
            have.add(f.lower())

    missing = {}
    for root, _dirs, files in os.walk(stage):
        for f in files:
            if not f.lower().endswith((".dll", ".exe")):
                continue
            path = os.path.join(root, f)
            try:
                pe = pefile.PE(path, fast_load=True)
                pe.parse_data_directories([1])  # IMPORT only
            except Exception:
                continue
            for entry in getattr(pe, "DIRECTORY_ENTRY_IMPORT", []):
                name = entry.dll.decode().lower()
                if name.startswith(("api-ms-", "ext-ms-")):
                    continue
                if name in have:
                    continue
                if os.path.exists(os.path.join(SYSTEM32, name)):
                    continue
                missing.setdefault(name, set()).add(f)

    if missing:
        print("::error::DLL 依赖闭包不完整，以下导入无法解析：")
        for name, users in sorted(missing.items()):
            print(f"  {name}  <- 被 {', '.join(sorted(users)[:5])} 引用")
        return 1
    print(f"DLL closure OK ({len(have)} files in stage)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
