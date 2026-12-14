import Picture;

class Svg {
    static function n(value:Float) return Std.string(Math.round(value*1000)/1000);
    static function ink(rgb:Int) return "#"+StringTools.hex(rgb,6).toLowerCase();

    public static function render(p:Picture) {
        var svg = new StringBuf();
        svg.add('<svg xmlns="http://www.w3.org/2000/svg" width="1920" height="1080" viewBox="0 0 1280 720" font-family="DejaVu Sans, Segoe UI, sans-serif">\n');
        svg.add('<g transform="translate(${n(p.shiftX)} ${n(p.shiftY)}) scale(${p.zoom})">\n');
        var next = 0;
        for (layer in p.layers) for (op in layer) {
            var b = op.bounds;
            switch op.draw {
                case Rect(r,c,a,end,border,edge,opacity):
                    var fill = ink(c);
                    if (end >= 0) {
                        var id = "fill"+(next++);
                        var d = (b.w-b.h)/4;
                        var slope = r == 0 ? "" : ' gradientUnits="userSpaceOnUse" x1="${n(b.x+d)}" y1="${n(b.y-d)}" x2="${n(b.x+b.w-d)}" y2="${n(b.y+b.h+d)}"';
                        svg.add('<defs><linearGradient id="$id"$slope><stop stop-color="$fill" stop-opacity="${n(a)}"/><stop offset="1" stop-color="$fill" stop-opacity="${n(end)}"/></linearGradient></defs>\n');
                        fill = 'url(#$id)';
                        a = 1;
                    }
                    var half = border/2;
                    var stroke = border == 0 ? "" : ' stroke="${ink(edge)}" stroke-opacity="${n(opacity)}" stroke-width="${n(border)}"';
                    svg.add('<rect x="${n(b.x+half)}" y="${n(b.y+half)}" width="${n(b.w-border)}" height="${n(b.h-border)}" rx="${n(Math.max(0,r-half))}" fill="$fill" fill-opacity="${n(a)}"$stroke/>\n');
                case Path(pens,c,a,stroke):
                    var paint = stroke == 0 ? 'fill="${ink(c)}"' : 'fill="none" stroke="${ink(c)}" stroke-width="${n(stroke)}" stroke-linejoin="round" stroke-linecap="round"';
                    svg.add('<path $paint opacity="${n(a)}" d="');
                    for (pen in pens) svg.add(switch pen {
                        case M(x,y): 'M${n(b.x+x)} ${n(b.y+y)}';
                        case L(x,y): 'L${n(b.x+x)} ${n(b.y+y)}';
                        case Q(cx,cy,x,y): 'Q${n(b.x+cx)} ${n(b.y+cy)} ${n(b.x+x)} ${n(b.y+y)}';
                    });
                    svg.add('"/>\n');
                case Text(t):
                    var anchor = t.align == "right" ? "end" : t.align == "center" ? "middle" : "start";
                    var at = Picture.place(b,t.align,0,0);
                    var y = at.y+.346*t.size;
                    svg.add('<text x="${n(at.x)}" y="${n(y)}" text-anchor="$anchor" font-size="${n(t.size)}" font-weight="${t.weight}" fill="${ink(t.color)}" opacity="${n(t.alpha)}" letter-spacing="${n(t.spacing)}" textLength="${n(t.advance)}" lengthAdjust="spacingAndGlyphs" xml:space="preserve">${StringTools.htmlEscape(t.s)}</text>\n');
            }
        }
        svg.add("</g>\n</svg>\n");
        return svg.toString();
    }
}
