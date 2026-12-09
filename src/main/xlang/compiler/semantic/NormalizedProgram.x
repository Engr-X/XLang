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

package xlang.compiler.semantic

import xlang.Diagnostic
import xlang.Diagnostics
import xlang.SourceLocation
import xlang.compiler.parser.program.Field
import xlang.compiler.parser.program.Function
import xlang.compiler.parser.program.FunctionParam
import xlang.compiler.parser.program.FunctionParams
import xlang.compiler.parser.program.ImportDeclaration
import xlang.compiler.parser.program.Member
import xlang.compiler.parser.program.MemberRegistry
import xlang.compiler.parser.program.Modifier
import xlang.compiler.parser.program.PackageDeclaration
import xlang.compiler.parser.program.PreprocessSetting
import xlang.compiler.parser.program.Struct
import xlang.compiler.semantic.structure.PackageNode
import xlang.compiler.type.NormalType
import xlang.compiler.type.Type
import xlang.lexer.Token
import xlang.parser.ParserUtil
import xlang.util.ArrayList
import xlang.util.HashMap
import xlang.util.MapEntry
import xlang.util.string.String
import xlang.util.string.StringBuilder


/**
 * Compares two child names for string equality.
 *
 * Both pointers are interpreted as null-terminated strings
 * and compared using String.streq.
 *
 * @param left                  the first child name to compare.
 * @param right                 the second child name to compare.
 *
 * @return                      true if both child names are equal;
 *                              false otherwise.
 */
private fun childNameEq(left: pointer<*>, right: pointer<*>) -> bool =
    String.streq(left as pointer<char>, right as pointer<char>)


/**
 * Represents a normalized view of a parsed program.
 *
 * <p>A {@code NormalizedProgram} stores the major top-level components produced
 * after program normalization: import declarations, package name, body
 * identity, and member registries classified by declaration kind.
 *
 * <p>The preprocessing-setting and import collections are normalized to empty
 * {@code ArrayList} instances when {@code null} values are supplied to the
 * constructor. Consumers can therefore access these collections without using
 * a separate null-list representation.
 *
 * <p>Package and structure declarations are consumed during construction to
 * fill the normalized package-name, body-name, and registry fields, but are not
 * stored afterward.
 *
 * <p>All non-null objects and collections supplied to the constructor are stored
 * directly and are not copied or cloned.
 */
struct NormalizedProgram
{
    /**
     * Indicates that the normalized program represents a {@code struct}
     * declaration body.
     */
    static val STRUCT_TYPE: int = 1

    /**
     * Indicates that the normalized program represents a {@code class}
     * declaration body.
     */
    static val CLASS_TYPE: int = 2

    /**
     * Indicates that the normalized program represents an {@code interface}
     * declaration body.
     */
    static val INTERFACE_TYPE: int = 3

    /**
     * Indicates that the normalized program represents an {@code annotation}
     * declaration body.
     */
    static val ANNOTATION_TYPE: int = 4


    /**
     * Creates a member registry containing only function members declared
     * in the specified struct body.
     *
     * <p>All members of the struct are traversed, and only members for which
     * {@code Member.isFunction()} returns {@code true} are added to the
     * resulting registry. Null members are ignored.</p>
     * 
     * <p>If {@code body} is {@code null}, an empty registry is returned.</p>
     *
     * @param body              the struct whose members should be inspected
     *
     * @return                  a new registry containing all function members of the struct,
     *                          or an empty registry if {@code body} is {@code null}
     */
    private static fun functionRegistryFrom(body: pointer<Struct>) -> pointer<MemberRegistry>
    {
        val result: pointer<ArrayList> = new ArrayList(sizeof(Member))

        if body == null:
            return new MemberRegistry(result)

        val members: pointer<ArrayList> = body.getMembers()

        for (var i = 0; i < members.length; i++):
        {
            val member: pointer<Member> = members.get(i) as pointer<Member>

            if member != null && member.isFunction():
                result.push(member)
        }

        return new MemberRegistry(result)
    }


