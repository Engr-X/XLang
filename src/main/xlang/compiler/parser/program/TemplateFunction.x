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

package xlang.compiler.parser.program

import xlang.util.ArrayList


/**
 * Represents a function associated with generic template parameters.
 *
 * A TemplateFunction combines a function definition with a collection
 * of template parameters used for generic type substitution.
 *
 * The function and template collection are stored by reference
 * without being copied or cloned.
 */
struct TemplateFunction
{
    // Stores the function definition associated with this template.
    private var function: pointer<Function>

    /**
     * Stores the generic template parameters associated with this function.
     *
     * The parameters are represented as an ordered collection.
     */
    private var templates: pointer<ArrayList>


    /**
     * Creates a template function with the specified function and parameters.
     *
     * Both the function and template collection are stored directly
     * without being copied or cloned.
     *
     * @param function          the function associated with this template.
     * @param templates         the collection of generic template parameters.
     */
    constructor(function: pointer<Function>, templates: pointer<ArrayList>)
    {
        this.function = function
        this.templates = templates
    }


    /**
     * Retrieves the function associated with this template.
     *
     * @return                  the underlying Function instance.
     *
     * @note                    The function is returned directly
     *                          without being copied or cloned.
     */
    fun getFunction() -> pointer<Function> = this.function


    /**
     * Retrieves the generic template parameters of this function.
     *
     * @return                  the collection of template parameters.
     *
     * @note                    The collection is returned directly
     *                          without being copied or cloned.
     */
    fun getTemplates() -> pointer<ArrayList> = this.templates
}
