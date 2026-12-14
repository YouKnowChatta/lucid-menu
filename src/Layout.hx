import View;
import Picture;
import Metrics.Measure;

private typedef Tag = {label:String, color:Int, ?counter:Bool, ?wrap:Bool}
private typedef Hint = {key:String, label:String}

class Layout {
    var liveKeys:Array<String>;
    var accent = 0x3de0c2;
    var opacity = .9;
    var rowHeight = 33.;
    var compactHeight = 30.;
    var compactLeft = false;
    var home:Bool;
    static inline var dark = 0x04231d;
    static inline var warn = 0xffb547;
    static inline var hot = 0xff5a5f;
    static inline var bright = 0xeef1f4;
    static inline var dim = 0xabb5c0;
    static inline var help = 0xd6dde5;
    static inline var white = 0xffffff;
    static inline var top = 26.;
    static inline var left = 28.;
    static inline var strip = 47.05;
    static inline var header = 42.6;
    static inline var chipH = 20.85;
    static inline var line = 16.2;

    var p:Picture;
    var v:View;

    public static function draw(view:View, measure:Measure):Picture {
        var menu = new Layout(view,measure);
        var bottom = if (view.picker != null) menu.vehicleGrid()
            else if (view.report != null) menu.release()
            else if (view.compact) menu.compact()
            else menu.full();
        if (view.notice != null) menu.notice(bottom);
        if (view.look != null && view.look.right && (!view.compact || view.picker != null || view.report != null)) {
            var edge = 0.;
            for (op in menu.p.layers[Picture.base]) edge = Math.max(edge,op.bounds.x+op.bounds.w);
            var shift = Math.max(0,1280-left-edge);
            for (layer in menu.p.layers) for (op in layer) op.bounds.x += shift;
            for (row in menu.p.rows) row.x += shift;
        }
        var narrow = view.compact && view.picker == null && view.report == null;
        var edge = narrow ? 26. : left;
        var right = narrow ? !menu.compactLeft : view.look != null && view.look.right;
        menu.p.fitScreen(right ? 1280-edge : edge,top);
        return menu.p;
    }

    function new(view:View, measure:Measure) {
        liveKeys = view.live == null ? ["A","B","◀▶","Up","Down","F4","RB + D-pad left","Hold A"] : view.live;
        if (view.look != null) {
            accent = view.look.accent;
            opacity = view.look.opacity;
            compactLeft = !view.look.right;
            rowHeight += 2*view.look.size;
            compactHeight += 2*view.look.size;
        }
        p = new Picture(measure,view.look == null ? 0 : view.look.size);
        v = view;
        home = v.live != null && v.focus >= 0 && v.current >= 0 && v.rows[v.focus].id != ""
            && v.rows[v.focus].id == v.sections[v.current].icon && v.rows[v.focus].kind.match(Submenu(_));
    }

    function panel(x:Float,y:Float,w:Float,h:Float,r=14.) {
        p.layer = Picture.base;
        p.box(x,y,w,h,r,0x0d1014,opacity,1);
        p.layer = Picture.face;
    }

    static function shown(s:String) return s == "" ? "—" : s;

    static extern inline function tinted(id:String) return id == "vehicles.tint" || id == "vehicles.red" || id == "vehicles.green" || id == "vehicles.blue";

    function stat(key:String) {
        for (item in v.stats) if (item.name == key)
            return v.live != null && item.value == "unknown" ? "—" : shown(item.value);
        return "—";
    }

    function clock(join:String) {
        var time = stat("Clock");
        return time + (time != "—" && stat("Frozen") == "1" ? join+"frozen" : "");
    }

