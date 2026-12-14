class Diagnostic {
    public static function ascii(text:String,limit:Int) {
        var clean = "";
        var end = text.length < limit ? text.length : limit;
        for (i in 0...end) {
            var c = text.charCodeAt(i);
            clean += c >= 32 && c <= 126 ? text.charAt(i) : "?";
        }
        return clean;
    }

    public static function reason(stage:String,error:Dynamic,limit=200):String {
        var name = "", id = "", message = "";
        try {
            if (Std.isOfType(error,String)) return ascii(stage+": "+(error:String),limit);
            var value = error.name;
            if (value != null) name = Std.string(value);
        } catch (_:Dynamic) name = "";
        try {
            var value = error.errorID;
            if (value != null) id = "#"+Std.string(value);
        } catch (_:Dynamic) id = "";
        try {
            var value = error.message;
            if (value != null) message = Std.string(value);
        } catch (_:Dynamic) message = "";
        var detail = name;
        if (id != "") detail += (detail == "" ? "" : " ")+id;
        if (message != "") detail += (detail == "" ? "" : " ")+message;
        if (detail == "") {
            try detail = Std.string(error) catch (_:Dynamic) detail = "unprintable error";
        }
        return ascii(stage+": "+detail,limit);
    }
}
