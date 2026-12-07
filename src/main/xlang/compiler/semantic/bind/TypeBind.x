#file.outerClass("TypeBind")
package xlang.compiler.semantic.bind

import xlang.Diagnostics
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
import xlang.compiler.parser.program.Annotation
import xlang.compiler.parser.program.Field
import xlang.compiler.parser.program.Function
import xlang.compiler.parser.program.FunctionParam
import xlang.compiler.parser.program.FunctionParams
import xlang.compiler.parser.program.Member
import xlang.compiler.parser.program.Modifier
import xlang.compiler.parser.program.NamespaceImport
import xlang.compiler.parser.program.PackageDeclaration
import xlang.compiler.parser.program.PreprocessSetting
import xlang.compiler.parser.program.Program
import xlang.compiler.parser.program.Struct
import xlang.compiler.parser.program.StructConstructor
import xlang.compiler.parser.program.TemplateFunction
import xlang.compiler.parser.program.TemplateStruct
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
import xlang.compiler.semantic.NormalizedProgram
import xlang.compiler.semantic.structure.PackageTree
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


fun expressionTypeBind(expr: pointer<Expression>, cache: pointer<TypeResolveCache>)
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


// program type binds
private fun annotationTypeBind(annotation: pointer<Annotation>, cache: pointer<TypeResolveCache>)
{
    pass
}


private fun fieldTypeBind(field: pointer<Field>, cache: pointer<TypeResolveCache>)
{
    if field == null || cache == null:
        return

    val annotations: pointer<ArrayList> = field.getAnnotations()

    for (var i: int = 0; annotations != null && i < annotations.length; i++):
        annotationTypeBind(annotations.get(i) as pointer<Annotation>, cache)

    TypeResolver.typeBind(field.getFieldTypeRef(), cache)
    expressionTypeBind(field.getInitialValue(), cache)
}


private fun functionTypeBind(function: pointer<Function>, cache: pointer<TypeResolveCache>)
{
    if function == null || cache == null:
        return

    val annotations: pointer<ArrayList> = function.getAnnotations()

    for (var i: int = 0; annotations != null && i < annotations.length; i++):
        annotationTypeBind(annotations.get(i) as pointer<Annotation>, cache)

    val params: pointer<FunctionParams> = function.getParams()

    for (var i: int = 0; params != null && i < params.length(); i++):
    {
        val param: pointer<FunctionParam> = params.get(i)

        if param != null:
            TypeResolver.typeBind(param.getParamTypeRef(), cache)
    }

    TypeResolver.typeBind(function.getReturnType(), cache)
    expressionTypeBind(function.getBodyExpr(), cache)
}


private fun importTypeBind(
    importDecl: pointer<ImportDeclaration>,
    cache: pointer<TypeResolveCache>
)
{
    if importDecl == null || cache == null:
        return

    if importDecl.isNamespaceImport():
        namespaceImportTypeBind(importDecl.getHost() as pointer<NamespaceImport>, cache)
    elif importDecl.isSelectiveImport():
        selectiveImportTypeBind(importDecl.getHost() as pointer<SelectiveImports>, cache)
    else:
        pass
}


private fun memberTypeBind(member: pointer<Member>, cache: pointer<TypeResolveCache>)
{
    if member == null || cache == null || member.getHost() == null:
        return

    val host: pointer<*> = member.getHost()

    if member.isField():
        fieldTypeBind(host as pointer<Field>, cache)
    elif member.isFunction():
        functionTypeBind(host as pointer<Function>, cache)
    elif member.isStructConstructor():
    {
        val structConstructor: pointer<StructConstructor> = host as pointer<StructConstructor>
        val annotations: pointer<ArrayList> = structConstructor.getAnnotations()

        for (var i: int = 0; annotations != null && i < annotations.length; i++):
            annotationTypeBind(annotations.get(i) as pointer<Annotation>, cache)

        val params: pointer<FunctionParams> = structConstructor.getParams()

        for (var i: int = 0; params != null && i < params.length(); i++):
        {
            val param: pointer<FunctionParam> = params.get(i)

            if param != null:
                TypeResolver.typeBind(param.getParamTypeRef(), cache)
        }

        expressionTypeBind(structConstructor.getBodyExpr(), cache)
    }
    elif member.isStruct():
        structTypeBind(host as pointer<Struct>, cache)
    else:
        pass
}


