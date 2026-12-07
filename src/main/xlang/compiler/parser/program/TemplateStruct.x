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
 * Represents a structure associated with generic template parameters.
 *
 * A TemplateStruct combines a structure definition with a collection
 * of template types used for generic type substitution.
 *
 * The structure and template type collection are stored by reference
 * without being copied or cloned.
 */
struct TemplateStruct
{
    // Stores the structure definition associated with this template.
    private var structure: pointer<Struct>


    /**
     * Stores the generic template types associated with this structure.
     *
     * The template types are represented as an ordered collection.
     */
    private var templateTypes: pointer<ArrayList>


    /**
     * Creates a template structure with the specified structure and types.
     *
     * Both the structure and template type collection are stored directly
     * without being copied or cloned.
     *
     * @param structure         the structure associated with this template.
     * @param templateTypes     the collection of generic template types.
     */
    constructor(structure: pointer<Struct>, templateTypes: pointer<ArrayList>)
    {
        this.structure = structure
        this.templateTypes = templateTypes
    }


    /**
     * Retrieves the structure associated with this template.
     *
     * @return                  the underlying Struct instance.
     *
     * @note                    The structure is returned directly
     *                          without being copied or cloned.
     */
    fun getStruct() -> pointer<Struct> = this.structure


    /**
     * Retrieves the generic template types of this structure.
     *
     * @return                  the collection of generic template types.
     *
     * @note                    The collection is returned directly
     *                          without being copied or cloned.
     */
    fun getTemplateTypes() -> pointer<ArrayList> = this.templateTypes
}
