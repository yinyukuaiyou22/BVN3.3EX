#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""add_asuma_kushina.py — 把阿斯玛(主包 Asuma.swf)加进主包+精简包战斗名单，
把玖辛奈(辅助)加进精简包辅助名单。资源从主包拷贝，图片/BGM 齐全。

用法:
  py -3 -X utf8 -E -s tools/script/add_asuma_kushina.py --dry-run
  py -3 -X utf8 -E -s tools/script/add_asuma_kushina.py --write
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
GB85 = 3_850_000_000

ASUMA = {
    "id": "猿飞阿斯玛（星空）", "name": "猿飞阿斯玛(星空)",
    "file": "assets/fighter/火影/Asuma.swf",
    "faces": ["assets/face/火影/Asuma.png", "assets/face/火影/Asuma_b.png",
              "assets/face/火影/Asuma_m.png", "assets/face/火影/Asuma_w.png"],
}
KUSHINA_FILE = "assets/fighter/fz/玖辛奈辅助.swf"
KUSHINA_FACES = ["assets/face/玖辛奈.png", "assets/face/shuimen_xc_b.png"]


def real(base, url):
    return base / url.replace("assets/", "", 1) if url else None


def isfile(base, url):
    p = real(base, url)
    return bool(p and p.is_file())


def ids_of(xml, close):
    return set(re.findall(r'<fighter\s+id="([^"]*)"', xml))


def asuma_block():
    f = "\n".join(f'\t\t<file url="{ASUMA["file"]}" startFrame="1" />')
    u, b, m, w = ASUMA["faces"]
    return (f'<fighter id="{ASUMA["id"]}" name="{ASUMA["name"]}" comic_type="1">\n'
            f'\t\t<file url="{ASUMA["file"]}" startFrame="1" />\n'
            f'\t\t<face url="{u}" big_url="{b}" bar_url="{m}" win_url="{w}" />\n'
            f'\t\t<contact><friend></friend><enemy></enemy></contact>\n'
            f'\t\t<says><say_item>……</say_item></says>\n'
            f'\t\t<bgm url="assets/bgm/火影通用1.mp3" rate="100" />\n\t</fighter>')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--write", action="store_true")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()
    if not (a.write or a.dry_run):
        ap.error("请给 --dry-run 或 --write")

    asuma_urls = [ASUMA["file"]] + ASUMA["faces"] + ["assets/bgm/火影通用1.mp3"]
    kushina_urls = [KUSHINA_FILE] + KUSHINA_FACES
    print("=" * 70)
    print("[资源校验] 主包")
    for u in asuma_urls + kushina_urls:
        print("  ", "OK " if isfile(MAIN, u) else "MISS", u)
    assert all(isfile(MAIN, u) for u in asuma_urls + kushina_urls), "主包资源缺失"

    mf = (MAIN / "config/fighter.xml").read_text(encoding="utf-8", newline="")
    sf = (SLIM / "config/fighter.xml").read_text(encoding="utf-8", newline="")
    ma = (MAIN / "config/assist.xml").read_text(encoding="utf-8", newline="")
    sa = (SLIM / "config/assist.xml").read_text(encoding="utf-8", newline="")
    ms = (MAIN / "config/select.xml").read_text(encoding="utf-8", newline="")
    ss = (SLIM / "config/select.xml").read_text(encoding="utf-8", newline="")

    # 取主包玖辛奈 assist block
    kblk = None
    for blk in re.findall(r'<fighter\b[\s\S]*?</fighter>', ma):
        if 'id="玖辛奈"' in blk:
            kblk = blk
            break
    assert kblk, "主包 assist.xml 找不到玖辛奈"

    do_main_f = ASUMA["id"] not in ids_of(mf, "")
    do_slim_f = ASUMA["id"] not in ids_of(sf, "")
    do_slim_a = "玖辛奈" not in ids_of(sa, "")
    print("=" * 70)
    print(f"阿斯玛: 主包需加={do_main_f} 精简包需加={do_slim_f}")
    print(f"玖辛奈(辅助): 精简包需加={do_slim_a}")

    add_bytes = sum(real(MAIN, u).stat().st_size for u in asuma_urls + kushina_urls
                    if isfile(MAIN, u) and (not isfile(SLIM, u)))
    cur = sum(p.stat().st_size for p in SLIM.rglob("*") if p.is_file())
    print(f"精简包当前 {cur/1e9:.3f} GB，预计新增 {add_bytes/1048576:.1f} MB，"
          f"合计 {(cur+add_bytes)/1e9:.3f} GB / 3.85GB "
          f"{'PASS' if cur+add_bytes <= GB85 else 'FAIL'}")
    print("=" * 70)

    if not a.write:
        print("[dry-run] 未写入。")
        return 0
    if cur + add_bytes > GB85:
        print("❌ 超限"); return 2

    # 拷贝资源
    n = 0
    for base in (MAIN, SLIM):
        pass
    for u in asuma_urls + kushina_urls:
        s = real(MAIN, u)
        t = real(SLIM, u)
        t.parent.mkdir(parents=True, exist_ok=True)
        if not t.exists() or t.read_bytes() != s.read_bytes():
            shutil.copy2(s, t); n += 1
    # 主包 fighter + select（阿斯玛）
    if do_main_f:
        mf2 = mf.replace("</fighter_config>", "\t" + asuma_block() + "\n</fighter_config>", 1)
        (MAIN / "config/fighter.xml").write_text(mf2, encoding="utf-8", newline="")
        ms2 = ms.replace("</char_list>", '\t\t<row offset="435,0">\n\t\t\t<item>猿飞阿斯玛（星空）</item>\n\t\t</row>\n\t</char_list>', 1)
        (MAIN / "config/select.xml").write_text(ms2, encoding="utf-8", newline="")
    # 精简包 fighter + select（阿斯玛）
    if do_slim_f:
        sf2 = sf.replace("</fighter_config>", "\t" + asuma_block() + "\n</fighter_config>", 1)
        (SLIM / "config/fighter.xml").write_text(sf2, encoding="utf-8", newline="")
        ss2 = ss.replace("</char_list>", '\t\t<row offset="435,0">\n\t\t\t<item>猿飞阿斯玛（星空）</item>\n\t\t</row>\n\t</char_list>', 1)
        (SLIM / "config/select.xml").write_text(ss2, encoding="utf-8", newline="")
    # 精简包 assist + 辅助选人（玖辛奈）
    if do_slim_a:
        sa2 = sa.replace("</assist_config>", "\t" + kblk + "\n</assist_config>", 1)
        (SLIM / "config/assist.xml").write_text(sa2, encoding="utf-8", newline="")
        ss3 = (SLIM / "config/select.xml").read_text(encoding="utf-8", newline="")
        ss3 = ss3.replace("</assist_list>", '\t\t<row offset="435,0">\n\t\t\t<item>玖辛奈</item>\n\t\t</row>\n\t</assist_list>', 1)
        (SLIM / "config/select.xml").write_text(ss3, encoding="utf-8", newline="")

    final = sum(p.stat().st_size for p in SLIM.rglob("*") if p.is_file())
    print(f"[写入完成] 拷贝 {n} 文件；精简包 {final/1e9:.3f} GB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
