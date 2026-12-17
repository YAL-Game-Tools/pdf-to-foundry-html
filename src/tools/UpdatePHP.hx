package tools;
import haxe.io.Path;
import sys.io.File;
import haxe.macro.Context;
import haxe.macro.Compiler;
import sys.FileSystem;
import haxe.crypto.Sha256;
using StringTools;

class UpdatePHP {
	public static macro function run():Void {
		Context.onAfterGenerate(() -> {
			#if RELEASE
			var dir = Path.directory(Compiler.getOutput());
			var now = Date.now();
			var nowStr = DateTools.format(Date.now(), "%F_%H-%M");
			var indexHTML = File.getContent(Path.join([dir, "index.html"]));
			indexHTML = indexHTML.replace("BUILD_DATE", nowStr);
			indexHTML = ~/"([^"]+)\?hash"/g.map(indexHTML, (rx:EReg) -> {
				var rel = rx.matched(1);
				var full = Path.join([dir, rel]);
				var hashBytes = Sha256.make(File.getBytes(full));
				var hashStr = "";
				for (i in 0 ... hashBytes.length) {
					hashStr += StringTools.hex(hashBytes.get(i), 2);
				}
				return '"$rel?hash=$hashStr"';
			});
			File.saveContent(Path.join([dir, "index.php"]), indexHTML);
			#end
		});
	}
}