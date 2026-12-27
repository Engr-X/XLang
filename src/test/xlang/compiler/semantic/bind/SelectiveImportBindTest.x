#file.outerClass("SelectiveImportBindTest")
package xlang.compiler.semantic.bind

import xlang.Diagnostics
import xlang.compiler.parser.program.Field
import xlang.compiler.parser.program.Function
import xlang.compiler.parser.program.FunctionParam
import xlang.compiler.parser.program.FunctionParams
import xlang.compiler.parser.program.ImportDeclaration
import xlang.compiler.parser.program.ImportedSymbol
import xlang.compiler.parser.program.Member
import xlang.compiler.parser.program.Modifier
import xlang.compiler.parser.program.NamespaceImport
import xlang.compiler.parser.program.PackageDeclaration
import xlang.compiler.parser.program.Program
import xlang.compiler.parser.program.QualifiedName
import xlang.compiler.parser.program.SelectiveImports
import xlang.compiler.parser.program.Struct
import xlang.compiler.semantic.NormalizedProgram
import xlang.compiler.semantic.structure.PackageTree
import xlang.compiler.semantic.util.ProgramSpliter
import xlang.compiler.type.NormalType
import xlang.compiler.type.Type
import xlang.parser.ASTFile
import xlang.test.TestCase
import xlang.test.TestGroup
import xlang.test.TestUnion
import xlang.util.ArrayList
import xlang.util.string.String


val TEST_GROUP: pointer<TestGroup> = genTest()


