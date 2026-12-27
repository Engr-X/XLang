#file.outerClass("TypeBindTest")
package xlang.compiler.semantic.bind

import xlang.Diagnostics
import xlang.compiler.lexer.Tokenizer
import xlang.compiler.parser.Parser
import xlang.compiler.parser.expression.Expression
import xlang.compiler.parser.program.Field
import xlang.compiler.parser.program.Function
import xlang.compiler.parser.program.FunctionParam
import xlang.compiler.parser.program.FunctionParams
import xlang.compiler.parser.program.Member
import xlang.compiler.parser.program.PackageDeclaration
import xlang.compiler.parser.program.Struct
import xlang.compiler.parser.program.StructConstructor
import xlang.compiler.parser.statement.Statement
import xlang.compiler.parser.statement.VariableDefine
import xlang.compiler.parser.stmtexpr.Block
import xlang.compiler.semantic.NormalizedProgram
import xlang.compiler.semantic.structure.PackageTree
import xlang.compiler.type.BlobType
import xlang.compiler.type.NormalType
import xlang.compiler.type.Type
import xlang.lexer.TokenList
import xlang.parser.ParserResult
import xlang.test.TestCase
import xlang.test.TestGroup
import xlang.test.TestUnion
import xlang.util.ArrayList
import xlang.util.string.String
import xlang.util.string.StringBuilder


val TEST_GROUP: pointer<TestGroup> = genTest()


fun genTest() -> pointer<TestGroup>
{
    val result: pointer<TestGroup> = new TestGroup("xlang.compiler.semantic.bind.TypeBind")
    val cases: blob[sizeof(pointer<TestCase>) * 12]
    val tests: pointer<pointer<TestCase>> = cases as pointer<pointer<TestCase>>
    tests[0] = new TestCase("nullArguments", nullArgumentsTest)
    tests[1] = new TestCase("fieldAndInitializer", fieldAndInitializerTest)
    tests[2] = new TestCase("functionSignatureAndBody", functionSignatureAndBodyTest)
    tests[3] = new TestCase("constructorSignatureAndBody", constructorSignatureAndBodyTest)
    tests[4] = new TestCase("continueAfterError", continueAfterErrorTest)
    tests[5] = new TestCase("qualifiedType", qualifiedTypeTest)
    tests[6] = new TestCase("programCacheIsolation", programCacheIsolationTest)
    tests[7] = new TestCase("blobSizeExpression", blobSizeExpressionTest)
    tests[8] = new TestCase("blobSizeError", blobSizeErrorTest)
    tests[9] = new TestCase("pointerToInt", pointerToIntTest)
    tests[10] = new TestCase("nestedPointerToInt", nestedPointerToIntTest)
    tests[11] = new TestCase("pointerToDiagnostic", pointerToDiagnosticTest)

    for (var i: int = 0; i < 12; i++):
        result.addTestUnion(new TestUnion(TestCase.TYPE, tests[i], null))

    return result
}


private fun makeProgram(
    body: pointer<Struct>, packageName: pointer<char>
) -> pointer<NormalizedProgram>
{
    val packagePath: pointer<ArrayList> = new ArrayList(sizeof(pointer<char>))
    packagePath.push(packageName.ref)
    val declaration: pointer<PackageDeclaration> = new PackageDeclaration(packagePath)
    return NormalizedProgram.fromStruct(null, null, declaration, null, body, null)
}


private fun registerProgram(
    program: pointer<NormalizedProgram>, tree: pointer<PackageTree>
) -> pointer<NormalizedProgram>
{
    val programs: pointer<ArrayList> = new ArrayList(sizeof(NormalizedProgram))
    programs.push(program)
    tree.registerPrograms(programs)
    // ArrayList stores a value copy; bind the copy that received the node backlink.
    return programs.get(0) as pointer<NormalizedProgram>
}


private fun resolvedAs(type: pointer<NormalType>, name: pointer<char>) -> bool
{
    if type == null || !type.isResolved():
        return false

    val text: pointer<StringBuilder> = type.toString()
    return text != null && String.streq(text.getText(), name)
}


