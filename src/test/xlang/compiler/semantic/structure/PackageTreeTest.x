#file.outerClass("PackageTreeTest")
package xlang.compiler.semantic.structure

import xlang.Diagnostics
import xlang.SourceLocation
import xlang.compiler.ImportAPI
import xlang.compiler.Imports
import xlang.compiler.lexer.Tokenizer
import xlang.compiler.parser.program.PackageDeclaration
import xlang.compiler.parser.program.QualifiedName
import xlang.compiler.parser.program.Struct
import xlang.compiler.semantic.NormalizedProgram
import xlang.compiler.semantic.structure.PackageNode
import xlang.compiler.semantic.structure.PackageTree
import xlang.compiler.type.NormalType
import xlang.lexer.Token
import xlang.lexer.TokenPosition
import xlang.test.TestCase
import xlang.test.TestGroup
import xlang.test.TestUnion
import xlang.util.ArrayList
import xlang.util.string.String


val TEST_GROUP: pointer<TestGroup> = genTest()


fun genTest() -> pointer<TestGroup>
{
    val result: pointer<TestGroup> =
        new TestGroup("xlang.compiler.semantic.structure.PackageTree")
    val testCaseSpace: blob[sizeof(pointer<TestCase>) * 16]
    val testCases: pointer<pointer<TestCase>> =
        testCaseSpace as pointer<pointer<TestCase>>
    val testCaseLength: int = 11

    testCases[0] = new TestCase("getRoot", getRootTest)
    testCases[1] = new TestCase("registerImports", registerImportsTest)
    testCases[2] = new TestCase("registerPrograms", registerProgramsTest)
    testCases[3] = new TestCase("register", registerTest)
    testCases[4] = new TestCase("checkPackageTree", checkPackageTreeTest)
    testCases[5] = new TestCase("getProgram", getProgramTest)
    testCases[6] = new TestCase("containProgram", containProgramTest)
    testCases[7] = new TestCase("containPackage", containPackageTest)
    testCases[8] = new TestCase("getNodesAtPath", getNodesAtPathTest)
    testCases[9] = new TestCase("packageNodeSlots", packageNodeSlotsTest)
    testCases[10] = new TestCase("getChildren", getChildrenTest)

    for (var i: int = 0; i < testCaseLength; i++):
        result.addTestUnion(new TestUnion(TestCase.TYPE, testCases[i], null))

    return result
}


private fun makeProgram(
    name: pointer<char>,
    packageDeclaration: pointer<PackageDeclaration>
) -> pointer<NormalizedProgram> = makeProgram(name, packageDeclaration, null)


private fun makeProgram(
    name: pointer<char>,
    packageDeclaration: pointer<PackageDeclaration>,
    parrent: pointer<NormalizedProgram>
) -> pointer<NormalizedProgram> =
    NormalizedProgram.fromStruct(
        null,
        null,
        packageDeclaration,
        null,
        new Struct(name, null),
        parrent)


private fun makeLocatedProgram(
    name: pointer<char>,
    packageDeclaration: pointer<PackageDeclaration>,
    offset: int,
    line: int,
    parrent: pointer<NormalizedProgram>
) -> pointer<NormalizedProgram>
{
    val body: pointer<Struct> = new Struct(name, null)
    body.addExtraToken(new Token(
        Tokenizer.TK_IDENTIFIER,
        new TokenPosition(offset, line, 1, 1),
        name))
    return NormalizedProgram.fromStruct(
        null,
        null,
        packageDeclaration,
        null,
        body,
        parrent)
}


private fun makePrograms() -> pointer<ArrayList>
{
    val packageDeclaration: pointer<PackageDeclaration> =
        new QualifiedName("example").push("semantic").toPackageDecl()
    val outer: pointer<NormalizedProgram> =
        makeProgram("Outer", packageDeclaration)
    val inner: pointer<NormalizedProgram> =
        makeProgram("Inner", packageDeclaration, outer)
    val nested: pointer<NormalizedProgram> =
        makeProgram("Nested", packageDeclaration, inner)
    val sibling: pointer<NormalizedProgram> =
        makeProgram("Sibling", packageDeclaration)

    inner.addChild(nested)
    outer.addChild(inner)

    val result: pointer<ArrayList> = new ArrayList(sizeof(NormalizedProgram))
    result.push(outer)
    result.push(sibling)
    return result
}


