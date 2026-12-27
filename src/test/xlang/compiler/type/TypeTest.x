#file.outerClass("TypeTest")
package xlang.compiler.type

import xlang.test.TestCase
import xlang.test.TestGroup
import xlang.test.TestUnion
import xlang.util.string.String


val TEST_GROUP: pointer<TestGroup> = genTest()


fun genTest() -> pointer<TestGroup>
{
    val result: pointer<TestGroup> = new TestGroup("xlang.compiler.type.Type")
    result.addTestUnion(new TestUnion(TestCase.TYPE, new TestCase("scalarTypes", scalarTypesTest), null))
    result.addTestUnion(new TestUnion(TestCase.TYPE, new TestCase("pointerTypes", pointerTypesTest), null))
    result.addTestUnion(new TestUnion(TestCase.TYPE, new TestCase("resolution", resolutionTest), null))
    result.addTestUnion(new TestUnion(TestCase.TYPE, new TestCase("otherTypes", otherTypesTest), null))
    return result
}


private fun matchesOnly(type: pointer<Type>, expected: pointer<char>) -> bool
{
    return type.isVoid() == String.streq(expected, "void") &&
        type.isBool() == String.streq(expected, "bool") &&
        type.isChar() == String.streq(expected, "char") &&
        type.isByte() == String.streq(expected, "byte") &&
        type.isShort() == String.streq(expected, "short") &&
        type.isInt() == String.streq(expected, "int") &&
        type.isLong() == String.streq(expected, "long") &&
        type.isFloat() == String.streq(expected, "float") &&
        type.isDouble() == String.streq(expected, "double") &&
        type.isPointer() == String.streq(expected, "pointer")
}


private fun scalarTypesTest() -> int
{
    if !matchesOnly(Type.voidType(), "void"):
        return 1
    if !matchesOnly(Type.boolType(), "bool"):
        return 2
    if !matchesOnly(Type.charType(), "char"):
        return 3
    if !matchesOnly(Type.byteType(), "byte"):
        return 4
    if !matchesOnly(Type.shortType(), "short"):
        return 5
    if !matchesOnly(Type.intType(), "int"):
        return 6
    if !matchesOnly(Type.longType(), "long"):
        return 7
    if !matchesOnly(Type.floatType(), "float"):
        return 8
    if !matchesOnly(Type.doubleType(), "double"):
        return 9

    return 0
}


private fun pointerTypesTest() -> int
{
    if !matchesOnly(Type.pointerType(), "pointer"):
        return 1
    if !matchesOnly(Type.earlyStringType(), "pointer"):
        return 2

    val nested: pointer<NormalType> = NormalType.resolved("xlang.primary", "pointer", -1)
    nested.addTypeArgument(Type.pointerType())
    return if matchesOnly(Type.fromNormal(nested), "pointer"): 0 else: 3
}


private fun resolutionTest() -> int
{
    val normal: pointer<NormalType> = NormalType.unresolved("xlang.primary.int")
    val type: pointer<Type> = Type.fromNormal(normal)
    if !matchesOnly(type, null):
        return 1

    val resolved: pointer<NormalType> = NormalType.intType()
    normal.update(resolved.getPackagePath(), resolved.getClassPath(), resolved.getMemSize())
    if !matchesOnly(type, "int"):
        return 2

    val unresolved: pointer<NormalType> = NormalType.unresolved("xlang.primary.pointer")
    unresolved.addTypeArgument(Type.intType())
    return if matchesOnly(Type.fromNormal(unresolved), null): 0 else: 3
}


private fun otherTypesTest() -> int
{
    if !matchesOnly(Type.fromNormal(null), null):
        return 1
    if !matchesOnly(Type.blobType(4), null):
        return 2
    if !matchesOnly(Type.fromFunction(new FunctionType(null, Type.intType())), null):
        return 3
    if !matchesOnly(Type.fromNormal(NormalType.resolved("example", "int", 4)), null):
        return 4
    if !matchesOnly(Type.fromNormal(NormalType.resolved("example", "pointer", 8)), null):
        return 5

    return 0
}