    /**
     * Creates a member registry containing only field members declared
     * in the specified struct body.
     *
     * <p>All members of the struct are traversed, and only members for which
     * {@code Member.isField()} returns {@code true} are added to the
     * resulting registry. Null members are ignored.</p>
     *
     * <p>If {@code body} is {@code null}, an empty registry is returned.</p>
     *
     * @param body              the struct whose members should be inspected
     *
     * @return                  a new registry containing all field members of the struct,
     *                          or an empty registry if {@code body} is {@code null}
     */
    private static fun variableRegistryFrom(body: pointer<Struct>) -> pointer<MemberRegistry>
    {
        val result: pointer<ArrayList> = new ArrayList(sizeof(Member))

        if body == null:
            return new MemberRegistry(result)

        val members: pointer<ArrayList> = body.getMembers()

        for (var i = 0; i < members.length; i++):
        {
            val member: pointer<Member> = members.get(i) as pointer<Member>

            if member != null && member.isField():
                result.push(member)
        }

        return new MemberRegistry(result)
    }


    /**
     * Creates a member registry containing only struct constructor members
     * declared in the specified struct body.
     *
     * <p>All members of the struct are traversed, and only members for which
     * {@code Member.isStructConstructor()} returns {@code true} are added to
     * the resulting registry. Null members are ignored.</p>
     *
     * <p>If {@code body} is {@code null}, an empty registry is returned.</p>
     *
     * @param body              the struct whose members should be inspected
     *
     * @return                  a new registry containing all struct constructor members,
     *                          or an empty registry if {@code body} is {@code null}
     */
    private static fun constructorRegistryFrom(body: pointer<Struct>) -> pointer<MemberRegistry>
    {
        val result: pointer<ArrayList> = new ArrayList(sizeof(Member))

        if body == null:
            return new MemberRegistry(result)

        val members: pointer<ArrayList> = body.getMembers()

        for (var i = 0; i < members.length; i++):
        {
            val member: pointer<Member> = members.get(i) as pointer<Member>

            if member != null && member.isStructConstructor():
                result.push(member)
        }

        return new MemberRegistry(result)
    }


    /**
     * Creates a normalized program whose body is a structure declaration.
     *
     * @param preprocessSettings
     *                          a pointer to the preprocessing-setting collection,
     *                           or {@code null} to create an empty collection
     * @param packageDeclaration
     *                          a pointer to the package declaration, or
     *                          {@code null} if no package declaration is available
     * @param imports           a pointer to the import-declaration collection, or
     *                          {@code null} to create an empty collection
     * @param body              a pointer to the structure declaration, or
     *                          {@code null} if no structure body is available
     * @return                  a pointer to the newly created normalized program
     */
    static fun fromStruct(
        preprocessSettings: pointer<ArrayList>,
        packageDeclaration: pointer<PackageDeclaration>,
        imports: pointer<ArrayList>,
        body: pointer<Struct>
    ) -> pointer<NormalizedProgram>
    {
        val functionRegistry: pointer<MemberRegistry> = NormalizedProgram.functionRegistryFrom(body)
        val variableRegistry: pointer<MemberRegistry> = NormalizedProgram.variableRegistryFrom(body)
        val constructorRegistry: pointer<MemberRegistry> = NormalizedProgram.constructorRegistryFrom(body)
        val result: pointer<NormalizedProgram> = new NormalizedProgram(
            preprocessSettings,
            packageDeclaration,
            imports,
            STRUCT_TYPE,
            body,
            functionRegistry.getMembers(),
            variableRegistry.getMembers(),
            constructorRegistry.getMembers())

        result.bodyName = if body == null:
                null
            else:
                body.getStructName()

        return result
    }


    /**
     * Normalized package-name components for this program.
     *
     * <p>The representation matches {@code ImportAPI}: each item is a
     * {@code pointer<char>} slot stored inside an {@code ArrayList}.</p>
     */
    private var packagePath: pointer<ArrayList>

    /**
     * Stores the class path associated with this type.
     *
     * The path is represented as an ordered collection of class name
     * components, including the enclosing classes and the type name.
     */
    private var classPath: pointer<ArrayList>

    /**
     * The type of declaration body represented by this normalized program.
     */
    private var bodyType: int

    /**
     * Normalized declaration body name.
     *
     * <p>For a struct body, this is the struct name. A {@code null} value means
     * the body has no normalized name yet.</p>
     */
    private var bodyName: pointer<char>

