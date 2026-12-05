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
import xlang.compiler.parser.statement.ElseStatement
import xlang.compiler.parser.statement.ExprListStatement
import xlang.compiler.parser.statement.ExprStatement
import xlang.compiler.parser.statement.ForStatement
import xlang.compiler.parser.statement.ReturnStatement
import xlang.compiler.parser.statement.Statement
import xlang.compiler.parser.statement.VariableDefine
import xlang.compiler.parser.statement.VariableDefines
import xlang.compiler.parser.statement.WhileStatement
import xlang.compiler.parser.stmtexpr.Block
import xlang.compiler.parser.stmtexpr.IfElseExpression
import xlang.compiler.parser.stmtexpr.IfExpression
import xlang.compiler.type.Type
import xlang.util.ArrayList


// expression type binds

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
    elif kind == Expression.BLOCK_EXPR_KIND:
        blockTypeBind(root as pointer<Block>, cache)
    elif kind == Expression.IFELSE_BRANCH_KIND:
        ifElseExpressionTypeBind(root as pointer<IfElseExpression>, cache)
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

    expressionTypeBind(typeCast.getExpression(), cache)

    val targetType: pointer<Type> = typeCast.getTargetTypeRef()

    if targetType != null:
        TypeResolver.typeBind(targetType, cache)
}


// statement type binds


private fun elseStatementTypeBlind(
    elseStatement: pointer<ElseStatement>,
    cache: pointer<TypeResolveCache>
)
{
    if elseStatement == null || cache == null:
        return

    val statements: pointer<ArrayList> = elseStatement.getStatements()

    for (var i: int = 0; statements != null && i < statements.length; i++):
    {
        val statement: pointer<Statement> = statements.get(i) as pointer<Statement>

        if statement != null:
            statementTypeBind(statement, cache)
    }
}


private fun exprListStatementTypeBlind(
    exprListStatement: pointer<ExprListStatement>,
    cache: pointer<TypeResolveCache>
)
{
    if exprListStatement == null || cache == null:
        return

    val expressions: pointer<ArrayList> = exprListStatement.getExpressions()

    for (var i: int = 0; expressions != null && i < expressions.length; i++):
    {
        val expression: pointer<Expression> = expressions.get(i) as pointer<Expression>

        if expression != null:
            expressionTypeBind(expression, cache)
    }
}


private fun exprStatementTypeBlind(
    exprStatement: pointer<ExprStatement>,
    cache: pointer<TypeResolveCache>
)
{
    if exprStatement == null || cache == null:
        return

    expressionTypeBind(exprStatement.getExpression(), cache)
}


private fun forStatementTypeBlind(
    forStatement: pointer<ForStatement>,
    cache: pointer<TypeResolveCache>
)
{
    if forStatement == null || cache == null:
        return

    statementTypeBind(forStatement.getInitStatement(), cache)
    expressionTypeBind(forStatement.getCondition(), cache)
    statementTypeBind(forStatement.getStepStatement(), cache)

    val bodyStatements: pointer<ArrayList> = forStatement.getBodyStatements()

    for (var i: int = 0; bodyStatements != null && i < bodyStatements.length; i++):
    {
        val statement: pointer<Statement> = bodyStatements.get(i) as pointer<Statement>

        if statement != null:
            statementTypeBind(statement, cache)
    }

    val elseStatements: pointer<ArrayList> = forStatement.getElseStatements()

    for (var i: int = 0; elseStatements != null && i < elseStatements.length; i++):
    {
        val statement: pointer<Statement> = elseStatements.get(i) as pointer<Statement>

        if statement != null:
            statementTypeBind(statement, cache)
    }
}


private fun ReturnStatementTypeBlind(
    returnStatement: pointer<ReturnStatement>,
    cache: pointer<TypeResolveCache>
)
{
    if returnStatement == null || cache == null:
        return

    expressionTypeBind(returnStatement.getExpression(), cache)
}


