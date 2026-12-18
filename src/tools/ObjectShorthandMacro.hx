package tools;
import haxe.macro.Context;
import haxe.macro.Expr;
import haxe.macro.Type;

/**
	@author YellowAfterlife
	@see https://yal.cc/haxe-object-shorthand-macro
**/
class ObjectShorthandMacro {
	public static macro function osh(args:Array<Expr>):Expr {
		var pairs:Array<ObjectField> = [];
		for (arg in args) {
			var unpacked = arg;
			for (_ in 0 ... 8) {
				switch (unpacked.expr) {
					case EDisplay(e, displayKind): unpacked = e;
					case ECast(e, t): unpacked = e;
					case EUntyped(e): unpacked = e;
					default: break;
				}
			}
			switch (unpacked.expr) {
				case EField(e, field, kind): // obj.field -> field: obj.field
					pairs.push({ field: field, expr: arg });
				case EConst(CIdent(name)): // varname
					pairs.push({ field: name, expr: arg });
				case EObjectDecl(extras): // { extra: value }
					for (field in extras) pairs.push(field);
				case EBlock([]): // {}
					// probably just caught mid-completion!
				case EUnop(OpSpread, false, e): // ...obj -> x: obj.x, y: obj.y
					var p = e.pos;
					var etx = Context.typeExpr(e);
					switch (etx.t) {
						case TAnonymous(_.get() => at)
							|TType(_.get() => { type: TAnonymous(_.get() => at) }, _)
						:
							for (field in at.fields) {
								var name = field.name;
								pairs.push({
									field: name,
									expr: macro @:pos(p) $e.$name,
								});
							}
						case TInst(_.get() => ct, _)
							|TType(_.get() => { type: TInst(_.get() => ct, _) }, _)
						:
							for (field in ct.fields.get()) {
								if (field.isPublic && field.kind.match(FVar(_, _))) {
									var name = field.name;
									pairs.push({
										field: name,
										expr: macro @:pos(p) $e.$name,
									});
								}
							}
						default:
							Context.error("Can't unpack " + etx.t, p);
					}
				default:
					Context.error("Expected a `field`, `object.field`, or `{ ...fields }`. Got " + arg.expr.getName(), arg.pos);
			}
		}
		return {
			expr: EObjectDecl(pairs),
			pos: Context.currentPos(),
		}
	}
}