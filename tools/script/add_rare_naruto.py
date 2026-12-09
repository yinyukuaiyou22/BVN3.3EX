#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""add_rare_naruto.py — 把精简包"完全没有"的经典火影角色从主包补入精简包。

原则：
  - 按角色维度"从无到有"：每个经典火影角色只挑 1 个版本（优先资源齐全、体积小）
  - 排除精简包已登记的角色；避开被误标 ct=1 的死神角色
  - 只选主包里 file + 4 张 face + bgm 全部存在的角色（保证图片/BGM 不缺）
  - 总量受 3.85GB(十进制) 上限约束

用法:
  py -3 -X utf8 -E -s tools/script/add_rare_naruto.py --dry-run
  py -3 -X utf8 -E -s tools/script/add_rare_naruto.py --write
"""
import argparse
import re
import shutil
import sys
from pathlib import Path

ROOT = Path(r"E:\BaiduNetdiskDownload\BVNY")
TEST = ROOT / "tools" / "Test"
MAIN = TEST / "assets"
SLIM = TEST / "assets_slim"
CFG_MAIN = MAIN / "config"
CFG_SLIM = SLIM / "config"
GB85 = 3_850_000_000
FACE_KEYS = ("url", "big_url", "bar_url", "win_url")

# 经典火影角色 -> 主包候选 id（按优先级，取第一个资源齐全且精简包没有的）
# 只列"角色维度精简包完全没有"的；每个角色挑 1 个主流/小巧版本
CANDIDATES = [
    ("奈良鹿丸", ["luwan"]),
    ("犬冢牙", ["ya"]),
    ("秋道丁次", ["dc"]),
    ("油女志乃", ["zhinai"]),
    ("日向雏田", ["chutian"]),
    ("日向宁次", ["吃吃宁次"]),
    ("山中井野", ["szjy"]),
    ("手鞠", ["temari_ym"]),
    ("春野樱", ["zxbhy", "sakura_baihao"]),
    ("蝎", ["xie", "xieb"]),
    ("飞段", ["fd", "feiduan2"]),
    ("角都", ["jiaodu"]),
    ("长门", ["cmsn", "xcm"]),
    ("小南", ["xiaonan_xiao"]),
    ("干柿鬼鲛", ["gsguijiao"]),
    ("迪达拉", ["didala_ht"]),
    ("纲手", ["bhgangshou_tx"]),
    ("自来也", ["jly_tx", "吃吃自来也"]),
    ("千手扉间", ["fj", "feijian_tx", "erdai"]),
    ("佐井", ["zj"]),
    ("重吾", ["zw"]),
    ("鬼灯水月", ["shuiyue"]),
    ("君麻吕", ["zyjml"]),
    ("宇智波止水", ["zhishui_tx"]),
    ("大野木(土影)", ["dayemu_rjdz", "wu_tx"]),
    ("照美冥(水影)", ["zhaomeiming"]),
    ("四代雷影", ["ai雷影"]),
    ("鬼灯幻月", ["gdhy"]),
    ("奇拉比", ["qilabi_tx"]),
    ("我爱罗(忍界大战)", ["woailuo_tx"]),
    ("二尾由木人", ["erwei"]),
    ("三尾矢仓", ["三尾矢仓"]),
    ("五尾汉", ["han"]),
    ("六尾羽高", ["yvgao"]),
    ("大筒木桃式", ["taoshi"]),
    ("大筒木辉夜", ["hy"]),
    ("漩涡博人", ["boruto_brz"]),
    ("猿飞木叶丸", ["muyewan_brz"]),
    ("桃地再不斩", ["zbz", "zabuza"]),
    ("半藏", ["bz"]),
    ("千代", ["qiandai"]),
    ("绝", ["绝"]),
    ("白", ["bai_ws"]),
    ("三船", ["3chuan"]),
    ("多由也", ["dyy"]),
    ("叶仓", ["yecang"]),
]


def tags(block, tag):
    m = re.search(r"<" + tag + r"\b([^>]*)/?>", block)
    return dict(re.findall(r'([\w_]+)="([^"]*)"', m.group(1))) if m else {}


def parse(xml):
    out = {}
    for m in re.finditer(r"<fighter\b[\s\S]*?</fighter>", xml):
        blk = m.group(0)
        fid = re.search(r'<fighter\s+id="([^"]*)"', blk).group(1)
        f = tags(blk, "file").get("url", "")
        face = tags(blk, "face")
        faces = [face[k] for k in FACE_KEYS if face.get(k)]
        bgm = tags(blk, "bgm").get("url", "")
        out[fid] = dict(id=fid, file=f, faces=faces, bgm=bgm, block=blk,
                        ct=(re.search(r'comic_type="([^"]*)"', blk) or [None, "?"])[1])
    return out


def real(base, url):
    return base / url.replace("assets/", "", 1) if url else None


def isfile(base, url):
    p = real(base, url)
    return bool(p and p.is_file())


def urls_of(e):
    return [u for u in [e["file"]] + e["faces"] + [e["bgm"]] if u]


def copy_url(url):
    s = real(MAIN, url)
    if not s or not s.is_file():
        return False
    t = real(SLIM, url)
    t.parent.mkdir(parents=True, exist_ok=True)
    if t.exists() and t.read_bytes() == s.read_bytes():
        return False
    shutil.copy2(s, t)
    return True


def insert_before(xml, close, blocks):
    return xml.replace(close, "\n\n".join("\t" + b for b in blocks) + "\n" + close, 1)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--write", action="store_true")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    if not (a.write or a.dry_run):
        ap.error("请给 --dry-run 或 --write")

    main_f = parse((CFG_MAIN / "fighter.xml").read_text(encoding="utf-8", newline=""))
    slim_f = parse((CFG_SLIM / "fighter.xml").read_text(encoding="utf-8", newline=""))

    picked, skipped = [], []
    for role, ids in CANDIDATES:
        # 精简包已有任一版本则该角色不算"没有"，跳过
        if any(i in slim_f for i in ids):
            skipped.append((role, "精简包已有 " + ",".join(i for i in ids if i in slim_f)))
            continue
        chosen = None
        for i in ids:
            e = main_f.get(i)
            if not e:
                continue
            # 资源齐全校验
            if all(isfile(MAIN, u) for u in urls_of(e)):
                chosen = e
                break
        if chosen is None:
            skipped.append((role, "主包无资源齐全的版本 " + ",".join(ids)))
        else:
            picked.append((role, chosen))

    cur = sum(p.stat().st_size for p in SLIM.rglob("*") if p.is_file())
    budget = GB85 - cur
    print("=" * 72)
    print(f"精简包当前 {cur/1e9:.3f} GB，预算 {budget/1048576:.1f} MB")
    print(f"候选经典火影角色 {len(CANDIDATES)} 个 → 可补 {len(picked)}，跳过 {len(skipped)}")
    total_add = 0
    for role, e in picked:
        sz = sum((real(MAIN, u).stat().st_size for u in urls_of(e) if isfile(MAIN, u)))
        total_add += sz
        print(f"  + {role:<14} {e['id']:<12} ct={e['ct']:<3} {sz/1048576:6.1f}MB")
    print("-" * 72)
    print(f"新增合计 {total_add/1048576:.1f} MB；预计总量 {(cur+total_add)/1e9:.3f} GB / 3.85GB")
    if skipped:
        print("\n[跳过]")
        for role, why in skipped:
            print(f"  - {role:<14} {why}")
    print("=" * 72)

    if not a.write:
        print("[dry-run] 未写入。")
        return 0
    if cur + total_add > GB85:
        print("❌ 超 3.85GB 上限， abort"); return 2

    n = 0
    for _, e in picked:
        for u in urls_of(e):
            if copy_url(u):
                n += 1
    st = (CFG_SLIM / "select.xml").read_text(encoding="utf-8", newline="")
    ids = [e["id"] for _, e in picked]
    rows = []
    offs = ["-140,0", "-281,0", "-419,0", "-559,0"]
    for i in range(0, len(ids), 5):
        chunk = ids[i:i+5]
        lines = ['\t\t<row offset="435,0">', '\t\t\t<item>%s</item>' % chunk[0]]
        for j in range(1, 5):
            txt = chunk[j] if j < len(chunk) else ""
            lines.append('\t\t\t<item offset="%s">%s</item>' % (offs[j-1], txt))
        lines.append("\t\t</row>")
        rows.append("\n".join(lines))
    if rows:
        st = st.replace("</char_list>", "\n".join(rows) + "\n\t</char_list>", 1)
    ft = (CFG_SLIM / "fighter.xml").read_text(encoding="utf-8", newline="")
    (CFG_SLIM / "fighter.xml").write_text(insert_before(ft, "</fighter_config>", [e["block"] for _, e in picked]), encoding="utf-8", newline="")
    (CFG_SLIM / "select.xml").write_text(st, encoding="utf-8", newline="")
    final = sum(p.stat().st_size for p in SLIM.rglob("*") if p.is_file())
    print(f"[写入完成] 拷贝 {n} 个文件；fighter+{len(picked)}；精简包 {final/1e9:.3f} GB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