    /**
     * Raw declaration body referenced by this normalized program.
     *
     * <p>The pointer is stored as an untyped host because different body kinds
     * use different concrete AST node types. For {@code STRUCT_TYPE}, the host
     * is expected to be a {@code pointer<Struct>}.</p>
     */
    private var host: pointer<*>

    /**
     * Registry containing function members declared by the body.
     */
    private var functionRegistry: pointer<MemberRegistry>

    /**
     * Registry containing variable-like members declared by the body.
     *
     * <p>Struct fields are treated as variables in the import API layer.</p>
     */
    private var variableRegistry: pointer<MemberRegistry>

    /**
     * Registry containing constructor members declared by the body.
     */
    private var constructorRegistry: pointer<MemberRegistry>

    /**
     * The ordered collection of preprocessing settings associated with the
     * normalized program.
     *
     * <p>If no preprocessing-setting collection is supplied during
     * construction, this field is initialized with a newly allocated empty
     * {@code ArrayList}.
     *
     * <p>When a non-null collection is supplied, that collection is stored
     * directly and is not copied or cloned.
     */
    private var preprocessSettings: pointer<ArrayList>

    /**
     * The ordered collection of import declarations associated with the
     * normalized program.
     *
     * <p>If no import collection is supplied during construction, this field is
     * initialized with a newly allocated empty {@code ArrayList}.
     *
     * <p>When a non-null collection is supplied, that collection is stored
     * directly and is not copied or cloned.
     */
    private var imports: pointer<ArrayList>

    /**
     * Stores the normalized program that owns this nested program.
     *
     * <p>A null value indicates that this program is top-level or has not yet
     * been attached to a parent program.</p>
     */
    private var parrent: pointer<NormalizedProgram>

    /**
     * Stores child programs by body name.
     *
     * <p>The map is created lazily when the first valid child is added.</p>
     */
    private var children: pointer<HashMap>

    /**
     * References the node representing this program in the package tree.
     *
     * <p>The reference remains null until this program is registered in a
     * package tree.</p>
     */
    private var packageNode: pointer<PackageNode>

    /**
     * Stores the cached name strings of this program.
     *
     * The cache is represented as an ArrayList containing up to eight
     * string pointers, corresponding to different combinations of
     * package, enclosing class, and generic name components.
     *
     * Each entry stores a previously constructed null-terminated name.
     *
     * @note                    Cache entries are populated lazily by getName.
     */
    private var nameCache: pointer<ArrayList>

    /**
     * Creates a normalized program from the specified top-level program
     * components.
     *
     * <p>If {@code preprocessSettings} is {@code null}, a new empty
     * {@code ArrayList} capable of storing {@code PreprocessSetting} entries is
     * allocated. Otherwise, the supplied collection is stored directly and is
     * not copied or cloned.
     *
     * <p>The supplied package declaration is consumed immediately to derive the
     * normalized package name. It is not stored afterward.
     *
     * <p>If {@code imports} is {@code null}, a new empty {@code ArrayList}
     * capable of storing {@code ImportDeclaration} entries is allocated.
     * Otherwise, the supplied import collection is stored directly and is not
     * copied or cloned.
     *
     * <p>The supplied member lists are consumed immediately to build the
     * normalized member registries. The lists themselves are stored inside
     * those registries.
     *
     * @param preprocessSettings
     *                          a pointer to the preprocessing-setting
     *                          collection, or {@code null} to create an empty
     *                          collection
     * @param packageDeclaration
     *                          a pointer to the package declaration, or
     *                          {@code null} if no package declaration is
     *                          available
     * @param imports           a pointer to the import-declaration collection,
     *                          or {@code null} to create an empty collection
     * @param bodyType          the type of declaration body
     * @param host              a pointer to the raw declaration body
     * @param functionMembers   a pointer to the normalized function-member list
     * @param variableMembers   a pointer to the normalized variable-member list
     * @param constructorMembers
     *                          a pointer to the normalized constructor-member list
     */
    private constructor(
        preprocessSettings: pointer<ArrayList>,
        packageDeclaration: pointer<PackageDeclaration>,
        imports: pointer<ArrayList>,
        bodyType: int,
        host: pointer<*>,
        functionMembers: pointer<ArrayList>,
        variableMembers: pointer<ArrayList>,
        constructorMembers: pointer<ArrayList>
    )
    {
        this.preprocessSettings = if preprocessSettings == null:
                new ArrayList(sizeof(PreprocessSetting))
            else:
                preprocessSettings

        this.packagePath = if packageDeclaration == null:
                new ArrayList(sizeof(pointer<char>))
            else:
                packageDeclaration.getQualifiedName()

        this.classPath = null

        this.imports = if imports == null:
                new ArrayList(sizeof(ImportDeclaration))
            else:
                imports

        this.bodyType = bodyType
        this.bodyName = null
        this.host = host
        this.functionRegistry = new MemberRegistry(functionMembers)
        this.variableRegistry = new MemberRegistry(variableMembers)
        this.constructorRegistry = new MemberRegistry(constructorMembers)
        this.children = null
        this.parrent = null
        this.packageNode = null


        this.nameCache = new ArrayList(sizeof(pointer<ArrayList>), 8, 1.0)
        val emptyName: pointer<ArrayList> = null

        for (var i: int = 0; i < 8; i++):
            this.nameCache.push(emptyName.ref)
    }


