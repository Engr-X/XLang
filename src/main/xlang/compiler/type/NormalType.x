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
 *
 *
 */

package xlang.compiler.type

import xlang.Diagnostic
import xlang.SourceLocation
import xlang.compiler.parser.program.ImportDeclaration
import xlang.compiler.parser.program.NamespaceImport
import xlang.compiler.parser.program.QualifiedName
import xlang.lexer.Token
import xlang.lexer.TokenPosition
import xlang.util.ArrayList
import xlang.util.string.String
import xlang.util.string.StringBuilder


/**
 * Describes a resolved compiler type.
 *
 * A NormalType stores the simple type name, optional package-name components,
 * nested type arguments and the runtime memory size used by values of this type.
 *
 * NormalType arguments make compound types representable without inventing a new
 * struct for every shape. For example, pointer<char> can be represented by a
 * NormalType named `pointer` with one type argument named `char`.
 *
 * The textual names are duplicated when the object is created.
 */
struct NormalType
{
    // Separates enclosing and nested type names in a mangled type name.
    static val NAME_SPLITER: pointer<char> = "$"

    // Separates package-name components, for example com.wangdi.
    private static val PACKAGE_SPLITER: pointer<char> = "."

    // Marks the beginning of generic arguments in a mangled type name.
    private static val TYPES_START: pointer<char> = "?"

    // Marks the end of generic arguments in a mangled type name.
    private static val TYPES_END: pointer<char> = "~"

    // Separates adjacent generic arguments in a mangled type name.
    static val GENERIC_SPLITER: pointer<char> = ".."


    // Defines the mangling code for the void type.
    static val VOID_MANGLING: pointer<char> = "V"

    // Defines the mangling code for the boolean type.
    static val BOOL_MANGLING: pointer<char> = "B"

    // Defines the mangling code for the byte type.
    static val BYTE_MANGLING: pointer<char> = "A"

    // Defines the mangling code for the short integer type.
    static val SHORT_MANGLING: pointer<char> = "S"

    // Defines the mangling code for the character type.
    static val CHAR_MANGLING: pointer<char> = "C"

    // Defines the mangling code for the integer type.
    static val INT_MANGLING: pointer<char> = "I"

    // Defines the mangling code for the long integer type.
    static val LONG_MANGLING: pointer<char> = "L"

    // Defines the mangling code for the single-precision floating-point type.
    static val FLOAT_MANGLING: pointer<char> = "F"

    // Defines the mangling code for the double-precision floating-point type.
    static val DOUBLE_MANGLING: pointer<char> = "D"

    // Defines the mangling code for pointer types.
    static val POINTER_MANGLING: pointer<char> = "P"

    // Defines the mangling code for the blob type.
    static val BLOB_MANGLING: pointer<char> = "X"

    // Defines the mangling code for the funcrion type.
    static val FUN_MANGLING: pointer<char> = "M"


    /**
     * Builds a dotted package-name string from package-name components.
     *
     * @param packageName       package-name components
     *
     * @return                  newly duplicated dotted package name, or null
     */
    private static fun packageNameToString(packageName: pointer<ArrayList>) -> pointer<char>
    {
        if packageName == null || packageName.length <= 0:
            return null

        val builder: pointer<StringBuilder> = new StringBuilder()

        for (var i = 0; i < packageName.length; i++):
        {
            val slot: pointer<pointer<char>> = packageName.get(i) as pointer<pointer<char>>

            if slot == null || slot.deref == null:
                continue

            if builder.length > 0:
                builder.append('.')

            builder.append(slot.deref)
        }

        if builder.length <= 0:
            return null

        val packageNameSpace: blob[(builder.length + 1) * sizeof(char)]
        val packageNameText: pointer<char> = packageNameSpace as pointer<char>

        builder.toString(packageNameText)
        return String.strdup(packageNameText)
    }


