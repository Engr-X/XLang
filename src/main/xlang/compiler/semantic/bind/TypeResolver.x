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
                BoundTargetUtil.getQualifiedTypeName(currentNode)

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

    val typeQName: pointer<ArrayList> = unsolvedType.getQName()

    if typeQName == null || typeQName.length <= 0:
        return null

    val typeQNameLength: int = typeQName.length
    val firstTypeName: pointer<char> = (typeQName.get(0) as pointer<pointer<char>>).deref
    var sameTypeTree: bool = false
    var firstMatchedNode: pointer<PackageNode> = null

    // check current class
    if String.streq(firstTypeName, currentProgram.getOwnName()):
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

    val qualifiedTypeName: pointer<ArrayList> = BoundTargetUtil.getQualifiedTypeName(matchedNode)

    if qualifiedTypeName == null:
        return null

    unsolvedType.updateQName(qualifiedTypeName)

    return matchedNode
}


struct TypeResolveCache
{
    private var resolvedTypes: pointer<HashMap>
    private var currentProgram: pointer<NormalizedProgram>
    private var packageTree: pointer<PackageTree>


    constructor(currentProgram: pointer<NormalizedProgram>, packageTree: pointer<PackageTree>)
    {
        this.currentProgram = currentProgram
        this.packageTree = packageTree
        this.resolvedTypes = new HashMap(String.stringListEq, String.stringListHash)
    }
    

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


    fun normalTypeBindCached(
        unsolvedType: pointer<NormalType>,
        diagnostics: pointer<Diagnostics>
    ) -> pointer<PackageNode>
    {
        if unsolvedType == null || diagnostics == null:
            return null

        val qname: pointer<ArrayList> = unsolvedType.getQName()

        if qname == null || qname.length <= 0:
            return null

        if this.contain(qname):
        {
            val cached: pointer<PackageNode> = this.get(qname)
            val qualifiedName: pointer<ArrayList> =
                BoundTargetUtil.getQualifiedTypeName(cached)

            if qualifiedName == null:
                return null

            unsolvedType.updateQName(qualifiedName)
            return cached
        }

        val cacheKey: pointer<ArrayList> = qname.clone()
        val result: pointer<PackageNode> = normalTypeBind(
            unsolvedType,
            this.currentProgram,
            this.packageTree,
            diagnostics)

        this.putResult(cacheKey, result)
        return result
    }
}



private fun normalTypeBindIt(
    unsolvedType: pointer<NormalType>,
    cache: pointer<TypeResolveCache>,
    diagnostics: pointer<Diagnostics>
) -> pointer<NormalType>
{
    if unsolvedType == null || cache == null:
        return null

    var success: bool = true

    if !unsolvedType.isResolved():
        success = cache.normalTypeBindCached(unsolvedType, diagnostics) != null

    for (var i: int = 0; i < unsolvedType.length; i++):
    {
        val typeArgument: pointer<Type> = unsolvedType.getTypeArgumentRef(i)

        val resolvedArgument: pointer<Type> = typeBind(
            typeArgument,
            cache,
            diagnostics)

        if resolvedArgument == null:
            success = false
    }

    return if success: unsolvedType else: null
}


private fun functionTypeBind(
    unsolvedType: pointer<FunctionType>,
    cache: pointer<TypeResolveCache>,
    diagnostics: pointer<Diagnostics>
) -> pointer<FunctionType>
{
    if unsolvedType == null || cache == null:
        return null

    var success: bool = true
    val parameterTypes: pointer<ArrayList> =
        unsolvedType.getParameterTypes()

    for (var i: int = 0; i < parameterTypes.length; i++):
    {
        val parameterType: pointer<Type> = parameterTypes.get(i) as pointer<Type>

        if typeBind(
            parameterType,
            cache,
            diagnostics) == null:
            success = false
    }

    val returnType: pointer<Type> = unsolvedType.getReturnType()

    if typeBind(
        returnType,
        cache,
        diagnostics) == null:
        success = false

    return if success: unsolvedType else: null
}


fun typeBind(
    unsolvedType: pointer<Type>,
    cache: pointer<TypeResolveCache>,
    diagnostics: pointer<Diagnostics>
) -> pointer<Type>
{
    if unsolvedType == null || cache == null:
        return null

    if unsolvedType.getKind() == Type.NORMAL_KIND:
    {
        val normalType: pointer<NormalType> = unsolvedType.getHost() as pointer<NormalType>

        if normalType == null || normalTypeBindIt(
            normalType,
            cache,
            diagnostics) == null:
            return null

        return unsolvedType
    }

    if unsolvedType.getKind() == Type.FUNCTION_KIND:
    {
        val functionType: pointer<FunctionType> = unsolvedType.getHost() as pointer<FunctionType>

        if functionType == null || functionTypeBind(
            functionType,
            cache,
            diagnostics) == null:
            return null

        return unsolvedType
    }

    return if unsolvedType.getKind() == Type.BLOB_KIND:
            unsolvedType
        else:
            null
}
