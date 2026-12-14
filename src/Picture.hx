import Metrics.Measure;

typedef Box = {x:Float, y:Float, w:Float, h:Float}
typedef Run = {s:String, size:Float, weight:Int, color:Int, alpha:Float, align:String, spacing:Float, advance:Float}
enum Pen {
    M(x:Float, y:Float);
    L(x:Float, y:Float);
    Q(cx:Float, cy:Float, x:Float, y:Float);
}
enum Draw {
    Rect(radius:Float, color:Int, alpha:Float, end:Float, border:Float, edge:Int, opacity:Float);
    Path(points:Array<Pen>, color:Int, alpha:Float, stroke:Float);
    Text(run:Run);
}
typedef Op = {bounds:Box, draw:Draw}

class Picture {
    public static inline var scale = 1.5;
    public static inline var base = 0;
    public static inline var focus = 1;
    public static inline var face = 2;
    public static inline var toast = 3;
    public var layers:Array<Array<Op>> = [[],[],[],[]];
    public var layer = face;
    public var rows:Array<Box> = [];
    public var icons:Array<String> = [];
    public var images:Array<{index:Int,bounds:Box}> = [];
    public var measure:Measure;
    public var zoom = 1.;
    public var shiftX = 0.;
    public var shiftY = 0.;

    var step:Int;

    public function new(measure:Measure, step=0) {
        this.measure = measure;
        this.step = step;
    }

    public function fitScreen(anchor:Float, top:Float) {
        var left = anchor, right = anchor, bottom = top;
        for (layer in layers) for (op in layer) {
            var b = op.bounds;
            left = Math.min(left,b.x);
            right = Math.max(right,b.x+b.w);
            top = Math.min(top,b.y);
            bottom = Math.max(bottom,b.y+b.h);
        }
        var span = right-left;
        anchor = anchor > 640 ? right : left;
        var target = step < 0 ? 1. : step > 0 ? 1.4 : 1.25;
        var room = Math.max(anchor,1280-anchor)-26;
        zoom = Math.min(target, Math.min(room/span,(694-top)/(bottom-top)));
        shiftX = anchor*(1-zoom);
        shiftY = top*(1-zoom);
    }

    public function box(x:Float,y:Float,w:Float,h:Float,r:Float,color:Int,alpha=1.,border=0.,edge=0xffffff,opacity=.09,end=-1.) {
        if (w <= 0 || h <= 0) return;
        r = Math.min(r, Math.min(w,h)/2);
        layers[layer].push({bounds:{x:x,y:y,w:w,h:h},draw:Rect(r,color,alpha,end,border,edge,opacity)});
    }

    public function image(index:Int,x:Float,y:Float,w:Float,h:Float,icon:String,color:Int) {
        box(x,y,w,h,7,0xffffff,.10,0,0,0,.03);
        var ops = layers[layer];
        images.push({index:index,bounds:ops[ops.length-1].bounds});
        Icons.draw(this,icon,x+w/2,y+h/2,color);
    }

    public function path(x:Float,y:Float,w:Float,h:Float,points:Array<Pen>,color:Int,alpha=1.,stroke=0.) {
        layers[layer].push({bounds:{x:x,y:y,w:w,h:h},draw:Path(points,color,alpha,stroke)});
    }

    public static function place(b:Box,align:String,advance:Float,height:Float) {
        var offset = align == "right" ? b.w-advance : align == "center" ? (b.w-advance)/2 : 0.;
        return {x:b.x+offset,y:b.y+(b.h-height)/2};
    }

    public function width(s:String,size:Float,weight=400,spacing=0.) {
        return measure(Metrics.printable(s),size+step,weight,spacing);
    }

    public function fit(s:String,w:Float,size:Float,weight=400,spacing=0.):String {
        size += step;
        if (measure(s,size,weight,spacing) <= w+.000001) return s;
        if (measure("…",size,weight,spacing) > w) return "";
        var lo = 0, hi = s.length;
        while (hi-lo > 1) {
            var mid = (lo+hi) >> 1;
            if (measure(s.substr(0,mid)+"…",size,weight,spacing) <= w) lo = mid;
            else hi = mid;
        }
        return s.substr(0,lo)+"…";
    }

    public function text(s:String,x:Float,cy:Float,w:Float,size:Float,color:Int,weight=400,align="left",alpha=1.,spacing=0.) {
        s = fit(Metrics.printable(s),w,size,weight,spacing);
        if (s == "") return 0.;
        size += step;
        var advance = measure(s,size,weight,spacing);
        var t = {s:s, size:size, weight:weight, color:color, alpha:alpha, align:align, spacing:spacing, advance:advance};
        var h = size*1.35;
        layers[layer].push({bounds:{x:x,y:cy-h/2,w:w,h:h},draw:Text(t)});
        return advance;
    }

    public function lines(s:String,w:Float,max:Int,size=12.) {
        s = StringTools.trim(Metrics.printable(s));
        var lines:Array<String> = [];
        while (s != "" && lines.length < max) {
            var line = fit(s,w,size);
            if (line == s || lines.length == max-1 || line.length <= 1) {
                lines.push(line);
                break;
            }
            var next = line.lastIndexOf(" ");
            if (next <= 0) next = line.length - 1;
            lines.push(s.substr(0,next));
            s = StringTools.ltrim(s.substr(next));
        }
        return lines;
    }
}