fun genTest() -> pointer<TestGroup>
{
    val result: pointer<TestGroup> = new TestGroup("xlang.compiler.semantic.bind.SelectiveImportBind")
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("nullArguments", nullArgumentsTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("explicitFunction", explicitFunctionTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("continueAfterError", continueAfterErrorTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("expandTarget", expandTargetTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("removeEmptyImports", removeEmptyImportsTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("missingAllModule", missingAllModuleTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("samePackage", samePackageTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("namespaceOnceAfterSplit", namespaceOnceAfterSplitTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("selectiveOnceAfterSplit", selectiveOnceAfterSplitTest), null))
    return result
}


private fun makeName(path: pointer<char>) -> pointer<QualifiedName> =
    new QualifiedName(String.split(path, "."))


private fun makeProgram(body: pointer<Struct>, imports: pointer<ArrayList>) -> pointer<NormalizedProgram>
{
    val packagePath: pointer<ArrayList> = String.split("example", ".")
    return NormalizedProgram.fromStruct(null, null, new PackageDeclaration(packagePath), imports, body, null)
}


private fun makeFunction() -> pointer<Function>
{
    val type: pointer<Type> = Type.fromNormal(NormalType.intType())
    val params: pointer<FunctionParams> = new FunctionParams(new FunctionParam("value", type))
    val function: pointer<Function> = new Function("run", params, null)
    function.addModifier(Modifier.fromStatic())
    return function
}


private fun makeExplicit(path: pointer<char>, name: pointer<char>) -> pointer<ImportDeclaration>
{
    val types: pointer<ArrayList> = new ArrayList(sizeof(Type))
    types.push(Type.fromNormal(NormalType.intType()))
    val members: pointer<ArrayList> = new ArrayList(sizeof(ImportedSymbol))
    members.push(ImportedSymbol.fromFunction(name, types, null))
    return ImportDeclaration.fromSelective(SelectiveImports.fromCertain(makeName(path), members))
}


private fun runBinding(programs: pointer<ArrayList>, diagnostics: pointer<Diagnostics>)
{
    val tree: pointer<PackageTree> = new PackageTree()
    tree.registerPrograms(programs)
    SelectiveImportBind.bind(programs, tree, diagnostics)
}


private fun checkOnceAfterSplit(declaration: pointer<ImportDeclaration>) -> int
{
    val program: pointer<Program> = new Program(null)
    program.setPackageDeclaration(new PackageDeclaration(String.split("example", ".")))
    program.getImportDeclarations().push(declaration)
    program.addMember(Member.fromStruct(new Struct("First", null)))
    program.addMember(Member.fromStruct(new Struct("Second", null)))

    val files: pointer<ArrayList> = new ArrayList(sizeof(ASTFile))
    files.push(new ASTFile("Shared.x", program))
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    val programs: pointer<ArrayList> = ProgramSpliter.splitPrograms(files, diagnostics)
    if programs == null || programs.length != 3 || diagnostics.hasError():
        return 1

    // Both structs and the generated outer class must share the original host.
    for (var i: int = 0; i < programs.length; i++):
    {
        val item: pointer<NormalizedProgram> = programs.get(i) as pointer<NormalizedProgram>
        val imported: pointer<ImportDeclaration> = item.getImports().get(0) as pointer<ImportDeclaration>
        if imported == null || imported.getHost() != declaration.getHost() || imported.isResolved():
            return 2
    }

    // Each attempt to resolve the missing target emits one error.
    SemanticBind.bind(programs, diagnostics, null)
    return if declaration.isResolved() && diagnostics.getErrorCount() == 1: 0 else: 3
}


private fun namespaceOnceAfterSplitTest() -> int =
    checkOnceAfterSplit(ImportDeclaration.fromNamespace(
        NamespaceImport.fromSingle(makeName("example.Missing"))))


private fun selectiveOnceAfterSplitTest() -> int =
    checkOnceAfterSplit(makeExplicit("example.Missing", "run"))


private fun nullArgumentsTest() -> int
{
    val programs: pointer<ArrayList> = new ArrayList(sizeof(NormalizedProgram))
    val imports: pointer<ArrayList> = new ArrayList(sizeof(ImportDeclaration))
    imports.push(makeExplicit("example.Missing", "run"))
    programs.push(makeProgram(new Struct("Host", null), imports))
    val tree: pointer<PackageTree> = new PackageTree()
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    SelectiveImportBind.bind(null, tree, diagnostics)
    SelectiveImportBind.bind(programs, null, diagnostics)
    SelectiveImportBind.bind(programs, tree, null)
    val empty: pointer<ArrayList> = new ArrayList(sizeof(NormalizedProgram))
    SelectiveImportBind.bind(empty, tree, diagnostics)
    return if !diagnostics.hasError() && imports.length == 1: 0 else: 1
}


private fun explicitFunctionTest() -> int
{
    val body: pointer<Struct> = new Struct("Source", null)
    body.addMember(Member.fromFunction(makeFunction()))
    val imports: pointer<ArrayList> = new ArrayList(sizeof(ImportDeclaration))
    val declaration: pointer<ImportDeclaration> = makeExplicit("example.Source", "run")
    imports.push(declaration)
    val programs: pointer<ArrayList> = new ArrayList(sizeof(NormalizedProgram))
    programs.push(makeProgram(body, null))
    programs.push(makeProgram(new Struct("Host", null), imports))
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    runBinding(programs, diagnostics)

    if diagnostics.hasError() || imports.length != 1:
        return 1

    val stored: pointer<ImportDeclaration> = imports.get(0) as pointer<ImportDeclaration>
    return if stored.getHost() == declaration.getHost(): 0 else: 2
}


private fun continueAfterErrorTest() -> int
{
    val body: pointer<Struct> = new Struct("Source", null)
    val hidden: pointer<Function> = makeFunction()
    hidden.addModifier(Modifier.fromPrivate())
    body.addMember(Member.fromFunction(hidden))
    val types: pointer<ArrayList> = new ArrayList(sizeof(Type))
    types.push(Type.fromNormal(NormalType.intType()))
    val members: pointer<ArrayList> = new ArrayList(sizeof(ImportedSymbol))
    members.push(ImportedSymbol.fromFunction("run", types, null))
    members.push(ImportedSymbol.fromFunction("missing", types, null))
    val first: pointer<ArrayList> = new ArrayList(sizeof(ImportDeclaration))
    first.push(ImportDeclaration.fromSelective(
        SelectiveImports.fromCertain(makeName("example.Source"), members)))
    val second: pointer<ArrayList> = new ArrayList(sizeof(ImportDeclaration))
    second.push(makeExplicit("example.Missing", "run"))
    val programs: pointer<ArrayList> = new ArrayList(sizeof(NormalizedProgram))
    programs.push(makeProgram(body, null))
    programs.push(makeProgram(new Struct("First", null), first))
    programs.push(makeProgram(new Struct("Second", null), second))
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    runBinding(programs, diagnostics)
    // Private function, missing function, and missing module each produce one error.
    return if diagnostics.getErrorCount() == 3: 0 else: 1
}


private fun expandTargetTest() -> int
{
    val body: pointer<Struct> = new Struct("Source", null)
    body.addMember(Member.fromFunction(makeFunction()))
    val field: pointer<Field> = new Field("value", Type.fromNormal(NormalType.intType()))
    field.addModifier(Modifier.fromStatic())
    body.addMember(Member.fromField(field))
    val imports: pointer<ArrayList> = new ArrayList(sizeof(ImportDeclaration))
    val name: pointer<QualifiedName> = makeName("example.Source")
    val original: pointer<SelectiveImports> = SelectiveImports.fromAll(name)
    imports.push(ImportDeclaration.fromSelective(original))
    val programs: pointer<ArrayList> = new ArrayList(sizeof(NormalizedProgram))
    programs.push(makeProgram(body, null))
    programs.push(makeProgram(new Struct("Host", null), imports))
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    runBinding(programs, diagnostics)

    if diagnostics.hasError() || imports.length != 1:
        return 1

    val declaration: pointer<ImportDeclaration> = imports.get(0) as pointer<ImportDeclaration>
    val expanded: pointer<SelectiveImports> = declaration.getHost() as pointer<SelectiveImports>

    if !declaration.isSelectiveImport() || expanded == null || expanded.isAll():
        return 2

    if expanded == original || !original.isAll() || expanded.getQualifiedName() != name:
        return 3

    val functions: pointer<ArrayList> = expanded.getImportedFunctions()
    val fields: pointer<ArrayList> = expanded.getImportedVariable()

    if functions.length != 1 || fields.length != 1:
        return 4

    val function: pointer<ImportedSymbol> = functions.get(0) as pointer<ImportedSymbol>
    val variable: pointer<ImportedSymbol> = fields.get(0) as pointer<ImportedSymbol>

    if !String.streq(function.getName(), "run") || !String.streq(variable.getName(), "value"):
        return 5

    val types: pointer<ArrayList> = function.getParameterTypes()

    if types.length != 1 || function.getAliasName() != null || variable.getAliasName() != null:
        return 6

    val type: pointer<Type> = types.get(0) as pointer<Type>
    return if type.equals(Type.fromNormal(NormalType.intType())): 0 else: 7
}


private fun removeEmptyImportsTest() -> int
{
    val imports: pointer<ArrayList> = new ArrayList(sizeof(ImportDeclaration))
    val namespaceImport: pointer<NamespaceImport> = NamespaceImport.fromSingle(makeName("example.Empty"))
    imports.push(ImportDeclaration.fromNamespace(namespaceImport))
    imports.push(ImportDeclaration.fromSelective(SelectiveImports.fromAll(makeName("example.Empty"))))
    imports.push(ImportDeclaration.fromSelective(SelectiveImports.fromAll(makeName("example.Empty"))))
    val programs: pointer<ArrayList> = new ArrayList(sizeof(NormalizedProgram))
    programs.push(makeProgram(new Struct("Empty", null), null))
    programs.push(makeProgram(new Struct("Host", null), imports))
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    runBinding(programs, diagnostics)

    if diagnostics.hasError() || imports.length != 1:
        return 1

    val remaining: pointer<ImportDeclaration> = imports.get(0) as pointer<ImportDeclaration>
    return if remaining.isNamespaceImport() && remaining.getHost() == namespaceImport: 0 else: 2
}


private fun missingAllModuleTest() -> int
{
    val imports: pointer<ArrayList> = new ArrayList(sizeof(ImportDeclaration))
    imports.push(ImportDeclaration.fromSelective(SelectiveImports.fromAll(makeName("example.Missing"))))
    val programs: pointer<ArrayList> = new ArrayList(sizeof(NormalizedProgram))
    programs.push(makeProgram(new Struct("Host", null), imports))
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    runBinding(programs, diagnostics)
    return if diagnostics.getErrorCount() == 1: 0 else: 1
}


private fun samePackageTest() -> int
{
    val body: pointer<Struct> = new Struct("Source", null)
    body.addMember(Member.fromFunction(makeFunction()))
    val imports: pointer<ArrayList> = new ArrayList(sizeof(ImportDeclaration))
    imports.push(makeExplicit("Source", "run"))
    val programs: pointer<ArrayList> = new ArrayList(sizeof(NormalizedProgram))
    programs.push(makeProgram(body, null))
    programs.push(makeProgram(new Struct("Host", null), imports))
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    runBinding(programs, diagnostics)
    return if !diagnostics.hasError(): 0 else: 1
}