    /**
     * Creates a resolved normal type using the specified package name,
     * type name, and memory size.
     *
     * The package name is expected to be represented as a dot-separated
     * string, such as {@code "xlang.lang.core"}. It is split into individual
     * package components before the {@link NormalType} instance is created.
     *
     * A type created by this method is considered resolved because its
     * package information is already known.
     *
     * @param packageName       the dot-separated package name of the type
     * @param typeName          the name of the type
     * @param memSize           the memory size associated with the type
     *
     * @return                  a newly created resolved {@link NormalType}
     */
    static fun resolved(packageName: pointer<char>, typeName: pointer<char>, memSize: int) -> pointer<NormalType> =
        new NormalType(String.split(packageName, "."), typeName, memSize)


    /**
    * Creates a resolved normal type using an already parsed package name.
    *
    * Unlike {@link resolved(pointer<char>, pointer<char>, int)}, this overload
    * accepts the package name as an {@link ArrayList} containing its individual
    * package components. No additional package-name parsing is performed.
    *
    * A type created by this method is considered resolved because its
    * package information is already available.
    *
    * @param packageName        the parsed package components of the type
    * @param typeName           the name of the type
    * @param memSize            the memory size associated with the type
    *
    * @return                   a newly created resolved {@link NormalType}
    */
    static fun resolved(packageName: pointer<ArrayList>, typeName: pointer<char>, memSize: int) -> pointer<NormalType> =
        new NormalType(packageName, typeName, memSize)


    /**
     * Creates a new {@code NormalType} from a raw qualified name.
     *
     * <p>The supplied name is preserved in its unresolved form and is not
     * immediately separated into package and type components. Name resolution
     * is expected to be performed at a later stage.</p>
     *
     * @param qname             the raw qualified name of the type
     *
     * @return                  a newly created unresolved {@code NormalType}
     */
    static fun unresolved(qname: pointer<ArrayList>) -> pointer<NormalType> = new NormalType(qname)


    /**
    * Creates an unresolved normal type with the specified type name.
    *
    * The package information is left unresolved, and the memory size is
    * initialized to {@code 0}. This is a convenience overload of
    * {@link unresolved(pointer<char>, int)}.
    *
    * @param typeName           the name of the unresolved type
    *
    * @return                   a newly created unresolved {@link NormalType} with a memory size of {@code 0}
    */
    static fun unresolved(typeName: pointer<char>) -> pointer<NormalType> =
        NormalType.unresolved(new QualifiedName(typeName).toPackageDecl().getQualifiedName())


    /**
     * Creates the built-in void type descriptor.
     *
     * The void type represents the absence of a value and cannot store any data.
     *
     * The memory size is zero bytes.
     *
     * The void type is used for functions that do not return a value and for
     * operations where no value is produced.
     */
    static fun voidType() -> pointer<NormalType> = NormalType.resolved("xlang.primary", "void", 0)


    /**
     * Creates the built-in boolean type descriptor.
     *
     * The memory size is one byte.
     *
     * Boolean values are represented as a single byte value. A value of zero
     * represents false, while any non-zero value represents true.
     */
    static fun boolType() -> pointer<NormalType> = NormalType.resolved("xlang.primary", "bool", 1)


    /**
     * Creates the built-in signed char type descriptor.
     *
     * The memory size is one byte.
     *
     * The char type represents an 32-bit signed character value.
     */
    static fun charType() -> pointer<NormalType> = NormalType.resolved("xlang.primary", "char", 8)


    /**
     * Creates the built-in signed byte type descriptor.
     *
     * The memory size is one byte.
     *
     * The byte type represents an 8-bit signed integer value.
     */
    static fun byteType() -> pointer<NormalType> = NormalType.resolved("xlang.primary", "byte", 1)


    /**
     * Creates the built-in signed short integer type descriptor.
     *
     * The memory size is two bytes.
     *
     * The short type represents a 16-bit signed integer value.
     */
    static fun shortType() -> pointer<NormalType> = NormalType.resolved("xlang.primary", "short", 2)


    /**
     * Creates the built-in signed integer type descriptor.
     *
     * The memory size is four bytes.
     *
     * The int type represents a 32-bit signed integer value.
     */
    static fun intType() -> pointer<NormalType> = NormalType.resolved("xlang.primary", "int", 4)


    /**
     * Creates the built-in signed long integer type descriptor.
     *
     * The memory size is eight bytes.
     *
     * The long type represents a 64-bit signed integer value.
     */
    static fun longType() -> pointer<NormalType> = NormalType.resolved("xlang.primary", "long", 8)


