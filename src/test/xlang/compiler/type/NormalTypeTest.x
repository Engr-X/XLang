/*
 * Copyright (c) 2026 Di Wang
 * SPDX-License-Identifier: MIT
 */

#file.outerClass("NormalTypeTest")
package xlang.compiler.type

import xlang.test.TestCase
import xlang.test.TestGroup
import xlang.test.TestUnion
import xlang.compiler.semantic.bind.TypeResolveCache
import xlang.compiler.semantic.bind.TypeResolver
import xlang.compiler.semantic.structure.PackageTree
import xlang.Diagnostics
import xlang.util.ArrayList
import xlang.util.string.String
import xlang.util.string.StringBuilder


val TEST_GROUP: pointer<TestGroup> = genTest()


fun genTest() -> pointer<TestGroup>
{
    val result: pointer<TestGroup> = new TestGroup("xlang.compiler.type.NormalType")
    val nameTG: pointer<TestGroup> = new TestGroup("buildName")
    val manglingTG: pointer<TestGroup> = new TestGroup("getMangling")
    val demanglingTG: pointer<TestGroup> = new TestGroup("demangle")

    nameTG.addTestUnion(new TestUnion(
        TestCase.TYPE,
        new TestCase("nestedGeneric", buildNameTest),
        null))

    manglingTG.addTestUnion(new TestUnion(
        TestCase.TYPE,
        new TestCase("primary", primaryManglingTest),
        null))
    manglingTG.addTestUnion(new TestUnion(
        TestCase.TYPE,
        new TestCase("class", classManglingTest),
        null))
    manglingTG.addTestUnion(new TestUnion(
        TestCase.TYPE,
        new TestCase("generic", genericManglingTest),
        null))
    manglingTG.addTestUnion(new TestUnion(
        TestCase.TYPE,
        new TestCase("nestedGeneric", nestedGenericManglingTest),
        null))
    manglingTG.addTestUnion(new TestUnion(
        TestCase.TYPE,
        new TestCase("unresolved", unresolvedManglingTest),
        null))
    manglingTG.addTestUnion(new TestUnion(
        TestCase.TYPE,
        new TestCase("function", functionManglingTest),
        null))
    manglingTG.addTestUnion(new TestUnion(
        TestCase.TYPE,
        new TestCase("materializedGeneric", materializedGenericTest),
        null))
    demanglingTG.addTestUnion(new TestUnion(
        TestCase.TYPE,
        new TestCase("pointer", pointerDemanglingTest),
        null))
    demanglingTG.addTestUnion(new TestUnion(
        TestCase.TYPE,
        new TestCase("nestedGeneric", nestedGenericDemanglingTest),
        null))

    result.addTestUnion(new TestUnion(TestGroup.TYPE, null, nameTG))
    result.addTestUnion(new TestUnion(TestGroup.TYPE, null, manglingTG))
    result.addTestUnion(new TestUnion(TestGroup.TYPE, null, demanglingTG))
    return result
}


private fun rootType(name: pointer<char>) -> pointer<NormalType>
{
    val packagePath: pointer<ArrayList> = new ArrayList(sizeof(pointer<char>))
    val classPath: pointer<ArrayList> = new ArrayList(sizeof(pointer<char>))
    classPath.push(name.ref)
    return NormalType.resolved(packagePath, classPath, 0)
}