    function status() {
        var player = stat("Playing"), wanted = stat("Wanted");
        var health = stat("Health").split("/");
        var values = [player,wanted,stat("Criminal profile"),stat("Relationship"),clock(" · ")];
        var labels = ["PLAYING","WANTED","CRIMINAL PROFILE","RELATIONSHIP","WORLD"];
        var showHealth = v.live != null && player == "—" && health.length == 2;
        if (showHealth) {
            labels[0] = "HEALTH";
            values[0] = stat("Health");
        }
        var marks = wanted.length == 1 && "0123456".indexOf(wanted) >= 0;
        var widths = [for (label in labels) 24+p.width(label,10,400,.8)];
        widths[0] += 114;
        if (marks) widths[1] = 24+69;
        var free = 688.-4*8;
        for (width in widths) free -= width;
        for (i in 0...4) {
            if (i == 1 && marks) continue;
            var natural = 24+p.width(values[i],13,600)+(i == 0 ? 114 : 0);
            var extra = Math.min(free,Math.max(0,natural-widths[i]));
            widths[i] += extra;
            free -= extra;
        }
        widths[4] += free;
        var x = left;
        for (i in 0...5) {
            var width = widths[i];
            panel(x,top,width,strip,11);
            var start = x+12, room = width-24;
            if (i == 4) room = Math.min(width-13,Math.max(room,p.width(values[i],13,600)));
            if (i == 0) {
                p.box(start,top+strip/2-13,26,26,13,accent);
                var initial = showHealth ? "+" : player == "unknown" ? "—" : player.substr(0,1);
                p.text(initial,start,top+strip/2,26,13,dark,800,"center");
                start += 35;
                room -= 114;
                var bar = x+width-82, y = top+strip/2;
                p.box(bar,y-2,70,4,2,white,.14);
                var ratio = health.length == 2 ? Std.parseFloat(health[0])/Std.parseFloat(health[1]) : Math.NaN;
                if (Math.isFinite(ratio) && ratio >= 0) p.box(bar,y-2,70*Math.min(1,ratio),4,2,0x6fe08a);
                else p.text(health[0] == "unknown" ? "unknown" : "—",bar,y,70,12,dim,400,"center");
            }
            p.text(labels[i],start,top+14.75,room,10,dim,400,"left",1,.8);
            if (i == 1 && marks)
                diamonds(start,top+30,Std.parseInt(wanted),6,1);
            else p.text(values[i],start,top+30.275,room,13,bright,600);
            x += width+8;
        }
    }

    function compact() {
        var x = compactLeft ? 26. : 1280.-26-318, w = 318.;
        var start = x+14, end = x+w-14;
        var y = top+1+11+20.25+6;
        var foot = hints(true);
        var footer = footerHeight(foot,w-28);
        var first = y+3+9+1+8+14.85+8+1;
        var bottom = first+compactHeight*v.rows.length+footer+1;
        panel(x,top,w,bottom-top);
        if (v.live == null || liveKeys.indexOf("LB") >= 0) button("LB",start,top+22.125-8.5);
        if (v.live == null || liveKeys.indexOf("RB") >= 0) button("RB",end-keyWidth("RB"),top+22.125-8.5);
        var inset = Math.max(keyWidth("LB")+4,keyWidth("RB"))+4;
        var titleRoom = end-start-2*inset;
        if (v.recovery || (v.look != null && v.customName && v.name != v.title)) {
            var subtitle = v.recovery ? "Recovery" : v.name;
            var sub = Math.min(titleRoom*.45,p.width(subtitle,11));
            var used = p.text(v.title,start+inset,top+22.125,titleRoom-sub-8,15,bright,700);
            p.text(subtitle,start+inset+used+8,top+23,sub,11,v.recovery ? warn : dim);
        } else p.text(v.title,start+inset,top+22.125,titleRoom,15,bright,700,"center");
        var dash = v.live != null && v.current >= 0 ? x+(w-18*v.sections.length-4)/2 : start;
        for (i in 0...v.sections.length) {
            var on = i == v.current;
            p.box(dash,y,on ? 22 : 14,3,2,on ? accent : white,on ? 1 : .18);
            dash += on ? 26 : 18;
        }
        y += 12;
        p.box(x+1,y,w-2,1,0,white,.09);
        var cy = y+1+8+14.85/2;
        var active = Math.min(p.width(v.active+" active",11),73);
        p.text(v.active+" active",end-active,cy,active,11,accent,400,"right");
        var at = start+p.text(stat("Playing"),start,cy,58,11,bright,600)+10;
        at += p.text("Wanted ",at,cy,55,11,dim);
        at += p.text(stat("Wanted"),at,cy,56,11,bright,600)+10;
        p.text(clock(" "),at,cy,end-active-at-10,11,dim);
        p.box(x+1,first-1,w-2,1,0,white,.09);
        rows(x+1,first,w-2,compactHeight);
        drawFooter(x,bottom-footer-1,w,foot);
        if (v.side != null) {
            var bubble = compactLeft ? 354. : 1280.-354-244;
            var anchor = v.live == null ? top+96+Math.max(0,v.focus)*compactHeight
                : first+(Math.max(0,v.focus)+.5)*compactHeight-25.5;
            var begin = p.layers[Picture.face].length;
            var low = details(v.side,bubble,anchor,244,10);
            var shift = Math.max(0,low-694);
            if (shift > 0) {
                var face = p.layers[Picture.face];
                for (i in begin...face.length) face[i].bounds.y -= shift;
                var base = p.layers[Picture.base];
                base[base.length-1].bounds.y -= shift;
            }
            if (v.focus >= 0) {
                var outer = 13/Math.sqrt(2.), stroke = 12/Math.sqrt(2.);
                var cx = bubble+(compactLeft ? .5 : 243.5), cy = anchor+25.5;
                p.path(cx-outer,cy-outer,2*outer,2*outer,
                    [M(0,outer),L(outer,0),L(2*outer,outer),L(outer,2*outer),L(0,outer)],0x0d1014,opacity);
                if (compactLeft)
                    p.path(cx-stroke,cy-stroke,stroke,2*stroke,[M(stroke,0),L(0,stroke),L(stroke,2*stroke)],white,.09,1);
                else p.path(cx,cy-stroke,stroke,2*stroke,[M(0,0),L(stroke,stroke),L(0,2*stroke)],white,.09,1);
            }
        }
        return bottom;
    }