private fun modifierTypeBind(modifier: pointer<Modifier>, cache: pointer<TypeResolveCache>)
{
    pass
}


private fun namespaceImportTypeBind(
    namespaceImport: pointer<NamespaceImport>,
    cache: pointer<TypeResolveCache>
)
{
    pass
}


private fun packageDeclarationTypeBind(
    packageDeclaration: pointer<PackageDeclaration>,
    cache: pointer<TypeResolveCache>
)
{
    pass
}


private fun preprocessSettingTypeBind(
    preprocessSetting: pointer<PreprocessSetting>,
    cache: pointer<TypeResolveCache>
)
{
    pass
}


private fun programTypeBind(program: pointer<Program>, cache: pointer<TypeResolveCache>)
{
    if program == null || cache == null:
        return

    val settings: pointer<ArrayList> = program.getPreprocessSettings()

    for (var i: int = 0; settings != null && i < settings.length; i++):
        preprocessSettingTypeBind(settings.get(i) as pointer<PreprocessSetting>, cache)

    packageDeclarationTypeBind(program.getPackageDeclaration(), cache)

    val imports: pointer<ArrayList> = program.getImportDeclarations()

    for (var i: int = 0; imports != null && i < imports.length; i++):
        importTypeBind(imports.get(i) as pointer<ImportDeclaration>, cache)

    val members: pointer<ArrayList> = program.getMembers()

    for (var i: int = 0; members != null && i < members.length; i++):
        memberTypeBind(members.get(i) as pointer<Member>, cache)
}


private fun structTypeBind(structDecl: pointer<Struct>, cache: pointer<TypeResolveCache>)
{
    if structDecl == null || cache == null:
        return

    val annotations: pointer<ArrayList> = structDecl.getAnnotations()

    for (var i: int = 0; annotations != null && i < annotations.length; i++):
        annotationTypeBind(annotations.get(i) as pointer<Annotation>, cache)

    for (var i: int = 0; i < structDecl.getTemplateCount(); i++):
        TypeResolver.typeBind(structDecl.getGenericType(i), cache)

    val members: pointer<ArrayList> = structDecl.getMembers()

    for (var i: int = 0; members != null && i < members.length; i++):
        memberTypeBind(members.get(i) as pointer<Member>, cache)
}


private fun templateFunctionTypeBind(
    templateFunction: pointer<TemplateFunction>,
    cache: pointer<TypeResolveCache>
)
{
    pass
}


private fun templateStructTypeBind(
    templateStruct: pointer<TemplateStruct>,
    cache: pointer<TypeResolveCache>
)
{
    pass
}


// entry
private fun typeBind(
    nProgram: pointer<NormalizedProgram>,
    cache: pointer<TypeResolveCache>
)
{
    if nProgram == null || cache == null:
        return

    val settings: pointer<ArrayList> = nProgram.getPreprocessSettings()

    for (var i: int = 0; settings != null && i < settings.length; i++):
        preprocessSettingTypeBind(settings.get(i) as pointer<PreprocessSetting>, cache)

    val imports: pointer<ArrayList> = nProgram.getImports()

    for (var i: int = 0; imports != null && i < imports.length; i++):
        importTypeBind(imports.get(i) as pointer<ImportDeclaration>, cache)

    val host: pointer<*> = nProgram.getHost()

    // Extend here: more type
    if host != null && nProgram.getBodyType() == NormalizedProgram.STRUCT_TYPE:
        structTypeBind(host as pointer<Struct>, cache)
}


fun typeBind(
    nProgram: pointer<NormalizedProgram>,
    tree: pointer<PackageTree>,
    diagnostics: pointer<Diagnostics>
)
{
    if nProgram == null || tree == null || diagnostics == null:
        return

    val cache: pointer<TypeResolveCache> = new TypeResolveCache(nProgram, tree, diagnostics)
    typeBind(nProgram, cache)
}


fun typeBinds(
    nPrograms: pointer<ArrayList>,
    tree: pointer<PackageTree>,
    diagnostics: pointer<Diagnostics>
)
{
    if nPrograms == null || tree == null || diagnostics == null:
        return

    for (var i: int = 0; i < nPrograms.length; i++):
    {
        val nProgram: pointer<NormalizedProgram> = nPrograms.get(i) as pointer<NormalizedProgram>
        typeBind(nProgram, tree, diagnostics)
    }
}
