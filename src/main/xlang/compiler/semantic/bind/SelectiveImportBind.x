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
import xlang.compiler.parser.program.ImportedSymbol
import xlang.compiler.parser.program.SelectiveImports
import xlang.compiler.parser.program.Function
import xlang.compiler.parser.program.FunctionParam
import xlang.compiler.parser.program.FunctionParams
import xlang.compiler.parser.program.Field
import xlang.compiler.parser.program.Member
import xlang.compiler.semantic.structure.PackageNode
import xlang.compiler.semantic.structure.PackageTree
import xlang.compiler.semantic.util.BoundTargetUtil
import xlang.compiler.type.Type
import xlang.util.ArrayList
import xlang.util.string.StringBuilder


private fun moduleNotFoundError(
    sourcePath: pointer<char>,
    sImport: pointer<SelectiveImports>
) -> pointer<Diagnostic>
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
        SourceLocation.fromTokens(sourcePath, name.getAllTokens()),
        message.getText())
}


private fun iMemberNotFoundError(
    sourcePath: pointer<char>,
    sImport: pointer<ImportedSymbol>
) -> pointer<Diagnostic>
{
    if sImport == null:
        return null

    if !sImport.isFunction() && !sImport.isVariable():
        return null

    val message: pointer<StringBuilder> = new StringBuilder(Diagnostic.CANNOT_FIND_SYMBOL_MSG)
    message.append(sImport.toString(false))
    return Diagnostic.makeError(
        Diagnostic.CANNOT_FIND_SYMBOL,
        SourceLocation.fromTokens(sourcePath, sImport.getAllTokens()),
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


// TODO: Implement all matching rules documented on ImportedSymbol.
// Match by original name, member kind, and any explicit type or signature.
// Expand bare names and wildcards before deduplicating imports by resolved
 // declaration and local name. Preserve distinct overloads and aliases.
private fun checkSelectiveImport(
    sourcePath: pointer<char>,
    sImport: pointer<SelectiveImports>,
    packagePath: pointer<ArrayList>,
    packageTree: pointer<PackageTree>,
    diagnostics: pointer<Diagnostics>
) -> pointer<PackageNode>
{
    if sImport == null || packageTree == null || diagnostics == null:
        return null

    if !sImport.isAll() && sImport.isResolved():
        return null

    sImport.markResolved()

    val name: pointer<QualifiedName> = sImport.getQualifiedName()

    if name == null:
        return null

    // step 1: check whether the source module exists
    val qname: pointer<ArrayList> = name.toPackageDecl().getQualifiedName()
    val node: pointer<PackageNode> = checkPath(packagePath, qname, packageTree)

    if node == null:
    {
        diagnostics.push(moduleNotFoundError(sourcePath, sImport))
        return null
    }

    if sImport.isAll():
        return node

    // step 2: resolve fields by their original names, before aliasing
    val memberDiagnostics: pointer<Diagnostics> = new Diagnostics()
    val fields: pointer<ArrayList> = sImport.getImportedVariable()

    for (var i: int = 0; i < fields.length; i++):
    {
        val member: pointer<ImportedSymbol> = fields.get(i) as pointer<ImportedSymbol>

        if member == null:
            continue

        // TODO: Validate the selected field and retain its resolved target.
    }

    // step 3: check whether each imported function exists
    val functions: pointer<ArrayList> = sImport.getImportedFunctions()

    for (var i: int = 0; i < functions.length; i++):
    {
        val member: pointer<ImportedSymbol> = functions.get(i) as pointer<ImportedSymbol>

        if member == null:
            continue

        val errorCount: int = memberDiagnostics.getErrorCount()
        val function: pointer<Function> = BoundTargetUtil.findFunction(
            sourcePath,
            node,
            member.getName(),
            member.getParameterTypes(),
            memberDiagnostics
        )

        if function == null && memberDiagnostics.getErrorCount() == errorCount:
            memberDiagnostics.push(iMemberNotFoundError(sourcePath, member))
    }

    diagnostics.pushAll(memberDiagnostics)
    return if memberDiagnostics.hasError(): null else: node
}


private fun expandAllSelectiveImport(
    sImport: pointer<SelectiveImports>,
    targetNode: pointer<PackageNode>
) -> pointer<SelectiveImports>
{
    if sImport == null || targetNode == null:
        return null

    val members: pointer<ArrayList> = BoundTargetUtil.getAllVisibleMembers(targetNode)

    if members == null:
        return null

    val importedMembers: pointer<ArrayList> = new ArrayList(sizeof(ImportedSymbol))

    for (var i: int = 0; i < members.length; i++):
    {
        val member: pointer<Member> = members.get(i) as pointer<Member>

        if member == null || member.getHost() == null:
            continue

        if member.isFunction():
        {
            val function: pointer<Function> = member.getHost() as pointer<Function>
            val params: pointer<FunctionParams> = function.getParams()
            val types: pointer<ArrayList> = new ArrayList(sizeof(Type))

            for (var j: int = 0; params != null && j < params.length(); j++):
            {
                val param: pointer<FunctionParam> = params.get(j)
                val type: pointer<Type> = if param == null: null else: param.getParamType()

                if type != null:
                    types.push(type)
            }

            importedMembers.push(ImportedSymbol.fromFunction(function.getFunctionName(), types, null))
        }
        elif member.isField():
        {
            val field: pointer<Field> = member.getHost() as pointer<Field>
            importedMembers.push(ImportedSymbol.fromVariable(field.getFieldName(), null))
        }
    }

    return SelectiveImports.fromCertain(sImport.getQualifiedName(), importedMembers)
}


private fun selectiveImportsBind(
    program: pointer<NormalizedProgram>,
    packageTree: pointer<PackageTree>,
    diagnostics: pointer<Diagnostics>
)
{
    if program == null || diagnostics == null:
        return

    val imports: pointer<ArrayList> = program.getImports()
    val packagePath: pointer<ArrayList> = program.getPackage()
    val sourcePath: pointer<char> = program.getSourcePath()

    var i: int = imports.length

    while i > 0:
    {
        i--

        val declaration: pointer<ImportDeclaration> = imports.get(i) as pointer<ImportDeclaration>

        if declaration == null || declaration.isNamespaceImport():
            continue

        val selectiveImports: pointer<SelectiveImports> =
            declaration.getHost() as pointer<SelectiveImports>
        val targetNode: pointer<PackageNode> =
            checkSelectiveImport(sourcePath, selectiveImports, packagePath, packageTree, diagnostics)

        if targetNode == null:
            continue

        if selectiveImports.isAll():
        {
            val result: pointer<SelectiveImports> = expandAllSelectiveImport(selectiveImports, targetNode)

            if result == null:
                continue

            val functions: pointer<ArrayList> = result.getImportedFunctions()
            val variables: pointer<ArrayList> = result.getImportedVariable()

            if functions.length == 0 && variables.length == 0:
            {
                imports.removeAt(i)
                // Reverse traversal already decremented i; the previous entry stays in place.
                continue
            }

            imports.set(i, ImportDeclaration.fromSelective(result))
        }
    }
}


fun bind(
    programs: pointer<ArrayList>,
    packageTree: pointer<PackageTree>,
    diagnostics: pointer<Diagnostics>
)
{
    if programs == null || packageTree == null || diagnostics == null:
        return

    for (var i: int = 0; i < programs.length; i++):
    {
        val program: pointer<NormalizedProgram> = programs.get(i) as pointer<NormalizedProgram>

        if program != null:
            selectiveImportsBind(program, packageTree, diagnostics)
    }
}
