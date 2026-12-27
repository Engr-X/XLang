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
import xlang.parser.ParserUtil
import xlang.util.ArrayList
import xlang.util.Memory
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
     * Builds selected components of a qualified type name.
     *
     * <p>For {@code xlang.collections.Map<int, double>.Entry<int, double>},
     * the arguments produce the following names:</p>
     *
     * <pre>
     * false, false, false -> [Entry]
     * false, false, true  -> [Entry?I..D~]
     * false, true,  false -> [Map?I..D~$Entry]
     * false, true,  true  -> [Map?I..D~$Entry?I..D~]
     * true,  false, false -> [xlang, collections]
     * true,  false, true  -> [xlang, collections]
     * true,  true,  false -> [xlang, collections, Map?I..D~$Entry]
     * true,  true,  true  -> [xlang, collections, Map?I..D~$Entry?I..D~]
     * </pre>
     *
     * <p>Outer classes always include their generic arguments. The
     * {@code containGeneric} flag controls only the current class.</p>
     *
     * @param packagePath         package-name components
     * @param classPath           mangled outer-to-inner class-name components
     * @param containPackage      whether package-name components are included
     * @param containOuterClass   whether the class path is included
     * @param containGeneric      whether the current class keeps its generic arguments
     *
     * @return                    selected name components
     */
    static fun buildName(
        packagePath: pointer<ArrayList>,
        classPath: pointer<ArrayList>,
        containPackage: bool,
        containOuterClass: bool,
        containGeneric: bool
    ) -> pointer<ArrayList>
    {
        val result: pointer<ArrayList> = if containPackage && packagePath != null:
                packagePath.clone()
            else:
                new ArrayList(sizeof(pointer<char>))

        if classPath == null || classPath.length <= 0:
            return result

        val typePath: pointer<StringBuilder> = new StringBuilder()
        val lastClassIndex: int = classPath.length - 1
        val startIndex: int = if containOuterClass: 0 else: lastClassIndex

        if containPackage && !containOuterClass:
            return result

        for (var i: int = startIndex; i < classPath.length; i++):
        {
            val className: pointer<pointer<char>> = classPath.get(i) as pointer<pointer<char>>

            if className == null || className.deref == null:
                continue

            if typePath.length > 0:
                typePath.append(NAME_SPLITER)

            if i < lastClassIndex || containGeneric:
                typePath.append(className.deref)
            else:
            {
                val genericStart: int =
                    String.strstr(className.deref, TYPES_START, false)

                if genericStart < 0:
                    typePath.append(className.deref)
                else:
                {
                    for (var nameIndex: int = 0; nameIndex < genericStart; nameIndex++):
                        typePath.append(className.deref[nameIndex])
                }
            }
        }

        if typePath.length <= 0:
            return result

        val name: pointer<char> = typePath.getText()
        result.push(name.ref)
        return result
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
    static fun resolved(
        packagePath: pointer<char>,
        classPath: pointer<char>,
        memSize: int
    ) -> pointer<NormalType> = new NormalType(
            null,
            String.split(packagePath, PACKAGE_SPLITER),
            String.split(classPath, NAME_SPLITER),
            true,
            memSize
        )


    /**
     * Creates a resolved normal type using the specified package path,
     * class path, and memory size.
     *
     * The package and class paths are provided as ordered collections
     * of name components, so no additional string splitting is required.
     *
     * The type is marked as resolved during construction.
     *
     * @param packagePath       the package name components of the type.
     * @param classPath         the class path components, including the
     *                          enclosing classes and the type name.
     * @param memSize           the runtime memory size in bytes.
     *
     * @return                  a newly created resolved {@link NormalType}.
     *
     * @note                    The supplied path collections are stored
     *                          directly without being copied or cloned.
     */
    static fun resolved(
        packagePath: pointer<ArrayList>,
        classPath: pointer<ArrayList>,
        memSize: int
    ) -> pointer<NormalType> =
        new NormalType(null, packagePath, classPath, true, memSize)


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
    static fun unresolved(qname: pointer<ArrayList>) -> pointer<NormalType> =
        new NormalType(qname, null, null, false, -1)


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


    // Defines the package name containing all built-in primary types.
    private static val PRIMARY_PACKAGE: pointer<char> = "xlang.primary"

    // Defines the name of the built-in void type.
    private static val VOID_TYPE_NAME: pointer<char> = "void"

    // Defines the name of the built-in boolean type.
    private static val BOOL_TYPE_NAME: pointer<char> = "bool"

    // Defines the name of the built-in character type.
    private static val CHAR_TYPE_NAME: pointer<char> = "char"

    // Defines the name of the built-in byte type.
    private static val BYTE_TYPE_NAME: pointer<char> = "byte"

    // Defines the name of the built-in short integer type.
    private static val SHORT_TYPE_NAME: pointer<char> = "short"

    // Defines the name of the built-in integer type.
    private static val INT_TYPE_NAME: pointer<char> = "int"

    // Defines the name of the built-in long integer type.
    private static val LONG_TYPE_NAME: pointer<char> = "long"

    // Defines the name of the built-in single-precision floating-point type.
    private static val FLOAT_TYPE_NAME: pointer<char> = "float"

    // Defines the name of the built-in double-precision floating-point type.
    private static val DOUBLE_TYPE_NAME: pointer<char> = "double"

    // Defines the name of the built-in pointer type.
    private static val POINTER_TYPE_NAME: pointer<char> = "pointer"

    // Defines the fully qualified name of the built-in void type.
    static val VOID_FULL_NAME: pointer<char> =
        new StringBuilder(PRIMARY_PACKAGE).append(".").append(VOID_TYPE_NAME).getText()

    // Defines the fully qualified name of the built-in boolean type.
    static val BOOL_FULL_NAME: pointer<char> =
        new StringBuilder(PRIMARY_PACKAGE).append(".").append(BOOL_TYPE_NAME).getText()

    // Defines the fully qualified name of the built-in character type.
    static val CHAR_FULL_NAME: pointer<char> =
        new StringBuilder(PRIMARY_PACKAGE).append(".").append(CHAR_TYPE_NAME).getText()

    // Defines the fully qualified name of the built-in byte type.
    static val BYTE_FULL_NAME: pointer<char> =
        new StringBuilder(PRIMARY_PACKAGE).append(".").append(BYTE_TYPE_NAME).getText()

    // Defines the fully qualified name of the built-in short integer type.
    static val SHORT_FULL_NAME: pointer<char> =
        new StringBuilder(PRIMARY_PACKAGE).append(".").append(SHORT_TYPE_NAME).getText()

    // Defines the fully qualified name of the built-in integer type.
    static val INT_FULL_NAME: pointer<char> =
        new StringBuilder(PRIMARY_PACKAGE).append(".").append(INT_TYPE_NAME).getText()

    // Defines the fully qualified name of the built-in long integer type.
    static val LONG_FULL_NAME: pointer<char> =
        new StringBuilder(PRIMARY_PACKAGE).append(".").append(LONG_TYPE_NAME).getText()

    // Defines the fully qualified name of the built-in float type.
    static val FLOAT_FULL_NAME: pointer<char> =
        new StringBuilder(PRIMARY_PACKAGE).append(".").append(FLOAT_TYPE_NAME).getText()

    // Defines the fully qualified name of the built-in double type.
    static val DOUBLE_FULL_NAME: pointer<char> =
        new StringBuilder(PRIMARY_PACKAGE).append(".").append(DOUBLE_TYPE_NAME).getText()

    // Defines the fully qualified base name of the built-in pointer type.
    static val POINTER_FULL_NAME: pointer<char> =
        new StringBuilder(PRIMARY_PACKAGE).append(".").append(POINTER_TYPE_NAME).getText()


    /**
     * Maps a NormalType host to its built-in conversion function name.
     *
     * The caller must only pass a host that is known to be a NormalType. This
     * helper checks the package name and simple type name, then returns the
     * matching conversion helper used by cast/desugar code, such as `toByte`
     * for `xlang.primary.byte`. Pointer, blob, void and non-primary names
     * intentionally have no conversion helper here and return null.
     *
     * @param host              NormalType host stored inside a Type wrapper
     *
     * @return                  conversion function name, or null when absent
     */
    static fun normalTypeFunction(host: pointer<*>) -> pointer<char>
    {
        val type: pointer<NormalType> = host as pointer<NormalType>
        val typeName: pointer<char> = type.toString().getText()

        return if String.streq(typeName, BOOL_FULL_NAME):
                "toBool"
            elif String.streq(typeName, CHAR_FULL_NAME):
                "toChar"
            elif String.streq(typeName, BYTE_FULL_NAME):
                "toByte"
            elif String.streq(typeName, SHORT_FULL_NAME):
                "toShort"
            elif String.streq(typeName, INT_FULL_NAME):
                "toInt"
            elif String.streq(typeName, LONG_FULL_NAME):
                "toLong"
            elif String.streq(typeName, FLOAT_FULL_NAME):
                "toFloat"
            elif String.streq(typeName, DOUBLE_FULL_NAME):
                "toDouble"
            else: null
    }


    /**
     * Restores a resolved normal type from its mangled representation.
     *
     * Package components are separated by '.', enclosing classes by '$', and
     * generic arguments by '..'. Generic arguments are demangled recursively.
     * The restored type has an unknown memory size of -1.
     */
    static fun demangle(mangled: pointer<char>) -> pointer<NormalType>
    {
        if mangled == null || String.strlen(mangled) <= 0:
            return null

        if String.streq(mangled, VOID_MANGLING):
            return NormalType.voidType()

        if String.streq(mangled, BOOL_MANGLING):
            return NormalType.boolType()

        if String.streq(mangled, BYTE_MANGLING):
            return NormalType.byteType()

        if String.streq(mangled, SHORT_MANGLING):
            return NormalType.shortType()

        if String.streq(mangled, CHAR_MANGLING):
            return NormalType.charType()

        if String.streq(mangled, INT_MANGLING):
            return NormalType.intType()

        if String.streq(mangled, LONG_MANGLING):
            return NormalType.longType()

        if String.streq(mangled, FLOAT_MANGLING):
            return NormalType.floatType()

        if String.streq(mangled, DOUBLE_MANGLING):
            return NormalType.doubleType()

        if String.streq(mangled, POINTER_MANGLING):
            return NormalType.pointerType()

        val mangledLength: int = String.strlen(mangled)
        val firstGeneric: int = String.strstr(mangled, TYPES_START, false)
        val isPointer: bool = firstGeneric == String.strlen(POINTER_MANGLING) &&
            String.strstr(mangled, POINTER_MANGLING, false) == 0
        val prefixLength: int = if firstGeneric < 0: mangledLength else: firstGeneric
        val prefix: pointer<char> =
            Memory.allocMemory((prefixLength + 1) * sizeof(char)) as pointer<char>
        String.substring(prefix, mangled, 0, prefixLength)

        val packagePath: pointer<ArrayList> = String.split(prefix, PACKAGE_SPLITER)
        val outerName: pointer<pointer<char>> = packagePath.pop() as pointer<pointer<char>>

        if outerName == null || outerName.deref == null:
            return null

        val name: pointer<StringBuilder> = new StringBuilder(outerName.deref)

        if firstGeneric >= 0:
            name.append(mangled + firstGeneric)

        val classPath: pointer<ArrayList> = String.split(name.getText(), NAME_SPLITER)

        if classPath.length <= 0:
            return null

        val lastClassIndex: int = classPath.length - 1
        val lastClassSlot: pointer<pointer<char>> =
            classPath.get(lastClassIndex) as pointer<pointer<char>>

        if lastClassSlot == null || lastClassSlot.deref == null:
            return null

        val lastClass: pointer<char> = lastClassSlot.deref
        val genericStart: int = String.strstr(lastClass, TYPES_START, false)
        val genericEnd: int = String.strstr(lastClass, TYPES_END, true)

        if (genericStart < 0) != (genericEnd < 0) ||
            (genericStart >= 0 && genericStart >= genericEnd):
            return null

        if genericStart >= 0:
        {
            val className: pointer<char> =
                Memory.allocMemory((genericStart + 1) * sizeof(char)) as pointer<char>
            String.substring(className, lastClass, 0, genericStart)
            classPath.set(lastClassIndex, className.ref)
        }

        val result: pointer<NormalType> = if isPointer:
                NormalType.resolved(PRIMARY_PACKAGE, POINTER_TYPE_NAME, 8)
            else:
                NormalType.resolved(packagePath, classPath, -1)

        if genericStart < 0:
            return result

        val genericLength: int = genericEnd - genericStart - String.strlen(TYPES_START)
        val genericText: pointer<char> =
            Memory.allocMemory((genericLength + 1) * sizeof(char)) as pointer<char>
        String.substring(
            genericText,
            lastClass,
            genericStart + String.strlen(TYPES_START),
            genericLength)

        val generics: pointer<ArrayList> = String.split(genericText, GENERIC_SPLITER)

        for (var i: int = 0; i < generics.length; i++):
        {
            val generic: pointer<pointer<char>> =
                generics.get(i) as pointer<pointer<char>>

            val type: pointer<NormalType> = if generic == null:
                    null
                else:
                    NormalType.demangle(generic.deref)

            if type == null:
                return null

            result.addTypeArgument(Type.fromNormal(type))
        }

        return result
    }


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
    static fun voidType() -> pointer<NormalType> = NormalType.resolved(PRIMARY_PACKAGE, VOID_TYPE_NAME, 0)


    /**
     * Creates the built-in boolean type descriptor.
     *
     * The memory size is one byte.
     *
     * Boolean values are represented as a single byte value. A value of zero
     * represents false, while any non-zero value represents true.
     */
    static fun boolType() -> pointer<NormalType> = NormalType.resolved(PRIMARY_PACKAGE, BOOL_TYPE_NAME, 1)


    /**
     * Creates the built-in signed char type descriptor.
     *
     * The memory size is one byte.
     *
     * The char type represents an 32-bit signed character value.
     */
    static fun charType() -> pointer<NormalType> = NormalType.resolved(PRIMARY_PACKAGE, CHAR_TYPE_NAME, 8)


    /**
     * Creates the built-in signed byte type descriptor.
     *
     * The memory size is one byte.
     *
     * The byte type represents an 8-bit signed integer value.
     */
    static fun byteType() -> pointer<NormalType> = NormalType.resolved(PRIMARY_PACKAGE, BYTE_TYPE_NAME, 1)


    /**
     * Creates the built-in signed short integer type descriptor.
     *
     * The memory size is two bytes.
     *
     * The short type represents a 16-bit signed integer value.
     */
    static fun shortType() -> pointer<NormalType> = NormalType.resolved(PRIMARY_PACKAGE, SHORT_TYPE_NAME, 2)


    /**
     * Creates the built-in signed integer type descriptor.
     *
     * The memory size is four bytes.
     *
     * The int type represents a 32-bit signed integer value.
     */
    static fun intType() -> pointer<NormalType> = NormalType.resolved(PRIMARY_PACKAGE, INT_TYPE_NAME, 4)


    /**
     * Creates the built-in signed long integer type descriptor.
     *
     * The memory size is eight bytes.
     *
     * The long type represents a 64-bit signed integer value.
     */
    static fun longType() -> pointer<NormalType> = NormalType.resolved(PRIMARY_PACKAGE, LONG_TYPE_NAME, 8)


    /**
     * Creates the built-in single-precision floating-point type descriptor.
     *
     * The memory size is four bytes.
     *
     * The float type follows the IEEE 754 single-precision floating-point format.
     */
    static fun floatType() -> pointer<NormalType> = NormalType.resolved(PRIMARY_PACKAGE, FLOAT_TYPE_NAME, 4)


    /**
     * Creates the built-in double-precision floating-point type descriptor.
     *
     * The memory size is eight bytes.
     *
     * The double type follows the IEEE 754 double-precision floating-point format.
     */
    static fun doubleType() -> pointer<NormalType> = NormalType.resolved(PRIMARY_PACKAGE, DOUBLE_TYPE_NAME, 8)


    /**
     * Creates the built-in pointer type descriptor.
     *
     * The memory size is eight bytes for the current target model.
     *
     * Pointer values store memory addresses and are used to reference objects,
     * structures, functions, or other memory locations.
     */
    static fun pointerType() -> pointer<NormalType> =
        NormalType.resolved(PRIMARY_PACKAGE, POINTER_TYPE_NAME, 8).addTypeArgument(Type.fromNormal(voidType()))


    /* Returns the primitive string type used by the compiler bootstrap stage.
     *
     * Early string is represented as pointer<char>.
     * The pointer size is 8 bytes and points to a null-terminated character array.
     *
     * This is a temporary low-level representation before the standard String type
     * is initialized.
     */
    static fun earlyStringType() -> pointer<NormalType> =
        NormalType.resolved(PRIMARY_PACKAGE, POINTER_TYPE_NAME, 8).addTypeArgument(Type.fromNormal(charType()))

    /**
     * Indicates whether this type has been resolved.
     *
     * True if the type has been successfully resolved;
     * false otherwise.
     */
    private var isResolved: bool

    /**
     * Stores the raw qualified name of this type.
     *
     * The qualified name is represented as an ordered collection of
     * package and class name components, including the enclosing classes
     * and the type name. It is used for type resolution and binding.
     */
    private var rawQName: pointer<ArrayList>

    /**
     * Stores the package path of this type.
     *
     * The path is represented as an ordered collection of package
     * name components, excluding the enclosing class names and type name.
     */
    private var packagePath: pointer<ArrayList>

    /**
     * Stores the class path of this type.
     *
     * The path is represented as an ordered collection of class
     * name components, including the enclosing classes and the type name.
     */
    private var classPath: pointer<ArrayList>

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

    // Stores the runtime memory size in bytes.
    private val memSize: int

    /**
     * Creates a type with the specified package path, class path,
     * resolution state, and memory size.
     *
     * The package and class paths are stored directly without being
     * copied or cloned. The resolution state indicates whether the
     * type has already been resolved.
     *
     * The type argument and token collections are initialized as empty,
     * while the length is initialized to zero.
     *
     * @param packagePath       the package path containing this type.
     * @param classPath         the class path, including the enclosing
     *                          classes and the type name.
     * @param resolved          whether the type has already been resolved.
     * @param memSize           the memory size associated with this type.
     *
     * @note                    The supplied paths are stored by reference
     *                          without being copied or cloned.
     */
    private constructor(
        rawQName: pointer<ArrayList>,
        packagePath: pointer<ArrayList>,
        classPath: pointer<ArrayList>,
        resolved: bool,
        memSize: int
    )
    {
        this.rawQName = rawQName
        this.packagePath = packagePath
        this.classPath = classPath
        this.isResolved = resolved

        this.typeArguments = new ArrayList(sizeof(Type))
        this.tokens = new ArrayList(sizeof(Token))
        this.memSize = memSize
    }


    /**
     * Returns the number of generic type arguments associated with this type.
     *
     * @return the number of generic type arguments.
     */
    fun genericCount() -> int = this.typeArguments.length


    /**
     * Creates a resolved type from the specified package and class paths.
     *
     * The package path identifies the namespace containing the type,
     * while the class path identifies the type and its enclosing classes.
     *
     * The type is marked as resolved. The type argument and token
     * collections are initialized as empty, and the length is set to zero.
     *
     * @param packagePath       the null-terminated package path.
     * @param classPath         the null-terminated class path, including
     *                          the enclosing classes and the type name.
     * @param memSize           the runtime memory size in bytes.
     *
     * @note                    The type is initialized in a resolved state.
     */
    fun update(packagePath: pointer<ArrayList>, classPath: pointer<ArrayList>, memSize: int)
    {
        if packagePath != this.packagePath:
            this.packagePath = packagePath

        if classPath != this.classPath:
            this.classPath = classPath

        this.memSize = memSize
        this.isResolved = true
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
    fun isResolved() -> bool = this.isResolved


    /**
     * Retrieves the name of this resolved normal type.
     *
     * If this type has not yet been resolved, this method returns null.
     *
     * @return                  a pointer to the resolved type name,
     *                          or null if this type is unresolved.
     */
    private fun getResolvedNormalName() -> pointer<char> =
        if this.isResolved(): this.toString().getText() else: null


    /**
     * Checks whether this type represents the resolved built-in void type.
     *
     * @return                  true if this type is xlang.primary.void;
     *                          false otherwise.
     */
    fun isVoid() -> bool = String.streq(this.getResolvedNormalName(), VOID_FULL_NAME)


    /**
     * Checks whether this type represents the resolved built-in boolean type.
     *
     * @return                  true if this type is xlang.primary.bool;
     *                          false otherwise.
     */
    fun isBool() -> bool = String.streq(this.getResolvedNormalName(), BOOL_FULL_NAME)


    /**
     * Checks whether this type represents the resolved built-in character type.
     *
     * @return                  true if this type is xlang.primary.char;
     *                          false otherwise.
     */
    fun isChar() -> bool = String.streq(this.getResolvedNormalName(), CHAR_FULL_NAME)


    /**
     * Checks whether this type represents the resolved built-in byte type.
     *
     * @return                  true if this type is xlang.primary.byte;
     *                          false otherwise.
     */
    fun isByte() -> bool = String.streq(this.getResolvedNormalName(), BYTE_FULL_NAME)


    /**
     * Checks whether this type represents the resolved built-in short integer type.
     *
     * @return                  true if this type is xlang.primary.short;
     *                          false otherwise.
     */
    fun isShort() -> bool = String.streq(this.getResolvedNormalName(), SHORT_FULL_NAME)


    /**
     * Checks whether this type represents the resolved built-in integer type.
     *
     * @return                  true if this type is xlang.primary.int;
     *                          false otherwise.
     */
    fun isInt() -> bool = String.streq(this.getResolvedNormalName(), INT_FULL_NAME)


    /**
     * Checks whether this type represents the resolved built-in long integer type.
     *
     * @return                  true if this type is xlang.primary.long;
     *                          false otherwise.
     */
    fun isLong() -> bool = String.streq(this.getResolvedNormalName(), LONG_FULL_NAME)


    /**
     * Checks whether this type represents the resolved built-in
     * single-precision floating-point type.
     *
     * @return                  true if this type is xlang.primary.float;
     *                          false otherwise.
     */
    fun isFloat() -> bool = String.streq(this.getResolvedNormalName(), FLOAT_FULL_NAME)


    /**
     * Checks whether this type represents the resolved built-in
     * double-precision floating-point type.
     *
     * @return                  true if this type is xlang.primary.double;
     *                          false otherwise.
     */
    fun isDouble() -> bool = String.streq(this.getResolvedNormalName(), DOUBLE_FULL_NAME)


    /**
     * Checks whether this type represents a resolved built-in pointer type.
     *
     * Unlike other built-in type checks, this method performs a prefix
     * comparison to accommodate pointer types with type arguments.
     *
     * @return                  true if the resolved normal type name begins
     *                          with xlang.primary.pointer; false otherwise.
     */
    fun isPointer() -> bool =
        String.strstr(this.getResolvedNormalName(), POINTER_FULL_NAME, false) == 0


    /**
     * Checks whether the full type name matches a built-in primary type.
     *
     * @return                  true for an exact match. Use {@code isPointer()}
     *                          to recognize pointers with type arguments.
     */
    fun isPrimary() -> bool
    {
        val typeName: pointer<char> = this.toString().getText()

        return String.streq(typeName, VOID_FULL_NAME) ||
            String.streq(typeName, BOOL_FULL_NAME) ||
            String.streq(typeName, CHAR_FULL_NAME) ||
            String.streq(typeName, BYTE_FULL_NAME) ||
            String.streq(typeName, SHORT_FULL_NAME) ||
            String.streq(typeName, INT_FULL_NAME) ||
            String.streq(typeName, LONG_FULL_NAME) ||
            String.streq(typeName, FLOAT_FULL_NAME) ||
            String.streq(typeName, DOUBLE_FULL_NAME) ||
            String.streq(typeName, POINTER_FULL_NAME)
    }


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
            this.typeArguments.push(typeArgument)

        return this
    }


    /**
     * Removes all generic type arguments from this type.
     *
     * @return this NormalType instance after removing all type arguments.
     */
    fun removeAllTypeArguments() -> pointer<NormalType>
    {
        this.typeArguments.clear()
        return this
    }


    /**
     * Returns the raw qualified name retained for type binding.
     *
     * <p>The returned list is a clone, so callers may inspect or modify it
     * without changing this type. A resolved type no longer owns a raw
     * qualified name and therefore returns an empty list.</p>
     * eg: com.wangdi.MyClass$innerClass
     *
     * @return                  cloned unresolved qualified-name components
     */
    fun getRawQName() -> pointer<ArrayList> = this.rawQName


    /**
     * Returns the package path of this type.
     *
     * @return the package path as an ArrayList of name components.
     */
    fun getPackage() -> pointer<ArrayList> = this.packagePath


    fun getPackagePath() -> pointer<ArrayList> = this.packagePath


    /**
     * Returns the enclosing class path of this type,
     * excluding the package path and the type's own name.
     *
     * @return the enclosing class path as an ArrayList of name components.
     */
    fun getClassPath() -> pointer<ArrayList> = this.classPath


    /**
     * Returns the runtime memory size in bytes.
     *
     * @return                  runtime memory size in bytes
     */
    fun getMemSize() -> int = this.memSize


    /**
     * Returns the source tokens owned directly by this type layer.
     *
     * <p>Tokens owned by nested type arguments are excluded. Delimiters and
     * separators belonging to the current generic layer remain included. The
     * returned list can be modified without changing this type's collection.</p>
     *
     * @return                  tokens directly owned by this type layer
     */
    fun getOwnToken() -> pointer<ArrayList> = this.tokens.clone()


    /**
     * Collects source tokens owned by this NormalType and all type arguments.
     *
     * @return                  all source tokens belonging to this NormalType tree
     */
    fun getAllTokens() -> pointer<ArrayList>
    {
        val result: pointer<ArrayList> = this.getOwnToken()

        for (var i: int = 0; i < this.typeArguments.length; i++):
        {
            val typeArgument: pointer<Type> =
                this.typeArguments.get(i) as pointer<Type>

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


    fun getTypeArgumentRef(index: int) -> pointer<Type> =
        this.typeArguments.get(index) as pointer<Type>
    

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
        if this.typeArguments.length <= 0:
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
        if !this.isResolved():
            return null

        val result: pointer<StringBuilder> = ParserUtil.qnameToString(
            NormalType.buildName(
                this.packagePath,
                this.classPath,
                true,
                true,
                false))
        val genericMangling: pointer<StringBuilder> = this.constructGenericMangling()

        if result.length <= 0 || genericMangling == null:
            return null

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
        val qualifiedName: pointer<StringBuilder> = ParserUtil.qnameToString(
            NormalType.buildName(
                this.packagePath,
                this.classPath,
                true,
                true,
                false))
        val qualifiedNameText: pointer<char> = qualifiedName.getText()

        return if String.streq(qualifiedNameText, VOID_FULL_NAME):
                new StringBuilder(VOID_MANGLING)
            elif String.streq(qualifiedNameText, BOOL_FULL_NAME):
                new StringBuilder(BOOL_MANGLING)
            elif String.streq(qualifiedNameText, BYTE_FULL_NAME):
                new StringBuilder(BYTE_MANGLING)
            elif String.streq(qualifiedNameText, SHORT_FULL_NAME):
                new StringBuilder(SHORT_MANGLING)
            elif String.streq(qualifiedNameText, CHAR_FULL_NAME):
                new StringBuilder(CHAR_MANGLING)
            elif String.streq(qualifiedNameText, INT_FULL_NAME):
                new StringBuilder(INT_MANGLING)
            elif String.streq(qualifiedNameText, LONG_FULL_NAME):
                new StringBuilder(LONG_MANGLING)
            elif String.streq(qualifiedNameText, FLOAT_FULL_NAME):
                new StringBuilder(FLOAT_MANGLING)
            elif String.streq(qualifiedNameText, DOUBLE_FULL_NAME):
                new StringBuilder(DOUBLE_MANGLING)
            elif String.streq(qualifiedNameText, POINTER_FULL_NAME):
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
     * Type arguments are compared recursively. Memory size is not compared.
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

        if !String.stringListEq(this.packagePath, other.packagePath) ||
            !String.stringListEq(this.classPath, other.classPath) ||
            this.typeArguments.length != other.typeArguments.length:
            return false

        for (var i: int = 0; i < this.typeArguments.length; i++):
        {
            val left: pointer<Type> =
                this.typeArguments.get(i) as pointer<Type>
            val right: pointer<Type> =
                other.typeArguments.get(i) as pointer<Type>

            if left == null || right == null:
            {
                if left != right:
                    return false

                continue
            }

            if !left.equals(right):
                return false
        }

        return true
    }


    /**
     * Builds a human-readable representation of this type.
     *
     * For example, a nested generic type is represented as
     * {@code com.wangdi.Map$Entry<xlang.primary.int, xlang.primary.double>}.
     *
     * @return                  string builder containing the readable type name
     */
    fun toString() -> pointer<StringBuilder>
    {
        val result: pointer<StringBuilder> = if this.isResolved:
                ParserUtil.qnameToString(NormalType.buildName(
                    this.packagePath,
                    this.classPath,
                    true,
                    true,
                    false))
            else:
                ParserUtil.qnameToString(this.rawQName)

        if this.typeArguments.length <= 0:
            return result

        result.append('<')

        for (var i: int = 0; i < this.typeArguments.length; i++):
        {
            if i > 0:
                result.append(", ")

            val typeArgument: pointer<Type> = this.getTypeArgumentRef(i)

            if typeArgument != null:
                result.append(typeArgument.toString())
        }

        result.append('>')
        return result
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
        val rawQName: pointer<ArrayList> = if this.rawQName == null:
                null
            else:
                this.rawQName.clone()
        val packagePath: pointer<ArrayList> = if this.packagePath == null:
                null
            else:
                this.packagePath.clone()
        val classPath: pointer<ArrayList> = if this.classPath == null:
                null
            else:
                this.classPath.clone()
        val result: pointer<NormalType> = new NormalType(
            rawQName,
            packagePath,
            classPath,
            this.isResolved,
            this.memSize)

        for (var i: int = 0; i < this.tokens.length; i++):
        {
            val token: pointer<Token> = this.tokens.get(i) as pointer<Token>
            result.addToken(token)
        }

        for (var i: int = 0; i < this.typeArguments.length; i++):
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
