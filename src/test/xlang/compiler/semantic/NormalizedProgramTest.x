#file.outerClass("NormalizedProgramTest")
package xlang.compiler.semantic

import xlang.compiler.parser.program.Struct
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
        new TestCase("nestedGenericName", nestedGenericNameTest),
        null))
    return result
}


private fun makeTypes(first: pointer<NormalType>, second: pointer<NormalType>) -> pointer<ArrayList>
{
    val result: pointer<ArrayList> = new ArrayList(sizeof(Type))

    if first != null:
        result.push(Type.fromNormal(first))

    if second != null:
        result.push(Type.fromNormal(second))

    return result
}


private fun makeProgram(
    packageName: pointer<ArrayList>,
    name: pointer<char>,
    first: pointer<NormalType>,
    second: pointer<NormalType>
) -> pointer<NormalizedProgram>
{
    val body: pointer<Struct> = new Struct(name, null)
    body.setTypes(makeTypes(first, second))
    val packageDeclaration: pointer<PackageDeclaration> = if packageName == null:
            null
        else:
            new PackageDeclaration(packageName)
    return NormalizedProgram.fromStruct(null, packageDeclaration, null, body)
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
    val list: pointer<NormalizedProgram> = makeProgram(packageName, "List", NormalType.intType(), null)
    val node: pointer<NormalizedProgram> = makeProgram(packageName, "Node", NormalType.intType(), null)
    list.addChild(node.setParent(list))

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

    if typePath.length != 1 || !String.streq(nameAt(typePath, 0), "List?I~$Node"):
        return 3

    if fullTypePath.length != 1 || !String.streq(nameAt(fullTypePath, 0), "List?I~$Node?I~"):
        return 4

    if qualifiedPath.length != 2 || !String.streq(nameAt(qualifiedPath, 0), "xlang") ||
        !String.streq(nameAt(qualifiedPath, 1), "List?I~$Node"):
        return 5

    if qualifiedFullPath.length != 2 || !String.streq(nameAt(qualifiedFullPath, 0), "xlang") ||
        !String.streq(nameAt(qualifiedFullPath, 1), "List?I~$Node?I~"):
        return 6

    return 0
}


private fun nestedGenericNameTest() -> int
{
    val packageName: pointer<ArrayList> = new ArrayList(sizeof(pointer<char>))
    val xlangName: pointer<char> = "xlang"
    val collectionsName: pointer<char> = "collections"
    packageName.push(xlangName.ref)
    packageName.push(collectionsName.ref)
    val map: pointer<NormalizedProgram> = makeProgram(
        packageName,
        "Map",
        NormalType.intType(),
        NormalType.doubleType())
    val entry: pointer<NormalizedProgram> = makeProgram(
        packageName,
        "Entry",
        NormalType.intType(),
        NormalType.doubleType())
    map.addChild(entry.setParent(map))

    val withoutCurrentGeneric: pointer<ArrayList> = entry.buildName(true, true, false)
    val complete: pointer<ArrayList> = entry.buildName(true, true, true)

    if withoutCurrentGeneric.length != 3 ||
        !String.streq(nameAt(withoutCurrentGeneric, 0), "xlang") ||
        !String.streq(nameAt(withoutCurrentGeneric, 1), "collections") ||
        !String.streq(nameAt(withoutCurrentGeneric, 2), "Map?I..D~$Entry"):
        return 1

    if complete.length != 3 || !String.streq(nameAt(complete, 0), "xlang") ||
        !String.streq(nameAt(complete, 1), "collections") ||
        !String.streq(nameAt(complete, 2), "Map?I..D~$Entry?I..D~"):
        return 2

    return 0
}
