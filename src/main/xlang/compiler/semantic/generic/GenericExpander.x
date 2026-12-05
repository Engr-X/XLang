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

#file.outerClass("GenericExpander")
package xlang.compiler.semantic.generic

import xlang.Diagnostics
import xlang.compiler.parser.program.Function
import xlang.compiler.parser.program.Struct
import xlang.compiler.parser.program.TemplateFunction
import xlang.compiler.parser.program.TemplateStruct
import xlang.compiler.type.Type


fun expandTFunction(
    templateFunction: pointer<TemplateFunction>,
    actualType: pointer<Type>
) -> pointer<Function>
{   
    // TODO Expand
    return null
}


fun expandTStruct(
    templateStruct: pointer<TemplateStruct>,
    actualType: pointer<Type>
) -> pointer<Struct>
{   
    // TODO Expand
    return null
}
