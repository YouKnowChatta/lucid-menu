enum Control {
    Action;
    Submenu(summary:String);
    Toggle(on:Bool);
    Slider(draft:Float, applied:Float, min:Float, max:Float, unit:String);
    Stars(level:Float, max:Float);
    Choice(chosen:String, display:String, options:Array<String>);
    Readout(value:String);
    Colour(rgb:Int);
    Unknown(kind:String);
}

typedef Row = {
    label:String, lock:String, id:String, save:Bool, plan:String, opens:Bool, hold:Bool, kind:Control
}

typedef Side = {
    help:String, value:String, range:String, effect:String, title:String, save:Bool, plan:String
}

typedef Card = {
    name:String, maker:String, category:String, picture:String
}

typedef Picker = {
    page:String, pages:String, cards:Array<Card>, recent:Array<Card>
}

typedef Report = {
    heading:String, overflow:String, items:Array<{outcome:String, name:String, reason:String}>
}

typedef Notice = {refusal:Bool, text:String}

class View {
    static inline var defaultName = "Lucid";
    public var name = defaultName;
    public var customName(get,never):Bool;
    inline function get_customName():Bool return name != defaultName;
    public var compact = false;
    public var recovery = false;
    public var active:String;
    public var sections:Array<{label:String, icon:String}> = [];
    public var current = -1;
    public var title:String;
    public var position:String;
    public var count:String;
    public var focus = -1;
    public var rows:Array<Row> = [];
    public var side:Null<Side>;
    public var stats:Array<{name:String, value:String}> = [];
    public var chips:Array<String> = [];
    public var picker:Null<Picker>;
    public var report:Null<Report>;
    public var notice:Null<Notice>;
    public var hold:Null<Int>;
    public var live:Null<Array<String>>;
    public var favourites:Array<Int> = [];
    public var look:Null<{accent:Int, right:Bool, size:Int, opacity:Float}>;

    public function new() {}
}
