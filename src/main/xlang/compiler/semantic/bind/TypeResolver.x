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

#file.outerClass("TypeResolver")
package xlang.compiler.semantic.bind

import xlang.Diagnostic
import xlang.Diagnostics
import xlang.SourceLocation
import xlang.compiler.parser.program.ImportDeclaration
import xlang.compiler.parser.program.Modifier
import xlang.compiler.parser.program.NamespaceImport
import xlang.compiler.parser.program.QualifiedName
import xlang.compiler.semantic.NormalizedProgram
import xlang.compiler.semantic.structure.PackageNode
import xlang.compiler.semantic.structure.PackageTree
import xlang.compiler.semantic.util.BoundTargetUtil
import xlang.compiler.type.BlobType
import xlang.compiler.type.FunctionType
import xlang.compiler.type.NormalType
import xlang.compiler.type.Type
import xlang.lexer.Token
import xlang.parser.ParserUtil
import xlang.util.ArrayList
import xlang.util.HashMap
import xlang.util.string.String
import xlang.util.string.StringBuilder


private fun cannotResolveType(type: pointer<NormalType>) -> pointer<Diagnostic>
{
    val message: pointer<StringBuilder> =
        new StringBuilder(Diagnostic.CANNOT_RESOLVE_TYPE_MSG)
    val tokens: pointer<ArrayList> = if type == null:
            new ArrayList(sizeof(Token))
        else:
            type.getOwnToken()

    for (var i: int = 0; i < tokens.length; i++):
    {
        val token: pointer<Token> = tokens.get(i) as pointer<Token>

        if token != null && token.text != null:
            message.append(token.text)
    }

    return Diagnostic.makeError(
        Diagnostic.CANNOT_RESOLVE_TYPE,
        SourceLocation.fromTokens(null, tokens),
        message.getText())
}


private fun typeIsNotVisible(type: pointer<NormalType>) -> pointer<Diagnostic>
{
    val message: pointer<StringBuilder> =
        new StringBuilder(Diagnostic.CLASS_IS_NOT_VISIBLE_MSG)
    val tokens: pointer<ArrayList> = if type == null:
            new ArrayList(sizeof(Token))
        else:
            type.getOwnToken()

    for (var i: int = 0; i < tokens.length; i++):
    {
        val token: pointer<Token> = tokens.get(i) as pointer<Token>

        if token != null && token.text != null:
            message.append(token.text)
    }

    return Diagnostic.makeError(
        Diagnostic.CLASS_IS_NOT_VISIBLE,
        SourceLocation.fromTokens(null, tokens),
        message.getText())
}


private fun isNodePublic(node: pointer<PackageNode>) -> bool
    = node != null && Modifier.isPublic(BoundTargetUtil.getModifiers(node))


private fun findNodeByPath(
    qname: pointer<ArrayList>,
    currentNode: pointer<PackageNode>,
    sameTypeTree: bool,
    diagnostics: pointer<Diagnostics>
) -> pointer<PackageNode>
{
    if currentNode == null:
        return null

    if !sameTypeTree && !isNodePublic(currentNode):
    {
        if diagnostics != null:
        {
            val message: pointer<StringBuilder> =
                new StringBuilder(Diagnostic.CLASS_IS_NOT_VISIBLE_MSG)
            val qualifiedName: pointer<ArrayList> =
                BoundTargetUtil.getPackTypeName(currentNode)

            if qualifiedName != null:
                message.append(ParserUtil.qnameToString(qualifiedName))

            diagnostics.push(Diagnostic.makeError(
                Diagnostic.CLASS_IS_NOT_VISIBLE,
                new ArrayList(sizeof(SourceLocation)),
                message.getText()))
        }

        return null
    }

    if qname == null || qname.length <= 0:
        return currentNode

    val name: pointer<pointer<char>> =
        qname.get(0) as pointer<pointer<char>>

    if name == null || name.deref == null:
        return null

    val nextNode: pointer<PackageNode> =
        if currentNode.isProgram() || currentNode.isSubProgram():
            currentNode.getSubProgram(name.deref)
        elif currentNode.isImportedProgram() ||
            currentNode.isSubImportedProgram():
            currentNode.getSubImport(name.deref)
        else:
            null

    if nextNode == null:
    {
        if diagnostics != null:
        {
            val message: pointer<StringBuilder> =
                new StringBuilder(Diagnostic.CANNOT_RESOLVE_TYPE_MSG)
            message.append(ParserUtil.qnameToString(qname))
            diagnostics.push(Diagnostic.makeError(
                Diagnostic.CANNOT_RESOLVE_TYPE,
                new ArrayList(sizeof(SourceLocation)),
                message.getText()))
        }

        return null
    }

    return findNodeByPath(
        qname.extract(1, qname.length),
        nextNode,
        sameTypeTree,
        diagnostics)
}