private fun getRootTest() -> int
{
    val tree: pointer<PackageTree> = new PackageTree()
    val root: pointer<PackageNode> = tree.getRoot()

    if root == null || root != tree.getRoot():
        return 1

    if !String.streq(root.getTypeName(), "<root>"):
        return 2

    val children: pointer<ArrayList> = root.getChildren()
    return if children.length == 0: 0 else: 3
}


private fun registerImportsTest() -> int
{
    val packageDeclaration: pointer<PackageDeclaration> =
        new QualifiedName("example").push("api").toPackageDecl()
    val outer: pointer<ImportAPI> = new ImportAPI(
        packageDeclaration.getQualifiedName(),
        ImportAPI.STRUCT_TYPE,
        String.split("Outer", NormalType.NAME_SPLITER), null, null, null)
    val inner: pointer<ImportAPI> = new ImportAPI(
        packageDeclaration.getQualifiedName(),
        ImportAPI.STRUCT_TYPE,
        String.split("Outer$Inner", NormalType.NAME_SPLITER), null, null, null)
    outer.addChild(inner)

    val imports: pointer<Imports> = new Imports()
    imports.push(outer)
    val storedOuter: pointer<ImportAPI> = imports.get(0)

    val tree: pointer<PackageTree> = new PackageTree()
    tree.registerImports(imports)

    val example: pointer<PackageNode> = tree.getRoot().getPackage("example")
    val api: pointer<PackageNode> =
        if example == null: null else: example.getPackage("api")
    val outerNode: pointer<PackageNode> =
        if api == null: null else: api.getImport("Outer")

    if outerNode == null || !outerNode.isImportedProgram():
        return 1

    if storedOuter == null || storedOuter.getNode() != outerNode:
        return 2

    val innerNode: pointer<PackageNode> = outerNode.getSubImport("Inner")

    if innerNode == null || !innerNode.isSubImportedProgram():
        return 3

    val storedInner: pointer<ImportAPI> = storedOuter.getChild(0)
    return if storedInner != null && storedInner.getNode() == innerNode: 0 else: 4
}


private fun registerProgramsTest() -> int
{
    val tree: pointer<PackageTree> = new PackageTree()
    tree.registerPrograms(makePrograms())

    val root: pointer<PackageNode> = tree.getRoot()
    val example: pointer<PackageNode> = root.getPackage("example")

    if example == null || !example.isPackage():
        return 1

    val semantic: pointer<PackageNode> = example.getPackage("semantic")

    if semantic == null || !semantic.isPackage():
        return 2

    val outer: pointer<PackageNode> = semantic.getProgram("Outer")
    val sibling: pointer<PackageNode> = semantic.getProgram("Sibling")

    if outer == null || sibling == null ||
        !outer.isProgram() || !sibling.isProgram():
        return 3

    val inner: pointer<PackageNode> = outer.getSubProgram("Inner")

    if inner == null || inner.getProgram() == null:
        return 4

    val nested: pointer<PackageNode> = inner.getSubProgram("Nested")

    if nested == null || nested.getProgram() == null:
        return 5

    if semantic.hasSubProgram("Inner") || semantic.hasSubProgram("Nested"):
        return 6

    if !tree.containProgram(
        new QualifiedName("example")
            .push("semantic")
            .push("Outer")
            .push("Inner")
            .toPackageDecl()
            .getQualifiedName()):
        return 7

    if tree.containProgram(
        new QualifiedName("missing").toPackageDecl().getQualifiedName()):
        return 8

    if tree.containProgram(
        new QualifiedName("example")
            .push("semantic")
            .toPackageDecl()
            .getQualifiedName()):
        return 9

    if tree.containProgram(
        new QualifiedName().toPackageDecl().getQualifiedName()):
        return 10

    return 0
}