private fun nullArgumentsTest() -> int
{
    val type: pointer<NormalType> = NormalType.unresolved("Host")
    val body: pointer<Struct> = new Struct("Host", null)
    body.addMember(Member.fromField(new Field("value", Type.fromNormal(type))))
    val tree: pointer<PackageTree> = new PackageTree()
    val program: pointer<NormalizedProgram> = registerProgram(makeProgram(body, "example"), tree)
    val diagnostics: pointer<Diagnostics> = new Diagnostics()

    val missing: pointer<NormalizedProgram> = null
    TypeBind.bind(missing, tree, null, diagnostics)
    TypeBind.bind(program, null, null, diagnostics)
    TypeBind.bind(program, tree, null, null)

    if diagnostics.hasError() || type.isResolved():
        return 1

    TypeBind.bind(program, tree, null, diagnostics)
    return if !diagnostics.hasError() && resolvedAs(type, "example.Host"): 0 else: 2
}


private fun fieldAndInitializerTest() -> int
{
    val fieldType: pointer<NormalType> = NormalType.unresolved("Host")
    val innerType: pointer<NormalType> = NormalType.unresolved("Host")
    val outerType: pointer<NormalType> = NormalType.unresolved("Host")
    val inner: pointer<Expression> = Expression.fromTypeCast(null, Type.fromNormal(innerType))
    val initializer: pointer<Expression> =
        Expression.fromTypeCast(inner, Type.fromNormal(outerType))
    val field: pointer<Field> = new Field("value", Type.fromNormal(fieldType))
    field.setInitialValue(initializer)
    val body: pointer<Struct> = new Struct("Host", null)
    body.addMember(Member.fromField(field))
    val tree: pointer<PackageTree> = new PackageTree()
    val program: pointer<NormalizedProgram> = registerProgram(makeProgram(body, "example"), tree)
    val diagnostics: pointer<Diagnostics> = new Diagnostics()

    TypeBind.bind(program, tree, null, diagnostics)

    if diagnostics.hasError():
        return 1

    if !resolvedAs(fieldType, "example.Host"):
        return 2

    if !resolvedAs(innerType, "example.Host") || !resolvedAs(outerType, "example.Host"):
        return 3

    return 0
}


private fun functionSignatureAndBodyTest() -> int
{
    val paramType: pointer<NormalType> = NormalType.unresolved("Host")
    val returnType: pointer<NormalType> = NormalType.unresolved("Host")
    val localType: pointer<NormalType> = NormalType.unresolved("Host")
    val params: pointer<FunctionParams> = new FunctionParams(
        new FunctionParam("value", Type.fromNormal(paramType)))
    val block: pointer<Block> = new Block()
    val local: pointer<VariableDefine> =
        new VariableDefine(Type.fromNormal(localType), "local", null)
    block.addStatement(Statement.fromVariableDefine(local))
    val function: pointer<Function> = new Function("copy", params, Expression.fromBlockExpr(block))
    function.setReturnType(Type.fromNormal(returnType))
    val body: pointer<Struct> = new Struct("Host", null)
    body.addMember(Member.fromFunction(function))
    val tree: pointer<PackageTree> = new PackageTree()
    val program: pointer<NormalizedProgram> = registerProgram(makeProgram(body, "example"), tree)
    val diagnostics: pointer<Diagnostics> = new Diagnostics()

    TypeBind.bind(program, tree, null, diagnostics)

    if diagnostics.hasError():
        return 1

    if !resolvedAs(paramType, "example.Host") || !resolvedAs(returnType, "example.Host"):
        return 2

    return if resolvedAs(localType, "example.Host"): 0 else: 3
}


private fun constructorSignatureAndBodyTest() -> int
{
    val paramType: pointer<NormalType> = NormalType.unresolved("Host")
    val castType: pointer<NormalType> = NormalType.unresolved("Host")
    val params: pointer<FunctionParams> = new FunctionParams(
        new FunctionParam("value", Type.fromNormal(paramType)))
    val expression: pointer<Expression> = Expression.fromTypeCast(null, Type.fromNormal(castType))
    val structConstructor: pointer<StructConstructor> = new StructConstructor(params, expression)
    val body: pointer<Struct> = new Struct("Host", null)
    body.addMember(Member.fromStructConstructor(structConstructor))
    val tree: pointer<PackageTree> = new PackageTree()
    val program: pointer<NormalizedProgram> = registerProgram(makeProgram(body, "example"), tree)
    val diagnostics: pointer<Diagnostics> = new Diagnostics()

    TypeBind.bind(program, tree, null, diagnostics)

    if diagnostics.hasError():
        return 1

    if !resolvedAs(paramType, "example.Host") || !resolvedAs(castType, "example.Host"):
        return 2

    return 0
}


