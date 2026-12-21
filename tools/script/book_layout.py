"""把旧选人配置转换到独立输出文件，已手排的页面保持原位。"""
import argparse
from pathlib import Path
import xml.etree.ElementTree as ET


def paginate(group, mini=False):
    if group.find("page") is not None:
        if group.find("row") is not None:
            raise ValueError("同一名单不能混写 page 和 row")
        return
    items = [i for i in group.findall("row/item") if (i.text or "").strip()]
    if not items:
        return
    group[:] = []
    for start in range(0, len(items), 32):
        page = ET.SubElement(group, "page")
        chunk = items[start:start + 32]
        split = 1 if mini and len(chunk) == 2 else 16
        for name, cells in (("left", chunk[:split]), ("right", chunk[split:])):
            side = ET.SubElement(page, name)
            for cell in cells:
                cell.attrib.pop("offset", None)
                side.append(cell)


def convert(tree, mini=False):
    for group in tree.getroot():
        if group.tag in ("char_list", "assist_list"):
            paginate(group, mini)
    ET.indent(tree, space="  ")
    return tree


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--mini", action="store_true", help="两人名单左右各一人")
    args = parser.parse_args()
    result = convert(ET.parse(args.source), args.mini)
    with args.output.open("xb") as stream:
        result.write(stream, encoding="utf-8", xml_declaration=True)
