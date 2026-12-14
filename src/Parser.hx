import View;

class Parser {
    final records = ["header","sec","page","row","side","stat","chip","picker","card","recent","report","item","notice","hold","look","live","favourite"];
    final fields = [4,4,5,0,8,3,2,3,5,5,3,4,3,2,5,0,2];

    public var why(default,null) = "";
    public var at(default,null):String;

    var line = 1;
    var tag = "v2";
    var headerLine = 0;
    var sectionLine = 0;
    var pageLine = 0;
    var last = -1;
    var index = "";

    public function new() {}

    public function parse(text:String):Null<View> {
        at = "enter";
        why = "";
        if (text == null) {
            why = "text: null";
            return null;
        }
        line = 1;
        tag = "v2";
        headerLine = sectionLine = pageLine = 0;
        last = -1;
        index = "";
        var v:View = null;
        try v = read(text) catch (rule:String) {
            at = "rule";
            why = Diagnostic.reason('parse: line $line '+label(tag),rule);
        }
        return v;
    }

    function read(text:String):View {
        at = "split";
        var lines = text.split("\n");
        at = "version";
        if (lines[0] != "v2") {
            tag = lines[0].split("\t")[0];
            throw "version";
        }
        at = "view";
        var v = new View();
        for (i in 1...lines.length) {
            line = i+1;
            readRecord(v,lines[i]);
        }
        finish(v,lines.length);
        return v;
    }

    function readRecord(v:View,text:String) {
        at = 'line $line split';
        var f = text.split("\t");
        tag = f[0];
        var record = 'line $line '+label(tag);
        at = record;
        var order = records.indexOf(tag);
        require(tag != "" && tag != "v2" && tag.indexOf("\r") < 0,"tag");
        if (order < 0) return;
        require(order >= last,"order");
        if (order == last) require(switch tag {
            case "sec" | "row" | "stat" | "chip" | "card" | "recent" | "item" | "favourite": true;
            default: false;
        },"duplicate");
        last = order;
        at = record+" fields";
        require(tag == "live" ? f.length >= 2 && f.length <= 17 : tag == "row" ? f.length >= 9 && f.length <= 17 : f.length == fields[order],"fields");
        for (j in 1...f.length) {
            at = record+' decode $j';
            var long = tag == "side" && j == 1 || tag == "item" && j == 3;
            f[j] = decode(f[j], long ? 400 : 96);
        }
        at = record+" apply";
        if (order < records.indexOf("picker")) applyPage(v,f) else applyExtra(v,f);
    }

    function applyPage(v:View,f:Array<String>) {
        switch tag {
            case "header":
                headerLine = line;
                require(f[1] != "" && (f[2] == "Full" || f[2] == "Compact"),"name-form");
                v.name = f[1];
                v.compact = f[2] == "Compact";
                v.active = number(f[3]);
            case "sec":
                sectionLine = line;
                require(v.sections.length < 16,"sections");
                if (flag(f[3])) {
                    require(v.current < 0,"duplicate-current");
                    v.current = v.sections.length;
                }
                v.sections.push({label:f[1], icon:f[2]});
            case "page":
                pageLine = line;
                v.title = f[1];
                v.position = number(f[2]);
                v.count = number(f[3]);
                if (greater(v.position, v.count)) v.position = "0";
                if (f[4] != "") index = number(f[4]);
            case "row":
                require(v.rows.length < (v.compact ? 14 : 12),"rows");
                v.rows.push(row(f));
            case "side":
                require(["","Once","Held","Running"].indexOf(f[4]) >= 0,"effect");
                v.side = {help:f[1], value:f[2], range:f[3], effect:f[4], title:f[5], save:flag(f[6]), plan:plan(f[7])};
            case "stat":
                require(v.stats.length < 8,"stats");
                v.stats.push({name:f[1], value:f[2]});
            case "chip":
                require(v.chips.length < 16,"chips");
                v.chips.push(f[1]);
        }
    }