private fun fullpathFind(
    packageTree: pointer<PackageTree>,
    qname: pointer<ArrayList>,
    diagnostics: pointer<Diagnostics>
) -> pointer<PackageNode>
{
    if packageTree == null || qname == null || diagnostics == null:
        return null

    val result: pointer<PackageNode> = packageTree.getProgram(qname)

    if result == null:
    {
        val message: pointer<StringBuilder> =
            new StringBuilder(Diagnostic.CANNOT_RESOLVE_TYPE_MSG)
        message.append(ParserUtil.qnameToString(qname))
        diagnostics.push(Diagnostic.makeError(
            Diagnostic.CANNOT_RESOLVE_TYPE,
            new ArrayList(sizeof(SourceLocation)),
            message.getText()))
        return null
    }

    var current: pointer<PackageNode> = result

    while current != null && !current.isPackage():
    {
        if !isNodePublic(current):
        {
            val message: pointer<StringBuilder> =
                new StringBuilder(Diagnostic.CLASS_IS_NOT_VISIBLE_MSG)
            message.append(ParserUtil.qnameToString(qname))
            diagnostics.push(Diagnostic.makeError(
                Diagnostic.CLASS_IS_NOT_VISIBLE,
                new ArrayList(sizeof(SourceLocation)),
                message.getText()))
            return null
        }

        current = current.getParrent()
    }

    return result
}


private fun normalTypeBind(
    unsolvedType: pointer<NormalType>,
    currentProgram: pointer<NormalizedProgram>,
    packageTree: pointer<PackageTree>,
    diagnostics: pointer<Diagnostics>
) -> pointer<PackageNode>
{
    if unsolvedType == null || currentProgram == null ||
        packageTree == null || diagnostics == null:
        return null

    val typeQName: pointer<ArrayList> = unsolvedType.getRawQName()

    if typeQName == null || typeQName.length <= 0:
        return null

    val typeQNameLength: int = typeQName.length
    val firstTypeName: pointer<char> = (typeQName.get(0) as pointer<pointer<char>>).deref
    var sameTypeTree: bool = false
    var firstMatchedNode: pointer<PackageNode> = null

    // check current class
    if String.streq(firstTypeName, currentProgram.getTypeName()):
    {
        sameTypeTree = true
        firstMatchedNode = currentProgram.getNode()
    }

    // check current class children
    if firstMatchedNode == null:
    {
        val child: pointer<NormalizedProgram> = currentProgram.getChild(firstTypeName)

        if child != null:
        {
            sameTypeTree = true
            firstMatchedNode = child.getNode()
        }
    }

    // check namespace imports
    if firstMatchedNode == null:
    {
        val imports: pointer<ArrayList> = currentProgram.getImports()

        for (var i: int = 0; imports != null && i < imports.length; i++):
        {
            val declaration: pointer<ImportDeclaration> =
                imports.get(i) as pointer<ImportDeclaration>

            if declaration == null || !declaration.isNamespaceImport():
                continue

            val namespaceImport: pointer<NamespaceImport> =
                declaration.getHost() as pointer<NamespaceImport>
            val qualifiedName: pointer<QualifiedName> =
                if namespaceImport == null:
                    null
                else:
                    namespaceImport.getQualifiedName()

            if qualifiedName == null || qualifiedName.size() <= 0 ||
                !String.streq(
                    firstTypeName,
                    qualifiedName.getPart(qualifiedName.size() - 1)):
                continue

            firstMatchedNode = BoundTargetUtil.getNode(
                declaration.getBoundTarget(),
                declaration.getBoundTargetKind())

            if firstMatchedNode != null:
                break
        }
    }

    var matchedNode: pointer<PackageNode> = null

    // fullpath check if we cannot find
    if firstMatchedNode == null:
        matchedNode = fullpathFind(packageTree, typeQName, diagnostics)

    // continue check qname after firstMatchedNode
    else:
        matchedNode = findNodeByPath(
            typeQName.extract(1, typeQNameLength),
            firstMatchedNode,
            sameTypeTree,
            diagnostics)

    if matchedNode == null:
        return null

    val packagePath: pointer<ArrayList> = BoundTargetUtil.getPackagePath(matchedNode)
    val qualifiedTypeName: pointer<ArrayList> =
        BoundTargetUtil.getTypeWithGenericName(matchedNode)

    if packagePath == null || qualifiedTypeName == null:
        return null

    unsolvedType.update(packagePath, qualifiedTypeName, -1)

    return matchedNode
}


