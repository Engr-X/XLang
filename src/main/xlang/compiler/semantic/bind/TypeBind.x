#file.outerClass("TypeBind")
package xlang.compiler.semantic.bind

import xlang.compiler.parser.program.ImportDeclaration
import xlang.compiler.parser.program.ImportedSymbol
import xlang.compiler.parser.program.SelectiveImports
import xlang.compiler.parser.expression.Assignment
import xlang.compiler.parser.expression.Atom
import xlang.compiler.parser.expression.ClassAccess
import xlang.compiler.parser.expression.ConstructorCall
import xlang.compiler.parser.expression.Expression
import xlang.compiler.parser.expression.ExpressionTuple
import xlang.compiler.parser.expression.FieldAccess
import xlang.compiler.parser.expression.IndexAccess
import xlang.compiler.parser.expression.ListLiteral
import xlang.compiler.parser.expression.MethodAccess
import xlang.compiler.parser.expression.TypeCast
import xlang.compiler.parser.expression.intrisic.SizeOf
import xlang.compiler.type.Type
import xlang.util.ArrayList


private fun sizeofTypeBind(sizeofFunction: pointer<SizeOf>, cache: pointer<TypeResolveCache>)
{
    if sizeofFunction == null || cache == null:
        return

    val targetType: pointer<Type> = sizeofFunction.getTargetType()

    if targetType != null:
        TypeResolver.typeBind(targetType, cache)
}


private fun assignmentTypeBind(assignment: pointer<Assignment>, cache: pointer<TypeResolveCache>)
{
    if assignment == null || cache == null:
        return

    expressionTypeBind(assignment.getTarget(), cache)
    expressionTypeBind(assignment.getValue(), cache)
}


private fun atomTypeBind(atom: pointer<Atom>, cache: pointer<TypeResolveCache>)
{
    pass
}


private fun classAccessTypeBind(access: pointer<ClassAccess>, cache: pointer<TypeResolveCache>)
{
    if access == null || cache == null:
        return

    expressionTypeBind(access.getHost(), cache)

    for (var i: int = 0; i < access.argumentsCount(); i++):
        expressionTypeBind(access.getArgument(i), cache)
}


private fun constructorCallTypeBind(
    constructorCall: pointer<ConstructorCall>,
    cache: pointer<TypeResolveCache>
)
{
    if constructorCall == null || cache == null:
        return

    for (var i: int = 0; i < constructorCall.argumentsCount(); i++):
        expressionTypeBind(constructorCall.getArgument(i), cache)
}


private fun expressionTypeBind(expr: pointer<Expression>, cache: pointer<TypeResolveCache>)
{
    if expr == null || cache == null || expr.getRoot() == null:
        return

    val kind: int = expr.getKind()
    val root: pointer<*> = expr.getRoot()

    if kind == Expression.ATOM_KIND:
        atomTypeBind(root as pointer<Atom>, cache)
    elif kind == Expression.FIELD_ACCESS_KIND:
        fieldAccessTypeBind(root as pointer<FieldAccess>, cache)
    elif kind == Expression.METHOD_ACCESS_KIND:
        methodAccessTypeBind(root as pointer<MethodAccess>, cache)
    elif kind == Expression.CLASS_ACCESS_KIND:
        classAccessTypeBind(root as pointer<ClassAccess>, cache)
    elif kind == Expression.INDEX_ACCESS_KIND:
        indexAccessTypeBind(root as pointer<IndexAccess>, cache)
    elif kind == Expression.TYPE_CAST_KIND:
        typeCastTypeBind(root as pointer<TypeCast>, cache)
    elif kind == Expression.ASSIGNMENT_KIND:
        assignmentTypeBind(root as pointer<Assignment>, cache)
    elif kind == Expression.CONSTRUCTOR_CALL_KIND:
        constructorCallTypeBind(root as pointer<ConstructorCall>, cache)
    else:
        pass
}


private fun expressionTupleTypeBind(
    exprTuple: pointer<ExpressionTuple>,
    cache: pointer<TypeResolveCache>
)
{
    if exprTuple == null || cache == null:
        return

    val expressions: pointer<ArrayList> = exprTuple.getList()

    if expressions == null:
        return

    for (var i: int = 0; i < expressions.length; i++):
    {
        val expression: pointer<Expression> = expressions.get(i) as pointer<Expression>

        if expression != null:
            expressionTypeBind(expression, cache)
    }
}


private fun fieldAccessTypeBind(
    fieldAccess: pointer<FieldAccess>,
    cache: pointer<TypeResolveCache>
)
{
    if fieldAccess == null || cache == null:
        return

    expressionTypeBind(fieldAccess.getHost(), cache)
}


private fun indexAccessTypeBind(
    indexAcess: pointer<IndexAccess>,
    cache: pointer<TypeResolveCache>
)
{
    if indexAcess == null || cache == null:
        return

    expressionTypeBind(indexAcess.getHost(), cache)

    for (var i: int = 0; i < indexAcess.indicesCount(); i++):
        expressionTypeBind(indexAcess.getIndex(i), cache)
}


private fun listLiteralTypeBind(
    listLiteral: pointer<ListLiteral>,
    cache: pointer<TypeResolveCache>
)
{
    if listLiteral == null || cache == null:
        return

    val expressions: pointer<ArrayList> = listLiteral.getList()

    if expressions == null:
        return

    for (var i: int = 0; i < expressions.length; i++):
    {
        val expression: pointer<Expression> = expressions.get(i) as pointer<Expression>

        if expression != null:
            expressionTypeBind(expression, cache)
    }
}


private fun methodAccessTypeBind(
    methodAccess: pointer<MethodAccess>,
    cache: pointer<TypeResolveCache>
)
{
    if methodAccess == null || cache == null:
        return

    expressionTypeBind(methodAccess.getHost(), cache)

    for (var i: int = 0; i < methodAccess.argumentsCount(); i++):
        expressionTypeBind(methodAccess.getArgument(i), cache)
}


private fun typeCastTypeBind(
    typeCast: pointer<TypeCast>,
    cache: pointer<TypeResolveCache>
)
{
    if typeCast == null || cache == null:
        return

    val targetType: pointer<Type> = typeCast.getTargetType()

    if targetType != null:
        TypeResolver.typeBind(targetType, cache)
}







private fun selectiveImportTypeBind(
    selectiveImport: pointer<SelectiveImports>,
    cache: pointer<TypeResolveCache>
)
{
    if selectiveImport == null || cache == null || selectiveImport.isAll():
        return

    val importedSymbols: pointer<ArrayList> = selectiveImport.getImportedFunctions()

    if importedSymbols == null:
        return

    for (var i: int = 0; i < importedSymbols.length; i++):
    {
        val importedSymbol: pointer<ImportedSymbol> =
            importedSymbols.get(i) as pointer<ImportedSymbol>

        if importedSymbol == null:
            continue

        val parameterTypes: pointer<ArrayList> = importedSymbol.getParameterTypes()

        if parameterTypes == null:
            continue

        for (var j: int = 0; j < parameterTypes.length; j++):
        {
            val parameterType: pointer<Type> = parameterTypes.get(j) as pointer<Type>

            if parameterType != null:
                TypeResolver.typeBind(parameterType, cache)
        }
    }
}


private fun importTypeBind(
    importDecl: pointer<ImportDeclaration>,
    cache: pointer<TypeResolveCache>
)
{
    if importDecl == null || cache == null || !importDecl.isSelectiveImport():
        return

    selectiveImportTypeBind(
        importDecl.getHost() as pointer<SelectiveImports>,
        cache)
}