private fun continueAfterErrorTest() -> int
{
    val missing: pointer<NormalType> = NormalType.unresolved("Missing")
    val valid: pointer<NormalType> = NormalType.unresolved("Host")
    val body: pointer<Struct> = new Struct("Host", null)
    body.addMember(Member.fromField(new Field("missing", Type.fromNormal(missing))))
    body.addMember(Member.fromField(new Field("valid", Type.fromNormal(valid))))
    val tree: pointer<PackageTree> = new PackageTree()
    val program: pointer<NormalizedProgram> = registerProgram(makeProgram(body, "example"), tree)
    val diagnostics: pointer<Diagnostics> = new Diagnostics()

    TypeBind.bind(program, tree, null, diagnostics)

    if !diagnostics.hasError() || missing.isResolved():
        return 1

    return if resolvedAs(valid, "example.Host"): 0 else: 2
}


private fun qualifiedTypeTest() -> int
{
    val qname: pointer<ArrayList> = new ArrayList(sizeof(pointer<char>))
    val packageName: pointer<char> = "other"
    val typeName: pointer<char> = "Target"
    qname.push(packageName.ref)
    qname.push(typeName.ref)
    val type: pointer<NormalType> = NormalType.unresolved(qname)
    val body: pointer<Struct> = new Struct("Host", null)
    body.addMember(Member.fromField(new Field("value", Type.fromNormal(type))))
    val program: pointer<NormalizedProgram> = makeProgram(body, "example")
    val target: pointer<NormalizedProgram> = makeProgram(new Struct("Target", null), "other")
    val programs: pointer<ArrayList> = new ArrayList(sizeof(NormalizedProgram))
    programs.push(program)
    programs.push(target)
    val tree: pointer<PackageTree> = new PackageTree()
    tree.registerPrograms(programs)
    val diagnostics: pointer<Diagnostics> = new Diagnostics()

    val registered: pointer<NormalizedProgram> = programs.get(0) as pointer<NormalizedProgram>
    TypeBind.bind(registered, tree, null, diagnostics)
    return if !diagnostics.hasError() && resolvedAs(type, "other.Target"): 0 else: 1
}


private fun programCacheIsolationTest() -> int
{
    val firstType: pointer<NormalType> = NormalType.unresolved("Host")
    val secondType: pointer<NormalType> = NormalType.unresolved("Host")
    val firstBody: pointer<Struct> = new Struct("Host", null)
    val secondBody: pointer<Struct> = new Struct("Host", null)
    firstBody.addMember(Member.fromField(new Field("value", Type.fromNormal(firstType))))
    secondBody.addMember(Member.fromField(new Field("value", Type.fromNormal(secondType))))
    val first: pointer<NormalizedProgram> = makeProgram(firstBody, "alpha")
    val second: pointer<NormalizedProgram> = makeProgram(secondBody, "beta")
    val programs: pointer<ArrayList> = new ArrayList(sizeof(NormalizedProgram))
    programs.push(first)
    programs.push(second)
    val tree: pointer<PackageTree> = new PackageTree()
    tree.registerPrograms(programs)
    val diagnostics: pointer<Diagnostics> = new Diagnostics()

    val registeredFirst: pointer<NormalizedProgram> = programs.get(0) as pointer<NormalizedProgram>
    val registeredSecond: pointer<NormalizedProgram> = programs.get(1) as pointer<NormalizedProgram>
    TypeBind.bind(registeredFirst, tree, null, diagnostics)
    TypeBind.bind(registeredSecond, tree, null, diagnostics)

    if diagnostics.hasError():
        return 1

    if !resolvedAs(firstType, "alpha.Host") || !resolvedAs(secondType, "beta.Host"):
        return 2

    return 0
}