struct TypeResolveCache
{
    private var resolvedTypes: pointer<HashMap>

    private var currentProgram: pointer<NormalizedProgram>

    private var packageTree: pointer<PackageTree>

    private var diagnostics: pointer<Diagnostics>


    constructor(
        currentProgram: pointer<NormalizedProgram>, 
        packageTree: pointer<PackageTree>,
        diagnostics: pointer<Diagnostics>
    )
    {
        this.currentProgram = currentProgram
        this.packageTree = packageTree
        this.diagnostics = diagnostics
        this.resolvedTypes = new HashMap(String.stringListEq, String.stringListHash)
    }


    fun getTree() -> pointer<PackageTree> = this.packageTree
    

    private fun putResult(qname: pointer<ArrayList>, result: pointer<PackageNode>)
    {
        if qname != null && result != null:
            this.resolvedTypes.put(qname, result)
    }


    private fun contain(qname: pointer<ArrayList>) -> bool =
        qname != null && this.resolvedTypes.containsKey(qname)


    private fun get(qname: pointer<ArrayList>) -> pointer<PackageNode> =
        if qname == null:
            null
        else:
            this.resolvedTypes.get(qname) as pointer<PackageNode>


    fun normalTypeBindCached(unsolvedType: pointer<NormalType>) -> pointer<PackageNode>
    {
        if unsolvedType == null:
            return null

        val qname: pointer<ArrayList> = unsolvedType.getRawQName()

        if qname == null || qname.length <= 0:
            return null

        if this.contain(qname):
        {
            val cached: pointer<PackageNode> = this.get(qname)
            val packagePath: pointer<ArrayList> = BoundTargetUtil.getPackagePath(cached)
            val qualifiedName: pointer<ArrayList> =
                BoundTargetUtil.getTypeWithGenericName(cached)

            if packagePath == null || qualifiedName == null:
                return null

            unsolvedType.update(packagePath, qualifiedName, -1)
            return cached
        }

        val cacheKey: pointer<ArrayList> = qname.clone()
        val result: pointer<PackageNode> = normalTypeBind(
            unsolvedType,
            this.currentProgram,
            this.packageTree,
            this.diagnostics
        )

        this.putResult(cacheKey, result)
        return result
    }
}


