import sys.io.File;
import haxe.Json;

class Gallery {
    public static function pages() {
        var entries = [{title:"Lucid", full:"home-full", compact:"home-compact"}];
        var home = read("home-full");
        for (i in 0...home.sections.length) {
            var section = home.sections[i];
            var key = StringTools.lpad(Std.string(i + 1), "0", 2) + "-" + section.icon;
            entries.push({title:section.label, full:"full-" + key, compact:"compact-" + key});
        }
        for (name in ["Tint", "Parts"]) {
            var key = name.toLowerCase();
            entries.push({title:name, full:key + "-full", compact:key + "-compact"});
        }
        return entries;
    }

    static function read(key:String) {
        var parser = new Parser();
        var page = parser.parse(File.getContent("views/" + key + ".view"));
        if (page == null) throw key + " " + parser.why;
        return page;
    }

    public static function render(view:View) {
        var picture = Layout.draw(view, Metrics.width);
        var x = 1280., y = 720., right = 0., bottom = 0.;
        for (layer in picture.layers) for (op in layer) {
            var b = op.bounds;
            x = Math.min(x, b.x);
            y = Math.min(y, b.y);
            right = Math.max(right, b.x + b.w);
            bottom = Math.max(bottom, b.y + b.h);
        }
        var left = Math.floor(x * picture.zoom + picture.shiftX) - 2;
        var top = Math.floor(y * picture.zoom + picture.shiftY) - 2;
        var w = Math.ceil(right * picture.zoom + picture.shiftX) - left + 2;
        var h = Math.ceil(bottom * picture.zoom + picture.shiftY) - top + 2;
        return StringTools.replace(Svg.render(picture), 'width="1920" height="1080" viewBox="0 0 1280 720"',
            'width="$w" height="$h" viewBox="$left $top $w $h"');
    }

    public static function build() {
        var entries = [for (page in pages()) {
            title:page.title == "Lucid" ? "Home" : page.title,
            full:render(read(page.full)),
            compact:render(read(page.compact))
        }];
        var source = File.getContent("src/gallery.html");
        var json = StringTools.replace(Json.stringify(entries), "<", "\\u003c");
        return StringTools.replace(source, "{{screens}}", json);
    }

    static function main() {
        File.saveContent("index.html", build());
        File.saveContent("preview.svg", render(read("full-02-player")));
        Sys.println("Rendered " + pages().length + " pages in Full and Compact.");
    }
}
