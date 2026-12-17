import js.html.Node;
import js.html.SelectElement;
import tools.FoundryHelper;
import js.html.Element;
import js.lib.RegExp;
import js.lib.Object;
import pdf.PDFLabel;
import js.html.Console;
import js.html.CanvasRenderingContext2D;
import js.html.CanvasElement;
import pdf.PDFTextContent;
import pdf.PDFPage;
import js.html.InputElement;
import pdf.PDFDocument;
import js.Browser.document;
using StringTools;
import js.Browser.window;

class Reader {
	static var firstTime = true;
	//
	static function getFieldFlag(name:String) {
		var fd:InputElement = cast document.getElementById("edge-" + name);
		if (firstTime) {
			fd.addEventListener("change", _ -> {
				pdf.PDFHelper.update();
			});
		}
		return fd.checked;
	}
	static function setFieldFlag(name:String, value:Bool) {
		var fd:InputElement = cast document.getElementById("edge-" + name);
		fd.checked = value;
	}
	//
	static function getFieldValue(name:String, defValue:Float = 0):Float {
		var fd:InputElement = cast document.getElementById("edge-" + name);
		if (firstTime) {
			fd.addEventListener("input", _ -> {
				pdf.PDFHelper.update();
			});
		}
		var num = Std.parseFloat(fd.value);
		if (Math.isNaN(num)) {
			fd.classList.add("invalid");
			return defValue;
		} else {
			fd.classList.remove("invalid");
			return num;
		}
	}
	//
	static function getEdgeValue(name:String, defValue:Float = 0):Float {
		return getFieldValue(name, defValue * 100) / 100;
	}
	static function setEdgeValue(name:String, value:Float = 0) {
		var fd:InputElement = cast document.getElementById("edge-" + name);
		fd.value = (cast (value * 100)).toFixed(2);
	}
	//
	@:expose("hxReadPage")
	public static function run(
		doc:PDFDocument, page:PDFPage, textContent:PDFTextContent,
		canvas:CanvasElement, ctx:CanvasRenderingContext2D, scale:Float,
		firstRender:Bool, preview:Element
	) {
		var forFoundry = getFieldFlag("foundry");
		var pageWidth = page.width;
		var pageHeight = page.height;
		//
		var allLabels = [];
		function convertLabel(label:PDFLabel) {
			var mtx = label.transform;
			var x = mtx.tx;
			var y = pageHeight - mtx.ty - label.height;
			return osh([x, y, label.width, label.height], {
				text: label.str,
				right: x + label.width,
				bottom: y + label.height,
				font: label.fontName,
				raw: label,
			});
		}
		//
		if (firstRender && getFieldFlag("auto")) {
			var twoCol = [[], []];
			var threeCol = [[], [], []];
			var canThreeCol = getFieldFlag("auto-three");
			for (label in textContent.items.map(convertLabel)) {
				if (label.x < pageWidth * 0.4) {
					twoCol[0].push(label);
				} else twoCol[1].push(label);
				if (canThreeCol) {
					if (label.x < pageWidth * 0.3) {
						threeCol[0].push(label);
					} else if (label.x < pageWidth * 0.5) {
						threeCol[1].push(label);
					} else threeCol[2].push(label);
				}
			}
			function findMostCommonX(labels:Array<{x:Float}>) {
				var best = labels.findMostCommon(l -> l.x);
				var next = best.pairs[1];
				if (best.count <= 4) return null;
				if (next != null && next.value < best.value && next.arr.length > 4) {
					// a column with a big aside?
					return next.value;
				}
				return best.value;
			}
			var twoPos = twoCol.map(findMostCommonX);
			var threePos = threeCol.map(findMostCommonX);
			var columnCount:SelectElement = cast document.getElementById("edge-column-count");
			if (canThreeCol && threePos[0] != null && threePos[1] != null && threePos[2] != null) {
				columnCount.value = "3";
				var left = threePos[0] - 1;
				var midLeft = threePos[1] - 1;
				var midRight = threePos[2] - 1;
				var diff = Math.min(midLeft - left, midRight - midLeft);
				var right = midRight + diff;
				setEdgeValue("left", left / pageWidth);
				setEdgeValue("right", 1 - right / pageWidth);
			} else if (twoPos[0] != null && twoPos[1] != null) {
				columnCount.value = "2";
				var left = twoPos[0] - 1;
				var center = twoPos[1] - 1;
				var right = center + (center - left);
				setEdgeValue("left", left / pageWidth);
				setEdgeValue("right", 1 - right / pageWidth);
			} else if (twoPos[0] != null) {
				columnCount.value = "1";
				setEdgeValue("left", (twoPos[0] - 1) / pageWidth);
				setEdgeValue("right", 0);
			}
		}
		//
		var edgeX = getEdgeValue("x");
		var edgeLeft = pageWidth * (edgeX + getEdgeValue("left"));
		var edgeRight = pageWidth * (edgeX + 1 - getEdgeValue("right"));
		var edgeTop = pageHeight * (getEdgeValue("top"));
		var edgeBottom = pageHeight * (1 - getEdgeValue("bottom"));
		var edgeColumnCount = Math.round(getFieldValue("column-count"));
		if (edgeColumnCount < 1) edgeColumnCount = 1;
		//
		firstTime = false;
		//
		ctx.save();
		ctx.scale(scale, scale);
		ctx.strokeStyle = "#4499FF40";
		ctx.lineWidth = 2;
		//
		ctx.strokeRect(edgeLeft, edgeTop, edgeRight-edgeLeft, edgeBottom-edgeTop);
		var columns = [];
		for (i in 0 ... edgeColumnCount) {
			var left = edgeLeft + (edgeRight - edgeLeft) * (i / edgeColumnCount);
			if (i > 0) ctx.drawLine(left, edgeTop, left, edgeBottom);
			columns.push({
				labels: [],
				left: left,
				right: edgeLeft + (edgeRight - edgeLeft) * ((i + 1) / edgeColumnCount),
			});
		}
		//
		for (raw in textContent.items) {
			var label = convertLabel(raw);
			// clearly out of bounds?
			if (label.x < edgeLeft
				|| label.right > edgeRight
				|| label.y < edgeTop
				|| label.bottom > edgeBottom
			) {
				//drawRect(x, y, width, height);
				//Console.log("Out of bounds!", label);
				continue;
			}
			
			for (column in columns) {
				if (label.x >= column.left && label.right <= column.right) {
					ctx.strokeRect(label.x, label.y, label.width, label.height);
					allLabels.push(label);
					column.labels.push(label);
					break;
				}
			}
		}
		//
		var commonHeight = allLabels.findMostCommonEx((arr, add) -> {
			for (label in arr) {
				var h = label.height;
				if (h > 0) add(h);
			}
		}).value;
		var commonFont = allLabels.findMostCommon(q -> q.font).value;
		
		// figure out which fonts are bold/italic:
		var fontProps = new Map();
		for (style in textContent.styles.keys()) {
			var font = page.commonObjs.getFont(style);
			if (font == null) continue;
			static var rxBold = new RegExp("(?:^|[a-z]|\\b)bold", "i");
			static var rxItalic = new RegExp("(?:^|[a-z]|\\b)italic", "i");
			var name = font.name;
			var bold = font.black ?? font.bold ?? rxBold.test(name);
			var italic = font.italic ?? rxItalic.test(name);
			fontProps[style] = osh([name, bold, italic]);
		}
		
		// helpers
		function appendArray(e:Element, arr:Array<Node>) {
			for (node in arr) e.append(node);
		}
		function flushTextParts_append(e:Element, parts:Array<String>) {
			var text = parts.join("\n");
			var nodes = FoundryHelper.convertForFoundry(text);
			appendArray(e, nodes);
			return [];
		}
		
		//
		preview.innerHTML = "";
		for (colID => column in columns) {
			var labels = column.labels;
			if (colID == 1) preview.append(document.createElement("hr"));
			//
			var lastY = -1.0;
			var commonX = labels.findMostCommon(q -> q.x).value;
			var wasCommon = true;
			var wasHeader = false;
			var wasIndented = false;
			//
			var out:Element = document.createParagraphElement();
			preview.append(out);
			//
			var textParts:Array<String> = [];
			inline function flushTextParts() {
				if (textParts.length > 0) {
					textParts = flushTextParts_append(out, textParts);
				}
			}
			//
			for (label in labels) {
				var text = label.text.trim();
				if (text == "") continue;
				//
				var sameLine = label.y == lastY;
				var isHeader = label.height > commonHeight && !sameLine;
				var isCommon = label.font == commonFont;
				var font = fontProps[label.font];
				var isBold = font?.bold;
				var isItalic = font?.italic;
				// hopefully just inline formatting!
				if ((isBold || isItalic && !isHeader)) isCommon = true;
				//
				var isIndented:Bool = sameLine ? null : label.x > commonX;
				
				// new paragraph?
				if (
					(isIndented != null && isIndented && !wasIndented) // indented paragraph!
					|| isHeader != wasHeader // header starts/ends
					|| isCommon != wasCommon && isIndented != null // new block with font change
				) {
					flushTextParts();
					if (out.childNodes.length == 0) out.remove();
					out = document.createElement(isHeader ? "h2" : "p");
					preview.append(out);
				}
				
				//
				var prev = out.childNodes.length > 0 ? out.childNodes[out.childNodes.length - 1] : null;
				var wantSep = prev != null;
				if (wantSep) {
					static var rxPunctuation = new RegExp("^[,.:\"]");
					var prevTag = (cast prev:Element).tagName;
					if ((prevTag == "B" || prevTag == "I") && rxPunctuation.test(text)) {
						wantSep = false;
					}
				}
				if (wantSep) out.append(" ");
				//
				var nodes;
				if (forFoundry) {
					nodes = FoundryHelper.convertForFoundry(text);
				} else nodes = [document.createTextNode(text)];
				inline function appendOrQueue() {
					if (forFoundry) {
						textParts.push(text);
					} else out.append(text);
				}
				inline function appendTo(target:Element) {
					if (forFoundry) {
						appendArray(target, FoundryHelper.convertForFoundry(text));
					} else target.append(text);
				}
				//
				if (isHeader) {
					// ignore formatting in headers
					appendOrQueue();
				} else if (isBold) {
					flushTextParts();
					var b = document.createElement("b");
					appendTo(b);
					out.append(b);
				} else if (isItalic) {
					flushTextParts();
					var i = document.createElement("i");
					appendTo(i);
					out.append(i);
				} else {
					appendOrQueue();
				}
				//
				lastY = label.y;
				wasHeader = isHeader;
				wasCommon = isCommon;
				if (isIndented != null) wasIndented = isIndented;
			} // for label in labels
			flushTextParts();
		} // for column in columns
		
		// add line breaks for readability:
		var previewElements = [for (e in preview.children) e];
		for (i => e in previewElements) if (i > 0) {
			switch (e.tagName) {
				case "H2", "HR":
					e.before("\n\n");
				default:
					e.before("\n");
			}
		}
		
		//
		ctx.restore();
	}
}