    function full() {
        status();
        var y = top+strip+8, x = left+50+8, width = 400.;
        var first = y+1+header;
        var foot = hints(false);
        var footer = footerHeight(foot,width-28);
        var sideBottom = sideCards(x+width+8,y,222);
        var height = Math.max(15+30*v.sections.length,Math.max(sideBottom-y,2+header+v.rows.length*rowHeight+footer));
        panel(left,y,50,height);
        var alignRows = home && v.sections.length <= v.rows.length+1 && v.current >= v.focus && v.current-v.focus <= 1;
        var offset = v.current-v.focus;
        if (alignRows && offset == 0) {
            var mx = left+13, my = y+12;
            p.path(mx,my,24,20,[M(6,0),L(12,0),L(8,14),L(20,14),L(18,20),L(0,20),L(6,0)],accent);
            p.path(mx+12,my,12,11,[M(3,0),L(12,0),L(9,11),L(0,11),L(3,0)],accent,.42);
        }
        for (i in 0...v.sections.length) {
            var sy = alignRows ? first+(i-offset+.5)*rowHeight-14.5 : y+8+i*30;
            var on = i == v.current;
            if (on) p.box(left+7,sy,36,29,9,accent);
            Icons.draw(p,v.sections[i].icon,left+25,sy+14.5,on ? dark : dim);
        }
        panel(x,y,width,height);
        heading(x,y,width,v.title,home ? "Sections" : v.title == v.name ? "" : v.name,v.position+" / "+v.count);
        rows(x+1,first,width-2,rowHeight);
        drawFooter(x,y+height-footer-1,width,foot);
        return y+height;
    }

    function heading(x:Float,y:Float,w:Float,title:String,name:String,position:String) {
        var end = x+w-14, start = x+14;
        var cy = y+22.8;
        var pos = Math.min(w*.32,p.width(position,11));
        p.text(position,end-pos,cy+2,pos,11,dim,400,"right");
        end -= pos+8;
        var sub = Math.min(83,p.width(name,11));
        var used = p.text(title,start,cy,end-start-sub-8,16,bright,700);
        p.text(name,start+used+8,cy+2,sub,11,dim);
        p.box(x+1,y+header,w-2,1,0,white,.09);
    }

    function hints(compact:Bool):Array<Hint> {
        if (v.live != null) {
            var list:Array<Hint> = [];
            if (v.focus >= 0) {
                var row = v.rows[v.focus];
                if (row.plan == "" && row.lock == "") {
                    var action = switch row.kind {
                        case _ if (row.id == "places.name.save"): "Save";
                        case _ if (StringTools.startsWith(row.id,"places.name.letter.")): "Add";
                        case _ if (tinted(row.id)): "Apply tint";
                        case Toggle(on) if (StringTools.startsWith(row.id,"vehicles.part.")): on ? "Remove" : "Install";
                        case Submenu(_): "Open";
                        case Toggle(on): on ? "Turn off" : "Turn on";
                        case Readout(_) | Unknown(_): "";
                        case Choice(_,_,_) if (!row.opens && row.id != "chars.criminal_profile" && row.id != "chars.relationship"): "";
                        case Stars(_,_) if (row.id == "police.highest_level_allowed"): "";
                        default: row.opens ? "Open" : "Apply";
                    }
                    if (row.hold) list.push({key:"Hold A",label:"Confirm"});
                    else if (action != "") list.push({key:"A",label:action});
                    switch row.kind {
                        case Colour(_) if (row.id == "vehicles.tint"): list.push({key:"◀▶",label:"Palette"});
                        case Slider(_,_,_,_,_) | Stars(_,_) | Choice(_,_,_): list.push({key:"◀▶",label:"Adjust"});
                        default:
                    }
                }
            }
            list.push({key:"B",label:home ? "Close" : "Back"});
            if (!compact) list.push({key:"LB RB",label:"Section"});
            list.push({key:"X",label:"Favourite"});
            return [for (hint in list) if (liveKeys.indexOf(hint.key) >= 0) hint];
        }
        var list = [{key:"A",label:"Apply"},{key:"B",label:"Back"},{key:"LB RB",label:"Section"}];
        if (!compact) {
            list.insert(1,{key:"◀▶",label:"Adjust"});
            list.push({key:"X",label:"Favourite"});
            list.push({key:"Y",label:"Search"});
        }
        return list;
    }

    function keyWidth(s:String) return Math.max(17,p.width(s,10,700)+8);

