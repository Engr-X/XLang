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

#file.outerClass("SemanticCheck")
package xlang.compiler.semantic.check

import xlang.Diagnostics
import xlang.compiler.semantic.check.member.MemberCheck
import xlang.util.ArrayList


fun check(programs: pointer<ArrayList>, diagnostics: pointer<Diagnostics>)
{
    if programs == null || diagnostics == null || diagnostics.hasError():
        return

    // step 1 check duplicated function attr and constructor
    MemberCheck.check(programs, diagnostics)

    if diagnostics.hasError():
        return
}
