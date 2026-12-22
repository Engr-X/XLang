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

#file.outerClass("SemanticBind")
package xlang.compiler.semantic

import xlang.Diagnostics
import xlang.compiler.semantic.bind.NamespaceImportBind
import xlang.compiler.semantic.bind.TypeBind
import xlang.compiler.semantic.bind.SelectiveImportBind
import xlang.compiler.semantic.structure.PackageTree
import xlang.util.ArrayList


fun bind(nPrograms: pointer<ArrayList>, diagnostics: pointer<Diagnostics>)
{
    if nPrograms == null || diagnostics == null || diagnostics.hasError():
        return

    // step 1: bind namespace imports and construct the package tree
    val tree: pointer<PackageTree> =
        NamespaceImportBind.bind(nPrograms, diagnostics)

    if tree == null || diagnostics.hasError():
        return

    // step 2: bind program types
    TypeBind.bind(nPrograms, tree, diagnostics)

    if diagnostics.hasError():
        return

    // step 3: check and expand selective imports
    SelectiveImportBind.bind(nPrograms, tree, diagnostics)

    if diagnostics.hasError():
        return
}