    function button(s:String,x:Float,y:Float) {
        var width = keyWidth(s);
        if (v.live != null) {
            var primary = s == "A" || s == "Hold A";
            p.box(x,y,width,17,5,primary ? accent : white,primary ? 1 : .14);
            p.text(s,x,y+8.5,width,10,primary ? dark : bright,700,"center");
            return width;
        }
        var a = liveKeys.indexOf(s) >= 0 ? 1. : .35;
        p.box(x,y,width,17,8.5,white,.16*a);
        p.text(s,x,y+8.5,width,10,dim,700,"center",a);
        return width;
    }

    function footerHeight(foot:Array<Hint>,w:Float) {
        var width = 0., height = 34.;
        for (h in foot) {
            var span = keyWidth(h.key)+4+p.width(h.label,11);
            if (width+span > w) {
                height += 29;
                width = 0;
            }
            width += span+12;
        }
        return height;
    }

    function drawFooter(x:Float,y:Float,w:Float,foot:Array<Hint>) {
        p.box(x+1,y,w-2,1,0,white,.09);
        var at = x+14;
        y += 9;
        for (h in foot) {
            var width = p.width(h.label,11);
            if (at+keyWidth(h.key)+4+width > x+w-14) {
                at = x+14;
                y += 29;
            }
            at += button(h.key,at,y)+4;
            p.text(h.label,at,y+8.5,width,11,v.live == null ? dim : help,400,"left",liveKeys.indexOf(h.key) >= 0 ? 1 : .35);
            at += width+12;
        }
    }

    function rows(x:Float,y:Float,width:Float,height:Float) {
        if (v.live != null && v.focus >= 0 && Std.parseFloat(v.count) > v.rows.length) {
            var count = Std.parseFloat(v.count), track = height*v.rows.length-10;
            var thumb = Math.max(12,track*v.rows.length/count);
            var start = Std.parseFloat(v.position)-1-v.focus;
            p.box(x+width-5,y+5,2,track,1,white,.08);
            p.box(x+width-5,y+5+(track-thumb)*start/(count-v.rows.length),2,thumb,1,accent,.68);
        }
        for (i in 0...v.rows.length) {
            var row = v.rows[i], cy = y+height/2+(i == 0 ? 0 : .5);
            p.rows.push({x:x,y:y,w:width,h:height});
            if (i > 0) p.box(x,y,width,1,0,white,.04);
            if (i == v.focus) {
                p.layer = Picture.focus;
                p.box(x,y,width,height,0,accent,.26,0,0,0,.05);
                var border = i == 0 ? 0 : 1;
                p.box(x,y+6+border,3,height-12-border,2,accent);
                p.layer = Picture.face;
            }
            var start = x+13, right = x+width-13;
            if (home && v.compact) {
                Icons.draw(p,row.id,start+8,cy,i == v.focus ? accent : dim,16);
                start += 25;
            }
            if (v.favourites.indexOf(i) >= 0) {
                Icons.draw(p,"fav",start+6,cy,accent,12);
                start += 16;
            }
            var planned = row.plan != "", locked = row.lock != "";
            var state = v.live == null ? row.plan : row.id == "settings.open_with" ? "Fixed" : "Unavailable";
            var tag = planned ? p.width(state,10)+14 : 0;
            var markers = (row.save ? 16 : 0)+(planned ? tag+7 : 0);
            var alpha = planned && v.live == null ? .35 : 1.;
            var room = right-start-markers-8-38;
            if (locked) {
                var used = p.text(row.lock,right-room,cy,room,12,warn,400,"right");
                right -= used+8;
            } else if (row.hold && i == v.focus && v.hold != null) {
                ring(right-11,cy,v.hold);
                right -= 30;
                right -= p.text("keep holding",right-94,cy,94,12,warn,400,"right")+8;
            } else {
                if (row.opens && !row.kind.match(Submenu(_))) {
                    p.text("›",right-9,cy,9,12,dim,400,"right",alpha);
                    right -= 13;
                    room -= 13;
                }
                if (row.hold) {
                    var used = p.text("hold",right-34,cy,34,12,dim,400,"right",alpha);
                    right -= used+8;
                    room -= used+8;
                }
                var used = control(row,right,cy,room,alpha);
                if (used > 0) right -= used+8;
            }
            var weight = i == v.focus && !planned ? 600 : 400;
            var label = p.text(row.label,start,cy,right-start-markers,13,planned || locked ? dim : bright,weight);
            start += label;
            if (row.save) {
                p.text("✱",start+3,cy,13,13,warn,weight);
                start += 16;
            }
            if (planned) {
                var later = row.plan == "planned later";
                p.box(start+7,cy-9,tag,16,8,0,0,1,later ? white : warn,later ? .09 : .55);
                p.text(state,start+7,cy-1,tag,10,later ? dim : warn,400,"center");
            }
            y += height;
        }
    }

