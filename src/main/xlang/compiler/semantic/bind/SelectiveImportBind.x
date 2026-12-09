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

#file.outerClass("SelectiveImportBind")
package xlang.compiler.semantic.bind

import xlang.Diagnostic
import xlang.Diagnostics
import xlang.SourceLocation
import xlang.compiler.parser.program.QualifiedName
import xlang.compiler.parser.program.SelectiveImports
import xlang.compiler.semantic.structure.PackageNode
import xlang.compiler.semantic.structure.PackageTree
import xlang.util.ArrayList
import xlang.util.string.StringBuilder


private fun moduleNotFoundError(sImport: pointer<SelectiveImports>) -> pointer<Diagnostic>
{
    if sImport == null:
        return null

    val name: pointer<QualifiedName> = sImport.getQualifiedName()

    if name == null:
        return null

    val message: pointer<StringBuilder> = new StringBuilder(Diagnostic.MODULE_NOT_FOUND_MSG)
    message.append(name.toString())
    return Diagnostic.makeError(
        Diagnostic.MODULE_NOT_FOUND,
        SourceLocation.fromTokens(null, name.getAllTokens()),
        message.getText())
}


private fun checkFullPath(
    qname: pointer<ArrayList>, packageTree: pointer<PackageTree>
) -> pointer<PackageNode>
{
    if qname == null || qname.length <= 0 || packageTree == null:
        return null

    return packageTree.getProgram(qname)
}


private fun checkPath(
    packagePath: pointer<ArrayList>,
    qname: pointer<ArrayList>,
    packageTree: pointer<PackageTree>
) -> pointer<PackageNode>
{
    if qname == null || qname.length <= 0 || packageTree == null:
        return null

    val node: pointer<PackageNode> = checkFullPath(qname, packageTree)

    if node != null:
        return node

    if packagePath == null || packagePath.length <= 0:
        return null

    val path: pointer<ArrayList> = packagePath.clone()
    path.pushAll(qname)
    return checkFullPath(path, packageTree)
}


private fun checkSelectiveImport(
    sImport: pointer<SelectiveImports>,
    packagePath: pointer<ArrayList>,
    packageTree: pointer<PackageTree>,
    diagnostics: pointer<Diagnostics>
)
{
    if sImport == null || packageTree == null || diagnostics == null:
        return

    val name: pointer<QualifiedName> = sImport.getQualifiedName()

    if name == null:
        return

    // step 1: check whether the source module exists
    val qname: pointer<ArrayList> = name.toPackageDecl().getQualifiedName()
    val node: pointer<PackageNode> = checkPath(packagePath, qname, packageTree)

    if node == null:
        diagnostics.push(moduleNotFoundError(sImport))
}
