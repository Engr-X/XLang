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

import xlang.Diagnostic
import xlang.Diagnostics
import xlang.SourceLocation
import xlang.compiler.parser.program.Field
import xlang.compiler.parser.program.Function
import xlang.compiler.parser.program.FunctionParam
import xlang.compiler.parser.program.FunctionParams
import xlang.compiler.parser.program.Member
import xlang.compiler.parser.program.Modifier
import xlang.compiler.parser.program.MemberRegistry
import xlang.compiler.semantic.structure.PackageNode
import xlang.compiler.type.NormalType
import xlang.compiler.type.Type
import xlang.parser.ParserUtil
import xlang.util.ArrayList
import xlang.util.string.String
import xlang.util.string.StringBuilder


// do not need demangle de types ... List?I~ -> List<int>
struct ImportAPI
{
    static val STRUCT_TYPE: int = 1

    static val CLASS_TYPE: int = 2

    static val INTERFACE_TYPE: int = 3

    static val ANNOTATION_TYPE: int = 4


    private var packagePath: pointer<ArrayList>

    private var classPath: pointer<ArrayList>

    private var bodyType: int

    private var packageNode: pointer<PackageNode>

    private var functionRegistry: pointer<MemberRegistry>

    private var variableRegistry: pointer<MemberRegistry>

    private var constructorRegistry: pointer<MemberRegistry>

    private var children: pointer<ArrayList>

    private var nameCache: pointer<ArrayList>


    constructor(
        packagePath: pointer<ArrayList>,
        bodyType: int,
        classPath: pointer<ArrayList>,
        functionMembers: pointer<ArrayList>,
        variableMembers: pointer<ArrayList>,
        constructorMembers: pointer<ArrayList>
    )
    {
        this.packagePath = if packagePath == null:
                new ArrayList(sizeof(pointer<char>))
            else:
                packagePath

        this.bodyType = bodyType
        this.packageNode = null

        this.classPath = if classPath == null:
                new ArrayList(sizeof(pointer<char>))
            else:
                classPath

        this.functionRegistry = new MemberRegistry(functionMembers)
        this.variableRegistry = new MemberRegistry(variableMembers)
        this.constructorRegistry = new MemberRegistry(constructorMembers)
        this.children = new ArrayList(sizeof(ImportAPI))

        this.nameCache = new ArrayList(sizeof(pointer<ArrayList>), 8, 1.0)
        val emptyName: pointer<ArrayList> = null

        for (var i: int = 0; i < 8; i++):
            this.nameCache.push(emptyName.ref)
    }


    fun setNode(node: pointer<PackageNode>) -> pointer<ImportAPI>
    {
        this.packageNode = node
        return this
    }


    fun getNode() -> pointer<PackageNode> = this.packageNode


    fun getBodyType() -> int = this.bodyType


    fun getBodyName() -> pointer<char>
    {
        if this.classPath == null || this.classPath.length <= 0:
            return null

        val name: pointer<pointer<char>> =
            this.classPath.get(this.classPath.length - 1) as pointer<pointer<char>>

        return if name == null: null else: name.deref
    }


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
     * @note                      The supplied class path includes the current
     *                            class name as its final component.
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


    fun getFunctionRegistry() -> pointer<MemberRegistry> = this.functionRegistry


    fun getVariableRegistry() -> pointer<MemberRegistry> = this.variableRegistry


    fun getConstructorRegistry() -> pointer<MemberRegistry> = this.constructorRegistry


    fun childrenCount() -> int = this.children.length


    fun getChild(index: int) -> pointer<ImportAPI> =
        this.children.get(index) as pointer<ImportAPI>


    fun addChild(importAPI: pointer<ImportAPI>) -> pointer<ImportAPI>
    {
        if importAPI != null:
            this.children.push(importAPI)

        return this
    }