    function diamonds(x:Float,cy:Float,level:Float,max:Int,alpha:Float) {
        var d = 9/Math.sqrt(2.), a = 2/Math.sqrt(2.);
        for (i in 0...max) {
            p.path(x+12*i+4.5-d,cy-d,2*d,2*d,[
                M(d+a,a),L(2*d-a,d-a),Q(2*d,d,2*d-a,d+a),L(d+a,2*d-a),Q(d,2*d,d-a,2*d-a),
                L(a,d+a),Q(0,d,a,d-a),L(d-a,a),Q(d,0,d+a,a)
            ],i < level ? hot : white,alpha*(i < level ? 1 : .18));
        }
    }

    function stepLabel(row:Row,n:Float,unit:String) {
        if (v.look != null && row.id == "settings.text_size" && n >= 0 && n <= 2)
            return ["small","normal","large"][Std.int(n)];
        return Std.string(n)+(unit == "" || unit == "°" ? "" : " ")+unit;
    }

    function control(row:Row,right:Float,cy:Float,room:Float,alpha:Float):Float {
        function value(s:String, prefix="", suffix="", color=dim) {
            var label = p.fit(Metrics.printable(s),room-p.width(prefix+suffix,12),12);
            return p.text(prefix+label+suffix,right-room,cy,room,12,color,400,"right",alpha);
        }
        if (v.live != null && row.plan != "") return switch row.kind {
            case Submenu(s): value(s);
            case Choice(chosen,_,_): value(chosen);
            default: 0.;
        }
        return switch row.kind {
            case Action: 0.;
            case Unknown(_) | Readout("unknown"): value(v.live == null ? "unknown" : "Unavailable");
            case Submenu(s): value(s,"",s == "" ? "›" : " ›");
            case Readout(s): value(shown(s));
            case Toggle(on):
                p.box(right-30,cy-8,30,16,8,on ? accent : white,alpha*(on ? 1 : .16));
                p.box(right-(on ? 14 : 28),cy-6,12,12,6,on ? dark : 0xcfd6dd,alpha);
                30.;
            case Slider(draft,applied,min,max,unit):
                var track = v.compact ? 70. : 96.;
                var text = stepLabel(row,draft,unit);
                var budget = Math.max(32,room-track-22);
                var label = p.text(text,right-budget,cy,budget,12,dim,400,"right",alpha);
                track = Math.min(track,room-22-label);
                var start = right-label-15-track;
                var fill = min == max ? 0. : (draft-min)/(max-min)*track;
                p.box(start,cy-2,track,4,2,white,.16*alpha);
                p.box(start,cy-2,fill,4,2,accent,alpha);
                if (draft != applied && tinted(row.id)) p.box(start+(applied-min)/(max-min)*track-1,cy-7,2,14,1,bright,alpha);
                p.box(start+fill-6,cy-6,12,12,6,white,alpha);
                track+22+label;
            case Stars(n,max):
                if (max < 1 || max*12-3 > room) value(n+" / "+max);
                else {
                    var width = max*12-3;
                    diamonds(right-width,cy,n,Std.int(max),alpha);
                    width;
                }
            case Choice(chosen,display,options):
                var selected = options.indexOf(chosen);
                var width = -3.;
                for (i in 0...options.length) width += 17+p.width(options[i],11,i == selected ? 700 : 400);
                var colors = display == "" && selected >= 0;
                for (option in options) if (!StringTools.startsWith(option,"#") || !Parser.hex(option.substr(1),6)) colors = false;
                if (colors && options.length*22-3 <= room) {
                    palette(options,selected,right,cy,alpha);
                } else if (display != "" || selected < 0 || chosen == "" || options.length > 3
                    || options.join("").length+1 > 28 || width > room) {
                    value(shown(display == "" ? chosen : display),"‹ "," ›",StringTools.startsWith(display,"Draft: ") ? warn : dim);
                } else {
                    var at = right-width;
                    for (i in 0...options.length) {
                        var on = i == selected, weight = on ? 700 : 400;
                        var span = p.width(options[i],11,weight)+14;
                        p.box(at,cy-9.425,span,18.85,6,on ? accent : white,alpha*(on ? 1 : .08));
                        p.text(options[i],at,cy,span,11,on ? dark : dim,weight,"center",alpha);
                        at += span+3;
                    }
                    width;
                }
            case Colour(rgb) if (tinted(row.id)):
                var hex = "#";
                for (shift in [20,16,12,8,4,0]) hex += "0123456789abcdef".charAt((rgb >> shift) & 15);
                p.box(right-34,cy-8,34,16,6,rgb,alpha,1,white,.16*alpha);
                40+p.text(hex,right-room,cy,room-40,12,dim,400,"right",alpha);
            case Colour(rgb): swatch(right,cy,rgb,alpha);
        }
    }

