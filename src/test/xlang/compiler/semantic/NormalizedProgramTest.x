#file.outerClass("NormalizedProgramTest")
package xlang.compiler.semantic

import xlang.Diagnostics
import xlang.compiler.parser.program.Field
import xlang.compiler.parser.program.Struct
import xlang.compiler.parser.program.Function
import xlang.compiler.parser.program.FunctionParam
import xlang.compiler.parser.program.FunctionParams
import xlang.compiler.parser.program.Member
import xlang.compiler.parser.program.MemberRegistry
import xlang.compiler.parser.program.Modifier
import xlang.compiler.parser.program.PackageDeclaration
import xlang.compiler.type.NormalType
import xlang.compiler.type.Type
import xlang.test.TestCase
import xlang.test.TestGroup
import xlang.test.TestUnion
import xlang.util.ArrayList
import xlang.util.string.String


val TEST_GROUP: pointer<TestGroup> = genTest()


fun genTest() -> pointer<TestGroup>
{
    val result: pointer<TestGroup> =
        new TestGroup("xlang.compiler.semantic.NormalizedProgram")
    result.addTestUnion(new TestUnion(
        TestCase.TYPE,
        new TestCase("buildName", buildNameTest),
        null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE,
        new TestCase("nestedName", nestedNameTest),
        null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("toType", toTypeTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("toTypeNested", toTypeNestedTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("findFunctionExact", findFunctionExactTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("findFunctionReceiver", findFunctionReceiverTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("findFunctionNestedReceiver", findFunctionNestedReceiverTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("findFunctionMissing", findFunctionMissingTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("findFieldFirstMatch", findFieldFirstMatchTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("findFieldVisibility", findFieldVisibilityTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("findFieldStatic", findFieldStaticTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("findFieldMissing", findFieldMissingTest), null))
    return result
}


private fun findFieldFirstMatchTest() -> int
{
    val program: pointer<NormalizedProgram> = makeProgram(null, "Vector")
    val members: pointer<ArrayList> = program.getVariableRegistry().getMembers()
    val type: pointer<Type> = Type.fromNormal(NormalType.intType())
    val wrong: pointer<Field> = new Field("size", Type.fromNormal(NormalType.doubleType()))
    val first: pointer<Field> = new Field("size", type)
    val second: pointer<Field> = new Field("size", type)
    first.addModifier(Modifier.fromStatic())
    second.addModifier(Modifier.fromStatic())
    members.push(Member.fromField(wrong))
    members.push(Member.fromField(first))
    members.push(Member.fromField(second))
    val diagnostics: pointer<Diagnostics> = new Diagnostics()

    // Default visibility is public; mismatching types are skipped before validation.
    if program.findField(null, "size", type, diagnostics) != first || diagnostics.hasError():
        return 1

    first.addModifier(Modifier.fromPrivate())

    // Reject the first match rather than skipping it for a later public field.
    if program.findField(null, "size", type, diagnostics) != null || !diagnostics.hasError():
        return 2

    return if program.findField(null, "size", type, null) == null: 0 else: 3
}


private fun findFieldVisibilityTest() -> int
{
    val program: pointer<NormalizedProgram> = makeProgram(null, "Vector")
    val members: pointer<ArrayList> = program.getVariableRegistry().getMembers()
    val type: pointer<Type> = Type.fromNormal(NormalType.intType())
    val privateField: pointer<Field> = new Field("privateValue", type)
    privateField.addModifier(Modifier.fromPrivate())
    privateField.addModifier(Modifier.fromStatic())
    members.push(Member.fromField(privateField))
    val protectedField: pointer<Field> = new Field("protectedValue", type)
    protectedField.addModifier(Modifier.fromProtected())
    protectedField.addModifier(Modifier.fromStatic())
    members.push(Member.fromField(protectedField))
    val privateErrors: pointer<Diagnostics> = new Diagnostics()
    val protectedErrors: pointer<Diagnostics> = new Diagnostics()

    if program.findField(null, "privateValue", type, privateErrors) != null || !privateErrors.hasError():
        return 1

    if program.findField(null, "protectedValue", type, protectedErrors) != null ||
        !protectedErrors.hasError():
        return 2

    return 0
}


private fun findFieldStaticTest() -> int
{
    val program: pointer<NormalizedProgram> = makeProgram(null, "Vector")
    val type: pointer<Type> = Type.fromNormal(NormalType.intType())
    val field: pointer<Field> = new Field("size", type)
    field.addModifier(Modifier.fromPublic())
    program.getVariableRegistry().getMembers().push(Member.fromField(field))
    val errors: pointer<Diagnostics> = new Diagnostics()

    if program.findField(null, "size", type, errors) != null || !errors.hasError():
        return 1

    field.addModifier(Modifier.fromStatic())
    val diagnostics: pointer<Diagnostics> = new Diagnostics()

    if program.findField(null, "size", type, diagnostics) != field || diagnostics.hasError():
        return 2

    return if program.findField(null, "size", type, null) == field: 0 else: 3
}


private fun findFieldMissingTest() -> int
{
    val program: pointer<NormalizedProgram> = makeProgram(null, "Vector")
    val type: pointer<Type> = Type.fromNormal(NormalType.intType())
    val diagnostics: pointer<Diagnostics> = new Diagnostics()

    if program.findField(null, "size", type, diagnostics) != null:
        return 1

    val field: pointer<Field> = new Field("size", type)
    field.addModifier(Modifier.fromStatic())
    program.getVariableRegistry().getMembers().push(Member.fromField(field))
    val other: pointer<Type> = Type.fromNormal(NormalType.doubleType())

    if program.findField(null, "missing", type, diagnostics) != null ||
        program.findField(null, "size", other, diagnostics) != null:
        return 2

    if program.findField(null, null, type, diagnostics) != null ||
        program.findField(null, "size", null, diagnostics) != null:
        return 3

    return if diagnostics.hasError(): 4 else: 0
}


private fun makeProgram(
    packageName: pointer<ArrayList>,
    name: pointer<char>
) -> pointer<NormalizedProgram> = makeProgram(packageName, name, null)


private fun makeProgram(
    packageName: pointer<ArrayList>,
    name: pointer<char>,
    parrent: pointer<NormalizedProgram>
) -> pointer<NormalizedProgram>
{
    val body: pointer<Struct> = new Struct(name, null)
    val packageDeclaration: pointer<PackageDeclaration> = if packageName == null:
            null
        else:
            new PackageDeclaration(packageName)
    return NormalizedProgram.fromStruct(null, null, packageDeclaration, null, body, parrent)
}


private fun nameAt(names: pointer<ArrayList>, index: int) -> pointer<char>
{
    if names == null || index < 0 || index >= names.length:
        return null

    val name: pointer<pointer<char>> = names.get(index) as pointer<pointer<char>>
    return if name == null: null else: name.deref
}


private fun buildNameTest() -> int
{
    val packageName: pointer<ArrayList> = new ArrayList(sizeof(pointer<char>))
    val xlangName: pointer<char> = "xlang"
    packageName.push(xlangName.ref)
    val list: pointer<NormalizedProgram> = makeProgram(packageName, "List")
    val node: pointer<NormalizedProgram> = makeProgram(packageName, "Node", list)
    list.addChild(node)

    val ownName: pointer<ArrayList> = node.buildName(false, false, false)
    val packageOnly: pointer<ArrayList> = node.buildName(true, false, false)
    val typePath: pointer<ArrayList> = node.buildName(false, true, false)
    val fullTypePath: pointer<ArrayList> = node.buildName(false, true, true)
    val qualifiedPath: pointer<ArrayList> = node.buildName(true, true, false)
    val qualifiedFullPath: pointer<ArrayList> = node.buildName(true, true, true)

    if ownName.length != 1 || !String.streq(nameAt(ownName, 0), "Node"):
        return 1

    if packageOnly.length != 1 || !String.streq(nameAt(packageOnly, 0), "xlang"):
        return 2

    if typePath.length != 1 || !String.streq(nameAt(typePath, 0), "List$Node"):
        return 3

    if fullTypePath.length != 1 || !String.streq(nameAt(fullTypePath, 0), "List$Node"):
        return 4

    if qualifiedPath.length != 2 || !String.streq(nameAt(qualifiedPath, 0), "xlang") ||
        !String.streq(nameAt(qualifiedPath, 1), "List$Node"):
        return 5

    if qualifiedFullPath.length != 2 || !String.streq(nameAt(qualifiedFullPath, 0), "xlang") ||
        !String.streq(nameAt(qualifiedFullPath, 1), "List$Node"):
        return 6

    return 0
}


private fun nestedNameTest() -> int
{
    val packageName: pointer<ArrayList> = new ArrayList(sizeof(pointer<char>))
    val xlangName: pointer<char> = "xlang"
    val collectionsName: pointer<char> = "collections"
    packageName.push(xlangName.ref)
    packageName.push(collectionsName.ref)
    val map: pointer<NormalizedProgram> = makeProgram(packageName, "Map")
    val entry: pointer<NormalizedProgram> = makeProgram(packageName, "Entry", map)
    map.addChild(entry)

    val withoutCurrentGeneric: pointer<ArrayList> = entry.buildName(true, true, false)
    val complete: pointer<ArrayList> = entry.buildName(true, true, true)

    if withoutCurrentGeneric.length != 3 ||
        !String.streq(nameAt(withoutCurrentGeneric, 0), "xlang") ||
        !String.streq(nameAt(withoutCurrentGeneric, 1), "collections") ||
        !String.streq(nameAt(withoutCurrentGeneric, 2), "Map$Entry"):
        return 1

    if complete.length != 3 || !String.streq(nameAt(complete, 0), "xlang") ||
        !String.streq(nameAt(complete, 1), "collections") ||
        !String.streq(nameAt(complete, 2), "Map$Entry"):
        return 2

    return 0
}


private fun toTypeTest() -> int
{
    val program: pointer<NormalizedProgram> = makeProgram(null, "Vector")
    val type: pointer<Type> = program.toType()

    if type == null || type.getKind() != Type.NORMAL_KIND || type.getHost() == null:
        return 1

    val normal: pointer<NormalType> = type.getHost() as pointer<NormalType>
    if !normal.isResolved() || type.getMemSize(null) != -1:
        return 2

    val packagePath: pointer<ArrayList> = normal.getPackagePath()
    val classPath: pointer<ArrayList> = normal.getClassPath()
    if packagePath.length != 0 || classPath.length != 1 ||
        !String.streq(nameAt(classPath, 0), "Vector"):
        return 3

    return 0
}


private fun toTypeNestedTest() -> int
{
    val packageName: pointer<ArrayList> = String.split("xlang.collections", ".")
    val map: pointer<NormalizedProgram> = makeProgram(packageName, "Map")
    val entry: pointer<NormalizedProgram> = makeProgram(packageName, "Entry", map)
    map.addChild(entry)

    val expected: pointer<Type> = Type.fromNormal(
        NormalType.resolved("xlang.collections", "Map$Entry", -1))
    val type: pointer<Type> = entry.toType()
    if type == null || !type.equals(expected):
        return 1

    // Editing the returned paths must not change the program's identity.
    val normal: pointer<NormalType> = type.getHost() as pointer<NormalType>
    normal.getPackagePath().clear()
    normal.getClassPath().clear()
    if !entry.toType().equals(expected):
        return 2

    return 0
}


private fun findFunctionExactTest() -> int
{
    val program: pointer<NormalizedProgram> = makeProgram(null, "Vector")
    val members: pointer<ArrayList> = program.getFunctionRegistry().getMembers()
    val intType: pointer<Type> = Type.fromNormal(NormalType.intType())
    val doubleType: pointer<Type> = Type.fromNormal(NormalType.doubleType())
    val wrong: pointer<Function> = new Function(
        "add", new FunctionParams(new FunctionParam("value", doubleType)), null)
    val first: pointer<Function> = new Function(
        "add", new FunctionParams(new FunctionParam("value", intType)), null)
    val second: pointer<Function> = new Function(
        "add", new FunctionParams(new FunctionParam("value", intType)), null)
    first.setReturnType(doubleType)
    second.setReturnType(intType)
    members.push(Member.fromFunction(wrong))
    members.push(Member.fromFunction(first))
    members.push(Member.fromFunction(second))
    val args: pointer<ArrayList> = new ArrayList(sizeof(Type))
    args.push(intType)

    // Return types do not participate; the first matching overload wins.
    if program.findFunction(null, "add", args) != first:
        return 1

    args.set(0, doubleType)
    return if program.findFunction(null, "add", args) == wrong: 0 else: 2
}


private fun findFunctionReceiverTest() -> int
{
    val program: pointer<NormalizedProgram> = makeProgram(String.split("example", "."), "Vector")
    val members: pointer<ArrayList> = program.getFunctionRegistry().getMembers()
    val vector: pointer<Type> = Type.fromNormal(NormalType.resolved("example", "Vector", -1))
    val function: pointer<Function> = new Function(
        "add", new FunctionParams(new FunctionParam("other", vector)), null)
    members.push(Member.fromFunction(function))
    val args: pointer<ArrayList> = new ArrayList(sizeof(Type))
    args.push(vector)
    args.push(vector)

    // add(Vector, Vector) finds the instance function add(Vector).
    if program.findFunction(null, "add", args) != function:
        return 1

    if args.length != 2:
        return 2

    // An exact match takes priority over removing the receiver.
    val params: pointer<FunctionParams> = new FunctionParams(new FunctionParam("a", vector))
    params.push(new FunctionParam("b", vector))
    val exact: pointer<Function> = new Function("add", params, null)
    members.push(Member.fromFunction(exact))
    if program.findFunction(null, "add", args) != exact:
        return 3

    val empty: pointer<Function> = new Function("clear", new FunctionParams(), null)
    members.push(Member.fromFunction(empty))
    val receiver: pointer<ArrayList> = args.extract(0, 1)
    return if program.findFunction(null, "clear", receiver) == empty: 0 else: 4
}


private fun findFunctionNestedReceiverTest() -> int
{
    val packagePath: pointer<ArrayList> = String.split("example.collections", ".")
    val outer: pointer<NormalizedProgram> = makeProgram(packagePath, "List")
    val node: pointer<NormalizedProgram> = makeProgram(packagePath, "Node", outer)
    val function: pointer<Function> = new Function("clear", new FunctionParams(), null)
    node.getFunctionRegistry().getMembers().push(Member.fromFunction(function))
    val args: pointer<ArrayList> = new ArrayList(sizeof(Type))
    args.push(Type.fromNormal(NormalType.resolved("example.collections", "List$Node", -1)))

    if node.findFunction(null, "clear", args) != function:
        return 1

    args.set(0, Type.fromNormal(NormalType.resolved("example.collections", "Node", -1)))
    if node.findFunction(null, "clear", args) != null:
        return 2

    args.set(0, Type.fromNormal(NormalType.resolved("other", "List$Node", -1)))
    return if node.findFunction(null, "clear", args) == null: 0 else: 3
}


private fun findFunctionMissingTest() -> int
{
    val program: pointer<NormalizedProgram> = makeProgram(null, "Vector")
    val intType: pointer<Type> = Type.fromNormal(NormalType.intType())
    val function: pointer<Function> = new Function(
        "add", new FunctionParams(new FunctionParam("value", intType)), null)
    val members: pointer<ArrayList> = program.getFunctionRegistry().getMembers()
    members.push(Member.fromFunction(function))
    val args: pointer<ArrayList> = new ArrayList(sizeof(Type))
    args.push(Type.fromNormal(NormalType.doubleType()))

    if program.findFunction(null, "add", args) != null:
        return 1

    args.set(0, intType)
    if program.findFunction(null, "missing", args) != null ||
        program.findFunction(null, null, args) != null:
        return 2

    if program.findFunction(null, "add", null) != null:
        return 3

    args.push(intType)
    if program.findFunction(null, "add", args) != null:
        return 4

    val empty: pointer<Function> = new Function("clear", new FunctionParams(), null)
    members.push(Member.fromFunction(empty))
    if program.findFunction(null, "clear", null) != empty:
        return 5

    args.clear()
    return if program.findFunction(null, "clear", args) == empty: 0 else: 6
}