private fun registerTest() -> int
{
    val packageDeclaration: pointer<PackageDeclaration> =
        new QualifiedName("example").push("combined").toPackageDecl()
    val programs: pointer<ArrayList> = new ArrayList(sizeof(NormalizedProgram))
    programs.push(makeProgram("SourceType", packageDeclaration))

    val imports: pointer<Imports> = new Imports()
    imports.push(new ImportAPI(
        packageDeclaration.getQualifiedName(),
        ImportAPI.STRUCT_TYPE,
        String.split("ImportedType", NormalType.NAME_SPLITER), null, null, null))

    val tree: pointer<PackageTree> = new PackageTree()
    tree.register(programs, imports)

    val example: pointer<PackageNode> = tree.getRoot().getPackage("example")
    val combined: pointer<PackageNode> =
        if example == null: null else: example.getPackage("combined")

    if combined == null || combined.getProgram("SourceType") == null:
        return 1

    return if combined.getImport("ImportedType") != null: 0 else: 2
}


private fun getProgramTest() -> int
{
    val tree: pointer<PackageTree> = new PackageTree()
    tree.registerPrograms(makePrograms())

    val outerPath: pointer<ArrayList> = new QualifiedName("example")
        .push("semantic")
        .push("Outer")
        .toPackageDecl()
        .getQualifiedName()
    val innerPath: pointer<ArrayList> = new QualifiedName("example")
        .push("semantic")
        .push("Outer")
        .push("Inner")
        .toPackageDecl()
        .getQualifiedName()

    val outer: pointer<PackageNode> = tree.getProgram(outerPath)
    val inner: pointer<PackageNode> = tree.getProgram(innerPath)

    if outer == null || !outer.isProgram():
        return 1

    if inner == null || !inner.isSubProgram():
        return 2

    if tree.getProgram(new QualifiedName("example")
        .push("semantic")
        .toPackageDecl()
        .getQualifiedName()) != null:
        return 3

    return if tree.getProgram(new QualifiedName("missing")
        .toPackageDecl()
        .getQualifiedName()) == null: 0 else: 4
}


private fun containProgramTest() -> int
{
    val packageDeclaration: pointer<PackageDeclaration> =
        new QualifiedName("example").push("semantic").toPackageDecl()
    val imported: pointer<ImportAPI> = new ImportAPI(
        packageDeclaration.getQualifiedName(),
        ImportAPI.STRUCT_TYPE,
        String.split("Imported", NormalType.NAME_SPLITER), null, null, null)
    imported.addChild(new ImportAPI(
        packageDeclaration.getQualifiedName(),
        ImportAPI.STRUCT_TYPE,
        String.split("Imported$Nested", NormalType.NAME_SPLITER), null, null, null))

    val imports: pointer<Imports> = new Imports()
    imports.push(imported)

    val tree: pointer<PackageTree> = new PackageTree()
    tree.register(makePrograms(), imports)

    if !tree.containProgram(new QualifiedName("example")
        .push("semantic")
        .push("Outer")
        .push("Inner")
        .toPackageDecl()
        .getQualifiedName()):
        return 1

    if !tree.containProgram(new QualifiedName("example")
        .push("semantic")
        .push("Imported")
        .push("Nested")
        .toPackageDecl()
        .getQualifiedName()):
        return 2

    if tree.containProgram(new QualifiedName("example")
        .push("semantic")
        .toPackageDecl()
        .getQualifiedName()):
        return 3

    if tree.containProgram(new QualifiedName("missing")
        .toPackageDecl()
        .getQualifiedName()):
        return 4

    return if !tree.containProgram(null): 0 else: 5
}


private fun containPackageTest() -> int
{
    val tree: pointer<PackageTree> = new PackageTree()
    tree.registerPrograms(makePrograms())

    if !tree.containPackage(new QualifiedName("example")
        .toPackageDecl()
        .getQualifiedName()):
        return 1

    if !tree.containPackage(new QualifiedName("example")
        .push("semantic")
        .toPackageDecl()
        .getQualifiedName()):
        return 2

    if tree.containPackage(new QualifiedName("example")
        .push("semantic")
        .push("Outer")
        .toPackageDecl()
        .getQualifiedName()):
        return 3

    if tree.containPackage(new QualifiedName("missing")
        .toPackageDecl()
        .getQualifiedName()):
        return 4

    return if tree.containPackage(null): 0 else: 5
}