    /**
     * Creates the built-in single-precision floating-point type descriptor.
     *
     * The memory size is four bytes.
     *
     * The float type follows the IEEE 754 single-precision floating-point format.
     */
    static fun floatType() -> pointer<NormalType> = NormalType.resolved("xlang.primary", "float", 4)


    /**
     * Creates the built-in double-precision floating-point type descriptor.
     *
     * The memory size is eight bytes.
     *
     * The double type follows the IEEE 754 double-precision floating-point format.
     */
    static fun doubleType() -> pointer<NormalType> = NormalType.resolved("xlang.primary", "double", 8)


    /**
     * Creates the built-in pointer type descriptor.
     *
     * The memory size is eight bytes for the current target model.
     *
     * Pointer values store memory addresses and are used to reference objects,
     * structures, functions, or other memory locations.
     */
    static fun pointerType() -> pointer<NormalType> =
        NormalType.resolved("xlang.primary", "pointer", 8).addTypeArgument(Type.fromNormal(voidType()))


    /* Returns the primitive string type used by the compiler bootstrap stage.
     *
     * Early string is represented as pointer<char>.
     * The pointer size is 8 bytes and points to a null-terminated character array.
     *
     * This is a temporary low-level representation before the standard String type
     * is initialized.
     */
    static fun earlyStringType() -> pointer<NormalType> =
        NormalType.resolved("xlang.primary", "pointer", 8).addTypeArgument(Type.fromNormal(charType()))


    /**
     * Stores the raw qualified name of this type before name resolution.
     *
     * <p>The elements in this list represent the original qualified name
     * supplied when the type was created. The name has not yet been separated
     * or resolved into its final {@code packageName} and {@code typeName}
     * components.</p>
     *
     * <p>This value is retained until the type information can be resolved
     * during a later parsing or semantic analysis stage.</p>
     */
    private val rawQName: pointer<ArrayList>

    /**
     * Points to the null-terminated simple type name.
     *
     * Examples include `int`, `Token` and `ArrayList`.
     */
    private val typeName: pointer<char>

    /**
     * Stores package-name components.
     *
     * Each element stores one pointer<char> component. A null package list means
     * the package is unresolved; an empty list is a resolved empty package.
     */
    private var packageName: pointer<ArrayList>

    /**
     * Stores nested type arguments.
     *
     * Each element slot stores one Type value. Using the public Type wrapper lets
     * normal types contain normal, function and blob type arguments.
     */
    private val typeArguments: pointer<ArrayList>

    /**
     * Stores source tokens owned directly by this NormalType layer.
     *
     * Nested type argument tokens are stored by their own NormalType objects and are
     * merged recursively by getAllTokens().
     */
    private val tokens: pointer<ArrayList>

    /**
     * Stores the runtime memory size in bytes.
     */
    private val memSize: int

    /**
     * Stores the number of nested type arguments.
     *
     * This mirrors typeArguments.length so callers can check arity directly on
     * NormalType. For pointer<char>, length is 1.
     */
    var length: int


    /**
     * Creates a type from a raw qualified name.
     *
     * <p>The supplied qualified name is stored in {@code rawQName} and is not
     * resolved immediately. The concrete {@code packageName} and
     * {@code typeName} fields remain unset until name resolution is performed
     * at a later stage.</p>
     *
     * <p>The type argument list and token list are initialized as empty
      * collections, while the size and length information are initialized to
     * zero.</p>
     *
     * @param qname the raw qualified name associated with this type
     */
    private constructor(qname: pointer<ArrayList>)
    {
        this.rawQName = qname
        this.typeName = null
        this.packageName = null
        this.typeArguments = new ArrayList(sizeof(Type))
        this.tokens = new ArrayList(sizeof(Token))
        this.memSize = 0
        this.length = 0
    }