private fun statementTypeBind(
    statement: pointer<Statement>,
    cache: pointer<TypeResolveCache>
)
{
    if statement == null || cache == null || statement.getRoot() == null:
        return

    val kind: int = statement.getKind()
    val root: pointer<*> = statement.getRoot()

    if kind == Statement.EXPRESSION_TYPE:
        exprStatementTypeBlind(root as pointer<ExprStatement>, cache)
    elif kind == Statement.EXPRESSION_LIST_TYPE:
        exprListStatementTypeBlind(root as pointer<ExprListStatement>, cache)
    elif kind == Statement.VARIABLE_DEFINE_TYPE:
        variableDefineTypeBind(root as pointer<VariableDefine>, cache)
    elif kind == Statement.VARIABLE_DEFINES_TYPE:
        variableDefinesTypeBind(root as pointer<VariableDefines>, cache)
    elif kind == Statement.WHILE_TYPE:
        whileStatementTypeBind(root as pointer<WhileStatement>, cache)
    elif kind == Statement.FOR_TYPE:
        forStatementTypeBlind(root as pointer<ForStatement>, cache)
    elif kind == Statement.RETURN_TYPE:
        ReturnStatementTypeBlind(root as pointer<ReturnStatement>, cache)
}


private fun variableDefineTypeBind(
    variableDefine: pointer<VariableDefine>,
    cache: pointer<TypeResolveCache>
)
{
    if variableDefine == null || cache == null:
        return

    TypeResolver.typeBind(variableDefine.getDeclaredType(), cache)
    expressionTypeBind(variableDefine.getInitialValue(), cache)
}


private fun variableDefinesTypeBind(
    variableDefines: pointer<VariableDefines>,
    cache: pointer<TypeResolveCache>
)
{
    if variableDefines == null || cache == null:
        return

    val statements: pointer<ArrayList> = variableDefines.expand()

    for (var i: int = 0; statements != null && i < statements.length; i++):
    {
        val statement: pointer<Statement> = statements.get(i) as pointer<Statement>

        if statement != null:
            statementTypeBind(statement, cache)
    }
}


private fun whileStatementTypeBind(
    whileStatement: pointer<WhileStatement>,
    cache: pointer<TypeResolveCache>
)
{
    if whileStatement == null || cache == null:
        return

    expressionTypeBind(whileStatement.getCondition(), cache)

    val bodyStatements: pointer<ArrayList> = whileStatement.getBodyStatements()

    for (var i: int = 0; bodyStatements != null && i < bodyStatements.length; i++):
    {
        val statement: pointer<Statement> = bodyStatements.get(i) as pointer<Statement>

        if statement != null:
            statementTypeBind(statement, cache)
    }

    val elseStatements: pointer<ArrayList> = whileStatement.getElseStatements()

    for (var i: int = 0; elseStatements != null && i < elseStatements.length; i++):
    {
        val statement: pointer<Statement> = elseStatements.get(i) as pointer<Statement>

        if statement != null:
            statementTypeBind(statement, cache)
    }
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


// expr statement bind
private fun blockTypeBind(block: pointer<Block>, cache: pointer<TypeResolveCache>)
{
    if block == null || cache == null:
        return

    val statements: pointer<ArrayList> = block.getStatements()

    for (var i: int = 0; statements != null && i < statements.length; i++):
    {
        val statement: pointer<Statement> = statements.get(i) as pointer<Statement>

        if statement != null:
            statementTypeBind(statement, cache)
    }
}


private fun ifElseExpressionTypeBind(
    ifElseExpression: pointer<IfElseExpression>,
    cache: pointer<TypeResolveCache>
)
{
    if ifElseExpression == null || cache == null:
        return

    expressionTypeBind(ifElseExpression.getCondition(), cache)

    val ifStatements: pointer<ArrayList> = ifElseExpression.getIfStatements()

    for (var i: int = 0; ifStatements != null && i < ifStatements.length; i++):
    {
        val statement: pointer<Statement> = ifStatements.get(i) as pointer<Statement>

        if statement != null:
            statementTypeBind(statement, cache)
    }

    val elseStatements: pointer<ArrayList> = ifElseExpression.getElseStatements()

    for (var i: int = 0; elseStatements != null && i < elseStatements.length; i++):
    {
        val statement: pointer<Statement> = elseStatements.get(i) as pointer<Statement>

        if statement != null:
            statementTypeBind(statement, cache)
    }
}


private fun ifExpressionTypeBind(
    ifExpression: pointer<IfExpression>,
    cache: pointer<TypeResolveCache>
)
{
    if ifExpression == null || cache == null:
        return

    expressionTypeBind(ifExpression.getCondition(), cache)

    val statements: pointer<ArrayList> = ifExpression.getStatements()

    for (var i: int = 0; statements != null && i < statements.length; i++):
    {
        val statement: pointer<Statement> = statements.get(i) as pointer<Statement>

        if statement != null:
            statementTypeBind(statement, cache)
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