    /**
     * Sets the normalized program that owns this program.
     *
     * @param parent            the parent program, or null to detach this
     *                          program
     * @return                  this normalized program
     */
    fun setParent(parent: pointer<NormalizedProgram>) -> pointer<NormalizedProgram>
    {
        this.parrent = parent
        return this
    }


    /**
     * Returns the normalized program that owns this program.
     *
     * @return                  the parent program, or null when this program is
     *                          top-level or detached
     */
    fun getParrent() -> pointer<NormalizedProgram> = this.parrent


    /**
     * Associates this program with its package-tree node.
     *
     * @param node              the corresponding package node, or null to clear
     *                          the association
     * @return                  this normalized program
     */
    fun setNode(node: pointer<PackageNode>) -> pointer<NormalizedProgram>
    {
        this.packageNode = node
        return this
    }


    /**
     * Returns the package-tree node representing this program.
     *
     * @return                  the corresponding package node, or null before
     *                          package-tree registration
     */
    fun getNode() -> pointer<PackageNode> = this.packageNode


    /**
     * Adds a child program using its body name as the key.
     *
     * <p>A null child or a child without a body name is ignored. Adding another
     * child with the same name replaces the previously stored child.</p>
     *
     * @param child             the child program to add
     * @return                  this normalized program
     */
    fun addChild(child: pointer<NormalizedProgram>) -> pointer<NormalizedProgram>
    {
        if child == null || child.getTypeName() == null:
            return this

        if this.children == null:
            this.children = new HashMap(childNameEq, String.strHash)

        this.children.put(child.getTypeName(), child)
        return this
    }


    /**
     * Returns the child program associated with the specified body name.
     *
     * @param name              the child body name
     * @return                  the matching child, or null when it is absent
     */
    fun getChild(name: pointer<char>) -> pointer<NormalizedProgram> =
        if name == null || this.children == null:
            null
        else:
            this.children.get(name) as pointer<NormalizedProgram>


    /**
     * Tests whether a child with the specified body name is present.
     *
     * @param name              the child body name
     * @return                  true when the child exists
     */
    fun hasChild(name: pointer<char>) -> bool =
        name != null && this.children != null && this.children.containsKey(name)


    /**
     * Returns all child programs in a new list.
     *
     * @return                  a list of child programs, or an empty list when
     *                          no children have been added
     */
    fun getChildren() -> pointer<ArrayList>
    {
        val result: pointer<ArrayList> = new ArrayList(sizeof(NormalizedProgram))

        if this.children == null:
            return result

        val entries: pointer<ArrayList> = this.children.getEntries()

        for (var i: int = 0; i < entries.length; i++):
        {
            val entry: pointer<MapEntry> = entries.get(i) as pointer<MapEntry>

            if entry != null && entry.value != null:
                result.push(entry.value)
        }

        return result
    }