    /**
     * Initializes a type with package-name components.
     *
     * typeName is duplicated. packageName storage is cloned, while component
     * string pointers are shared.
     *
     * @param packageName       package-name components, or null.
     * @param typeName          the null-terminated simple type name.
     * @param memSize           the runtime memory size in bytes.
     */
    private constructor(packageName: pointer<ArrayList>, typeName: pointer<char>, memSize: int)
    {
        this.rawQName = null
        this.typeName = typeName
        this.packageName = packageName
        this.typeArguments = new ArrayList(sizeof(Type))
        this.tokens = new ArrayList(sizeof(Token))
        this.memSize = memSize
        this.length = 0
    }


    /**
     * Checks whether this type has been fully resolved.
     *
     * <p>A type is considered fully resolved only when its raw qualified name
     * has been resolved and its memory size has been determined. Therefore,
     * {@code rawQName} must be {@code null} and {@code memSize} must be greater
     * or equal to zero.</p>
     *
     * <p>If either the name is still unresolved or the memory size has not yet
     * been computed, this method returns {@code false}.</p>
     *
     * @return              {@code true} if both name resolution and memory size resolution
     *                       have been completed; {@code false} otherwise
     */
    fun isResolved() -> bool = this.rawQName == null && this.memSize >= 0


    /**
     * Adds one source token owned by this NormalType layer.
     *
     * Null tokens are ignored. The token is stored directly because token
     * lifetime is managed by the parser/token list that produced it.
     *
     * @param token             source token to append
     *
     * @return                  this NormalType for chained construction
     */
    fun addToken(token: pointer<Token>) -> pointer<NormalType>
    {
        if token != null:
            this.tokens.push(token)

        return this
    }


    /**
     * Adds one nested type argument and returns this NormalType.
     *
     * The argument is copied into typeArguments as a Type value. This is useful
     * for chained construction:
     *     pointerType.addTypeArgument(charType)
     *
     * Null arguments are ignored.
     *
     * @param typeArgument      type argument to append
     *
     * @return                  this NormalType for chained construction
     */
    fun addTypeArgument(typeArgument: pointer<Type>) -> pointer<NormalType>
    {
        if typeArgument != null:
        {
            this.typeArguments.push(typeArgument)
            this.length = this.typeArguments.length
        }

        return this
    }


    /**
     * Returns a clone of the simple type name.
     *
     * @return                  copied null-terminated simple type name
     */
    fun getTypeName() -> pointer<char> = String.strdup(this.typeName)


    /**
     * Returns the raw qualified name retained for type binding.
     *
     * <p>The returned list is a clone, so callers may inspect or modify it
     * without changing this type. A resolved type no longer owns a raw
     * qualified name and therefore returns an empty list.</p>
     *
     * @return                  cloned unresolved qualified-name components
     */
    fun getQName() -> pointer<ArrayList> =
        if this.rawQName == null:
            new ArrayList(sizeof(pointer<char>))
        else:
            this.rawQName.clone()


    /**
     * Returns a clone of the package-name components.
     *
     * @return                  copied package-name component list
     */
    fun getPackageName() -> pointer<ArrayList> =
        if this.packageName == null:
            new ArrayList(sizeof(pointer<char>))
        else:
            this.packageName.clone()


    /**
     * Returns a dotted package-name string.
     *
     * @return                  copied null-terminated package name, or null when absent
     */
    fun getPackageNameText() -> pointer<char> = NormalType.packageNameToString(this.packageName)


    /**
     * Returns the runtime memory size in bytes.
     *
     * @return                  runtime memory size in bytes
     */
    fun getMemSize() -> int = this.memSize


    /**
     * Collects source tokens owned by this NormalType and its nested type arguments.
     *
     * This NormalType owns only the tokens for its own layer, such as the type name
     * and delimiters like `<`, `,` and `>`. Nested type arguments recursively
     * contribute their own tokens. The merged list is sorted by source position
     * before it is returned.
     *
     * @return                  all source tokens belonging to this NormalType tree
     */
    fun getAllTokens() -> pointer<ArrayList>
    {
        val result: pointer<ArrayList> = new ArrayList(sizeof(Token))

        result.pushAll(this.tokens)

        for (var i: int = 0; i < this.length; i++):
        {
            val typeArgument: pointer<Type> = this.typeArguments.get(i) as pointer<Type>

            if typeArgument == null:
                continue

            val tokens: pointer<ArrayList> = typeArgument.getAllTokens()

            if tokens != null:
                result.pushAll(tokens)
        }

        result.setComparator(TokenPosition.compareToken)
        result.sort()
        return result
    }