private fun checkPointerBinding(source: pointer<char>, expected: pointer<char>) -> int
{
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    val tokens: pointer<TokenList> = Tokenizer.pureTokenize(source, diagnostics)
    if tokens == null || diagnostics.hasError():
        return 1

    val parser: pointer<xlang.parser.Parser> = Parser.TYPE_PARSER
    val result: pointer<ParserResult> = parser.parse(tokens, 0)
    if result == null || result.hasError() || !result.isKind(parser.getId()) ||
        result.getConsumed() != tokens.length() - 1:
        return 2

    val type: pointer<Type> = result.getValue() as pointer<Type>
    if type == null || type.getKind() != Type.NORMAL_KIND:
        return 3

    // Only Diagnostic is declared. The built-in pointer needs no package tree entry.
    val body: pointer<Struct> = new Struct("Diagnostic", null)
    body.addMember(Member.fromField(new Field("value", type)))
    val tree: pointer<PackageTree> = new PackageTree()
    val program: pointer<NormalizedProgram> = registerProgram(makeProgram(body, "example"), tree)
    TypeBind.bind(program, tree, null, diagnostics)

    if diagnostics.hasError():
        return 4

    return if resolvedAs(type.getHost() as pointer<NormalType>, expected): 0 else: 5
}


private fun pointerToIntTest() -> int =
    checkPointerBinding("pointer<int>", "xlang.primary.pointer<xlang.primary.int>")


private fun nestedPointerToIntTest() -> int =
    checkPointerBinding(
        "pointer<pointer<int>>",
        "xlang.primary.pointer<xlang.primary.pointer<xlang.primary.int>>")


private fun pointerToDiagnosticTest() -> int =
    checkPointerBinding("pointer<Diagnostic>", "xlang.primary.pointer<example.Diagnostic>")


private fun blobSizeExpressionTest() -> int
{
    val target: pointer<NormalType> = NormalType.unresolved("Host")
    val size: pointer<Expression> = Expression.fromTypeCast(null, Type.fromNormal(target))
    val blobType: pointer<Type> = Type.fromBlob(new BlobType(size, -1))
    val block: pointer<Block> = new Block()
    block.addStatement(Statement.fromVariableDefine(new VariableDefine(blobType, "buffer", null)))
    val function: pointer<Function> = new Function("allocate", null, Expression.fromBlockExpr(block))
    val body: pointer<Struct> = new Struct("Host", null)
    body.addMember(Member.fromFunction(function))
    val tree: pointer<PackageTree> = new PackageTree()
    val program: pointer<NormalizedProgram> = registerProgram(makeProgram(body, "example"), tree)
    val diagnostics: pointer<Diagnostics> = new Diagnostics()

    TypeBind.bind(program, tree, null, diagnostics)

    if diagnostics.hasError():
        return 1

    return if resolvedAs(target, "example.Host"): 0 else: 2
}


private fun blobSizeErrorTest() -> int
{
    val missing: pointer<NormalType> = NormalType.unresolved("Missing")
    val valid: pointer<NormalType> = NormalType.unresolved("Host")
    val inner: pointer<Expression> = Expression.fromTypeCast(null, Type.fromNormal(missing))
    val size: pointer<Expression> = Expression.fromTypeCast(inner, Type.fromNormal(valid))
    val blobType: pointer<Type> = Type.fromBlob(new BlobType(size, -1))
    val block: pointer<Block> = new Block()
    block.addStatement(Statement.fromVariableDefine(new VariableDefine(blobType, "buffer", null)))
    val function: pointer<Function> = new Function("allocate", null, Expression.fromBlockExpr(block))
    val body: pointer<Struct> = new Struct("Host", null)
    body.addMember(Member.fromFunction(function))
    val tree: pointer<PackageTree> = new PackageTree()
    val program: pointer<NormalizedProgram> = registerProgram(makeProgram(body, "example"), tree)
    val diagnostics: pointer<Diagnostics> = new Diagnostics()

    TypeBind.bind(program, tree, null, diagnostics)

    if !diagnostics.hasError() || missing.isResolved():
        return 1

    return if resolvedAs(valid, "example.Host"): 0 else: 2
}