private fun hasMangling(type: pointer<NormalType>, expected: pointer<char>) -> bool
{
    if type == null:
        return false

    val mangling: pointer<StringBuilder> = type.getMangling()
    return mangling != null && String.streq(mangling.getText(), expected)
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
    val packagePath: pointer<ArrayList> = new ArrayList(sizeof(pointer<char>))
    val xlangName: pointer<char> = "xlang"
    val collectionsName: pointer<char> = "collections"
    packagePath.push(xlangName.ref)
    packagePath.push(collectionsName.ref)

    val classPath: pointer<ArrayList> = new ArrayList(sizeof(pointer<char>))
    val mapName: pointer<char> = "Map?I..D~"
    val entryName: pointer<char> = "Entry?I..D~"
    classPath.push(mapName.ref)
    classPath.push(entryName.ref)

    val ownName: pointer<ArrayList> =
        NormalType.buildName(packagePath, classPath, false, false, false)
    val ownNameWithGeneric: pointer<ArrayList> =
        NormalType.buildName(packagePath, classPath, false, false, true)
    val packageOnly: pointer<ArrayList> =
        NormalType.buildName(packagePath, classPath, true, false, false)
    val packageWithGeneric: pointer<ArrayList> =
        NormalType.buildName(packagePath, classPath, true, false, true)
    val typePath: pointer<ArrayList> =
        NormalType.buildName(packagePath, classPath, false, true, false)
    val completeTypePath: pointer<ArrayList> =
        NormalType.buildName(packagePath, classPath, false, true, true)
    val qualifiedPath: pointer<ArrayList> =
        NormalType.buildName(packagePath, classPath, true, true, false)
    val completeQualifiedPath: pointer<ArrayList> =
        NormalType.buildName(packagePath, classPath, true, true, true)

    if ownName.length != 1 || !String.streq(nameAt(ownName, 0), "Entry"):
        return 1

    if ownNameWithGeneric.length != 1 ||
        !String.streq(nameAt(ownNameWithGeneric, 0), "Entry?I..D~"):
        return 2

    if packageOnly.length != 2 || !String.streq(nameAt(packageOnly, 0), "xlang") ||
        !String.streq(nameAt(packageOnly, 1), "collections"):
        return 3

    if packageWithGeneric.length != 2 ||
        !String.streq(nameAt(packageWithGeneric, 0), "xlang") ||
        !String.streq(nameAt(packageWithGeneric, 1), "collections"):
        return 4

    if typePath.length != 1 || !String.streq(nameAt(typePath, 0), "Map?I..D~$Entry"):
        return 5

    if completeTypePath.length != 1 ||
        !String.streq(nameAt(completeTypePath, 0), "Map?I..D~$Entry?I..D~"):
        return 6

    if qualifiedPath.length != 3 || !String.streq(nameAt(qualifiedPath, 0), "xlang") ||
        !String.streq(nameAt(qualifiedPath, 1), "collections") ||
        !String.streq(nameAt(qualifiedPath, 2), "Map?I..D~$Entry"):
        return 7

    if completeQualifiedPath.length != 3 ||
        !String.streq(nameAt(completeQualifiedPath, 0), "xlang") ||
        !String.streq(nameAt(completeQualifiedPath, 1), "collections") ||
        !String.streq(nameAt(completeQualifiedPath, 2), "Map?I..D~$Entry?I..D~"):
        return 8

    return 0
}


private fun primaryManglingTest() -> int
{
    if !hasMangling(NormalType.voidType(), "V"):
        return 1

    if !hasMangling(NormalType.boolType(), "B"):
        return 2

    if !hasMangling(NormalType.byteType(), "A"):
        return 3

    if !hasMangling(NormalType.shortType(), "S"):
        return 4

    if !hasMangling(NormalType.charType(), "C"):
        return 5

    if !hasMangling(NormalType.intType(), "I"):
        return 6

    if !hasMangling(NormalType.longType(), "L"):
        return 7

    if !hasMangling(NormalType.floatType(), "F"):
        return 8

    if !hasMangling(NormalType.doubleType(), "D"):
        return 9

    if !hasMangling(NormalType.pointerType(), "P"):
        return 10

    val intPointer: pointer<NormalType> =
        NormalType.resolved("xlang.primary", "pointer", 8)
    intPointer.addTypeArgument(Type.fromNormal(NormalType.intType()))

    if !hasMangling(intPointer, "P?I~"):
        return 11

    val classPointer: pointer<NormalType> =
        NormalType.resolved("xlang.primary", "pointer", 8)
    classPointer.addTypeArgument(Type.fromNormal(
        NormalType.resolved("xlang", "ArrayList", 0)))

    if !hasMangling(classPointer, "P?xlang.ArrayList~"):
        return 12

    val nestedPointer: pointer<NormalType> =
        NormalType.resolved("xlang.primary", "pointer", 8)
    nestedPointer.addTypeArgument(Type.fromNormal(intPointer))

    if !hasMangling(nestedPointer, "P?P?I~~"):
        return 13

    val blobType: pointer<Type> = Type.fromBlob(new BlobType(null, 16))

    if !String.streq(blobType.getMangling().getText(), "X"):
        return 14

    val blobPointer: pointer<NormalType> =
        NormalType.resolved("xlang.primary", "pointer", 8)
    blobPointer.addTypeArgument(blobType)

    if !hasMangling(blobPointer, "P?X~"):
        return 15

    return 0
}


