/*
 * Copyright (c) 2026 Di Wang
 * SPDX-License-Identifier: MIT
 */

#file.outerClass("ImportAPITest")
package xlang.compiler

import xlang.compiler.parser.program.Field
import xlang.compiler.parser.program.Function
import xlang.compiler.parser.program.Member
import xlang.compiler.parser.program.MemberRegistry
import xlang.compiler.parser.program.Modifier
import xlang.compiler.parser.program.Struct
import xlang.compiler.parser.program.StructConstructor
import xlang.compiler.type.NormalType
import xlang.compiler.type.Type
import xlang.test.TestCase
import xlang.test.TestGroup
import xlang.test.TestUnion
import xlang.util.ArrayList


val TEST_GROUP: pointer<TestGroup> = genTest()


fun genTest() -> pointer<TestGroup>
{
    val result: pointer<TestGroup> = new TestGroup("xlang.compiler.ImportAPI")
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("visibleMembersEmpty", visibleMembersEmptyTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("visibleMembersVisibility", visibleMembersVisibilityTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("visibleMembersKinds", visibleMembersKindsTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("visibleMembersIndependent", visibleMembersIndependentTest), null))
    return result
}


private fun makeAPI() -> pointer<ImportAPI> =
    new ImportAPI(null, ImportAPI.STRUCT_TYPE, null, null, null, null)


private fun visibleMembersEmptyTest() -> int
{
    val api: pointer<ImportAPI> = makeAPI()
    val members: pointer<ArrayList> = api.getAllVisibleMembers()
    return if members != null && members.length == 0: 0 else: 1
}


private fun visibleMembersVisibilityTest() -> int
{
    val api: pointer<ImportAPI> = makeAPI()
    val functions: pointer<ArrayList> = api.getFunctionRegistry().getMembers()
    val fields: pointer<ArrayList> = api.getVariableRegistry().getMembers()
    val type: pointer<Type> = Type.fromNormal(NormalType.intType())
    val privateFunction: pointer<Function> = new Function("privateFunction", null, null)
    val protectedFunction: pointer<Function> = new Function("protectedFunction", null, null)
    val privateField: pointer<Field> = new Field("privateField", type)
    val protectedField: pointer<Field> = new Field("protectedField", type)
    privateFunction.addModifier(Modifier.fromPrivate())
    protectedFunction.addModifier(Modifier.fromProtected())
    privateField.addModifier(Modifier.fromPrivate())
    protectedField.addModifier(Modifier.fromProtected())
    functions.push(Member.fromFunction(privateFunction))
    functions.push(Member.fromFunction(protectedFunction))
    fields.push(Member.fromField(privateField))
    fields.push(Member.fromField(protectedField))

    val hiddenMembers: pointer<ArrayList> = api.getAllVisibleMembers()

    if hiddenMembers.length != 0:
        return 1

    // Default visibility and explicit public visibility both qualify.
    val instanceFunction: pointer<Function> = new Function("instanceFunction", null, null)
    val staticFunction: pointer<Function> = new Function("staticFunction", null, null)
    val instanceField: pointer<Field> = new Field("instanceField", type)
    val staticField: pointer<Field> = new Field("staticField", type)
    staticFunction.addModifier(Modifier.fromPublic())
    staticFunction.addModifier(Modifier.fromStatic())
    staticField.addModifier(Modifier.fromPublic())
    staticField.addModifier(Modifier.fromStatic())
    functions.push(Member.fromFunction(instanceFunction))
    functions.push(Member.fromFunction(staticFunction))
    fields.push(Member.fromField(instanceField))
    fields.push(Member.fromField(staticField))
    val members: pointer<ArrayList> = api.getAllVisibleMembers()

    if members.length != 4:
        return 2

    val first: pointer<Member> = members.get(0) as pointer<Member>
    val second: pointer<Member> = members.get(1) as pointer<Member>
    val third: pointer<Member> = members.get(2) as pointer<Member>
    val fourth: pointer<Member> = members.get(3) as pointer<Member>

    if !first.isFunction() || !second.isFunction() || !third.isField() || !fourth.isField():
        return 3

    if first.getHost() as pointer<Function> != instanceFunction ||
        second.getHost() as pointer<Function> != staticFunction:
        return 4

    if third.getHost() as pointer<Field> != instanceField ||
        fourth.getHost() as pointer<Field> != staticField:
        return 5

    return if functions.length == 4 && fields.length == 4: 0 else: 6
}


private fun visibleMembersKindsTest() -> int
{
    val api: pointer<ImportAPI> = makeAPI()
    val functions: pointer<ArrayList> = api.getFunctionRegistry().getMembers()
    val fields: pointer<ArrayList> = api.getVariableRegistry().getMembers()
    val ctor: pointer<StructConstructor> = new StructConstructor(null, null)
    api.getConstructorRegistry().getMembers().push(Member.fromStructConstructor(ctor))
    api.addChild(makeAPI())
    functions.push(Member.fromStruct(new Struct("Nested", null)))
    fields.push(Member.fromStructConstructor(ctor))
    functions.push(Member.fromFunction(null))
    fields.push(Member.fromField(null))

    val members: pointer<ArrayList> = api.getAllVisibleMembers()
    return if members.length == 0: 0 else: 1
}


private fun visibleMembersIndependentTest() -> int
{
    val api: pointer<ImportAPI> = makeAPI()
    val function: pointer<Function> = new Function("run", null, null)
    api.getFunctionRegistry().getMembers().push(Member.fromFunction(function))
    val first: pointer<ArrayList> = api.getAllVisibleMembers()
    val second: pointer<ArrayList> = api.getAllVisibleMembers()

    if first == second || first.length != 1 || second.length != 1:
        return 1

    first.clear()

    val functions: pointer<ArrayList> = api.getFunctionRegistry().getMembers()

    if second.length != 1 || functions.length != 1:
        return 2

    val members: pointer<ArrayList> = api.getAllVisibleMembers()
    return if members.length == 1: 0 else: 3
}
