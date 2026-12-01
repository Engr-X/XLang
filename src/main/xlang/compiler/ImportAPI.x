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
 */

package xlang.compiler

import xlang.compiler.parser.program.MemberRegistry
import xlang.compiler.semantic.structure.PackageNode
import xlang.compiler.type.NormalType
import xlang.parser.ParserUtil
import xlang.util.ArrayList
import xlang.util.string.String


struct ImportAPI
{
    static val STRUCT_TYPE: int = 1

    static val CLASS_TYPE: int = 2

    static val INTERFACE_TYPE: int = 3

    static val ANNOTATION_TYPE: int = 4


    private var packagePath: pointer<ArrayList>

    private var classPath: pointer<ArrayList>

    private var bodyType: int

    private var bodyName: pointer<char>

    private var packageNode: pointer<PackageNode>

    private var functionRegistry: pointer<MemberRegistry>

    private var variableRegistry: pointer<MemberRegistry>

    private var constructorRegistry: pointer<MemberRegistry>

    private var inner: pointer<ArrayList>

    private var nameCache: pointer<ArrayList>


    constructor(packagePath: pointer<ArrayList>, bodyType: int, typePathName: pointer<char>)
    {
        this.packagePath = if packagePath == null:
                new ArrayList(sizeof(pointer<char>))
            else:
                packagePath

        this.bodyType = bodyType
        this.packageNode = null

        this.classPath = String.split(typePathName, NormalType.NAME_SPLITER)

        if this.classPath.length <= 0:
            this.bodyName = null
        else:
        {
            val name: pointer<pointer<char>> =
                this.classPath.get(this.classPath.length - 1) as pointer<pointer<char>>

            if name == null:
                this.bodyName = null
            else:
                this.bodyName = name.deref
        }

        this.functionRegistry = new MemberRegistry(null)
        this.variableRegistry = new MemberRegistry(null)
        this.constructorRegistry = new MemberRegistry(null)
        this.inner = new ArrayList(sizeof(ImportAPI))


        this.nameCache = new ArrayList(sizeof(pointer<ArrayList>), 8, 1.0)
        val emptyName: pointer<ArrayList> = null

        for (var i: int = 0; i < 8; i++):
            this.nameCache.push(emptyName.ref)
    }


    fun getBodyType() -> int = this.bodyType


    fun getPackage() -> pointer<ArrayList> = this.packagePath


    /**
     * Builds the qualified name of this program.
     *
     * The name is constructed from the program's package path and
     * class hierarchy using NormalType.buildName.
     *
     * The supplied flags control whether package components,
     * enclosing class names, and generic type information
     * are included in the resulting name.
     *
     * @param containPackage      whether to include the package path.
     * @param containOuterClass   whether to include enclosing class names.
     * @param containGeneric      whether to include generic type information.
     *
     * @return                    an ArrayList containing the constructed
     *                            name components.
     *
     * @note                      The class path is collected and cached
     *                            before being passed to NormalType.buildName.
     */
    fun buildName(
        containPackage: bool,
        containOuterClass: bool,
        containGeneric: bool
    ) -> pointer<ArrayList>
    {
        val cacheIndex: int =
            (if containPackage: 4 else: 0) +
            (if containOuterClass: 2 else: 0) +
            (if containGeneric: 1 else: 0)

        val cachedName: pointer<pointer<ArrayList>> =
            this.nameCache.get(cacheIndex) as pointer<pointer<ArrayList>>

        if cachedName != null && cachedName.deref != null:
            return cachedName.deref

        val result: pointer<ArrayList> = NormalType.buildName(
            this.packagePath,
            this.classPath,
            containPackage,
            containOuterClass,
            containGeneric)

        this.nameCache.set(cacheIndex, result.ref)
        return result
    }


    /**
     * Retrieves the name of this program without package or enclosing
     * class information.
     *
     * Generic type information is included in the resulting name.
     *
     * @return                  the null-terminated name string of this
     *                          program, including generic type information,
     *                          or null if name construction fails.
     *
     * @note                    The name is retrieved through getName
     *                          and may be returned from its internal cache.
     */
    fun getTypeName() -> pointer<char>
    {
        val names: pointer<ArrayList> = this.buildName(false, false, true)

        if names == null || names.length <= 0:
            return null

        val name: pointer<pointer<char>> =
            names.get(names.length - 1) as pointer<pointer<char>>

        return if name == null: null else: name.deref
    }


    /**
     * Retrieves the type name components of this program.
     *
     * The name is constructed without package or enclosing class
     * information, while preserving generic type information.
     *
     * @return                  an ArrayList containing the type name
     *                          components, including generic information,
     *                          or null if name construction fails.
     *
     * @note                    Name construction is delegated to buildName.
     */
    fun getQualifiedTypeName() -> pointer<ArrayList> = this.buildName(false, false, true)


    /**
     * Retrieves the package-qualified type name of this program.
     *
     * The name is constructed from the package path and complete
     * class hierarchy, including enclosing class names.
     *
     * Generic type information is excluded from the resulting name.
     *
     * @return                  an ArrayList containing the package-qualified
     *                          type name components without generic information,
     *                          or null if name construction fails.
     *
     * @note                    Name construction is delegated to buildName.
     */
    fun getPackTypeName() -> pointer<ArrayList> = this.buildName(true, true, false)


    fun setNode(node: pointer<PackageNode>) -> pointer<ImportAPI>
    {
        this.packageNode = node
        return this
    }


    fun getNode() -> pointer<PackageNode> = this.packageNode


    fun getFunctionRegistry() -> pointer<MemberRegistry> = this.functionRegistry


    fun getVariableRegistry() -> pointer<MemberRegistry> = this.variableRegistry


    fun getConstructorRegistry() -> pointer<MemberRegistry> = this.constructorRegistry


    fun innerSize() -> int = this.inner.length


    fun inner(index: int) -> pointer<ImportAPI> =
        this.inner.get(index) as pointer<ImportAPI>


    fun pushInner(importAPI: pointer<ImportAPI>) -> pointer<ImportAPI>
    {
        if importAPI != null:
            this.inner.push(importAPI)

        return this
    }
}


struct Imports
{
    private var imports: pointer<ArrayList>


    constructor()
    {
        this.imports = new ArrayList(sizeof(ImportAPI))
    }


    fun size() -> int = this.imports.length


    fun get(index: int) -> pointer<ImportAPI> =
        this.imports.get(index) as pointer<ImportAPI>


    fun push(importAPI: pointer<ImportAPI>) -> pointer<Imports>
    {
        if importAPI == null:
            return this

        this.imports.push(importAPI)
        return this
    }
}