private fun classManglingTest() -> int
{
    if !hasMangling(rootType("Class"), "Class"):
        return 1

    if !hasMangling(
        NormalType.resolved("com.wangdi", "Class$InnerClass", 0),
        "com.wangdi.Class$InnerClass"):
        return 2

    return 0
}


private fun genericManglingTest() -> int
{
    val box: pointer<NormalType> = NormalType.resolved("com.wangdi", "Box", 0)
    box.addTypeArgument(Type.fromNormal(rootType("Int")))

    if !hasMangling(box, "com.wangdi.Box?Int~"):
        return 1

    val pair: pointer<NormalType> = rootType("Pair")
    pair.addTypeArgument(Type.fromNormal(rootType("Left")))
    pair.addTypeArgument(Type.fromNormal(rootType("Right")))

    if !hasMangling(pair, "Pair?Left..Right~"):
        return 2

    return 0
}


private fun nestedGenericManglingTest() -> int
{
    val intType: pointer<NormalType> = rootType("Int")
    val hashMap: pointer<NormalType> =
        NormalType.resolved("com.util", "hashmap", 0)
    hashMap.addTypeArgument(Type.fromNormal(rootType("Int")))

    val innerClass: pointer<NormalType> =
        NormalType.resolved("com.wangdi", "Class$InnerClass", 0)
    innerClass.addTypeArgument(Type.fromNormal(intType))
    innerClass.addTypeArgument(Type.fromNormal(hashMap))

    if !hasMangling(
        innerClass,
        "com.wangdi.Class$InnerClass?Int..com.util.hashmap?Int~~"):
        return 1

    val list: pointer<NormalType> = rootType("List")
    list.addTypeArgument(Type.fromNormal(rootType("Value")))

    val map: pointer<NormalType> = rootType("Map")
    map.addTypeArgument(Type.fromNormal(rootType("Key")))
    map.addTypeArgument(Type.fromNormal(list))

    if !hasMangling(map, "Map?Key..List?Value~~"):
        return 2

    return 0
}


private fun materializedGenericTest() -> int
{
    val packagePath: pointer<ArrayList> = new ArrayList(sizeof(pointer<char>))
    val xlangName: pointer<char> = "xlang"
    val collectionsName: pointer<char> = "collections"
    packagePath.push(xlangName.ref)
    packagePath.push(collectionsName.ref)

    val classPath: pointer<ArrayList> = new ArrayList(sizeof(pointer<char>))
    val listName: pointer<char> = "List"
    classPath.push(listName.ref)

    val list: pointer<NormalType> = NormalType.resolved(packagePath, classPath, -1)
    val argument: pointer<Type> = Type.fromNormal(NormalType.intType())
    list.addTypeArgument(argument)

    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    val cache: pointer<TypeResolveCache> =
        new TypeResolveCache(null, new PackageTree(), null, diagnostics)
    val bound: pointer<Type> = TypeResolver.typeBind(Type.fromNormal(list), cache)

    if bound == null || bound.getHost() != list || diagnostics.hasError():
        return 1

    val resultPackage: pointer<ArrayList> = list.getPackagePath()

    if resultPackage == null || resultPackage.length != 2 ||
        !String.streq(nameAt(resultPackage, 0), "xlang") ||
        !String.streq(nameAt(resultPackage, 1), "collections"):
        return 2

    val resultClass: pointer<ArrayList> = list.getClassPath()

    if resultClass == null || resultClass.length != 1 ||
        !String.streq(nameAt(resultClass, 0), "List"):
        return 3

    if list.genericCount() != 1:
        return 4

    val retained: pointer<Type> = list.getTypeArgumentRef(0)

    if retained == null || !retained.equals(argument):
        return 5

    if !hasMangling(list, "xlang.collections.List?I~"):
        return 6

    return 0
}


