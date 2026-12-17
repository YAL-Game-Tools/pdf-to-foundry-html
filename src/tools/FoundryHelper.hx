package tools;

import haxe.Constraints.Function;
import js.html.Element;
import js.html.Node;
import js.lib.RegExp;
import js.Browser.document;

@:expose("FoundryHelper")
class FoundryHelper {
	static var rsSkills = (() -> {
		var word = "\\S+";
		var wordCap = "[A-Z]\\S*";
		var space = "\\s+";
		var skills = [
			"Acrobatics",
			"Arcana",
			"Athletics",
			"Crafting",
			"Deception",
			"Diplomacy",
			"Intimidation",
			'(?:$wordCap(?:$space$wordCap){0,3}?)${space}Lore', // [Cool][ Lore] / [The[ Coolest]][ Lore]
			"Medicine",
			"Nature",
			"Occultism",
			"Perception",
			"Performance",
			"Religion",
			"Society",
			"Stealth",
			"Survival",
			"Thievery",
			// sf2e
			"Computers",
			"Piloting",
		];
		return skills.join("|");
	})();
	static var rxSkill = new RegExp("(" + rsSkills + ")", "g");
	// ", or Performance"
	static var rsOrSkill = (() -> {
		var or = "or\\b";
		var commaOr = ",\\s*or\\b";
		return '(\\s*(?:,|$commaOr|$or)\\s*)($rsSkills)';
	})();
	static var rxOrSkill = new RegExp(rsOrSkill, "g");
	//
	static var rxSkillCheck = (() -> {
		var word = "\\S+";
		var space = "\\s+";
		var or = "or\\b";
		var commaOr = ",\\s*or\\b";
		return new RegExp('DC$space(\\d+)$space($rsSkills)'
			+ '($rsOrSkill)*'
		, "g");
	})();
	static var rxSavingThrow = new RegExp("DC"
		+ "\\s+(\\d+)"
		+ "(\\s+[Bb]asic)?"
		+ "\\s+(Fortitude|Reflex|Will)"
		+ "(?:\\s+[Ss]ave)?"
	, "g");
	static var rxActions = new RegExp("\\[(" + [
		"one-action",
		"two-actions",
		"three-actions",
		"free-action",
		"reaction",
	].join("|") + ")]", "g");
	static inline function replace(str:String, rx:RegExp, fn:Function):String {
		return (cast str).replace(rx, fn);
	}
	public static function convertForFoundry(text:String) {
		text = replace(text, rxSkillCheck, (mt:String, dc:String, skill:String, rest:String) -> {
			inline function createCheck(skill:String) {
				var parts = [skill, 'dc:$dc'];
				return '@Check[' + parts.join("|") + ']';
			}
			var out = createCheck(skill);
			if (rest != null) {
				var matches:Array<RegExpMatch> = js.Syntax.code('[...{0}.matchAll({1})]', rest, rxOrSkill);
				for (match in matches) {
					out += match[1] + createCheck(match[2]);
				}
			}
			return out;
		});
		text = (cast text).replace(rxSavingThrow, (mt:String, dc:String, basic:String, kind:String) -> {
			var parts = [kind, 'dc:$dc'];
			if (basic != null) parts.push("basic");
			return '@Check[' + parts.join("|") + ']';
		});
		//
		var nodes:Array<Node> = [];
		rxActions.lastIndex = 0;
		var start = 0;
		var mt = rxActions.exec(text);
		while (mt != null) {
			if (mt.index > start) {
				nodes.push(document.createTextNode(text.substring(start, mt.index)));
			}
			var glyph = switch (mt[1]) {
				case "one-action": "1";
				case "two-actions": "2";
				case "three-actions": "3";
				case "free-action": "f";
				case "reaction": "r";
				default: "?";
			}
			//
			var glyphSpan = document.createSpanElement();
			glyphSpan.className = "action-glyph";
			glyphSpan.append(glyph);
			nodes.push(glyphSpan);
			//
			start = mt.index + mt[0].length;
			mt = rxActions.exec(text);
		}
		if (start < text.length) {
			nodes.push(document.createTextNode(text.substring(start)));
		}
		//
		return nodes;
	}
}