    function applyExtra(v:View,f:Array<String>) {
        switch tag {
            case "picker":
                var page = number(f[1]), pages = number(f[2]);
                require(!greater(page, pages) && (page == "0") == (pages == "0") && v.rows.length <= 12,"picker");
                v.picker = {page:page, pages:pages, cards:[], recent:[]};
            case "card" | "recent":
                var recent = tag == "recent";
                var placeholder = !recent && f[2] == "" && f[3] == "" && f[4] == "";
                require(v.picker != null && (placeholder || hex(f[4],16)),"picture");
                var list = recent ? v.picker.recent : v.picker.cards;
                require(recent ? list.length < 10 : list.length < 12 && v.picker.page != "0","cards");
                list.push({name:f[1], maker:f[2], category:f[3], picture:f[4]});
            case "report":
                if (f[2] != "") {
                    var words = f[2].split(" ");
                    require(words.length == 3 && words[0] == "and" && words[2] == "more" && number(words[1]) != "0","overflow");
                }
                v.report = {heading:f[1], overflow:f[2], items:[]};
            case "item":
                require(v.report != null && v.report.items.length < 64,"items");
                require(["Given back","Left alone","Could not"].indexOf(f[1]) >= 0,"outcome");
                v.report.items.push({outcome:f[1], name:f[2], reason:f[3]});
            case "notice":
                require(f[1] == "result" || f[1] == "refusal","tone");
                v.notice = {refusal:f[1] == "refusal", text:f[2]};
            case "hold":
                var progress = u32(f[1]);
                require(progress <= 100 && progress % 10 == 0,"progress");
                v.hold = Std.int(progress);
            case "live":
                v.live = [];
                for (key in f.slice(1)) {
                    require(key != "" && v.live.indexOf(key) == -1,"live-key");
                    v.live.push(key);
                }
            case "favourite":
                var row = u32(f[1]);
                require(row < v.rows.length && v.favourites.indexOf(Std.int(row)) == -1,"favourite");
                v.favourites.push(Std.int(row));
            case "look": setLook(v,f[1],f[2],f[3],f[4]);
        }
    }

    function finish(v:View,count:Int) {
        at = "finish";
        if (pageLine == 0) {
            line = count+1;
            tag = "page";
            throw "missing";
        }
        if (sectionLine != 0 && v.current < 0) {
            line = sectionLine;
            tag = "sec";
            throw "current";
        }
        at = "finish active";
        if (v.active == null) v.active = ""+v.chips.length;
        else {
            line = headerLine;
            tag = "header";
            require(""+v.chips.length == (greater(v.active,"16") ? "16" : v.active),"chip-count");
        }
        if (index != "") {
            at = "finish focus";
            line = pageLine;
            tag = "page";
            var focus = greater(index, "13") ? v.rows.length : Std.parseInt(index);
            if (focus < v.rows.length && greater(v.position, index)
                && !greater(plus(v.position, v.rows.length - 1 - focus), v.count)) v.focus = focus;
            else v.side = null;
        }
    }

    static function row(f:Array<String>):Row {
        return {label:f[1], lock:f[2], id:f[3], save:flag(f[4]), plan:plan(f[5]),
            opens:flag(f[6]), hold:flag(f[7]), kind:control(f)};
    }

    static function setLook(v:View,accent:String,side:String,size:String,strength:String) {
        require(["3de0c2","ff7a59","b18cff","ffd166","5cc8ff","ff5fa2"].indexOf(accent) >= 0,"accent");
        require(side == "left" || side == "right","side");
        var step = ["small","normal","large"].indexOf(size);
        var percent = u32(strength);
        require(step >= 0 && percent <= 100 && percent % 5 == 0,"size-opacity");
        v.look = {accent:Std.parseInt("0x"+accent), right:side == "right", size:step-1, opacity:percent/100};
    }

    public static function list(text:String):View {
        var lines = text.split("\n");
        var h = lines[0].split("\t");
        require(h.length == 19 && h[0] == "list" && lines.length >= 2 && lines.length <= 16,"list header");
        var v = new View();
        v.compact = true;
        v.recovery = true;
        v.name = decode(h[1],96);
        v.title = decode(h[2],96);
        v.position = number(h[3]);
        v.count = number(h[4]);
        require(v.name != "" && !greater(v.position,v.count) && u32(h[6]) == lines.length-2,"list count");
        v.active = number(h[7]);
        setLook(v,h[8],h[9],h[10],h[11]);
        var n = u32(h[12]), current = u32(h[13]);
        require(n <= 16 && (n == 0 ? current == 0 : current < n),"list section");
        if (n > 0) v.current = Std.int(current);
        for (i in 0...Std.int(n)) v.sections.push({label:"",icon:""});
        var status = lines[1].split("\t");
        require(status[0] == "status" && status.length >= 6 && status.length <= 22,"list status");
        if (v.current >= 0) v.sections[v.current].icon = decode(status[1],96);
        var names = ["Playing","Wanted","Clock","Frozen"];
        for (i in 0...4) v.stats.push({name:names[i],value:decode(status[i+2],96)});
        v.live = [];
        for (i in 6...status.length) {
            var key = decode(status[i],96);
            require(key != "" && v.live.indexOf(key) < 0,"list key");
            v.live.push(key);
        }
        for (i in 2...lines.length) {
            var f = lines[i].split("\t");
            require(f[0] == "row" && f.length >= 9 && f.length <= 17,"list row");
            for (j in 1...f.length) f[j] = decode(f[j],96);
            v.rows.push(row(f));
        }
        finishList(v,h);
        return v;
    }

