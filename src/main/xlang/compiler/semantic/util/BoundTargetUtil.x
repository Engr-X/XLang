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

#file.outerClass("BoundTargetUtil")
package xlang.compiler.semantic.util

import xlang.Diagnostics
import xlang.compiler.ImportAPI
import xlang.compiler.parser.program.Field
import xlang.compiler.parser.program.Function
import xlang.compiler.parser.program.ImportDeclaration
import xlang.compiler.parser.program.Struct
import xlang.compiler.semantic.NormalizedProgram
import xlang.compiler.semantic.structure.PackageNode
import xlang.compiler.type.Type
import xlang.util.ArrayList
import xlang.util.HashSet


fun getNode(boundTarget: pointer<*>, type: int) -> pointer<PackageNode>
{
    if boundTarget == null:
        return null

    if type == ImportDeclaration.NORMALIZED_PROGRAM_TARGET:
    {
        val program: pointer<NormalizedProgram> = boundTarget as pointer<NormalizedProgram>
        return program.getNode()
    }

    if type == ImportDeclaration.IMPORT_API_TARGET:
    {
        val importAPI: pointer<ImportAPI> = boundTarget as pointer<ImportAPI>
        return importAPI.getNode()
    }

    return null
}


fun getModifiers(node: pointer<PackageNode>) -> pointer<HashSet>
{
    if node == null || (!node.isProgram() && !node.isSubProgram()):
        return null

    val program: pointer<NormalizedProgram> = node.getProgram()
    val body: pointer<Struct> = program.getHost() as pointer<Struct>

    return if body == null: null else: body.getModifiers()
}


fun getPackagePath(node: pointer<PackageNode>) -> pointer<ArrayList>
{
    if node == null:
        return null

    if node.isProgram() || node.isSubProgram():
    {
        val program: pointer<NormalizedProgram> = node.getProgram()
        return if program == null: null else: program.getPackage()
    }

    if node.isImportedProgram() || node.isSubImportedProgram():
    {
        val importAPI: pointer<ImportAPI> = node.getImportAPI()
        return if importAPI == null: null else: importAPI.getPackage()
    }

    return null
}


fun getTypeWithGenericName(node: pointer<PackageNode>) -> pointer<ArrayList> =
    buildName(node, false, false, true)

fun getPackTypeName(node: pointer<PackageNode>) -> pointer<ArrayList> =
    buildName(node, true, true, false)


fun buildName(
    node: pointer<PackageNode>,
    includePackage: bool,
    includeClassPath: bool,
    includeGeneric: bool
) -> pointer<ArrayList>
{
    if node == null:
        return null

    if node.isProgram() || node.isSubProgram():
    {
        val program: pointer<NormalizedProgram> = node.getProgram()
        return if program == null: null else:
            program.buildName(includePackage, includeClassPath, includeGeneric)
    }

    if node.isImportedProgram() || node.isSubImportedProgram():
    {
        val importAPI: pointer<ImportAPI> = node.getImportAPI()
        return if importAPI == null: null else:
            importAPI.buildName(includePackage, includeClassPath, includeGeneric)
    }

    return null
}


// Finds the first matching public static field in a source or imported type.
fun findField(
    sourcePath: pointer<char>,
    node: pointer<PackageNode>,
    fieldName: pointer<char>,
    type: pointer<Type>,
    diagnostics: pointer<Diagnostics>
) -> pointer<Field>
{
    if node == null:
        return null

    if node.isProgram() || node.isSubProgram():
    {
        val program: pointer<NormalizedProgram> = node.getProgram()
        return if program == null: null else:
            program.findField(sourcePath, fieldName, type, diagnostics)
    }

    if node.isImportedProgram() || node.isSubImportedProgram():
    {
        val importAPI: pointer<ImportAPI> = node.getImportAPI()
        return if importAPI == null: null else:
            importAPI.findField(sourcePath, fieldName, type, diagnostics)
    }

    return null
}


fun findFunction(
    sourcePath: pointer<char>,
    node: pointer<PackageNode>,
    funcName: pointer<char>,
    argsType: pointer<ArrayList>,
    diagnostics: pointer<Diagnostics>
) -> pointer<Function>
{
    if node == null:
        return null

    if node.isProgram() || node.isSubProgram():
    {
        val program: pointer<NormalizedProgram> = node.getProgram()
        return if program == null: null else:
            program.findFunction(sourcePath, funcName, argsType, diagnostics)
    }

    if node.isImportedProgram() || node.isSubImportedProgram():
    {
        val importAPI: pointer<ImportAPI> = node.getImportAPI()
        return if importAPI == null: null else:
            importAPI.findFunction(sourcePath, funcName, argsType, diagnostics)
    }

    return null
}


fun getAllVisibleMembers(
    node: pointer<PackageNode>
) -> pointer<ArrayList>
{
    if node == null:
        return null

    if node.isProgram() || node.isSubProgram():
    {
        val program: pointer<NormalizedProgram> = node.getProgram()
        return if program == null: null else:
            program.getAllVisibleMembers()
    }

    if node.isImportedProgram() || node.isSubImportedProgram():
    {
        val importAPI: pointer<ImportAPI> = node.getImportAPI()
        return if importAPI == null: null else:
            importAPI.getAllVisibleMembers()
    }

    return null
}
