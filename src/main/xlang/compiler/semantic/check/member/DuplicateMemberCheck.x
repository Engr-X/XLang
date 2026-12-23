/*
 * Copyright (c) 2026 Di Wang
 * SPDX-License-Identifier: MIT
 *
 *
 *
 *
 *
 *
 *
 *
 *
 *
 *
 *
 *
 *
 *
 *
 *
 */

#file.outerClass("DuplicateMemberCheck")
package xlang.compiler.semantic.check.member

import xlang.Diagnostic
import xlang.Diagnostics
import xlang.SourceLocation
import xlang.compiler.parser.expression.Expression
import xlang.compiler.parser.program.Field
import xlang.compiler.parser.program.Function
import xlang.compiler.parser.program.FunctionParam
import xlang.compiler.parser.program.FunctionParams
import xlang.compiler.parser.program.Member
import xlang.compiler.parser.program.MemberRegistry
import xlang.compiler.parser.program.Modifier
import xlang.compiler.parser.program.StructConstructor
import xlang.compiler.semantic.NormalizedProgram
import xlang.compiler.type.BlobType
import xlang.compiler.type.Type
import xlang.util.ArrayList
import xlang.util.HashMap
import xlang.util.HashSet
import xlang.util.MapEntry
import xlang.util.string.String
import xlang.util.string.StringBuilder


// Members must contain the declarations of one duplicated field name.
private fun duplicatedVarError(
    sourcePath: pointer<char>,
    members: pointer<ArrayList>,
    className: pointer<char>
) -> pointer<Diagnostic>
{
    if members == null || members.length <= 1:
        return null

    val locations: pointer<ArrayList> = new ArrayList(sizeof(SourceLocation))
    var fieldName: pointer<char> = null
    var count: int = 0

    for (var i: int = 0; i < members.length; i++):
    {
        val member: pointer<Member> = members.get(i) as pointer<Member>

        if member == null || !member.isField():
            continue

        val field: pointer<Field> = member.getHost() as pointer<Field>

        if field == null || field.getFieldName() == null:
            continue

        if fieldName == null:
            fieldName = field.getFieldName()

        locations.pushAll(SourceLocation.fromTokens(sourcePath, field.getAllTokens()))
        count++
    }

    if count <= 1:
        return null

    val message: pointer<StringBuilder> = new StringBuilder(Diagnostic.VARIABLE_ALREADY_DEFINED_MSG)
    message.append(fieldName)
    message.append(Diagnostic.VARIABLE_ALREADY_DEFINED_IN_CLASS_MSG)
    message.append(className)
    return Diagnostic.makeError(Diagnostic.VARIABLE_ALREADY_DEFINED, locations, message.getText())
}


// Report only the declaration that triggered the duplicate signature check.
private fun duplicatedFuncSignatureError(
    sourcePath: pointer<char>,
    signature: pointer<FunctionSignature>,
    className: pointer<char>
) -> pointer<Diagnostic>
{
    if signature == null:
        return null

    val tokens: pointer<ArrayList> = signature.getHeaderTokens()
    if tokens == null:
        return null

    val locations: pointer<ArrayList> = SourceLocation.fromTokens(sourcePath, tokens)
    val message: pointer<StringBuilder> = new StringBuilder(Diagnostic.METHOD_ALREADY_DEFINED_MSG)
    message.append(signature.toString())
    message.append(Diagnostic.METHOD_ALREADY_DEFINED_IN_CLASS_MSG)
    message.append(className)
    return Diagnostic.makeError(Diagnostic.METHOD_ALREADY_DEFINED, locations, message.getText())
}


private fun fieldNameEq(left: pointer<*>, right: pointer<*>) -> bool =
    String.streq(left as pointer<char>, right as pointer<char>)


private fun checkDuplicatedVar(
    normalisedProgram: pointer<NormalizedProgram>,
    diagnostics: pointer<Diagnostics>
)
{
    val registry: pointer<MemberRegistry> = normalisedProgram.getVariableRegistry()

    if registry == null:
        return

    val members: pointer<ArrayList> = registry.getMembers()
    val groups: pointer<HashMap> = new HashMap(fieldNameEq, String.strHash)

    for (var i: int = 0; i < members.length; i++):
    {
        val member: pointer<Member> = members.get(i) as pointer<Member>

        if member == null || !member.isField():
            continue

        val field: pointer<Field> = member.getHost() as pointer<Field>

        if field == null || field.getFieldName() == null:
            continue

        val name: pointer<char> = field.getFieldName()
        var group: pointer<ArrayList> = groups.get(name) as pointer<ArrayList>

        if group == null:
        {
            group = new ArrayList(sizeof(Member))
            groups.put(name, group)
        }

        group.push(member)
    }

    val entries: pointer<ArrayList> = groups.getEntries()
    val className: pointer<char> = normalisedProgram.getTypeName()
    val sourcePath: pointer<char> = normalisedProgram.getSourcePath()

    for (var i: int = 0; i < entries.length; i++):
    {
        val entry: pointer<MapEntry> = entries.get(i) as pointer<MapEntry>
        val group: pointer<ArrayList> = entry.value as pointer<ArrayList>

        if group.length > 1:
            diagnostics.push(duplicatedVarError(sourcePath, group, className))
    }
}


private fun signatureEq(left: pointer<*>, right: pointer<*>) -> bool
{
    val signature: pointer<FunctionSignature> = left as pointer<FunctionSignature>
    return signature.equals(right as pointer<FunctionSignature>)
}


