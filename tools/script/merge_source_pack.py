#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""merge_source_pack.py — 把嵌套老包(assets/assets)的资源并入主包 assets，并支持精简包增量。

阶段:
  main : 源包辅助/地图/角色(NEW) -> 主包，写 fighter/assist/map/select 配置
  slim : 主包里的蓝灵梦 + 非火影新角色 + 新地图 -> 精简包(受 3.85GB 上限)

用法:
  python -I tools/script/merge_source_pack.py --phase main --dry-run
  python -I tools/script/merge_source_pack.py --phase main --write
  python -I tools/script/merge_source_pack.py --phase slim --dry-run
  python -I tools/script/merge_source_pack.py --phase slim --write
"""
import argparse
import hashlib
import json
import re
import shutil
import sys
from pathlib import Path

ROOT = Path(r"E:\BaiduNetdiskDownload\BVNY")
TEST = ROOT / "tools" / "Test"
SRC = TEST / "assets" / "assets"          # 嵌套老包（源）
MAIN = TEST / "assets"                     # 大主包
SLIM = TEST / "assets_slim"                # 精简包
CFG_MAIN = MAIN / "config"
CFG_SRC = SRC / "config"
CFG_SLIM = SLIM / "config"

GB85 = 3_850_000_000                       # 3.85GB 十进制上限
FACE_KEYS = ("url", "big_url", "bar_url", "win_url")
_md5_cache = {}
_names = {}


def md5(p: Path) -> str:
    p = str(p)
    if p in _md5_cache:
        return _md5_cache[p]
    h = hashlib.md5()
    with open(p, "rb") as f:
        for c in iter(lambda: f.read(1 << 20), b""):
            h.update(c)
    _md5_cache[p] = h.hexdigest()
    return _md5_cache[p]


def build_names(base: Path, subs):
    """文件名 -> 路径列表（按类别限定）"""
    idx = {}
    for sub in subs:
        d = base / sub
        if not d.is_dir():
            continue
        for p in d.rglob("*"):
            if p.is_file():
                idx.setdefault((sub, p.name), []).append(p)
    return idx


def classify(src: Path, sub: str, names: dict):
    """NEW / SKIP(同md5) / CONFLICT(同名不同md5) / MISSING"""
    if not src.exists():
        return "MISSING", None
    cand = names.get((sub, src.name), [])
    if not cand:
        return "NEW", None
    sm = md5(src)
    for m in cand:
        if md5(m) == sm:
            return "SKIP", m
    return "CONFLICT", cand[0]


def tags(block: str, tag: str):
    m = re.search(r"<" + tag + r"\b([^>]*)/?>", block)
    return dict(re.findall(r'([\w_]+)="([^"]*)"', m.group(1))) if m else {}


def parse_fighters(xml: str):
    out = []
    for m in re.finditer(r"<fighter\b[\s\S]*?</fighter>", xml):
        blk = m.group(0)
        fid = re.search(r'<fighter\s+id="([^"]*)"', blk).group(1)
        name = (re.search(r'\bname="([^"]*)"', blk) or [None, fid])[1]
        ct = (re.search(r'comic_type="([^"]*)"', blk) or [None, "0"])[1]
        f = tags(blk, "file").get("url", "")
        face = tags(blk, "face")
        faces = [face[k] for k in FACE_KEYS if face.get(k)]
        bgm = tags(blk, "bgm").get("url", "")
        out.append(dict(id=fid, name=name, ct=ct, file=f, faces=faces, bgm=bgm, block=blk))
    return out


def parse_maps(xml: str):
    out = []
    for m in re.finditer(r"<map\b[\s\S]*?</map>", xml):
        blk = m.group(0)
        mid = re.search(r'<map\s+id="([^"]*)"', blk).group(1)
        name = (re.search(r'\bname="([^"]*)"', blk) or [None, mid])[1]
        f = tags(blk, "file").get("url", "")
        img = tags(blk, "img").get("url", "")
        bgm = tags(blk, "bgm").get("url", "")
        out.append(dict(id=mid, name=name, file=f, img=img, bgm=bgm, block=blk))
    return out


def real(base: Path, url: str):
    if not url:
        return None
    return base / url.replace("assets/", "", 1)


def size_of(base: Path, url: str) -> int:
    p = real(base, url)
    return p.stat().st_size if p and p.exists() else 0


def copy_url(base: Path, dstbase: Path, url: str, overwrite: bool = False):
    """默认不覆盖；overwrite=True 时仅覆盖（用于精简包内从主包更新为同版本）。"""
    if not url:
        return False
    s = real(base, url)
    if not s or not s.exists() or not s.is_file():
        return False
    t = real(dstbase, url)
    t.parent.mkdir(parents=True, exist_ok=True)
    if t.exists():
        if md5(t) == md5(s):
            return False
        if not overwrite:
            return False          # 同名不同 md5 → 冲突不覆盖
    shutil.copy2(s, t)
    return True


def insert_before(xml: str, close_tag: str, blocks):
    ins = "\n\n".join("\t" + b for b in blocks)
    return xml.replace(close_tag, ins + "\n" + close_tag, 1)


def phase_main(args):
    names = build_names(MAIN, ("fighter", "face", "map", "bgm"))
    src_f = parse_fighters((CFG_SRC / "fighter.xml").read_text(encoding="utf-8", newline=""))
    src_a = parse_fighters((CFG_SRC / "assist.xml").read_text(encoding="utf-8", newline=""))
    src_m = parse_maps((CFG_SRC / "map.xml").read_text(encoding="utf-8", newline=""))
    main_ftext = (CFG_MAIN / "fighter.xml").read_text(encoding="utf-8", newline="")
    main_ids = set(re.findall(r'<fighter\s+id="([^"]*)"', main_ftext))
    main_atext = (CFG_MAIN / "assist.xml").read_text(encoding="utf-8", newline="")
    main_aids = set(re.findall(r'<fighter\s+id="([^"]*)"', main_atext))
    main_mtext = (CFG_MAIN / "map.xml").read_text(encoding="utf-8", newline="")
    main_mids = set(re.findall(r'<map\s+id="([^"]*)"', main_mtext))

    def rep(entries, sub, existing_ids, label):
        """以「配置里是否已有该 id」为准；文件已存在但同 md5(SKIP)仍要登记配置，保证幂等。"""
        new, conflict, missing, dupid = [], [], [], []
        for e in entries:
            c, _ = classify(real(SRC, e["file"]), sub, names) if e["file"] else ("SKIP", None)  # 随机角色无 file，跳过
            if e["id"] in existing_ids:
                dupid.append(e)
            elif c == "CONFLICT":
                conflict.append(e)          # 同名不同 md5 → 冲突不覆盖，跳过
            elif c == "MISSING":
                missing.append(e)
            else:
                new.append(e)               # NEW 或 SKIP(文件在但同md5) → 都要登记配置
        print(f"  [{label}] 待登记 {len(new)} / 同名冲突(不覆盖) {len(conflict)} / "
              f"源缺文件 {len(missing)} / id已存在(不重复登记) {len(dupid)}")
        for e in conflict[:20]:
            print(f"      !冲突 {e['id']}  {e['file'].split('/')[-1]}")
        for e in dupid[:20]:
            print(f"      !已存在 {e['id']}")
        return new

    print("=" * 70)
    print("[主包合并] 源 =", SRC)
    nf = rep(src_f, "fighter", main_ids, "战斗角色 fighter.xml")
    na = rep(src_a, "fighter", main_aids, "辅助 assist.xml")
    nm = rep(src_m, "map", main_mids, "地图 map.xml")

    # 资源文件统计（新增条目的 file+faces+bgm / file+img+bgm）
    def files_of(entries, kind):
        fs = set()
        for e in entries:
            fs.add(e["file"])
            if kind == "fighter":
                fs.update(e["faces"])
            else:
                fs.add(e["img"])
            fs.add(e["bgm"])
        fs.discard("")
        return fs

    all_urls = {u for u in (files_of(nf, "fighter") | files_of(na, "fighter") | files_of(nm, "map"))
                if u and real(SRC, u).is_file()}
    add_bytes = sum(size_of(SRC, u) for u in all_urls)
    print(f"  新增资源文件 {len(all_urls)} 个，合计 {add_bytes/1048576:.1f} MB（含 face/bgm/map 缩略图）")
    print("=" * 70)

    if not args.write:
        print("[dry-run] 未写入任何文件。")
        return 0

    ncopy = 0
    for u in all_urls:
        if copy_url(SRC, MAIN, u):
            ncopy += 1
    # 配置
    (CFG_MAIN / "fighter.xml").write_text(insert_before(main_ftext, "</fighter_config>", [e["block"] for e in nf]), encoding="utf-8", newline="")
    (CFG_MAIN / "assist.xml").write_text(insert_before(main_atext, "</assist_config>", [e["block"] for e in na]), encoding="utf-8", newline="")
    (CFG_MAIN / "map.xml").write_text(insert_before(main_mtext, "</map_config>", [e["block"] for e in nm]), encoding="utf-8", newline="")
    # select.xml：保留现有行，追加新条目到 char_list / assist_list 末尾
    stext = (CFG_MAIN / "select.xml").read_text(encoding="utf-8", newline="")
    new_char_ids = [e["id"] for e in nf]
    new_assist_ids = [e["id"] for e in na]
    rows = []
    for i in range(0, len(new_char_ids), 5):
        chunk = new_char_ids[i:i + 5]
        lines = ['\t\t<row offset="435,0">', '\t\t\t<item>%s</item>' % chunk[0]]
        offs = ["-140,0", "-281,0", "-419,0", "-559,0"]
        for j in range(1, 5):
            txt = chunk[j] if j < len(chunk) else ""
            lines.append('\t\t\t<item offset="%s">%s</item>' % (offs[j - 1], txt))
        lines.append("\t\t</row>")
        rows.append("\n".join(lines))
    if rows:
        stext = stext.replace("</char_list>", "\n".join(rows) + "\n\t</char_list>", 1)
    arows = []
    for i in range(0, len(new_assist_ids), 5):
        chunk = new_assist_ids[i:i + 5]
        lines = ['\t\t<row offset="435,0">', '\t\t\t<item>%s</item>' % chunk[0]]
        offs = ["-140,0", "-281,0", "-419,0", "-559,0"]
        for j in range(1, 5):
            txt = chunk[j] if j < len(chunk) else ""
            lines.append('\t\t\t<item offset="%s">%s</item>' % (offs[j - 1], txt))
        lines.append("\t\t</row>")
        arows.append("\n".join(lines))
    if arows:
        stext = stext.replace("</assist_list>", "\n".join(arows) + "\n\t</assist_list>", 1)
    (CFG_MAIN / "select.xml").write_text(stext, encoding="utf-8", newline="")
    # 落盘 manifest：供 slim 阶段精确限定"本次新加入"的角色/地图/辅助
    # 累积合并（跨多次运行），避免崩溃重跑后丢失已登记条目
    mf = TEST / "merge_manifest.json"
    manifest = json.loads(mf.read_text(encoding="utf-8")) if mf.exists() else {"fighter": [], "assist": [], "map": []}
    mkeys = {k: {e["id"] for e in manifest.get(k, [])} for k in ("fighter", "assist", "map")}
    for e in nf:
        if e["id"] not in mkeys["fighter"]:
            manifest["fighter"].append({"id": e["id"], "name": e["name"], "ct": e["ct"], "file": e["file"],
                                        "faces": e["faces"], "bgm": e["bgm"]})
            mkeys["fighter"].add(e["id"])
    for e in na:
        if e["id"] not in mkeys["assist"]:
            manifest["assist"].append({"id": e["id"]}); mkeys["assist"].add(e["id"])
    for e in nm:
        if e["id"] not in mkeys["map"]:
            manifest["map"].append({"id": e["id"], "name": e["name"], "file": e["file"],
                                    "img": e["img"], "bgm": e["bgm"]})
            mkeys["map"].add(e["id"])
    mf.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"[写入完成] 拷贝新文件 {ncopy} 个；fighter+{len(nf)} / assist+{len(na)} / map+{len(nm)}；select 追加 {len(new_char_ids)} 角色 + {len(new_assist_ids)} 辅助")
    print(f"[manifest] {mf}")
    return 0


def phase_slim(args):
    """从主包取：蓝灵梦全套 + 本次新加入的非火影角色(按体积升序) + 本次新地图，拷进精简包并更新配置，≤3.85GB。"""
    mf = TEST / "merge_manifest.json"
    if not mf.exists():
        print("❌ 找不到 manifest，请先跑 --phase main --write"); return 2
    man = json.loads(mf.read_text(encoding="utf-8"))
    names_slim = build_names(SLIM, ("fighter", "face", "map", "bgm"))

    # 蓝灵梦（必放，来自主包现有配置，非本次 manifest 新增）
    f_main = parse_fighters((CFG_MAIN / "fighter.xml").read_text(encoding="utf-8", newline=""))
    reimu = [e for e in f_main if e["id"] == "蓝灵梦"]
    slim_ids = set(re.findall(r'<fighter\s+id="([^"]*)"', (CFG_SLIM / "fighter.xml").read_text(encoding="utf-8", newline="")))
    reimu = [e for e in reimu if e["id"] not in slim_ids]   # 精简包已有则跳过
    # 非火影 = comic_type != 1（项目内唯一可机器判定的口径，Q5 已与用户确认）
    new_f = man["fighter"]
    non_naruto = [e for e in new_f if e["id"] != "蓝灵梦" and e["ct"] != "1"]
    non_naruto.sort(key=lambda e: size_of(MAIN, e["file"]))
    # 新地图 = manifest 里的本次新增
    new_m = man["map"]

    def url_ok(e, urls):
        return [u for u in urls if u and real(MAIN, u).exists()]

    cur = sum(p.stat().st_size for p in SLIM.rglob("*") if p.is_file())
    budget = GB85 - cur
    print("=" * 70)
    print("[精简包增量] 当前", f"{cur/1073741824:.3f} GiB / {cur/1e9:.3f} GB", " 预算", f"{budget/1048576:.1f} MB")
    print(f"  蓝灵梦(必放) {len(reimu)}；本次新加入非火影角色 {len(non_naruto)}；本次新地图 {len(new_m)}")

    picked_f = list(reimu)
    used = 0
    for e in reimu:
        used += sum(size_of(MAIN, u) for u in url_ok(e, [e["file"]] + e["faces"] + [e["bgm"]]))
    picked_nn = []
    for e in non_naruto:
        add = sum(size_of(MAIN, u) for u in url_ok(e, [e["file"]] + e["faces"] + [e["bgm"]]))
        if used + add <= budget:
            picked_f.append(e); picked_nn.append(e); used += add
    picked_m = []
    for e in new_m:
        add = sum(size_of(MAIN, u) for u in url_ok(e, [e["file"], e["img"], e["bgm"]]))
        if used + add <= budget:
            picked_m.append(e); used += add
    print(f"  实际选取: 蓝灵梦{len(reimu)} + 非火影{len(picked_nn)} + 新地图{len(picked_m)}")
    print(f"  新增 {used/1048576:.1f} MB，预计总量 {(cur+used)/1e9:.3f} GB / 上限 3.85 GB")
    left = [e for e in non_naruto if e not in picked_nn]
    print(f"  因容量未加入的非火影角色 {len(left)} 个" + ("（样例 " + ",".join(e["id"] for e in left[:10]) + "）" if left else ""))
    print("=" * 70)

    if not args.write:
        print("[dry-run] 未写入任何文件。")
        return 0

    ncopy = 0
    for e in picked_f:
        for u in url_ok(e, [e["file"]] + e["faces"] + [e["bgm"]]):
            if copy_url(MAIN, SLIM, u, overwrite=True):
                ncopy += 1
    for e in picked_m:
        for u in url_ok(e, [e["file"], e["img"], e["bgm"]]):
            if copy_url(MAIN, SLIM, u, overwrite=True):
                ncopy += 1

    def block_of(e, kind):
        """优先用原始 block（主包配置里的蓝灵梦）；manifest 条目无 block 则按标准格式重建。"""
        if e.get("block"):
            return e["block"]
        if kind == "fighter":
            faces = e.get("faces", [])
            fexpr = " ".join(f'{k}="{v}"' for k, v in zip(("url", "big_url", "bar_url", "win_url"), faces))
            return (f'<fighter id="{e["id"]}" name="{e["name"]}" comic_type="{e["ct"]}">\n'
                    f'\t\t<file url="{e["file"]}" startFrame="1" />\n'
                    f'\t\t<face {fexpr} />\n'
                    f'\t\t<contact><friend></friend><enemy></enemy></contact>\n'
                    f'\t\t<says><say_item>……</say_item></says>\n'
                    f'\t\t<bgm url="{e["bgm"]}" rate="100" />\n\t</fighter>')
        return (f'<map id="{e["id"]}" name="{e["name"]}">\n'
                f'\t\t<file url="{e["file"]}" />\n\t\t<img url="{e["img"]}" />\n'
                f'\t\t<bgm url="{e["bgm"]}" />\n\t</map>')

    ft = (CFG_SLIM / "fighter.xml").read_text(encoding="utf-8", newline="")
    (CFG_SLIM / "fighter.xml").write_text(insert_before(ft, "</fighter_config>", [block_of(e, "fighter") for e in picked_f]), encoding="utf-8", newline="")
    mt = (CFG_SLIM / "map.xml").read_text(encoding="utf-8", newline="")
    (CFG_SLIM / "map.xml").write_text(insert_before(mt, "</map_config>", [block_of(e, "map") for e in picked_m]), encoding="utf-8", newline="")
    st = (CFG_SLIM / "select.xml").read_text(encoding="utf-8", newline="")
    ids = [e["id"] for e in picked_f]
    rows = []
    for i in range(0, len(ids), 5):
        chunk = ids[i:i + 5]
        offs = ["-140,0", "-281,0", "-419,0", "-559,0"]
        lines = ['\t\t<row offset="435,0">', '\t\t\t<item>%s</item>' % chunk[0]]
        for j in range(1, 5):
            txt = chunk[j] if j < len(chunk) else ""
            lines.append('\t\t\t<item offset="%s">%s</item>' % (offs[j - 1], txt))
        lines.append("\t\t</row>")
        rows.append("\n".join(lines))
    if rows:
        st = st.replace("</char_list>", "\n".join(rows) + "\n\t</char_list>", 1)
    (CFG_SLIM / "select.xml").write_text(st, encoding="utf-8", newline="")
    final = sum(p.stat().st_size for p in SLIM.rglob("*") if p.is_file())
    print(f"[写入完成] 拷贝 {ncopy} 个文件；fighter+{len(picked_f)} / map+{len(picked_m)}；精简包 {final/1e9:.3f} GB")
    return 0


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--phase", choices=("main", "slim"), required=True)
    ap.add_argument("--write", action="store_true")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    if not (a.write or a.dry_run):
        ap.error("请给 --dry-run 或 --write")
    sys.exit(phase_main(a) if a.phase == "main" else phase_slim(a))