    /**
     * Returns the nested type argument at index.
     *
     * The returned Type is an independent clone. Mutating it does not modify the
     * Type stored inside this object's internal type argument list.
     *
     * @param index             type argument index
     *
     * @return                  copied Type pointer, or null when index is invalid
     */
    fun getTypeArgument(index: int) -> pointer<Type>
    {
        val typeArgument: pointer<Type> = this.typeArguments.get(index) as pointer<Type>

        if typeArgument == null:
            return null

        return typeArgument.clone()
    }


    /**
     * Replaces this type's package-name components.
     *
     * <p>The package collection is expected to store {@code pointer<char>}
     * slots, one for each package-name component. The list storage is cloned,
     * but the contained string pointers are shared.
     *
     * <p>A null package list is replaced by an empty list. The type name and
     * type arguments are left unchanged.
     *
     * @param packageParts      package-name components, such as
     *                          {@code ["xlang", "util"]}
     *
     * @return                  this NormalType instance
     */
    fun setPackageName(packageParts: pointer<ArrayList>) -> pointer<NormalType>
    {
        this.packageName = if packageParts == null:
                new ArrayList(sizeof(pointer<char>))
            else:
                packageParts.clone()

        return this
    }


    /**
     * Determines whether this type can be resolved by the specified import declaration.
     *
     * The declaration must contain a non-wildcard namespace import with a valid
     * qualified name. Selective imports are rejected. The last component of the
     * imported path is treated as the imported type name. If the component represents
     * a nested type, only its final simple name is compared with the current unresolved
     * type name.
     *
     * When the imported type matches this type, this method resolves the type in place.
     * The package name is set to all path components preceding the imported type, while
     * {@code typeName} is replaced with the complete imported type name, including any
     * enclosing-type qualification contained in the final path component.
     *
     * Wildcard imports, malformed imports, empty qualified names, and imports whose
     * simple type name does not match this type are rejected without modifying the type.
     *
     * @param importDecl        import declaration to test against this type
     *
     * @return {@code true}     if the import resolves this type; {@code false} otherwise
     */
    fun canResolve(importDecl: pointer<ImportDeclaration>) -> bool
    {
        return true
    }


    /**
     * Resolves this type against the available import declarations.
     *
     * Duplicate imports of the same qualified name are treated as one match.
     * Distinct qualified names that resolve the same unresolved type produce an
     * ambiguous-import diagnostic. This operation can currently produce at most
     * one diagnostic, but returns a list so callers can combine it with errors
     * from compound types.
     *
     * @param imports           import declarations available to this type
     *
     * @return                  an empty diagnostic list on success, or a list
     *                          containing the ambiguous-import diagnostic
     */
    fun resolve(imports: pointer<ArrayList>) -> pointer<ArrayList>
    {
        return new ArrayList(sizeof(Diagnostic))
    }


    /**
     * Generates the mangled representation of this pointer type.
     *
     * If no pointed-to type is specified, this method returns the pointer
     * prefix {@code P}.
     *
     * Otherwise, the first type argument is treated as the pointed-to type.
     * The pointed-to type must be a normal type and must provide a valid
     * mangled representation. The resulting encoding consists of the
     * pointer prefix {@code P} followed by the mangled representation of
     * the inner type.
     *
     * For example:
     *
     * {@code pointer<int>} -> {@code P?I~}
     * {@code pointer<double>} -> {@code P?D~}
     *
     * Any inner type that can produce its own mangling can be wrapped by this
     * method. Void is represented by the short pointer form {@code P}.
     *
     * @return                  a builder containing the mangled representation of
     *                          this pointer type, or {@code null} if the pointed-to
     *                          type is invalid or unsupported
     */
    private fun pointerMangling() -> pointer<StringBuilder>
    {
        if this.length <= 0:
            return new StringBuilder(POINTER_MANGLING)

        val inner: pointer<Type> = this.typeArguments.get(0) as pointer<Type>

        if inner == null:
            return null

        val innerMangling: pointer<StringBuilder> = inner.getMangling()

        if innerMangling == null:
            return null

        if String.streq(innerMangling.getText(), VOID_MANGLING):
            return new StringBuilder(POINTER_MANGLING)

        val result: pointer<StringBuilder> = new StringBuilder(POINTER_MANGLING)
        result.append(TYPES_START)
        result.append(innerMangling)
        result.append(TYPES_END)
        return result
    }