    function ring(cx:Float,cy:Float,percent:Int) {
        p.box(cx-11,cy-11,22,22,11,white,.16);
        var slice:Array<Pen> = [M(11,11),L(11,0)];
        var step = Math.PI/5, radius = 11/Math.cos(step/2);
        for (i in 0...Std.int(percent/10)) {
            var mid = (i+.5)*step, end = (i+1)*step;
            slice.push(Q(11+radius*Math.sin(mid),11-radius*Math.cos(mid),11+11*Math.sin(end),11-11*Math.cos(end)));
        }
        if (percent > 0) p.path(cx-11,cy-11,22,22,slice,warn);
        p.box(cx-8,cy-8,16,16,8,0x12161b);
        p.text("A",cx-8,cy,16,9,bright,700,"center");
    }

    function palette(options:Array<String>,selected:Int,right:Float,cy:Float,alpha:Float) {
        var width = 22*options.length-3.;
        for (i in 0...options.length) {
            var x = right-width+22*i;
            p.box(x,cy-9.425,19,18.85,6,white,alpha*(i == selected ? .2 : .08));
            p.box(x+5.5,cy-4,8,8,4,Std.parseInt("0x"+options[i].substr(1)),alpha);
        }
        return width;
    }

    function swatch(right:Float,cy:Float,rgb:Int,alpha:Float) {
        p.box(right-16,cy-8,16,16,8,rgb,alpha,1,white,.16*alpha);
        return 16.;
    }

    function tags(list:Array<Tag>,x:Float,y:Float,w:Float,cap:Float) {
        var at = x;
        for (tag in list) {
            var width = Math.min(cap,p.width(tag.label,11)+20);
            if (at+width > x+w+.001) {
                at = x;
                y += chipH+5;
            }
            var edge = tag.color == dim ? white : tag.color;
            var inset = tag.wrap ? 5 : 10;
            var lines = tag.wrap ? p.lines(tag.label,width-2*inset,3,11) : [tag.label];
            var height = chipH+(lines.length-1)*14.85;
            if (!tag.counter) p.box(at,y,width,height,20,0,0,1,edge,tag.color == dim ? .09 : tag.color == warn ? .55 : .5);
            for (i in 0...lines.length)
                p.text(lines[i],at+inset,y+chipH/2+i*14.85,width-2*inset,11,tag.color,400,"center");
            y += height-chipH;
            at += width+5;
        }
        return list.length == 0 ? y : y+chipH;
    }

    function sideCards(x:Float,y:Float,w:Float) {
        if (v.side != null) y = details(v.side,x,y,w,v.chips.length > 7 ? 8 : 10)+8;
        p.text("Active now",x+14,y+20.775,w-28,13,bright,700);
        if (v.live != null) {
            var badge = Math.min(62,Math.max(28,p.width(v.active,11,700)+14));
            p.box(x+w-14-badge,y+11.275,badge,19,9.5,accent,.12);
            p.text(v.active,x+w-14-badge,y+20.775,badge,11,accent,700,"center");
        }
        var list:Array<Tag> = [];
        for (i in 0...v.chips.length) {
            var chip = v.chips[i];
            var counter = i == 15 && StringTools.startsWith(chip,"+") && StringTools.endsWith(chip," more");
            list.push({label:chip,color:counter ? dim : accent,counter:counter});
        }
        var cap = list.length > 7 ? (w-33)/2 : w-28;
        var bottom = tags(list,x+14,y+34.55,w-28,cap)+12;
        panel(x,y,w,bottom-y);
        return bottom;
    }

