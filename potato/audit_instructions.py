#!/usr/bin/env python3
"""Audit compiled Potato Engine binaries for forbidden x86 instructions.

Target CPU: Intel Core 2 Duo E8500 (SSE4.1 maximum).
Forbidden in unconditionally executed code: AVX/VEX instructions, SSE4.2 (POPCNT, CRC32,
PCMPxSTRx, PCMPGTQ), BMI1/BMI2, FMA, etc.

Note: VEX instructions starting with 'v' are counted explicitly; legacy non-VEX user-mode
mnemonics starting with 'v' (verr/verw) are reported separately and allowed.

Expected CPUID-gated multiversioning hits in full builds (never executed on E8500):
- thirdparty/zstd DYNAMIC_BMI2 `*_bmi2` functions (shlx/shrx/bzhi/andn/rorx/sarx/lzcnt/tzcnt):
  dispatched only when `ZSTD_cpuSupportsBmi2()` CPUID leaf 7 EBX bit 8 is set (STATIC_BMI2=0).
- thirdparty/meshoptimizer `vertexcodec.cpp` `__attribute__((target("ssse3,popcnt")))` decoders:
  dispatched only when CPUID reports both SSSE3 and POPCNT.

Static instruction counts alone do not distinguish dispatched vs unconditional code;
Potato Engine validates execution under QEMU `-cpu Penryn-v1` (SSE4.1 only, no SSE4.2/POPCNT/AVX/BMI).
"""
import argparse
import collections
import re
import subprocess
import sys

LINE_RE = re.compile(r"^\s*([0-9a-f]+):\s+([a-z0-9_.]+)\s*(.*)$", re.IGNORECASE)
FUNC_RE = re.compile(r"^([0-9a-f]+)\s+<([^>]+)>:\s*$")


def audit(binary, objdump_bin, top_n=25):
    proc = subprocess.Popen(
        [objdump_bin, "-d", "-M", "intel", "--no-show-raw-insn", binary],
        stdout=subprocess.PIPE,
        text=True,
        errors="replace",
        bufsize=1024 * 1024,
    )
    forbidden = collections.Counter()
    samples = collections.defaultdict(list)
    non_vex_v = collections.Counter()
    current_func = "<entry>"
    total_insns = 0

    for line in proc.stdout:
        fmatch = FUNC_RE.match(line.strip())
        if fmatch:
            current_func = fmatch.group(2)
            continue
        m = LINE_RE.match(line)
        if not m:
            continue
        addr, mnem, ops = m.groups()
        mnem = mnem.lower()
        total_insns += 1
        reason = None
        if mnem in ("verr", "verw"):
            non_vex_v[mnem] += 1
        elif mnem.startswith("v"):
            reason = "AVX/VEX"
        elif mnem in ("popcnt", "crc32", "pcmpestrm", "pcmpestri", "pcmpistrm", "pcmpistri", "pcmpgtq"):
            reason = "SSE4.2/POPCNT"
        elif mnem in ("andn", "bextr", "blsi", "blsmsk", "blsr", "bzhi", "mulx", "pdep", "pext", "rorx", "sarx", "shlx", "shrx", "shrx", "lzcnt", "tzcnt", "movbe", "adcx", "adox"):
            # Note: BLSI etc. only BMI if VEX; legacy names listed are BMI1/BMI2 encodings.
            reason = "BMI/other post-Core2"

        if reason:
            forbidden[(reason, mnem)] += 1
            key = (reason, mnem)
            if len(samples[key]) < top_n:
                samples[key].append(f"0x{addr} <{current_func}> {mnem} {ops}")

    rc = proc.wait()
    if rc != 0:
        print(f"objdump failed with exit code {rc}", file=sys.stderr)
        return 2

    total_forbidden = sum(forbidden.values())
    print(f"Binary: {binary}")
    print(f"Total decoded instructions: {total_insns}")
    print(f"Forbidden instruction occurrences: {total_forbidden}")
    print(f"Non-VEX 'v' mnemonics (allowed legacy instructions): {dict(non_vex_v)}")
    if forbidden:
        for (reason, mnem), count in sorted(forbidden.items()):
            print(f"\n[{reason}] {mnem}: {count}")
            for s in samples[(reason, mnem)][:8]:
                print(f"    {s}")
    return 0


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("binary")
    ap.add_argument("--objdump", default="objdump")
    args = ap.parse_args()
    sys.exit(audit(args.binary, args.objdump))