    /**
     * Finds a field matching the specified name and type.
     *
     * Searches the variable registry for the first field whose name
     * and declared type match the supplied arguments.
     *
     * Field types are compared using Type.equals. If a matching field
     * is found, its visibility and static modifiers are validated.
     *
     * Fields that are not public are rejected with a FIELD_IS_NOT_VISIBLE
     * diagnostic. Non-static fields are rejected with a FIELD_IS_NOT_STATIC
     * diagnostic.
     *
     * If validation fails, null is returned. When diagnostics is
     * available, the corresponding error is recorded with source
     * locations obtained from the field's extra tokens.
     *
     * @param sourcePath        path of the file containing the matched function
     *                          declaration, or null if its path is unavailable.
     * @param fieldName         the name of the field to locate.
     * @param type              the expected type of the field.
     * @param diagnostics       the diagnostic collection receiving
     *                          visibility or static modifier errors,
     *                          or null to suppress error reporting.
     *
     * @return                  the first matching Field instance if all
     *                          validation checks succeed, or null otherwise.
     *
     * @note                    Field lookup requires an exact type match
     *                          according to Type.equals.
     *
     * @note                    Visibility is checked before the static
     *                          modifier requirement.
     *
     * @note                    Missing fields and invalid input arguments
     *                          return null without generating diagnostics.
     *
     * @note                    The returned field is referenced directly
     *                          without being copied or cloned.
     */
    fun findField(
        sourcePath: pointer<char>,
        fieldName: pointer<char>,
        type: pointer<Type>,
        diagnostics: pointer<Diagnostics>
    ) -> pointer<Field>
    {
        if fieldName == null || type == null || this.variableRegistry == null:
            return null

        val fields: pointer<ArrayList> = this.variableRegistry.getMembers()

        for (var i: int = 0; i < fields.length; i++):
        {
            val member: pointer<Member> = fields.get(i) as pointer<Member>

            if member == null || !member.isField():
                continue

            val field: pointer<Field> = member.getHost() as pointer<Field>

            if field == null || !String.streq(field.getFieldName(), fieldName):
                continue

            val fieldType: pointer<Type> = field.getFieldTypeRef()

            if fieldType == null || !fieldType.equals(type):
                continue

            var code: int = 0
            var prefix: pointer<char> = null

            if !Modifier.isPublic(field.getModifiers()):
            {
                code = Diagnostic.FIELD_IS_NOT_VISIBLE
                prefix = Diagnostic.FIELD_IS_NOT_VISIBLE_MSG
            }
            elif !Modifier.isStatic(field.getModifiers()):
            {
                code = Diagnostic.FIELD_IS_NOT_STATIC
                prefix = Diagnostic.FIELD_IS_NOT_STATIC_MSG
            }

            if code != 0:
            {
                if diagnostics != null:
                {
                    val message: pointer<StringBuilder> = new StringBuilder(prefix)
                    message.append(fieldName)
                    diagnostics.push(Diagnostic.makeError(
                        code,
                        SourceLocation.fromTokens(sourcePath, field.getExtraTokens()),
                        message.getText()))
                }

                return null
            }

            return field
        }

        return null
    }


    /**
     * Finds a function matching the specified name and argument types.
     *
     * Searches the function registry for the first function whose name,
     * parameter count, and parameter types match the supplied arguments.
     *
     * Parameter types are compared using Type.equals. The function's
     * return type and modifiers are not considered during this lookup.
     *
     * If no direct match is found, the first argument is checked against
     * the imported type's resolved type. If they match, the search is
     * repeated with the first argument removed, allowing functions to
     * be resolved with an explicit receiver argument.
     *
     * @param sourcePath        path of the file containing the matched function
     *                          declaration, or null if its path is unavailable.
     * @param funcName          the name of the function to locate.
     * @param argsType          the ordered collection of argument types,
     *                          or null if no arguments are provided.
     *
     * @return                  the first matching Function instance,
     *                          or null if no matching function is found.
     *
     * @note                    This method performs type-based lookup only.
     *                          Function accessibility and static requirements
     *                          are not validated here.
     *
     * @note                    The returned function is referenced directly
     *                          without being copied or cloned.
     */
    fun findFunction(
        sourcePath: pointer<char>,
        funcName: pointer<char>,
        argsType: pointer<ArrayList>
    ) -> pointer<Function>
    {
        if funcName == null || this.functionRegistry == null:
            return null

        val functions: pointer<ArrayList> = this.functionRegistry.getMembers()
        val argumentCount: int = if argsType == null: 0 else: argsType.length

        // step 2: check normally
        for (var i: int = 0; i < functions.length; i++):
        {
            val member: pointer<Member> = functions.get(i) as pointer<Member>

            if member == null || !member.isFunction():
                continue

            val function: pointer<Function> = member.getHost() as pointer<Function>

            if function == null || !String.streq(function.getFunctionName(), funcName):
                continue

            val params: pointer<FunctionParams> = function.getParams()
            val parameterCount: int = if params == null: 0 else: params.length()

            if parameterCount != argumentCount:
                continue

            var matches: bool = true

            // Match parameter types only; the return type is not part of the lookup.
            for (var j: int = 0; j < argumentCount; j++):
            {
                val param: pointer<FunctionParam> = params.get(j)
                val expected: pointer<Type> = if param == null: null else: param.getParamTypeRef()
                val actual: pointer<Type> = argsType.get(j) as pointer<Type>

                if expected == null || actual == null || !expected.equals(actual):
                {
                    matches = false
                    break
                }
            }

            if matches:
                return function
        }

        // step3: check args0 equals this imported type?
        if argumentCount > 0:
        {
            val receiverType: pointer<Type> = argsType.get(0) as pointer<Type>
            val currentType: pointer<Type> = Type.fromNormal(
                NormalType.resolved(this.packagePath, this.classPath, -1))

            if receiverType != null && receiverType.equals(currentType):
                return this.findFunction(sourcePath, funcName, argsType.extract(1, argumentCount))
        }

        return null
    }