    function vehicleGrid() {
        var picker = v.picker;
        var w = 474., side = left+w+8;
        var foot = [{key:"A",label:"Spawn nearby"},{key:"X",label:"Spawn and get in"},
            {key:"Y",label:"Favourite"},{key:"LB RB",label:"Class"},{key:"LT RT",label:"Page"}];
        if (v.live != null) {
            foot = [{key:"A",label:"Options"},{key:"B",label:"Back"},{key:"LB RB",label:"Class"},{key:"LT RT",label:"Page"}];
            foot = [for (hint in foot) if (liveKeys.indexOf(hint.key) >= 0 && (hint.key != "A" || v.focus >= 0)) hint];
        }
        heading(left,top,w,"Spawn vehicle","Vehicles",v.title+" · "+picker.page+" of "+picker.pages);
        var classes = ["Favourites","Recent"];
        if (classes.indexOf(v.title) < 0 && v.title != "") classes.push(v.title);
        var filters = [for (s in classes) {label:s,color:s == v.title ? accent : dim}];
        var y = tags(filters,left+13,top+1+header+10,w-26,150)+10;
        p.box(left+1,y,w-2,1,0,white,.09);
        y += 11;
        var cardW = (w-22-3*7)/4, cardH = 18+44+6+line+17.55;
        for (i in 0...picker.cards.length) {
            var card = picker.cards[i];
            var x = left+11+(i%4)*(cardW+7), at = y+Std.int(i/4)*(cardH+7);
            var selected = i == v.focus;
            p.box(x,at,cardW,cardH,11,white,.05,selected ? 2 : 1,selected ? accent : white,selected ? 1 : .09);
            p.image(i,x+9,at+9,cardW-18,44,"vehicles",dim);
            var favourite = i < v.rows.length && StringTools.startsWith(v.rows[i].label,"* ");
            var cy = at+59+line/2;
            var inset = favourite ? 15 : 0;
            if (favourite) Icons.draw(p,"fav",x+15,cy,accent,12);
            p.text(shown(card.name),x+9+inset,cy,cardW-18-inset,12,bright,700);
            var info = card.maker == "" ? card.category : card.maker+" · "+card.category;
            p.text(info,x+9,at+59+line+8.775,cardW-18,10.5,dim);
        }
        var bands = Math.ceil(picker.cards.length/4);
        var gridBottom = y+bands*cardH+Math.max(0,bands-1)*7+10;
        var detail = top;
        if (v.focus >= 0 && v.focus < picker.cards.length) {
            var card = picker.cards[v.focus];
            p.box(side+14,top+12,178,102,11,white,.05,1);
            p.image(v.focus,side+23,top+21,160,84,"vehicles",dim);
            p.text(shown(card.name),side+14,top+131.775,178,13,bright,700);
            detail = top+145.55;
            var copy = card.maker == "" ? card.category : card.maker+" · "+card.category;
            if (v.side != null && v.side.help != "") {
                if (StringTools.startsWith(v.side.help,card.category+". ")) {
                    copy = card.maker == "" ? v.side.help : card.maker+" · "+v.side.help;
                } else copy += " · "+v.side.help;
            }
            if (v.rows[v.focus].lock != "") copy = v.rows[v.focus].lock;
            for (s in p.lines(copy,178,5)) {
                p.text(s,side+14,detail+line/2,178,12,help);
                detail += line;
            }
            var list = v.side == null ? [] : sideTags(v.side);
            detail = tags(list,side+14,detail+8,178,178)+12;
            panel(side,top,206,detail-top);
            detail += 8;
        } else if (v.side != null) {
            detail = details(v.side,side,top,206,7)+8;
        }
        p.text("Recent",side+14,detail+20.775,178,13,bright,700);
        var bottom = detail+34.55;
        if (picker.recent.length == 0) {
            for (s in p.lines("The last ten vehicles you spawned, newest first.",178,3)) {
                p.text(s,side+14,bottom+line/2,178,12,help);
                bottom += line;
            }
        }
        for (card in picker.recent) {
            p.text(shown(card.name),side+14,bottom+line/2,178,12,help);
            bottom += line;
        }
        bottom += 12;
        panel(side,detail,206,bottom-detail);
        var footer = footerHeight(foot,w-28);
        bottom = Math.max(bottom,gridBottom+footer+1);
        panel(left,top,w,bottom-top);
        drawFooter(left,bottom-footer-1,w,foot);
        if (v.report != null) report(724);
        return bottom;
    }

    function release() {
        var w = 474., foot = hints(false);
        var footer = footerHeight(foot,w-28);
        var first = top+1+header;
        var listBottom = first+v.rows.length*rowHeight+footer+1;
        var reportBottom = report(left+w+8);
        var bottom = Math.max(listBottom,Math.min(reportBottom,650));
        panel(left,top,w,bottom-top);
        heading(left,top,w,v.title,v.name,v.position+" / "+v.count);
        rows(left+1,first,w-2,rowHeight);
        drawFooter(left,bottom-footer-1,w,foot);
        return bottom;
    }

