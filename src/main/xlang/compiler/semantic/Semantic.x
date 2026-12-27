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

#file.outerClass("Semantic")
package xlang.compiler.semantic

import xlang.Diagnostics
import xlang.compiler.CompileConfig
import xlang.compiler.semantic.bind.SemanticBind
import xlang.compiler.semantic.check.SemanticCheck
import xlang.compiler.semantic.util.ProgramSpliter
import xlang.util.ArrayList


fun analyze(
    astFiles: pointer<ArrayList>,
    diagnostics: pointer<Diagnostics>,
    compileConfig: pointer<CompileConfig>
)
{
    if astFiles == null || diagnostics == null || diagnostics.hasError():
        return

    val nPrograms: pointer<ArrayList> = ProgramSpliter.splitPrograms(astFiles, diagnostics)

    if diagnostics.hasError():
        return

    SemanticBind.bind(nPrograms, diagnostics, compileConfig)

    if diagnostics.hasError():
        return

    SemanticCheck.check(nPrograms, diagnostics)

    if diagnostics.hasError():
        return
}
