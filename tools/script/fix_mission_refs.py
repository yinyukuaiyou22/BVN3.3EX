#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""fix_mission_refs.py — 修复主包 mission.xml 中历史失效的 fighter / map 引用。

策略：
  - fighter: 先精确/模糊匹配到现有 id；匹配不到的按 design 组内高频有效角色替换
  - map: 用语义相近的现有地图 id 替换
  - 关卡数量、design 结构、其他属性保持不变

用法:
  py -3 -X utf8 -E -s tools/script/fix_mission_refs.py --dry-run
  py -3 -X utf8 -E -s tools/script/fix_mission_refs.py --write
"""
import argparse
import difflib
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(r"E:\BaiduNetdiskDownload\BVNY")
CFG = ROOT / "tools" / "Test" / "assets" / "config"
MISSION = CFG / "mission.xml"

# 地图语义替换
MAP_FIX = {
    "宇智波村": "宇智波祖地",
    "木叶村": "木叶村1",
    "森林": "木叶森林",
    "楼顶": "木叶村2",
    "温泉": "练习场",
    "瀑布": "瀑布1",
    "雾影村": "雨隐村",
    "鸣人桥": "鸣人大桥",
}


def norm(s):
    return re.sub(r'[\s「」『』（）()\[\]·.・]', "", s)


# 角色系关键字 -> 主包中该角色系的优先替代（按优先级）
ROLE_KEYS = [
    ("千年血战", ["「千年血战」更木.剑八（和道）", "「千年血战」黑崎.一护（星空）"]),
    ("黑崎", ["黑崎·一护（林海）", "黑崎一护·卍解（和道）"]),
    ("一护", ["黑崎·一护（林海）", "黑崎一护·卍解（和道）"]),
    ("斩月", ["天锁斩月（服熊）"]),
    ("白一护", ["白一护（空之轨迹）"]),
    ("蓝染", ["蓝染·惣右介（歆）"]),
    ("剑八", ["更木·剑八（服熊）"]),
    ("白哉", ["朽木·白哉（林海）"]),
    ("露琪亚", ["露琪亚优化重置（空之轨迹）"]),
    ("雨龙", ["雨龙（玲）"]),
    ("恋次", ["恋次（玲）"]),
    ("市丸", ["市丸·银 卍解（朽木zg）"]),
    ("银 卍解", ["银 卍解（泽仁）"]),
    ("斑", ["宇智波斑·秽土转生（星空）"]),
    ("带土", ["少年 带土（腐竹）"]),
    ("阿飞", ["神秘面具男（腐竹）"]),
    ("鼬", ["「须佐能乎」宇智波·鼬（和道）"]),
    ("佐助", ["[终末之谷]宇智波.佐助（和道）"]),
    ("鸣人", ["漩涡·鸣人·九尾查克拉（星空）"]),
    ("卡卡西", ["旗木·卡卡西「须佐能乎」（和道）"]),
    ("水门", ["水门（御狐）"]),
    ("佩恩", ["佩恩（四次元）"]),
    ("我爱罗", ["woailuo_tx"]),
    ("兜", ["药师兜"]),
    ("自来也", ["吃吃自来也"]),
    ("宁次", ["【疾风传】日向·宁次（粉红章鱼头）"]),
    ("佐井", ["zj"]),
    ("樱", ["zxbhy"]),
    ("奇拉比", ["qilabi_tx"]),
    ("迪达拉", ["didala_ht"]),
    ("鬼鲛", ["gsguijiao"]),
    ("蝎", ["xie"]),
    ("飞段", ["fd"]),
    ("角都", ["jiaodu"]),
    ("长门", ["cmsn"]),
    ("小南", ["xiaonan_xiao"]),
    ("纲手", ["bhgangshou_tx"]),
    ("扉间", ["fj"]),
    ("柱间", ["千手柱间·秽土转生(FFFY)"]),
    ("五条", ["五条悟"]),
    ("炭治郎", ["灶门.炭治郎（星空）"]),
    ("承太郎", ["承太郎（无人的回忆）"]),
    ("DIO", ["迪奥 超越天堂（服熊）"]),
    ("迪奥", ["迪奥 超越天堂（服熊）"]),
    ("阿尔托莉雅", ["阿尔托莉雅（腐竹）"]),
    ("蕾米莉亚", ["蕾米莉亚·斯卡蕾特（流光）"]),
    ("琪露诺", ["琪露诺（猫猫）"]),
    ("爱丽丝", ["爱丽丝·玛格特洛依德 脱胎换骨（BearBrine）"]),
    ("咲夜", ["十六夜·咲夜（御狐）"]),
    ("早苗", ["东风谷·早苗（御狐）"]),
    ("幽香", ["风见·幽香（御狐）"]),
    ("美铃", ["红美铃（御狐）"]),
    ("剑心", ["绯村.剑心 拔刀斋（和道）"]),
    ("八神", ["八神（永恒飘逸）"]),
    ("路飞", ["[五档路飞]尼卡（四次元）"]),
    ("孙悟空", ["孙悟空·齐天大圣（天双）"]),
    ("银时", ["坂田·银时"]),
    ("一方通行", ["一方通行"]),
    ("利威尔", ["利威尔"]),
    ("维吉尔", ["维吉尔"]),
    ("但丁", ["但丁"]),
    ("龙卷", ["战栗的龙卷"]),
    ("乔巴", ["乔巴"]),
    ("山治", ["山治"]),
    ("真三", ["黑崎·一护真三合一卍解[千年血战篇]"]),
]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--write", action="store_true")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    if not (a.write or a.dry_run):
        ap.error("请给 --dry-run 或 --write")

    ft = (CFG / "fighter.xml").read_text(encoding="utf-8", newline="")
    mt = (CFG / "map.xml").read_text(encoding="utf-8", newline="")
    fids = re.findall(r'<fighter\s+id="([^"]*)"', ft)
    fidset = set(fids)
    mids = set(re.findall(r'<map\s+id="([^"]*)"', mt))
    norm_map = {}
    for f in fids:
        norm_map.setdefault(norm(f), f)

    t = MISSION.read_text(encoding="utf-8", newline="")
    # 各 design 组内有效角色频次（用于兜底替换）
    groups = []
    for m in re.finditer(r'(<design\b[^>]*>)([\s\S]*?)(</design>)', t):
        sts = re.findall(r'<stage\b([^>]*)/>', m.group(2))
        pool = Counter()
        for st in sts:
            f = (re.search(r'fighter="([^"]*)"', st) or [None, ""])[1]
            for x in f.split(","):
                if x.strip() in fidset:
                    pool[x.strip()] += 1
        groups.append([m.group(1), m.group(2), m.group(3), pool])

    fixed_f = {}
    total_bad = 0
    for gi, (_, body, _, pool) in enumerate(groups):
        # 排除 random 类占位，取真实角色里的高频者作兜底
        real_pool = [(k, v) for k, v in pool.most_common() if k not in ("random", "random_bleach", "random_naruto")]
        default = real_pool[0][0] if real_pool else (fids[0] if fids else "")
        for st in re.findall(r'<stage\b([^>]*)/>', body):
            f = (re.search(r'fighter="([^"]*)"', st) or [None, ""])[1]
            for x in f.split(","):
                x = x.strip()
                if not x or x in fidset:
                    continue
                total_bad += 1
                if x in fixed_f:
                    continue
                n = norm(x)
                if n in norm_map:
                    fixed_f[x] = norm_map[n]
                    continue
                cand = [(f2, difflib.SequenceMatcher(None, n, norm(f2)).ratio()) for f2 in fids]
                cand = [c for c in cand if c[1] > 0.82]
                if cand:
                    cand.sort(key=lambda z: -z[1])
                    fixed_f[x] = cand[0][0]
                    continue
                # 角色系关键字映射（同角色的其他版本）
                hit = None
                for key, reps in ROLE_KEYS:
                    if key in x:
                        for r in reps:
                            if r in fidset:
                                hit = r
                                break
                        if hit:
                            break
                fixed_f[x] = hit if hit else default  # 兜底：该组高频有效角色

    print("=" * 72)
    print(f"失效 fighter 引用 {total_bad} 处，唯一 id {len(fixed_f)} 个")
    print(f"地图替换规则 {len(MAP_FIX)} 条")
    examples = list(fixed_f.items())
    for k, v in examples[:20]:
        print(f"  {k} -> {v}")
    if len(examples) > 20:
        print(f"  ... 其余 {len(examples)-20} 条")
    print("=" * 72)

    if not a.write:
        print("[dry-run] 未写入。")
        return 0

    def fix_stage(st):
        def repl_f(m):
            names = [x.strip() for x in m.group(1).split(",")]
            names = [fixed_f.get(x, x) for x in names]
            return 'fighter="%s"' % ",".join(names)
        st = re.sub(r'fighter="([^"]*)"', repl_f, st)
        def repl_m(m):
            v = m.group(1).strip()
            return 'map="%s"' % MAP_FIX.get(v, v)
        st = re.sub(r'map="([^"]*)"', repl_m, st)
        return st

    def fix_body(body):
        return re.sub(r'(<stage\b)([^>]*)(/>)',
                      lambda m: m.group(1) + fix_stage(m.group(2)) + m.group(3), body)

    new = re.sub(r'(<design\b[^>]*>)([\s\S]*?)(</design>)',
                 lambda m: m.group(1) + fix_body(m.group(2)) + m.group(3), t)
    # 验证：无失效引用
    bad_f = set(); bad_m = set()
    for st in re.findall(r'<stage\b([^>]*)/>', new):
        f = (re.search(r'fighter="([^"]*)"', st) or [None, ""])[1]
        m = (re.search(r'map="([^"]*)"', st) or [None, ""])[1]
        for x in f.split(","):
            if x.strip() and x.strip() not in fidset:
                bad_f.add(x.strip())
        if m.strip() and m.strip() not in mids:
            bad_m.add(m.strip())
    print(f"[验证] 修复后失效 fighter={len(bad_f)} 失效 map={len(bad_m)}")
    if bad_f or bad_m:
        print("  FAIL，未写入"); return 2
    MISSION.write_text(new, encoding="utf-8", newline="")
    print(f"[写入完成] {MISSION}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