    function report(x:Float) {
        var r = v.report;
        var items = [for (group in ["Given back","Left alone","Could not"])
            for (item in r.items) if (item.outcome == group) item];
        if (items.length == 0) items.push({outcome:"",name:"Nothing to release",reason:""});
        if (r.overflow != "") items.push({outcome:"",name:r.overflow,reason:""});
        var columns = Math.ceil(items.length/22);
        var perColumn = Math.ceil(items.length/columns);
        var w = columns == 1 ? 206. : 1254-x;
        var span = (w-28-8*(columns-1))/columns;
        var maxLines = Std.int(Math.min(4,Math.floor(((694-top-46.55)/perColumn-11)/line)));
        p.text(r.heading,x+14,top+20.775,w-28,13,bright,700);
        var y = top+34.55, bottom = y;
        for (i in 0...items.length) {
            var item = items[i];
            var at = x+14+Std.int(i/perColumn)*(span+8);
            if (i%perColumn == 0) y = top+34.55;
            p.box(at,y,span,1,0,white,.05);
            var cy = y+6+line/2;
            var color = switch item.outcome {
                case "Given back": accent;
                case "Left alone": warn;
                default: hot;
            }
            var status = item.outcome.toLowerCase();
            var nameWidth = status == "" ? span : Math.min(span-p.width(status,11)-8,p.width(item.name,12));
            if (item.reason != "") status += ": "+item.reason;
            var room = span-nameWidth-8;
            var lines = p.lines(status,room,maxLines,11);
            if (maxLines >= 2 && p.width(status,11) > room && item.reason != "") {
                lines = [item.outcome.toLowerCase()].concat(p.lines(item.reason,span,maxLines-1,11));
            }
            p.text(item.name,at,cy,nameWidth,12,status == "" ? help : bright);
            for (j in 0...lines.length) {
                var width = j == 0 ? room : span;
                p.text(lines[j],at+span-width,cy+j*line,width,11,color,400,"right");
            }
            y += 11+Math.max(1,lines.length)*line;
            bottom = Math.max(y,bottom);
        }
        panel(x,top,w,bottom+12-top);
        return bottom+12;
    }

    function notice(bottom:Float) {
        var compact = v.compact && v.picker == null && v.report == null;
        var tone = v.notice.refusal ? warn : accent;
        var max = compact ? 318. : v.report != null ? 474. : 688.;
        var w = Math.min(max,42+p.width(v.notice.text,12));
        var x = compact ? (compactLeft ? 26. : 1254-w) : left, y = bottom+8;
        p.layer = Picture.toast;
        p.box(x,y,w,32.2,9,0x0d1014,opacity,1);
        p.path(x,y,9,32.2,[M(9,0),Q(0,0,0,9),L(0,23.2),Q(0,32.2,9,32.2),L(9,29.2),
            Q(3,29.2,3,23.2),L(3,9),Q(3,3,9,3),L(9,0)],tone);
        p.box(x+14,y+12.1,8,8,4,tone);
        p.text(v.notice.text,x+30,y+16.1,w-42,12,bright);
        p.layer = Picture.face;
    }

    function sideTags(s:Side) {
        var list:Array<Tag> = [];
        var life = switch s.effect {
            case "Held": "Held until you release it";
            case "Once": "Happens once";
            case "Running": "Runs until done";
            default: "";
        }
        if (life != "") list.push({label:life,color:accent});
        if (s.save) list.push({label:"Can reach your save",color:warn});
        if (s.plan != "" && v.live != null) {
            list.push({label:"Unavailable on this host",color:dim,wrap:true});
        } else if (s.plan != "") {
            var when = switch s.plan {
                case "planned 1.0": "1.0";
                case "planned 1.1": "1.1";
                default: "later, game call not found";
            }
            list.push({label:"Not working yet · planned for "+when,color:dim,wrap:true});
        }
        return list;
    }

    function details(s:Side,x:Float,y:Float,w:Float,maxLines:Int) {
        var start = x+14, room = w-28;
        p.text(s.title,start,y+20.775,room,13,bright,700);
        var cy = y+34.55;
        if (v.focus >= 0 && !v.recovery) {
            var id = v.rows[v.focus].id;
            var equipment = StringTools.startsWith(id,"weapons.give_one.") || StringTools.startsWith(id,"weapons.remove.");
            var model = StringTools.startsWith(id,"vehicles.spawn_nearby.") || StringTools.startsWith(id,"vehicles.spawn_driver.")
                || StringTools.startsWith(id,"vehicles.favourite.");
            if (equipment || model) {
                p.image(0,start,cy,room,76,equipment ? "weapons" : "vehicles",dim);
                cy += 84;
                maxLines = 4;
            }
        }
        var prefix = "Not working yet · "+s.plan+". ";
        var copy = s.plan != "" && StringTools.startsWith(s.help,prefix) ? s.help.substr(prefix.length) : s.help;
        for (body in p.lines(copy,room,maxLines)) {
            p.text(body,start,cy+line/2,room,12,help);
            cy += line;
        }
        var values = [];
        if (s.value != "" && (v.live == null || s.value != "unknown")) values.push(shown(s.value));
        if (s.range != "") values.push(s.range);
        if (v.focus >= 0) switch v.rows[v.focus].kind {
            case Slider(draft,applied,_,_,unit) if (draft != applied):
                var label = v.look == null ? applied+(unit == "" ? "" : " "+unit) : stepLabel(v.rows[v.focus],applied,unit);
                values.push("applied "+label);
            default:
        }
        if (values.length > 0) {
            for (body in p.lines(values.join(" · "),room,2)) {
                p.text(body,start,cy+line/2,room,12,dim);
                cy += line;
            }
        }
        var list = sideTags(s);
        var bottom = tags(list,start,cy+8,room,room)+12;
        panel(x,y,w,bottom-y);
        return bottom;
    }
}
