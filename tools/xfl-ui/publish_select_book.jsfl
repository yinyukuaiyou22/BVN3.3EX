// Run in Animate. Open the editable book copy and export beside it for review.
var root = fl.scriptURI.replace(/tools\/xfl-ui\/publish_select_book\.jsfl$/, "");
var file = root + "FlaUi/" + encodeURIComponent("\u65b0\u7ffb\u9875-\u53cc\u9875.fla");
var doc = fl.openDocument(file);
if (!doc) throw new Error("Cannot open book FLA");
var required = ["bookP1", "bookP2", "slt_item_mc", "select_item_mc", "stg_select",
                "selected_item_p1_mc", "selected_item_p2_mc", "seltwzmc", "select_map_mc"];
var exports = {};
var items = doc.library.items;
for (var i = 0; i < items.length; i++) {
    if (items[i].linkageExportForAS) exports[items[i].linkageClassName] = true;
}
for (var j = 0; j < required.length; j++) {
    if (!exports[required[j]]) throw new Error("Missing linkage " + required[j]);
}
var out = root + "FlaUi/select-book.swf";
if (!doc.exportSWF(out, true)) throw new Error("Export failed");
fl.trace(out);