private fun signatureHash(item: pointer<*>) -> int
{
    val signature: pointer<FunctionSignature> = item as pointer<FunctionSignature>
    return signature.hash()
}


// Non-static signatures include the receiver before the declared parameters.
struct FunctionSignature
{
    private val declaration: pointer<Member>

    private val functionName: pointer<char>

    private val list: pointer<ArrayList>


    constructor(clazz: pointer<Type>, member: pointer<Member>)
    {
        this.declaration = member
        this.list = new ArrayList(sizeof(Type))
        if member == null || member.getHost() == null:
            return

        var params: pointer<FunctionParams> = null
        var isStatic: bool = false

        if member.isStructConstructor():
        {
            val ctor: pointer<StructConstructor> = member.getHost() as pointer<StructConstructor>
            this.functionName = "__init__"
            params = ctor.getParams()
        }
        elif member.isFunction():
        {
            val function: pointer<Function> = member.getHost() as pointer<Function>
            this.functionName = function.getFunctionName()
            params = function.getParams()
            isStatic = Modifier.isStatic(function.getModifiers())
        }
        else:
            return

        if !isStatic:
            this.list.push(clazz)

        if params != null:
        {
            for (var i: int = 0; i < params.length(); i++):
            {
                val param: pointer<FunctionParam> = params.get(i)
                this.list.push(param.getParamTypeRef())
            }
        }
    }


    fun getHeaderTokens() -> pointer<ArrayList>
    {
        if this.declaration == null || this.declaration.getHost() == null:
            return null

        if this.declaration.isStructConstructor():
        {
            val ctor: pointer<StructConstructor> = this.declaration.getHost() as pointer<StructConstructor>
            return ctor.getHeaderTokens()
        }

        if this.declaration.isFunction():
        {
            val function: pointer<Function> = this.declaration.getHost() as pointer<Function>
            return function.getHeaderTokens()
        }

        return null
    }


    fun equals(other: pointer<FunctionSignature>) -> bool
    {
        if other == null || this.list.length != other.list.length:
            return false

        if !String.streq(this.functionName, other.functionName):
            return false

        for (var i: int = 0; i < this.list.length; i++):
        {
            val left: pointer<Type> = this.list.get(i) as pointer<Type>
            val right: pointer<Type> = other.list.get(i) as pointer<Type>

            if !left.equals(right):
                return false
        }

        return true
    }


    fun hash() -> int
    {
        var result: int = String.strHash(this.functionName)

        for (var i: int = 0; i < this.list.length; i++):
        {
            val type: pointer<Type> = this.list.get(i) as pointer<Type>
            val mangling: pointer<StringBuilder> = type.getMangling()
            val itemHash: int = if mangling == null: 0 else: String.strHash(mangling.getText())
            result = result * 31 + itemHash
        }

        return result
    }


    fun toString() -> pointer<StringBuilder>
    {
        val result: pointer<StringBuilder> = new StringBuilder(this.functionName)
        result.append('(')

        for (var i: int = 0; i < this.list.length; i++):
        {
            if i > 0:
                result.append(", ")

            val type: pointer<Type> = this.list.get(i) as pointer<Type>
            result.append(type.toString())
        }

        result.append(')')
        return result
    }
}


private fun checkDuplicatedSignatures(
    sourcePath: pointer<char>,
    registry: pointer<MemberRegistry>,
    signatures: pointer<HashSet>,
    clazz: pointer<Type>,
    className: pointer<char>,
    diagnostics: pointer<Diagnostics>
)
{
    if registry == null:
        return

    val members: pointer<ArrayList> = registry.getMembers()

    for (var i: int = 0; i < members.length; i++):
    {
        val member: pointer<Member> = members.get(i) as pointer<Member>
        if member == null || member.getHost() == null:
            continue

        val signature: pointer<FunctionSignature> = new FunctionSignature(clazz, member)
        if !signatures.addIfAbsent(signature):
            diagnostics.push(duplicatedFuncSignatureError(sourcePath, signature, className))
    }
}


private fun checkDuplicatedFunc(
    normalisedProgram: pointer<NormalizedProgram>,
    diagnostics: pointer<Diagnostics>
)
{
    val sourcePath: pointer<char> = normalisedProgram.getSourcePath()
    val clazz: pointer<Type> = normalisedProgram.toType()
    val className: pointer<char> = normalisedProgram.getTypeName()
    val signatures: pointer<HashSet> =
        new HashSet(sizeof(FunctionSignature), signatureEq, signatureHash)

    checkDuplicatedSignatures(
        sourcePath,
        normalisedProgram.getFunctionRegistry(),
        signatures,
        clazz,
        className,
        diagnostics
    )
    checkDuplicatedSignatures(
        sourcePath,
        normalisedProgram.getConstructorRegistry(),
        signatures,
        clazz,
        className,
        diagnostics
    )
}


fun check(
    normalisedProgram: pointer<NormalizedProgram>,
    diagnostics: pointer<Diagnostics>
)
{
    if normalisedProgram == null || diagnostics == null:
        return

    checkDuplicatedVar(normalisedProgram, diagnostics)
    checkDuplicatedFunc(normalisedProgram, diagnostics)
}


fun check(
    normalisedPrograms: pointer<ArrayList>,
    diagnostics: pointer<Diagnostics>
)
{
    if normalisedPrograms == null || diagnostics == null:
        return

    for (var i: int = 0; i < normalisedPrograms.length; i++):
    {
        val program: pointer<NormalizedProgram> = normalisedPrograms.get(i) as pointer<NormalizedProgram>
        check(program, diagnostics)
    }
}
