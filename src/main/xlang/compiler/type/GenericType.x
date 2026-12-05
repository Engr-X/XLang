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

package xlang.compiler.type


/**
 * Represents a generic type parameter associated with a type.
 *
 * A GenericType stores the name of a generic parameter and
 * a reference to its corresponding type.
 *
 * The generic name and type are stored directly without
 * being copied or cloned.
 */
struct GenericType
{
    private static val EXTENDS: int = 1

    private static val SUPER: int = 2

    // Stores the name of the generic type parameter.
    private var genericName: pointer<char>

    // Stores the type associated with the generic parameter.
    private var type: pointer<NormalType>

    /**
     * Stores the type constraint relationship of this generic parameter.
     *
     * The value identifies whether the associated type represents
     * an exact type, an upper bound, or a lower bound.
     */
    private var relation: int


    /**
     * Creates a generic type with the specified name and type.
     *
     * Both the generic name and type are stored by reference
     * without being copied or cloned.
     *
     * @param genericName       the name of the generic type parameter.
     */
    constructor(genericName: pointer<char>)
    {
        this.genericName = genericName
        this.type = null
        this.relation = 0
    }


    /**
     * Retrieves the name of the generic type parameter.
     *
     * @return                  the generic parameter name.
     *
     * @note                    The string is returned directly
     *                          without being copied.
     */
    fun getGenericName() -> pointer<char> = this.genericName


    /**
     * Retrieves the type associated with this generic parameter.
     *
     * @return                  the associated Type instance.
     *
     * @note                    The type is returned directly
     *                          without being copied or cloned.
     */
    fun getType() -> pointer<NormalType> = this.type


    /**
     * Sets the lower bound of this generic type.
     *
     * The associated type is updated to the specified NormalType,
     * and the constraint relationship is set to SUPER.
     *
     * @param type              the lower bound type of this generic parameter.
     *
     * @return                  this GenericType instance for method chaining.
     */
    fun setSuper(type: pointer<NormalType>) -> pointer<GenericType>
    {
        this.type = type
        this.relation = SUPER
        return this
    }


    /**
     * Sets the upper bound of this generic type.
     *
     * The associated type is updated to the specified NormalType,
     * and the constraint relationship is set to EXTENDS.
     *
     * @param type              the upper bound type of this generic parameter.
     *
     * @return                  this GenericType instance for method chaining.
     */
    fun setExtend(type: pointer<NormalType>) -> pointer<GenericType>
    {
        this.type = type
        this.relation = EXTENDS
        return this
    }
}