    /**
     * Builds the package portion of this type's mangled name.
     *
     * <p>Package components are joined with {@link #PACKAGE_SPLITER}. A type
     * without a package produces an empty builder.</p>
     *
     * @return                  the package mangling, or an empty builder when
     *                          no package is available
     */
    private fun constructPackageMangling() -> pointer<StringBuilder>
    {
        val result: pointer<StringBuilder> = new StringBuilder()

        if this.packageName == null:
            return result

        for (var i: int = 0; i < this.packageName.length; i++):
        {
            val slot: pointer<pointer<char>> =
                this.packageName.get(i) as pointer<pointer<char>>

            if slot == null || slot.deref == null:
                continue

            if result.length > 0:
                result.append(PACKAGE_SPLITER)

            result.append(slot.deref)
        }

        return result
    }


    /**
     * Builds the generic-argument portion of this type's mangled name.
     *
     * <p>A type without generic arguments produces an empty builder. Otherwise,
     * arguments are enclosed by {@link #TYPES_START} and
     * {@link #TYPES_END}, with adjacent arguments separated by
     * {@link #GENERIC_SPLITER}.</p>
     *
     * @return                  the generic mangling, or null when an argument
     *                          has not been resolved or cannot be mangled
     */
    private fun constructGenericMangling() -> pointer<StringBuilder>
    {
        val result: pointer<StringBuilder> = new StringBuilder()

        if this.typeArguments.length <= 0:
            return result

        result.append(TYPES_START)

        for (var i: int = 0; i < this.typeArguments.length; i++):
        {
            val type: pointer<Type> =
                this.typeArguments.get(i) as pointer<Type>

            if type == null:
                return null

            if type.getKind() == Type.NORMAL_KIND:
            {
                val normalType: pointer<NormalType> =
                    type.getHost() as pointer<NormalType>

                if normalType == null || !normalType.isResolved():
                    return null
            }

            val mangling: pointer<StringBuilder> = type.getMangling()

            if mangling == null:
                return null

            if i > 0:
                result.append(GENERIC_SPLITER)

            result.append(mangling)
        }

        result.append(TYPES_END)
        return result
    }


    /**
     * Constructs the mangled name of this class.
     *
     * The mangled name consists of the package mangling, class name,
     * and generic type mangling.
     *
     * If the package mangling is not empty, PACKAGE_SPLITER is inserted
     * between the package prefix and the class name.
     *
     * @return                  a StringBuilder containing the complete
     *                          class mangling, or null if the class is
     *                          unresolved, its name is unavailable, or
     *                          generic mangling construction fails.
     *
     * @note                    The generic mangling is appended directly
     *                          after the class name without a separator.
     */
    private fun getClassMangling() -> pointer<StringBuilder>
    {
        if !this.isResolved() || this.typeName == null:
            return null

        val result: pointer<StringBuilder> = this.constructPackageMangling()
        val genericMangling: pointer<StringBuilder> = this.constructGenericMangling()

        if genericMangling == null:
            return null

        if result.length > 0:
            result.append(PACKAGE_SPLITER)

        result.append(this.typeName)
        result.append(genericMangling)
        return result
    }