    /**
     * Retrieves the normalized package path of this program.
     *
     * The package path is represented as an ordered collection
     * of package name components.
     *
     * @return                  the normalized package path.
     *
     * @note                    The collection is returned directly
     *                          without being copied or cloned.
     */
    fun getPackage() -> pointer<ArrayList> = this.packagePath


    /**
     * Retrieves the normalized body type of this program.
     *
     * @return                  the integer identifier representing
     *                          the normalized body type.
     */
    fun getBodyType() -> int = this.bodyType


    /**
     * Recursively collects the class path of the specified program.
     *
     * Traverses the parent program hierarchy from the outermost
     * program to the current program, appending each non-null body
     * name to the destination collection.
     *
     * @param currentProgram     the program whose class path is collected.
     * @param dest               the destination collection receiving
     *                           the ordered class name components.
     *
     * @note                     Null programs and destination collections
     *                           are ignored.
     *
     * @note                     Class names are stored by reference
     *                           without being copied or cloned.
     */
    private fun collectClassPath(
        currentProgram: pointer<NormalizedProgram>,
        dest: pointer<ArrayList>
    )
    {
        if currentProgram == null || dest == null:
            return

        if currentProgram.parrent != null:
            this.collectClassPath(currentProgram.parrent, dest)

        if currentProgram.bodyName != null:
            dest.push(currentProgram.bodyName.ref)
    }


    /**
     * Retrieves the complete class path of this program.
     *
     * If the class path has already been collected, the cached
     * collection is returned directly.
     *
     * Otherwise, a new collection is created and populated by
     * recursively traversing the parent program hierarchy.
     *
     * The resulting path contains the class names in order
     * from the outermost enclosing class to the current class.
     *
     * @return                   the cached or newly constructed ArrayList
     *                           containing the ordered class name components.
     *
     * @note                     The collected class path is cached for
     *                           subsequent calls.
     *
     * @note                     Changes to the program hierarchy or body
     *                           names are not automatically reflected
     *                           after the class path has been cached.
     */
    private fun collectClassPath() -> pointer<ArrayList>
    {
        if this.classPath != null:
            return this.classPath

        val result: pointer<ArrayList> = new ArrayList(sizeof(pointer<char>))
        this.collectClassPath(this, result)
        this.classPath = result
        return result
    }

         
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
            this.collectClassPath(),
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
       

    /**
     * Returns the raw declaration body referenced by this normalized program.
     *
     * <p>The returned pointer is intentionally untyped. Callers should inspect
     * {@code getBodyType()} before casting it to a concrete AST node type.</p>
     *
     * @return                  the raw declaration body pointer, or {@code null}
     *                          if no body is associated with this program
     */
    fun getHost() -> pointer<*> = this.host


    /**
     * Returns the source range occupied by this program's declaration name.
     *
     * <p>The current implementation locates the name token stored by the
     * original structure declaration. The returned range therefore points at
     * the declared type name rather than at the complete declaration.</p>
     *
     * @return                  the declaration-name location, or null when the
     *                          original declaration does not expose one
     */
    fun getSourceLocation() -> pointer<SourceLocation>
    {
        if this.bodyType != STRUCT_TYPE || this.host == null || this.bodyName == null:
            return null

        val body: pointer<Struct> = this.host as pointer<Struct>
        val tokens: pointer<ArrayList> = body.getExtraTokens()

        for (var i: int = 0; i < tokens.length; i++):
        {
            val token: pointer<Token> = tokens.get(i) as pointer<Token>

            if token != null && token.pos != null &&
                String.streq(token.text, this.bodyName):
                return new SourceLocation(
                    null,
                    token.pos.offset,
                    token.pos.line,
                    token.pos.column,
                    token.pos.length)
        }

        return null
    }


    // Returns the registry containing function members.
    fun getFunctionRegistry() -> pointer<MemberRegistry> = this.functionRegistry


    // Returns the registry containing variable-like members.
    fun getVariableRegistry() -> pointer<MemberRegistry> = this.variableRegistry


    // Returns the registry containing constructor members.
    fun getConstructorRegistry() -> pointer<MemberRegistry> = this.constructorRegistry