    /**
     * Resolves a function for a selective import and checks access and receiver use.
     *
     * SelectiveImportBind requests this lookup through BoundTargetUtil.
     * The caller supplies the diagnostic collection for the import being checked.
     * This overload pairs sourcePath with positions from the matched function's
     * declaration tokens. For example, if Main.x imports a function declared
     * in Math.x, these positions belong to Math.x.
     *
     * A private match reports FUNCTION_IS_NOT_VISIBLE. Otherwise, an instance
     * function without an explicit receiver reports FUNCTION_IS_NOT_STATIC.
     * Both cases return null. A missing match or invalid argument count also
     * returns null but adds no diagnostic. The caller can then report the
     * missing symbol at the import site if the error count is unchanged.
     *
     * @param sourcePath        path of the file containing the matched function
     *                          declaration, or null if its path is unavailable.
     * @param funcName          the name of the function to locate.
     * @param argsType          the ordered collection of argument types,
     *                          including the receiver first for an instance
     *                          function, or null if no arguments are provided.
     * @param diagnostics       the diagnostic collection receiving
     *                          accessibility or invocation errors,
     *                          or null to suppress error reporting.
     *
     * @return                  the matching Function instance if all
     *                          validation checks succeed, or null otherwise.
     *
     * @note                    The returned function is referenced directly
     *                          without being copied or cloned.
     */
    fun findFunction(
        sourcePath: pointer<char>,
        funcName: pointer<char>,
        argsType: pointer<ArrayList>,
        diagnostics: pointer<Diagnostics>
    ) -> pointer<Function>
    {
        val function: pointer<Function> = this.findFunction(sourcePath, funcName, argsType)

        if function == null:
            return null

        val params: pointer<FunctionParams> = function.getParams()
        val parameterCount: int = if params == null: 0 else: params.length()
        val argumentCount: int = if argsType == null: 0 else: argsType.length
        val isStatic: bool = Modifier.isStatic(function.getModifiers())

        // An instance function accepts exactly one explicit receiver argument.
        if isStatic && argumentCount != parameterCount:
            return null

        if !isStatic && argumentCount != parameterCount && argumentCount != parameterCount + 1:
            return null

        var code: int = 0
        var prefix: pointer<char> = null

        if Modifier.isPrivate(function.getModifiers()):
        {
            code = Diagnostic.FUNCTION_IS_NOT_VISIBLE
            prefix = Diagnostic.FUNCTION_IS_NOT_VISIBLE_MSG
        }
        elif !isStatic && argumentCount == parameterCount:
        {
            code = Diagnostic.FUNCTION_IS_NOT_STATIC
            prefix = Diagnostic.FUNCTION_IS_NOT_STATIC_MSG
        }

        if code != 0:
        {
            if diagnostics != null:
            {
                val message: pointer<StringBuilder> = new StringBuilder(prefix)
                message.append(funcName)
                diagnostics.push(Diagnostic.makeError(
                    code,
                    SourceLocation.fromTokens(sourcePath, function.getExtraTokens()),
                    message.getText()))
            }

            return null
        }

        return function
    }

    
    /**
     * Retrieves all publicly accessible members of this program.
     *
     * Searches the function and variable registries for members
     * representing functions and fields, respectively.
     *
     * Only members whose underlying function or field has the
     * public modifier are included in the resulting collection.
     *
     * Functions are collected first, followed by fields, preserving
     * their relative order within their respective registries.
     *
     * @return                  a newly allocated ArrayList containing
     *                          all public function and field members.
     *
     * @note                    Both static and instance members are included,
     *                          provided they have the public modifier.
     *
     * @note                    The returned collection contains references
     *                          to the original Member instances without
     *                          copying or cloning them.
     *
     * @note                    An empty collection is returned if no
     *                          publicly accessible members are found.
     *
     * @warning                 The function and variable registries must
     *                          be initialized before calling this method.
     */
    fun getAllVisibleMembers() -> pointer<ArrayList>
    {
        val result: pointer<ArrayList> = new ArrayList(sizeof(Member))
        val functions: pointer<ArrayList> = this.functionRegistry.getMembers()
        val fields: pointer<ArrayList> = this.variableRegistry.getMembers()

        for (var i: int = 0; i < functions.length; i++):
        {
            val member: pointer<Member> = functions.get(i) as pointer<Member>

            if member == null || !member.isFunction():
                continue

            val function: pointer<Function> = member.getHost() as pointer<Function>

            if function != null && Modifier.isPublic(function.getModifiers()):
                result.push(member)
        }

        for (var i: int = 0; i < fields.length; i++):
        {
            val member: pointer<Member> = fields.get(i) as pointer<Member>

            if member == null || !member.isField():
                continue

            val field: pointer<Field> = member.getHost() as pointer<Field>

            if field != null && Modifier.isPublic(field.getModifiers()):
                result.push(member)
        }

        return result
    }


    /**
     * Creates a resolved type from the stored package and class paths.
     *
     * Both path lists are cloned so changes to the returned type's paths
     * do not affect this API. Mangled generic names are preserved as stored.
     *
     * @return                  a new Type wrapping a resolved NormalType.
     *                          Its memory size is unknown ({@code -1})
     *                          because this API stores no layout information.
     */
    fun toType() -> pointer<Type> = Type.fromNormal(NormalType.resolved(
        this.packagePath.clone(), this.classPath.clone(), -1))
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