private fun packageNodeSlotsTest() -> int
{
    val root: pointer<PackageNode> = PackageNode.fromRoot()
    val packageNode: pointer<PackageNode> = root.addPackage("Shared")
    val programNode: pointer<PackageNode> =
        root.addProgram(makeProgram("Shared", null))
    val importNode: pointer<PackageNode> = root.addImportedProgram(
        new ImportAPI(null, ImportAPI.STRUCT_TYPE,
            String.split("Shared", NormalType.NAME_SPLITER), null, null, null))

    if !root.hasPackage("Shared") || root.getPackage("Shared") != packageNode:
        return 1

    if !root.hasImport("Shared") || root.getImport("Shared") != importNode:
        return 2

    if !root.hasProgram("Shared") || root.getProgram("Shared") != programNode:
        return 3

    if root.hasSubImport("Shared") || root.getSubImport("Shared") != null:
        return 4

    if root.hasSubProgram("Shared") || root.getSubProgram("Shared") != null:
        return 5

    val subImportNode: pointer<PackageNode> = importNode.addSubImportedProgram(
        new ImportAPI(null, ImportAPI.STRUCT_TYPE,
            String.split("Inner", NormalType.NAME_SPLITER), null, null, null))
    val subProgramNode: pointer<PackageNode> =
        programNode.addSubProgram(makeProgram("Inner", null))

    if !importNode.hasSubImport("Inner") ||
        importNode.getSubImport("Inner") != subImportNode:
        return 6

    if !programNode.hasSubProgram("Inner") ||
        programNode.getSubProgram("Inner") != subProgramNode:
        return 7

    if importNode.hasPackage("Inner") || importNode.getPackage("Inner") != null:
        return 8

    if programNode.hasImport("Inner") || programNode.getImport("Inner") != null:
        return 9

    return 0
}


private fun getNodesAtPathTest() -> int
{
    val packageDeclaration: pointer<PackageDeclaration> =
        new QualifiedName("xlang").push("util").toPackageDecl()
    val programs: pointer<ArrayList> = new ArrayList(sizeof(NormalizedProgram))
    programs.push(makeProgram("ArrayList", packageDeclaration))

    val imports: pointer<Imports> = new Imports()
    imports.push(new ImportAPI(
        packageDeclaration.getQualifiedName(),
        ImportAPI.STRUCT_TYPE,
        String.split("ArrayList", NormalType.NAME_SPLITER), null, null, null))

    val tree: pointer<PackageTree> = new PackageTree()
    tree.register(programs, imports)

    val utilNodes: pointer<ArrayList> = tree.getNodesAtPath(
        new QualifiedName("xlang")
            .push("util")
            .toPackageDecl()
            .getQualifiedName())

    if utilNodes.length != 1:
        return 1

    val util: pointer<PackageNode> = utilNodes.get(0) as pointer<PackageNode>

    if util == null || !util.isPackage():
        return 2

    val typeNodes: pointer<ArrayList> = tree.getNodesAtPath(
        new QualifiedName("xlang")
            .push("util")
            .push("ArrayList")
            .toPackageDecl()
            .getQualifiedName())

    if typeNodes.length != 2:
        return 3

    var hasProgram: bool = false
    var hasImport: bool = false

    for (var i: int = 0; i < typeNodes.length; i++):
    {
        val node: pointer<PackageNode> =
            typeNodes.get(i) as pointer<PackageNode>

        if node != null && node.isProgram():
            hasProgram = true

        if node != null && node.isImportedProgram():
            hasImport = true
    }

    if !hasProgram || !hasImport:
        return 4

    val missing: pointer<ArrayList> = tree.getNodesAtPath(
        new QualifiedName("xlang")
            .push("missing")
            .toPackageDecl()
            .getQualifiedName())

    return if missing.length == 0: 0 else: 5
}


