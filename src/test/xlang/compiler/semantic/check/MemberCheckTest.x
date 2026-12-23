#file.outerClass("MemberCheckTest")
package xlang.compiler.semantic.check

import xlang.Diagnostics
import xlang.compiler.parser.program.Field
import xlang.compiler.parser.program.Function
import xlang.compiler.parser.program.FunctionParam
import xlang.compiler.parser.program.FunctionParams
import xlang.compiler.parser.program.Member
import xlang.compiler.parser.program.Modifier
import xlang.compiler.parser.program.Struct
import xlang.compiler.parser.program.StructConstructor
import xlang.compiler.semantic.NormalizedProgram
import xlang.compiler.semantic.check.member.DuplicateMemberCheck
import xlang.compiler.semantic.check.member.MemberCheck
import xlang.compiler.type.Type
import xlang.test.TestCase
import xlang.test.TestGroup
import xlang.test.TestUnion
import xlang.util.ArrayList


val TEST_GROUP: pointer<TestGroup> = genTest()


fun genTest() -> pointer<TestGroup>
{
    val result: pointer<TestGroup> = new TestGroup("xlang.compiler.semantic.check.MemberCheck")
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("validOverloads", validOverloadsTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("duplicateFields", duplicateFieldsTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("duplicateFunctions", duplicateFunctionsTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("constructorConflict", constructorConflictTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("continueAfterFieldError", continueAfterFieldErrorTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("multiplePrograms", multipleProgramsTest), null))
    return result
}


private fun multipleProgramsTest() -> int
{
    val programs: pointer<ArrayList> = new ArrayList(sizeof(NormalizedProgram))
    val first: pointer<Struct> = new Struct("First", null)
    val second: pointer<Struct> = new Struct("Second", null)
    for (var i: int = 0; i < 2; i++):
    {
        first.addMember(Member.fromField(new Field("size", Type.intType())))
        second.addMember(Member.fromFunction(new Function("get", null, null)))
    }
    programs.push(NormalizedProgram.fromStruct(null, null, null, null, first, null))
    programs.push(NormalizedProgram.fromStruct(null, null, null, null, second, null))

    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    MemberCheck.check(programs, diagnostics)
    return if diagnostics.getErrorCount() == 2: 0 else: 1
}


private fun errorCount(body: pointer<Struct>) -> int
{
    val program: pointer<NormalizedProgram> = NormalizedProgram.fromStruct(null, null, null, null, body, null)
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    DuplicateMemberCheck.check(program, diagnostics)
    return diagnostics.getErrorCount()
}


private fun validOverloadsTest() -> int
{
    val body: pointer<Struct> = new Struct("Box", null)
    val ints: pointer<FunctionParams> = new FunctionParams(new FunctionParam("x", Type.intType()))
    val bools: pointer<FunctionParams> = new FunctionParams(new FunctionParam("x", Type.boolType()))
    body.addMember(Member.fromFunction(new Function("set", ints, null)))
    body.addMember(Member.fromFunction(new Function("set", bools, null)))
    body.addMember(Member.fromFunction(new Function("set", ints, null).addModifier(Modifier.fromStatic())))
    body.addMember(Member.fromStructConstructor(new StructConstructor(null, null)))
    body.addMember(Member.fromStructConstructor(new StructConstructor(ints, null)))
    return errorCount(body)
}


private fun duplicateFieldsTest() -> int
{
    val body: pointer<Struct> = new Struct("Box", null)
    body.addMember(Member.fromField(new Field("size", Type.intType())))
    body.addMember(Member.fromField(new Field("size", Type.boolType())))
    body.addMember(Member.fromField(new Field("size", Type.longType()).addModifier(Modifier.fromStatic())))
    return if errorCount(body) == 1: 0 else: 1
}


private fun duplicateFunctionsTest() -> int
{
    val body: pointer<Struct> = new Struct("Box", null)
    val x: pointer<FunctionParams> = new FunctionParams(new FunctionParam("x", Type.intType()))
    val y: pointer<FunctionParams> = new FunctionParams(new FunctionParam("y", Type.intType()))
    body.addMember(Member.fromFunction(new Function("get", x, null).setReturnType(Type.intType())))
    body.addMember(Member.fromFunction(new Function("get", y, null).setReturnType(Type.boolType())))
    body.addMember(Member.fromFunction(new Function("get", x, null).setReturnType(Type.intType())))
    return if errorCount(body) == 2: 0 else: 1
}


private fun constructorConflictTest() -> int
{
    val body: pointer<Struct> = new Struct("Box", null)
    body.addMember(Member.fromFunction(new Function("__init__", null, null)))
    body.addMember(Member.fromStructConstructor(new StructConstructor(null, null)))
    body.addMember(Member.fromStructConstructor(new StructConstructor(null, null)))
    return if errorCount(body) == 2: 0 else: 1
}


private fun continueAfterFieldErrorTest() -> int
{
    val body: pointer<Struct> = new Struct("Box", null)
    for (var i: int = 0; i < 2; i++):
    {
        body.addMember(Member.fromField(new Field("size", Type.intType())))
        body.addMember(Member.fromFunction(new Function("make", null, null).addModifier(Modifier.fromStatic())))
    }
    return if errorCount(body) == 2: 0 else: 1
}