    static function finishList(v:View,h:Array<String>) {
        var copy = decode(h[15],400), effect = h[16];
        require(["","Once","Held","Running"].indexOf(effect) >= 0,"list lifetime");
        if (v.rows.length == 0) {
            require(h[4] == "0" && h[5] == "" && h[14] == "","empty list");
        } else {
            var index = number(h[5]);
            require(!greater(index,"13") && greater(v.position,index),"list focus");
            v.focus = Std.parseInt(index);
            require(v.focus < v.rows.length && !greater(plus(v.position,v.rows.length-1-v.focus),v.count),"list window");
            var selected = v.rows[v.focus];
            v.side = {title:selected.label,help:copy,value:"",range:"",effect:effect,save:selected.save,plan:selected.plan};
            if (h[14] != "") {
                var percent = u32(h[14]);
                require(selected.hold && selected.plan == "" && selected.lock == "" && percent <= 100 && percent % 10 == 0,"list hold");
                v.hold = Std.int(percent);
            }
        }
        var refusal = flag(h[17]);
        if (h[18] != "") v.notice = {refusal:refusal,text:decode(h[18],96)};
    }

    static function label(tag:String) return tag == "" ? "<empty>" : Diagnostic.ascii(tag,24);

    static function control(f:Array<String>):Control {
        if (f.length == 10 && f[9] == "unknown" && ["toggle","slider","stars"].indexOf(f[8]) >= 0)
            return Unknown(f[8]);
        return switch f[8] {
            case "action" if (f.length == 9): Action;
            case "submenu" if (f.length == 10): Submenu(f[9]);
            case "toggle" if (f.length == 10): Toggle(flag(f[9]));
            case "slider" if (f.length == 14):
                var draft = u32(f[9]), applied = u32(f[10]), min = u32(f[11]), max = u32(f[12]);
                require(min <= draft && draft <= max && min <= applied && applied <= max,"slider");
                Slider(draft, applied, min, max, f[13]);
            case "stars" if (f.length == 11):
                var level = u32(f[9]), max = u32(f[10]);
                require(level <= max,"stars");
                Stars(level, max);
            case "choice" if (f.length >= 11): Choice(f[9], f[10], f.slice(11));
            case "readout" if (f.length == 10): Readout(f[9]);
            case "colour" if (f.length == 10 && hex(f[9],6)): Colour(Std.parseInt("0x" + f[9]));
            default: throw "control";
        }
    }

    static function require(valid:Bool,rule:String) {
        if (!valid) throw rule;
    }

    static function flag(s:String) {
        require(s == "0" || s == "1","flag");
        return s == "1";
    }

    static function plan(s:String) {
        require(["","planned 1.0","planned 1.1","planned later"].indexOf(s) >= 0,"plan");
        return s;
    }

    public static function hex(s:String, digits:Int) {
        if (s.length != digits) return false;
        for (i in 0...digits) if ("0123456789abcdef".indexOf(s.charAt(i)) < 0) return false;
        return true;
    }

    static function number(s:String) {
        require(s != "","empty-number");
        for (i in 0...s.length) require(s.charCodeAt(i) >= 48 && s.charCodeAt(i) <= 57,"digit");
        var i = 0;
        while (i < s.length - 1 && s.charAt(i) == "0") i++;
        s = s.substr(i);
        require(!greater(s, "18446744073709551615"),"u64");
        return s;
    }

    static function greater(a:String, b:String) return a.length == b.length ? a > b : a.length > b.length;

    static function plus(s:String, n:Int) {
        var end = s.length;
        var suffix = "";
        while (n > 0 && end > 0) {
            n += s.charCodeAt(--end) - 48;
            suffix = Std.string(n % 10) + suffix;
            n = Std.int(n / 10);
        }
        return (n > 0 ? Std.string(n) : s.substr(0,end)) + suffix;
    }

    static function u32(s:String):Float {
        var value = Std.parseFloat(number(s));
        require(value <= 4294967295.0,"u32");
        return value;
    }

    public static function utf8Length(s:String) {
        var bytes = 0, i = 0;
        while (i < s.length) {
            var c = s.charCodeAt(i++);
            if (c < 0x80) bytes++;
            else if (c < 0x800) bytes += 2;
            else if (c > 0xffff) bytes += 4;
            else if (c >= 0xd800 && c <= 0xdbff && i < s.length
                && s.charCodeAt(i) >= 0xdc00 && s.charCodeAt(i) <= 0xdfff) {
                i++;
                bytes += 4;
            } else bytes += 3;
        }
        return bytes;
    }

    static function decode(raw:String, limit:Int) {
        require(raw.length <= 2 * limit && raw.indexOf("\r") < 0,"raw-field");
        var s = raw;
        if (s.indexOf("\\") >= 0) {
            var buf = new StringBuf();
            var i = 0;
            while (i < raw.length) {
                var c = raw.charAt(i++);
                buf.add(c != "\\" ? c : switch raw.charAt(i++) {
                    case "\\": "\\";
                    case "t": "\t";
                    case "n": "\n";
                    case "r": "\r";
                    case "0": "";
                    default: throw "escape";
                });
            }
            s = buf.toString();
        }
        require(utf8Length(s) <= limit,"bytes");
        return s;
    }
}