    /**
     * Returns the preprocessing-setting collection associated with this
     * normalized program.
     *
     * <p>The returned pointer refers directly to the internally stored
     * {@code ArrayList}. The collection is not copied or cloned.
     *
     * <p>Because the constructor normalizes a {@code null} preprocessing-setting
     * collection to an empty list, this method normally returns a valid
     * {@code ArrayList}.
     *
     * <p>Modifications performed through the returned list affect the same
     * preprocessing-setting collection referenced internally by this
     * {@code NormalizedProgram}.
     *
     * @return                  a pointer to the internally stored
     *                          preprocessing-setting collection
     */
    fun getPreprocessSettings() -> pointer<ArrayList> = this.preprocessSettings


    /**
     * Reconstructs a package declaration from the normalized package name.
     *
     * <p>The original package declaration is not stored. This compatibility
     * accessor exists for the current normalizer code and should be replaced by
     * direct {@link #getPackage()} usage.</p>
     *
     * @return                  a new package declaration backed by a clone of
     *                          the normalized package-name component list
     */
    fun getPackageDeclaration() -> pointer<PackageDeclaration> =
        if this.packagePath == null:
            null
        else:
            new PackageDeclaration(this.packagePath.clone())


    /**
     * Returns the import-declaration collection associated with this normalized
     * program.
     *
     * <p>The returned pointer refers directly to the internally stored
     * {@code ArrayList}. The collection is not copied or cloned.
     *
     * <p>Because the constructor normalizes a {@code null} import collection to
     * an empty list, this method normally returns a valid {@code ArrayList}.
     *
     * <p>Modifications performed through the returned list affect the same
     * import collection referenced internally by this
     * {@code NormalizedProgram}.
     *
     * @return                  a pointer to the internally stored
     *                          import-declaration collection
     */
    fun getImports() -> pointer<ArrayList> = this.imports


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
                        SourceLocation.fromTokens(null, field.getExtraTokens()),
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
     * the current program's resolved type. If they match, the search is
     * repeated with the first argument removed, allowing functions to
     * be resolved with an explicit receiver argument.
     *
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

        // step3: check args0 equals this normal program?
        if argumentCount > 0:
        {
            val receiverType: pointer<Type> = argsType.get(0) as pointer<Type>
            val currentType: pointer<Type> = Type.fromNormal(
                NormalType.resolved(this.packagePath, this.collectClassPath(), -1))

            if receiverType != null && receiverType.equals(currentType):
                return this.findFunction(funcName, argsType.extract(1, argumentCount))
        }

        return null
    }


    /**
     * Finds a function and validates its accessibility and invocation requirements.
     *
     * The function is first resolved using the name and argument types
     * through the basic findFunction method.
     *
     * Static functions must receive exactly the number of declared
     * parameters. Instance functions may additionally receive one
     * explicit receiver argument.
     *
     * Private functions are rejected with a FUNCTION_IS_NOT_VISIBLE
     * diagnostic. Instance functions invoked without an explicit
     * receiver argument are rejected with a FUNCTION_IS_NOT_STATIC
     * diagnostic.
     *
     * If validation fails, null is returned. When diagnostics is
     * available, the corresponding error is recorded with source
     * locations obtained from the function's extra tokens.
     *
     * @param funcName          the name of the function to locate.
     * @param argsType          the ordered collection of argument types,
     *                          or null if no arguments are provided.
     * @param diagnostics       the diagnostic collection receiving
     *                          accessibility or invocation errors,
     *                          or null to suppress error reporting.
     *
     * @return                  the matching Function instance if all
     *                          validation checks succeed, or null otherwise.
     *
     * @note                    Private visibility is checked before
     *                          the missing-receiver condition.
     *
     * @note                    Argument count mismatches return null
     *                          without generating a diagnostic.
     *
     * @note                    The returned function is referenced directly
     *                          without being copied or cloned.
    */
    fun findFunction(
        funcName: pointer<char>,
        argsType: pointer<ArrayList>,
        diagnostics: pointer<Diagnostics>
    ) -> pointer<Function>
    {
        val function: pointer<Function> = this.findFunction(funcName, argsType)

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
                    SourceLocation.fromTokens(null, function.getExtraTokens()),
                    message.getText()))
            }

            return null
        }

        return function
    }
}
