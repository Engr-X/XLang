#file.outerClass("NamespaceImportBind")
package xlang.compiler.semantic.bind

import xlang.Diagnostic
import xlang.Diagnostics
import xlang.SourceLocation
import xlang.compiler.lexer.Tokenizer
import xlang.compiler.parser.program.ImportDeclaration
import xlang.compiler.parser.program.NamespaceImport
import xlang.compiler.parser.program.QualifiedName
import xlang.compiler.semantic.NormalizedProgram
import xlang.compiler.semantic.structure.PackageNode
import xlang.compiler.semantic.structure.PackageTree
import xlang.lexer.Token
import xlang.lexer.TokenPosition
import xlang.util.ArrayList
import xlang.util.string.StringBuilder


private fun combinePathStr(path: pointer<ArrayList>) -> pointer<StringBuilder>
{
    val res: pointer<StringBuilder> = new StringBuilder()
    var hasPart: bool = false

    if path != null:
    {
        for (var i: int = 0; i < path.length; i++):
        {
            val slot: pointer<pointer<char>> =
                path.get(i) as pointer<pointer<char>>

            if slot == null || slot.deref == null:
                continue

            if hasPart:
                res.append('.')

            res.append(slot.deref)
            hasPart = true
        }
    }

    return res
}


private fun getImportPath(
    namespaceImport: pointer<NamespaceImport>
) -> pointer<ArrayList>
{
    val path: pointer<ArrayList> =
        new ArrayList(sizeof(pointer<char>))
    val qualifiedName: pointer<QualifiedName> =
        if namespaceImport == null:
            null
        else:
            namespaceImport.getQualifiedName()

    if qualifiedName == null:
        return path

    for (var i: int = 0; i < qualifiedName.size(); i++):
    {
        val part: pointer<char> = qualifiedName.getPart(i)

        if part != null:
            path.push(part.ref)
    }

    return path
}


private fun packageNotFundError(
    file: pointer<char>,
    namespaceImport: pointer<NamespaceImport>,
    path: pointer<ArrayList>
) -> pointer<Diagnostic>
{
    val message: pointer<StringBuilder> = new StringBuilder(Diagnostic.PACKAGE_NOT_DEFINED_MSG)
    val pathStr: pointer<StringBuilder> = combinePathStr(path)
    message.append(pathStr)

    val locations: pointer<ArrayList> =
        if namespaceImport == null:
            new ArrayList(sizeof(SourceLocation))
        else:
            SourceLocation.fromTokens(file, namespaceImport.getAllTokens())

    return Diagnostic.makeError(
        Diagnostic.PACKAGE_NOT_DEFINED,
        locations,
        message.getText())
}


private fun cannotFindSymbolError(
    file: pointer<char>,
    namespaceImport: pointer<NamespaceImport>,
    symbalName: pointer<char>
) -> pointer<Diagnostic>
{
    val message: pointer<StringBuilder> =
        new StringBuilder(Diagnostic.CANNOT_FIND_SYMBOL_MSG)

    if symbalName != null:
        message.append(symbalName)

    val locations: pointer<ArrayList> =
        if namespaceImport == null:
            new ArrayList(sizeof(SourceLocation))
        else:
            SourceLocation.fromTokens(file, namespaceImport.getAllTokens())

    return Diagnostic.makeError(
        Diagnostic.CANNOT_FIND_SYMBOL,
        locations,
        message.getText())
}


// PRE: namespace import is all type
private fun conflictImportPathError(
    path: pointer<char>,
    namespaceImport: pointer<NamespaceImport>,
    packageTree: pointer<PackageTree>
) -> pointer<Diagnostic>
{
    val message: pointer<StringBuilder> = new StringBuilder(Diagnostic.PACKAGE_NAME_CONFLICTS_WITH_TYPE_MSG)

    if path != null:
        message.append(path)

    val locations: pointer<ArrayList> = 
        SourceLocation.fromTokens(null, namespaceImport.getAllTokens())

    return Diagnostic.makeError(
        Diagnostic.PACKAGE_NAME_CONFLICTS_WITH_TYPE,
        locations,
        message.getText())
}


private fun checkNamespaceImport(
    file: pointer<char>,
    declaration: pointer<ImportDeclaration>,
    namespaceImport: pointer<NamespaceImport>,
    packageTree: pointer<PackageTree>,
    diagnostics: pointer<Diagnostics>
)
{
    if declaration == null || namespaceImport == null ||
        packageTree == null || diagnostics == null:
        return

    val fullPath: pointer<ArrayList> = getImportPath(namespaceImport)

    if fullPath.length <= 0:
        return

    if namespaceImport.isAll():
    {
        val nodes: pointer<ArrayList> =
            packageTree.getNodesAtPath(fullPath)

        if nodes.length <= 0:
            diagnostics.push(packageNotFundError(
                file,
                namespaceImport,
                fullPath))
        elif nodes.length > 1:
        {
            val path: pointer<StringBuilder> = combinePathStr(fullPath)
            diagnostics.push(conflictImportPathError(
                path.getText(),
                namespaceImport,
                packageTree))
        }

        return
    }

    val packagePath: pointer<ArrayList> =
        fullPath.extract(0, fullPath.length - 1)

    if !packageTree.containPackage(packagePath):
    {
        diagnostics.push(packageNotFundError(
            file,
            namespaceImport,
            packagePath))
        return
    }

    val nodes: pointer<ArrayList> = packageTree.getNodesAtPath(fullPath)
    var found: bool = false

    for (var i: int = 0; i < nodes.length; i++):
    {
        val node: pointer<PackageNode> =
            nodes.get(i) as pointer<PackageNode>

        if node != null && (node.isProgram() || node.isSubProgram()):
        {
            declaration.setProgramTarget(node.getProgram())
            found = true
            break
        }

        if node != null &&
            (node.isImportedProgram() || node.isSubImportedProgram()):
        {
            declaration.setImportTarget(node.getImportAPI())
            found = true
            break
        }
    }

    if !found:
    {
        val symbol: pointer<pointer<char>> =
            fullPath.get(fullPath.length - 1) as pointer<pointer<char>>
        diagnostics.push(cannotFindSymbolError(
            file,
            namespaceImport,
            symbol.deref))
    }
}


