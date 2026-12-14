import sys.io.File;

class Checks {
    static function require(ok:Bool, message:String) {
        if (!ok) throw message;
    }

    static function main() {
        var parser = new Parser();
        require(parser.parse("v2\npage\tbroken") == null, "accepted a broken page");
        var sections = Gallery.pages();
        require(sections.length == 16, "expected home, thirteen sections and two editors");
        var labels = ["Lucid", "Favourites", "Player", "Jason & Lucia", "Police", "Weapons", "Vehicles", "Spawner", "Teleport", "World", "Camera", "Appearance", "Story", "Settings", "Tint", "Parts"];
        var count = 0;
        for (i in 0...sections.length) {
            var entry = sections[i];
            require(entry.title == labels[i], 'wrong page at $i');
            for (key in [entry.full, entry.compact]) {
                var view = parser.parse(File.getContent("views/" + key + ".view"));
                require(view != null && view.title == entry.title, 'title in $key');
                require(view.compact == (key == entry.compact), 'layout in $key');
                require(view.focus >= 0 && view.focus < view.rows.length, 'selection in $key');
                var svg = Gallery.render(view);
                require(svg.indexOf("<svg ") == 0 && svg.indexOf("</svg>") > 0, 'missing SVG in $key');
                for (bad in ["NaN", "Infinity", "<script", "<image", "undefined"]) {
                    require(svg.indexOf(bad) < 0, 'invalid SVG in $key');
                }
                count++;
            }
        }
        require(Gallery.build() == File.getContent("index.html"), "stale index.html");
        Sys.println('PASS ${sections.length} pages, $count layouts, reproducible index.html');
    }
}