private fun getChildrenTest() -> int
{
    val root: pointer<PackageNode> = PackageNode.fromRoot()
    root.addPackage("util")
    root.addPackage("parser")
    val program: pointer<PackageNode> =
        root.addProgram(makeProgram("ArrayList", null))
    root.addProgram(makeProgram("HashMap", null))
    val imported: pointer<PackageNode> = root.addImportedProgram(
        new ImportAPI(null, ImportAPI.STRUCT_TYPE,
            String.split("String", NormalType.NAME_SPLITER), null, null, null))
    val children: pointer<ArrayList> = root.getChildren()

    if children.length != 5:
        return 1

    var packages: int = 0
    var programs: int = 0
    var imports: int = 0
    var hasUtil: bool = false
    var hasParser: bool = false
    var hasArrayList: bool = false
    var hasHashMap: bool = false
    var hasString: bool = false

    for (var i: int = 0; i < children.length; i++):
    {
        val child: pointer<PackageNode> =
            children.get(i) as pointer<PackageNode>

        if child == null:
            return 2

        if child.isPackage():
            packages++
        elif child.isProgram():
            programs++
        elif child.isImportedProgram():
            imports++
        else:
            return 3

        val name: pointer<char> = child.getTypeName()
        hasUtil = hasUtil || String.streq(name, "util")
        hasParser = hasParser || String.streq(name, "parser")
        hasArrayList = hasArrayList || String.streq(name, "ArrayList")
        hasHashMap = hasHashMap || String.streq(name, "HashMap")
        hasString = hasString || String.streq(name, "String")
    }

    if packages != 2 || programs != 2 || imports != 1:
        return 4

    if !hasUtil || !hasParser || !hasArrayList || !hasHashMap || !hasString:
        return 5

    program.addSubProgram(makeProgram("Iterator", null))
    val programChildren: pointer<ArrayList> = program.getChildren()

    if programChildren.length != 1:
        return 6

    val subProgram: pointer<PackageNode> =
        programChildren.get(0) as pointer<PackageNode>

    if subProgram == null || !subProgram.isSubProgram() ||
        !String.streq(subProgram.getTypeName(), "Iterator"):
        return 7

    imported.addSubImportedProgram(new ImportAPI(
        null,
        ImportAPI.STRUCT_TYPE,
        String.split("Builder", NormalType.NAME_SPLITER), null, null, null))
    val importChildren: pointer<ArrayList> = imported.getChildren()

    if importChildren.length != 1:
        return 8

    val subImport: pointer<PackageNode> =
        importChildren.get(0) as pointer<PackageNode>

    if subImport == null || !subImport.isSubImportedProgram() ||
        !String.streq(subImport.getTypeName(), "Builder"):
        return 9

    return 0
}


private fun checkPackageTreeTest() -> int
{
    val validTree: pointer<PackageTree> = new PackageTree()
    val validDiagnostics: pointer<Diagnostics> = new Diagnostics()
    validTree.registerPrograms(makePrograms())
    validTree.checkPackageTree(validDiagnostics)

    if validDiagnostics.hasError():
        return 1

    val invalidTree: pointer<PackageTree> = new PackageTree()
    val invalidDiagnostics: pointer<Diagnostics> = new Diagnostics()
    val invalidProgram: pointer<NormalizedProgram> =
        makeProgram("Invalid", null)
    invalidTree.getRoot().addSubProgram(invalidProgram)
    invalidTree.checkPackageTree(invalidDiagnostics)

    if !invalidDiagnostics.hasError():
        return 2

    val nestedPackage: pointer<PackageDeclaration> =
        new QualifiedName("com").push("wangdi").toPackageDecl()
    val directPackage: pointer<PackageDeclaration> =
        new QualifiedName("com").push("wangdi").push("Math").toPackageDecl()
    val directFunction: pointer<NormalizedProgram> =
        makeLocatedProgram("Function", directPackage, 10, 2, null)
    val math: pointer<NormalizedProgram> =
        makeLocatedProgram("Math", nestedPackage, 30, 4, null)
    val nestedFunction: pointer<NormalizedProgram> =
        makeLocatedProgram("Function", nestedPackage, 50, 6, math)
    math.addChild(nestedFunction)

    val duplicatePrograms: pointer<ArrayList> =
        new ArrayList(sizeof(NormalizedProgram))
    duplicatePrograms.push(directFunction)
    duplicatePrograms.push(math)

    val duplicateTree: pointer<PackageTree> = new PackageTree()
    val duplicateDiagnostics: pointer<Diagnostics> = new Diagnostics()
    duplicateTree.registerPrograms(duplicatePrograms)
    duplicateTree.checkPackageTree(duplicateDiagnostics)

    if !duplicateDiagnostics.hasError():
        return 3

    val directLocation: pointer<SourceLocation> =
        directFunction.getSourceLocation()
    val nestedLocation: pointer<SourceLocation> =
        nestedFunction.getSourceLocation()

    if directLocation == null || directLocation.offset != 10:
        return 4

    if nestedLocation == null || nestedLocation.offset != 50:
        return 5

    return 0
}