private fun pointerDemanglingTest() -> int
{
    val voidPointer: pointer<NormalType> = NormalType.demangle("P")

    if voidPointer == null || voidPointer.genericCount() != 1:
        return 1

    val voidType: pointer<Type> = voidPointer.getTypeArgumentRef(0)

    if voidType == null || voidType.getMangling() == null ||
        !String.streq(voidType.getMangling().getText(), "V"):
        return 2

    val intPointer: pointer<NormalType> = NormalType.demangle("P?I~")

    if intPointer == null || intPointer.genericCount() != 1:
        return 3

    val intType: pointer<Type> = intPointer.getTypeArgumentRef(0)

    if intType == null || intType.getMangling() == null ||
        !String.streq(intType.getMangling().getText(), "I"):
        return 4

    return 0
}


private fun nestedGenericDemanglingTest() -> int
{
    val mangled: pointer<char> = "xlang.collections.Map?I..D~$Entry?I..D~"
    val type: pointer<NormalType> = NormalType.demangle(mangled)

    if type == null || !type.isResolved():
        return 1

    if type.getMemSize() != -1:
        return 2

    if type.genericCount() != 2:
        return 3

    val first: pointer<Type> = type.getTypeArgumentRef(0)
    val second: pointer<Type> = type.getTypeArgumentRef(1)

    if first == null || first.getMangling() == null ||
        !String.streq(first.getMangling().getText(), "I"):
        return 4

    if second == null || second.getMangling() == null ||
        !String.streq(second.getMangling().getText(), "D"):
        return 5

    val remangled: pointer<StringBuilder> = type.getMangling()

    if remangled == null || !String.streq(remangled.getText(), mangled):
        return 6

    return 0
}


private fun unresolvedManglingTest() -> int
{
    if NormalType.unresolved("Missing").getMangling() != null:
        return 1

    val container: pointer<NormalType> = rootType("Container")
    container.addTypeArgument(Type.fromNormal(NormalType.unresolved("T")))

    if container.getMangling() != null:
        return 2

    return 0
}


private fun functionManglingTest() -> int
{
    val emptyParameters: pointer<ArrayList> = new ArrayList(sizeof(Type))
    val emptyFunction: pointer<FunctionType> = new FunctionType(
        emptyParameters,
        Type.fromNormal(NormalType.voidType()))

    if !String.streq(emptyFunction.getMangling().getText(), "M?V~"):
        return 1

    val parameters: pointer<ArrayList> = new ArrayList(sizeof(Type))
    parameters.push(Type.fromNormal(NormalType.intType()))
    parameters.push(Type.fromNormal(NormalType.boolType()))

    val function: pointer<FunctionType> = new FunctionType(
        parameters,
        Type.fromNormal(NormalType.doubleType()))

    if !String.streq(function.getMangling().getText(), "M?I..B..D~"):
        return 2

    val functionPointer: pointer<NormalType> =
        NormalType.resolved("xlang.primary", "pointer", 8)
    functionPointer.addTypeArgument(Type.fromFunction(function))

    if !hasMangling(functionPointer, "P?M?I..B..D~~"):
        return 3

    val invalidFunction: pointer<FunctionType> =
        new FunctionType(null, null)

    if invalidFunction.getMangling() != null:
        return 4

    return 0
}