private fun checkNamespaceImport(
    program: pointer<NormalizedProgram>,
    packageTree: pointer<PackageTree>,
    diagnostics: pointer<Diagnostics>
)
{
    if program == null || packageTree == null || diagnostics == null:
        return

    val imports: pointer<ArrayList> = program.getImports()

    if imports == null:
        return

    for (var i: int = 0; i < imports.length; i++):
    {
        val declaration: pointer<ImportDeclaration> =
            imports.get(i) as pointer<ImportDeclaration>

        if declaration == null || declaration.isSelectiveImport():
            continue

        val namespaceImport: pointer<NamespaceImport> =
            declaration.getHost() as pointer<NamespaceImport>

        checkNamespaceImport(
            null,
            declaration,
            namespaceImport,
            packageTree,
            diagnostics)
    }
}


private fun expandNamespaceImport(
    program: pointer<NormalizedProgram>,
    packageTree: pointer<PackageTree>
)
{
    if program == null || packageTree == null:
        return

    val imports: pointer<ArrayList> = program.getImports()

    if imports == null:
        return

    var i: int = imports.length

    while i > 0:
    {
        i--
        val declaration: pointer<ImportDeclaration> =
            imports.get(i) as pointer<ImportDeclaration>

        if declaration == null || declaration.isSelectiveImport():
            continue

        val namespaceImport: pointer<NamespaceImport> =
            declaration.getHost() as pointer<NamespaceImport>

        if namespaceImport == null || !namespaceImport.isAll():
            continue

        val path: pointer<ArrayList> = getImportPath(namespaceImport)
        val nodes: pointer<ArrayList> = packageTree.getNodesAtPath(path)

        if nodes.length <= 0:
            continue

        val packageNode: pointer<PackageNode> =
            nodes.get(0) as pointer<PackageNode>
        val children: pointer<ArrayList> =
            if packageNode == null:
                null
            else:
                packageNode.getChildren()
        val qualifiedName: pointer<QualifiedName> =
            namespaceImport.getQualifiedName()

        if children == null || qualifiedName == null:
            continue

        for (var j: int = 0; j < children.length; j++):
        {
            val child: pointer<PackageNode> =
                children.get(j) as pointer<PackageNode>

            if child == null || (!child.isProgram() &&
                !child.isImportedProgram() && !child.isSubProgram() &&
                !child.isSubImportedProgram()):
                continue

            val name: pointer<char> = child.getOwnName()

            if name == null:
                continue

            val expandedName: pointer<QualifiedName> = qualifiedName.clone()
            expandedName.push(name)
            expandedName.addExtraToken(new Token(
                Tokenizer.TK_IDENTIFIER,
                TokenPosition.autoGenPos(),
                name))
            val expandedDeclaration: pointer<ImportDeclaration> =
                ImportDeclaration.fromNamespace(
                    NamespaceImport.fromSingle(expandedName))

            if child.isProgram() || child.isSubProgram():
                expandedDeclaration.setProgramTarget(child.getProgram())
            else:
                expandedDeclaration.setImportTarget(child.getImportAPI())

            imports.push(expandedDeclaration)
        }

        imports.removeAt(i)
    }
}


fun namespaceImportBlind(
    programs: pointer<ArrayList>,
    diagnostics: pointer<Diagnostics>
) -> pointer<PackageTree>
{
    if programs == null || diagnostics == null || diagnostics.hasError():
        return null

    // step 1: construct package tree
    val packageTree: pointer<PackageTree> = new PackageTree()
    packageTree.registerPrograms(programs)

    // step 2: check package tree
    packageTree.checkPackageTree(diagnostics)

    if diagnostics.hasError():
        return null

    // step 3: check namespace imports
    for (var i: int = 0; i < programs.length; i++):
    {
        val program: pointer<NormalizedProgram> =
            programs.get(i) as pointer<NormalizedProgram>

        checkNamespaceImport(program, packageTree, diagnostics)
    }

    if diagnostics.hasError():
        return null

    // step 4: expand wildcard namespace imports
    for (var i: int = 0; i < programs.length; i++):
    {
        val program: pointer<NormalizedProgram> =
            programs.get(i) as pointer<NormalizedProgram>

        expandNamespaceImport(program, packageTree)
    }

    return packageTree
}
