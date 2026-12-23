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

#file.outerClass("ModifierCheck")
package xlang.compiler.semantic.check.member

import xlang.Diagnostic
import xlang.Diagnostics
import xlang.SourceLocation
import xlang.compiler.parser.program.Member
import xlang.compiler.parser.program.Modifier
import xlang.util.ArrayList
import xlang.util.string.StringBuilder


fun illegalCombinationModifiers(
    filePath: pointer<char>,
    modifiers: pointer<ArrayList>
) -> pointer<Diagnostics>
{
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    if modifiers == null || modifiers.length < 2:
        return diagnostics

    val locations: pointer<ArrayList> = new ArrayList(sizeof(SourceLocation))
    val message: pointer<StringBuilder> = new StringBuilder(Diagnostic.ILLEGAL_COMBINATION_OF_MODIFIERS_MSG)

    for (var i: int = 0; i < modifiers.length; i++):
    {
        val modifier: pointer<Modifier> = modifiers.get(i) as pointer<Modifier>
        if modifier == null:
            return diagnostics

        if i == modifiers.length - 1:
            message.append(" and ")
        elif i > 0:
            message.append(", ")

        message.append(modifier.getKeyword())
        locations.pushAll(SourceLocation.fromTokens(filePath, modifier.getAllTokens()))
    }

    return diagnostics.push(Diagnostic.makeError(
        Diagnostic.ILLEGAL_COMBINATION_OF_MODIFIERS, locations, message.getText()))
}


fun checkAccessLevel(member: pointer<Member>)
{

}