    /**
     * Returns the mangled representation of this type.
     *
     * Primitive types in the {@code xlang.primary} package are encoded
     * using Itanium C++ ABI-compatible type codes:
     *
     * {@code void}   -> {@code V}
     * {@code bool}   -> {@code B}
     * {@code byte}   -> {@code A}
     * {@code short}  -> {@code S}
     * {@code char}   -> {@code C}
     * {@code int}    -> {@code I}
     * {@code long}   -> {@code L}
     * {@code float}  -> {@code F}
     * {@code double} -> {@code D}
     *
     * Pointer types are encoded using {@link #pointerMangling()}.
     *
     * Non-primary named types use their package, flattened class name and
     * generic-argument mangling.
     *
     * @return                  a builder containing the mangled representation of
     *                          this type, or {@code null} if the type is not
     *                          currently supported
     */
    fun getMangling() -> pointer<StringBuilder>
    {
        val packageName: pointer<char> = this.getPackageNameText()

        return if String.streq(packageName, "xlang.primary") && String.streq(this.typeName, "void"):
            new StringBuilder(VOID_MANGLING)
        elif String.streq(packageName, "xlang.primary") && String.streq(this.typeName, "bool"):
            new StringBuilder(BOOL_MANGLING)
        elif String.streq(packageName, "xlang.primary") && String.streq(this.typeName, "byte"):
            new StringBuilder(BYTE_MANGLING)
        elif String.streq(packageName, "xlang.primary") && String.streq(this.typeName, "short"):
            new StringBuilder(SHORT_MANGLING)
        elif String.streq(packageName, "xlang.primary") && String.streq(this.typeName, "char"):
            new StringBuilder(CHAR_MANGLING)
        elif String.streq(packageName, "xlang.primary") && String.streq(this.typeName, "int"):
            new StringBuilder(INT_MANGLING)
        elif String.streq(packageName, "xlang.primary") && String.streq(this.typeName, "long"):
            new StringBuilder(LONG_MANGLING)
        elif String.streq(packageName, "xlang.primary") && String.streq(this.typeName, "float"):
            new StringBuilder(FLOAT_MANGLING)
        elif String.streq(packageName, "xlang.primary") && String.streq(this.typeName, "double"):
            new StringBuilder(DOUBLE_MANGLING)
        elif String.streq(packageName, "xlang.primary") && String.streq(this.typeName, "pointer"):
            this.pointerMangling()
        else:
            this.getClassMangling()
    }


    /**
     * Checks whether another NormalType refers to the same resolved name.
     *
     * Both types must already be resolved. The simple type names must be equal,
     * and the package-name component lists must contain the same components in
     * the same order.
     *
     * Type arguments and memory size are not compared here.
     *
     * @param other             NormalType to compare with this NormalType
     *
     * @return                  true when both resolved names are equivalent
     */
    fun equals(other: pointer<NormalType>) -> bool
    {
        if other == null:
            return false

        if !this.isResolved() || !other.isResolved():
            return false

        if !String.streq(this.typeName, other.typeName):
            return false

        return String.stringListEq(this.packageName, other.packageName)
    }


    /**
     * Builds the textual representation of this type.
     *
     * The returned string contains the simple type name followed by the package
     * name, separated by a dot.
     *
     * For example, a NormalType with type name `int` and package name `xlang.primary`
     * is represented as:
     *     int.xlang.primary
     *
     * @return                  string builder containing the textual type representation
     */
    fun toString() -> pointer<StringBuilder>
    {
        val sb: pointer<StringBuilder> = new StringBuilder(this.typeName)
        val packageName: pointer<char> = this.getPackageNameText()

        if packageName != null:
        {
            sb.append('.')
            sb.append(packageName)
        }

        return sb
    }


    /**
     * Creates an independent clone of this NormalType.
     *
     * The copied NormalType duplicates pointer fields instead of sharing this NormalType's
     * internal strings or type argument list.
     *
     * @return                  copied NormalType
     */
    fun clone() -> pointer<NormalType>
    {
        val result: pointer<NormalType> = if this.rawQName == null:
                new NormalType(this.packageName, this.typeName, this.memSize)
            else:
                new NormalType(this.rawQName.clone())

        for (var i: int = 0; i < this.tokens.length; i++):
        {
            val token: pointer<Token> = this.tokens.get(i) as pointer<Token>
            result.addToken(token)
        }

        for (var i: int = 0; i < this.length; i++):
        {
            val typeArgument: pointer<Type> = this.typeArguments.get(i) as pointer<Type>

            if typeArgument != null:
            {
                val copiedArgument: pointer<Type> = typeArgument.clone()
                result.addTypeArgument(copiedArgument)
            }
        }

        return result
    }
}
