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
 *
 *
 *
 */

#file.outerClass("OpInfer")
package xlang.compiler.semantic.resolve

import xlang.Diagnostic
import xlang.Diagnostics
import xlang.Operation
import xlang.SourceLocation
import xlang.compiler.parser.expression.Expression
import xlang.compiler.type.Type
import xlang.util.string.StringBuilder


struct ImplicitCastResult
{
    private var diagnostic: pointer<Diagnostic>

    private val inputExpression: pointer<Expression>

    private val destExpression: pointer<Expression>


    constructor(inputExpr: pointer<Expression>, destExpr: pointer<Expression>)
    {
        this.diagnostic = null
        this.inputExpression = inputExpr
        this.destExpression = destExpr
    }


    fun setDiagnostic(diagnostic: pointer<Diagnostic>) -> pointer<ImplicitCastResult>
    {
        this.diagnostic = diagnostic
        return this
    }


    fun isChanged() -> bool = this.inputExpression != this.destExpression


    fun addToDiagnostics(diagnostics: pointer<Diagnostics>)
    {
        if diagnostics != null && this.diagnostic != null:
            diagnostics.push(this.diagnostic)
    }
}


fun tryImplicitCast(expression: pointer<Expression>, destType: pointer<Type>) -> pointer<ImplicitCastResult>
{
    val oldType: pointer<Type> = expression.getType()

    if oldType.equals(destType):
        return new ImplicitCastResult(expression, expression)

    if !oldType.isPrimary():
    {
        val message: pointer<StringBuilder> = new StringBuilder(Diagnostic.CANNOT_CAST_MSG)
        message.append(oldType.toString())
        message.append(" to ")
        message.append(destType.toString())

        val diagnostic: pointer<Diagnostic> = Diagnostic.makeError(
            Diagnostic.CANNOT_CAST,
            SourceLocation.fromTokens(null, expression.getAllTokens()),
            message.getText())
        return new ImplicitCastResult(expression, expression).setDiagnostic(diagnostic)
    }

    //
    return null
}


// TODO: Use explicit built-in rules for unary and binary operators until the
// standard library declares their overloads. Handle pointer<T> separately
// because isPrimary() compares the full type name, including type arguments.
//
// Once available, resolve operator functions through ImportAPI using the
// original operand types. Prefer exact matches such as Int.plus(int, float)
// before considering implicit conversions. Reject missing or ambiguous matches.
// Semantic analysis records the selected function, conversions and result type
// for all build modes. When lowering to TAC, keep the call in debug builds.
// With -O, expand recognized intrinsics when the target supports them and
// keep the call otherwise.
fun unaryOpInfer(
    op: pointer<Operation>,
    type: pointer<Type>
) -> pointer<Type>
{
    return null
}


fun binaryOpInfer(
    type1: pointer<Type>,
    op: pointer<Operation>,
    type2: pointer<Type>
) -> pointer<Type>
{
    return null
}