private fun normalTypeBindIt(
    unsolvedType: pointer<NormalType>,
    cache: pointer<TypeResolveCache>
) -> pointer<NormalType>
{
    if unsolvedType == null || cache == null:
        return null

    var node: pointer<PackageNode> = null
    var success: bool = true

    // eg: MapEntry<int, double>
    
    // check List is resolved
    if !unsolvedType.isResolved():
    {
        node = cache.normalTypeBindCached(unsolvedType)
        success = node != null
    }

    if unsolvedType.genericCount() == 0:
        return if success: unsolvedType else: null

    // check generic type arguments are resolved (int and double)
    for (var i: int = 0; i < unsolvedType.genericCount(); i++):
    {
        val typeArgument: pointer<Type> = unsolvedType.getTypeArgumentRef(i)

        val resolvedArgument: pointer<Type> = typeBind(
            typeArgument,
            cache
        )

        if resolvedArgument == null:
            success = false
    }

    if !success: 
        return null

    // try to find MapEntry?I..D~ in same package
    val packagePath: pointer<ArrayList> = unsolvedType.getPackagePath()
    val classPath: pointer<ArrayList> = unsolvedType.getClassPath()

    if packagePath == null || classPath == null || classPath.length <= 0:
        return null

    // choose the last one
    val tempClassPath: pointer<ArrayList> =
        classPath.extract(classPath.length - 1, classPath.length)

    if tempClassPath == null:
        return null

    val concreteType: pointer<NormalType> = unsolvedType.clone()
    concreteType.update(null, tempClassPath, -1)

    val mangledName: pointer<StringBuilder> = concreteType.getMangling()

    if mangledName == null:
        return null

    val newClassPath: pointer<ArrayList> = classPath.sublist(0, classPath.length - 1)

    if newClassPath == null:
        return null

    val mangledText: pointer<char> = mangledName.getText()
    newClassPath.push(mangledText.ref)
    concreteType.update(packagePath, newClassPath, -1)
    concreteType.removeAllTypeArguments()

    // check is in tree?
    val tree: pointer<PackageTree> = cache.getTree()
    val newNode: pointer<PackageNode> = tree.getPrograms(
        concreteType.getPackagePath(),
        concreteType.getClassPath())
    val needExpand: bool = newNode == null

    // if the expand varsion is not find, generate a new file.
    if needExpand:
    {
        // TODO
    }

    return unsolvedType
}


private fun functionTypeBind(
    unsolvedType: pointer<FunctionType>,
    cache: pointer<TypeResolveCache>
) -> pointer<FunctionType>
{
    if unsolvedType == null || cache == null:
        return null

    var success: bool = true
    val parameterTypes: pointer<ArrayList> = unsolvedType.getParameterTypes()

    for (var i: int = 0; i < parameterTypes.length; i++):
    {
        val parameterType: pointer<Type> = parameterTypes.get(i) as pointer<Type>

        if typeBind(parameterType, cache) == null:
            success = false
    }

    val returnType: pointer<Type> = unsolvedType.getReturnType()

    if typeBind(returnType, cache) == null:
        success = false

    return if success: unsolvedType else: null
}


fun typeBind(
    unsolvedType: pointer<Type>,
    cache: pointer<TypeResolveCache>
) -> pointer<Type>
{
    if unsolvedType == null || cache == null:
        return null

    if unsolvedType.getKind() == Type.NORMAL_KIND:
    {
        val normalType: pointer<NormalType> = unsolvedType.getHost() as pointer<NormalType>

        if normalType == null || normalTypeBindIt(normalType, cache) == null:
            return null

        return unsolvedType
    }

    if unsolvedType.getKind() == Type.FUNCTION_KIND:
    {
        val functionType: pointer<FunctionType> = unsolvedType.getHost() as pointer<FunctionType>

        if functionType == null || functionTypeBind(functionType, cache) == null:
            return null

        return unsolvedType
    }

    if unsolvedType.getKind() == Type.BLOB_KIND:
    {
        val blobType: pointer<BlobType> = unsolvedType.getHost() as pointer<BlobType>

        if blobType == null:
            return null

        TypeBind.expressionTypeBind(blobType.getBlobSize(), cache)
        return unsolvedType
    }

    return null
}
