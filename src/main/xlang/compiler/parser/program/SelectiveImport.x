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

import xlang.compiler.type.Type
import xlang.lexer.Token
import xlang.lexer.TokenPosition
import xlang.util.ArrayList
import xlang.util.string.StringBuilder


/**
 * Represents a symbol imported through a selective import declaration.
 *
 * <p>Planned matching rules for selective imports
 * <pre>
 * | Syntax       | Name | Kind     | Type or signature |
 * |--------------|------|----------|-------------------|
 * | *            | Any  | Any      | Any               |
 * | pi           | pi   | Any      | Any               |
 * | pi: *        | pi   | Variable | Any type          |
 * | pi(*)        | pi   | Function | Any signature     |
 * | pi()         | pi   | Function | No parameters     |
 * | pi(int, int) | pi   | Function | Exactly two ints  |
 * </pre>
 *
 * <p>A bare name matches all importable variables and function overloads
 * with that name. The standalone wildcard belongs to {@code SelectiveImports}.
 *
 * TODO: Extend the parser and update semantic analysis for these import forms.
 * In {@code TypeBind}, resolve only explicitly specified types.
 * In {@code SelectiveImportBind}, match bare names against both member kinds
 * and expand {@code pi: *} and {@code pi(*)} by kind. Keep {@code pi(*)}
 * distinct from the zero-parameter signature {@code pi()}.
 *
 * <p>The parameter-type collection is normalized to an empty
 * {@code ArrayList} when no collection is supplied.
 *
 * <p>The symbol name and alias name are stored by reference and are not copied
 * or duplicated by this structure.
 */
struct ImportedSymbol
{
    // Identifies an imported variable.
    private static val VARIABLE_KIND: int = 1

    // Identifies an imported function.
    private static val FUNCTION_KIND: int = 2


    /**
     * Creates an imported function descriptor.
     *
     * <p>The resulting object is marked with {@code FUNCTION_KIND}.
     *
     * <p>The supplied function name and alias name are stored directly and are not
     * copied or duplicated.
     *
     * <p>If {@code parameterTypes} is {@code null}, the private constructor
     * normalizes it to a newly allocated empty {@code ArrayList} capable of storing
     * {@code Type} entries.
     *
     * <p>Otherwise, the supplied parameter-type collection is stored directly and
     * is not copied or cloned.
     *
     * @param name              a pointer to the null-terminated original function
     *                          name
     * @param parameterTypes    a pointer to the ordered parameter-type collection,
     *                          or {@code null} if no parameter types are available
    * @param aliasName         a pointer to the optional null-terminated alias, or
    *                          {@code null} if no alias is specified
    *
    * @return                  a newly created imported-symbol descriptor
    *                          representing a function
    */
    static fun fromFunction(name: pointer<char>, parameterTypes: pointer<ArrayList>, aliasName: pointer<char>) -> pointer<ImportedSymbol> =
        new ImportedSymbol(FUNCTION_KIND, name, parameterTypes, aliasName)


    /**
     * Creates an imported variable descriptor.
     *
     * <p>The resulting object is marked with {@code VARIABLE_KIND}.
     *
     * <p>The supplied variable name and alias name are stored directly and are not
     * copied or duplicated.
     *
     * <p>An imported variable does not require function parameter types. A
     * {@code null} parameter-type collection is therefore passed to the private
     * constructor, which normalizes it to an empty {@code ArrayList}.
     *
     * @param name              a pointer to the null-terminated original variable
     *                          name
     * @param aliasName         a pointer to the optional null-terminated alias, or
     *                          {@code null} if no alias is specified
     *
     * @return                  a newly created imported-symbol descriptor
     *                          representing a variable
     */
    static fun fromVariable(name: pointer<char>, aliasName: pointer<char>) -> pointer<ImportedSymbol> =
        new ImportedSymbol(VARIABLE_KIND, name, null, aliasName)


    /**
    * The discriminator identifying the kind of imported symbol represented by
    * this object.
    *
    * <p>The value is {@code VARIABLE_KIND}, {@code FUNCTION_KIND}, or
    * {@code UNKNOWN_KIND}.
    *
    * <p>The field is initialized exclusively by the private constructor and is
    * therefore determined by the factory method used to create the object.
    */
    private var kind: int

    /**
     * The original name of the imported function.
     *
     * <p>The character pointer is stored directly and is not duplicated by the
     * constructor.
     */
    private var name: pointer<char>

    /**
     * The ordered collection of parameter types identifying the imported
     * function signature.
     *
     * <p>The collection is normalized to an empty list when a {@code null}
     * value is supplied to the constructor.
     */
    private var parameterTypes: pointer<ArrayList>

    /**
     * The optional alias assigned to the imported function.
     *
     * <p>A {@code null} value indicates that the function is imported without an
     * explicit alias.
     *
     * <p>The alias character pointer is stored directly and is not duplicated.
     */
    private var aliasName: pointer<char>

    // Stores symbol-name and punctuation tokens outside the parameter types.
    private var extraTokens: pointer<ArrayList>


    /**
     * Creates an imported-symbol descriptor with the specified kind, name,
     * parameter types, and optional alias.
     *
     * <p>This constructor is private so callers must create imported symbols through
     * {@code fromFunction()}, {@code fromVariable()}, or {@code fromUnknown()}.
     * Each factory sets the kind for its import form.
     *
     * <p>The supplied name and alias name are stored directly and are not copied or
     * duplicated.
     *
     * <p>If {@code parameterTypes} is {@code null}, a new empty
     * {@code ArrayList} capable of storing {@code Type} entries is allocated.
     * Otherwise, the supplied collection is stored directly and is not copied or
     * cloned.
     *
     * <p>For function imports, {@code parameterTypes} describes the ordered
     * parameter types used to identify the imported function.
     *
     * <p>For variable imports, the parameter-type collection is normally empty and
     * has no semantic meaning.
     *
     * @param kind              the imported-symbol kind discriminator
     * @param name              a pointer to the null-terminated original symbol
     *                          name
     * @param parameterTypes    a pointer to the ordered function parameter-type
     *                          collection, or {@code null} to create an empty list
     * @param aliasName         a pointer to the optional null-terminated alias, or
     *                          {@code null} if no alias is specified
     */
    private constructor(kind: int, name: pointer<char>,
        parameterTypes: pointer<ArrayList>, aliasName: pointer<char>
    )
    {
        this.kind = kind
        this.name = name
        
        this.parameterTypes =
            if parameterTypes == null:
                new ArrayList(sizeof(Type))
            else:
                parameterTypes

        this.aliasName = aliasName
        this.extraTokens = new ArrayList(sizeof(Token))
    }


    /**
     * Checks whether this member represents a function.
     *
     * @return                  true if the member kind is FUNCTION_KIND;
     *                          false otherwise.
     */
    fun isFunction() -> bool = this.kind == FUNCTION_KIND


    /**
     * Checks whether this member represents a variable.
     *
     * @return                  true if the member kind is VARIABLE_KIND;
     *                          false otherwise.
     */
    fun isVariable() -> bool = this.kind == VARIABLE_KIND


    /**
     * Returns the original name of the imported function.
     *
     * <p>The returned pointer refers directly to the internally stored character
     * sequence and is not duplicated or cloned.
     *
     * <p>The result may be {@code null} if the imported-function descriptor was
     * created without a valid function name.
     *
     * @return                  a pointer to the internally stored function name,
     *                          or {@code null} if no name is available
     */
    fun getName() -> pointer<char> = this.name


    /**
     * Returns the parameter-type collection associated with this imported
     * function.
     *
     * <p>The returned pointer refers directly to the internally stored
     * {@code ArrayList}. The collection is not copied or cloned.
     *
     * <p>Because the constructor normalizes a {@code null} parameter-type
     * collection to an empty list, this method normally returns a valid
     * {@code ArrayList}.
     *
     * <p>Modifications performed through the returned collection affect the same
     * parameter-type list referenced internally by this
     * {@code ImportedSymbol}.
     *
     * @return                  a pointer to the internally stored parameter-type
     *                          collection
     */
    fun getParameterTypes() -> pointer<ArrayList> = this.parameterTypes


    /**
     * Returns the alias assigned to this imported function.
     *
     * <p>The returned pointer refers directly to the internally stored character
     * sequence and is not duplicated or cloned.
     *
     * <p>The result is {@code null} when the function was imported without an
     * alias.
     *
     * @return                  a pointer to the internally stored alias name, or
     *                          {@code null} if no alias is specified
     */
    fun getAliasName() -> pointer<char> = this.aliasName


    /**
     * Returns the symbol name, function parameter types, and optional alias.
     *
     * @return                  a new builder containing the symbol's textual representation
     */
    fun toString(containAs: bool) -> pointer<StringBuilder>
    {
        val result: pointer<StringBuilder> = new StringBuilder()

        if this.name != null:
            result.append(this.name)

        if this.kind == FUNCTION_KIND:
        {
            result.append('(')

            for (var i: int = 0; i < this.parameterTypes.length; i++):
            {
                if i > 0:
                    result.append(", ")

                val type: pointer<Type> = this.parameterTypes.get(i) as pointer<Type>

                if type != null:
                    result.append(type.toString())
            }

            result.append(')')
        }

        if containAs && this.aliasName != null:
        {
            result.append(" as ")
            result.append(this.aliasName)
        }

        return result
    }


    /**
     * Appends a syntax token belonging to this imported symbol.
     *
     * @return                  this imported symbol
     */
    fun addExtraToken(token: pointer<Token>) -> pointer<ImportedSymbol>
    {
        if token != null:
            this.extraTokens.push(token)

        return this
    }


    /**
     * Collects this symbol's syntax tokens and parameter-type tokens in source order.
     *
     * The enclosing import declaration's tokens are not included.
     *
     * @return                  a new token list sorted by source position
     */
    fun getAllTokens() -> pointer<ArrayList>
    {
        val result: pointer<ArrayList> = this.extraTokens.clone()

        for (var i: int = 0; i < this.parameterTypes.length; i++):
        {
            val type: pointer<Type> = this.parameterTypes.get(i) as pointer<Type>

            if type != null:
                result.pushAll(type.getAllTokens())
        }

        result.setComparator(TokenPosition.compareToken)
        result.sort()
        return result
    }
}


/**
 * Represents a selective import declaration.
 *
 * <p>A {@code SelectiveImports} associates a qualified namespace or declaration
 * name with an ordered collection of specific members to import from that
 * target.
 *
 * <p>Each imported member is represented by an {@code ImportedSymbol}
 * object, allowing the selective import to retain the original member name,
 * parameter-type signature, and optional alias information.
 *
 * <p>The qualified name is stored by reference. The imported-member
 * collection is also stored directly when supplied, while a missing collection
 * is normalized to an empty {@code ArrayList}.
 */
struct SelectiveImports
{
    // Indicates that only explicitly specified symbols are imported.
    private static var CERTAIN_KIND: int = 0

    // Indicates that all applicable symbols are imported.
    private static var ALL_KIND: int = 1


    /**
     * Creates a selective-import declaration that imports only the explicitly
     * specified symbols.
     *
     * <p>The supplied qualified name and imported-symbol collection are stored by
     * reference and are not copied or cloned.
     *
     * <p>If {@code importedMembers} is {@code null}, the created declaration
     * contains a new empty imported-symbol collection.
     * 
     * @param qualifiedName     a pointer to the qualified import target, or
     *                          {@code null} if no target name is available
     * @param importedMembers   a pointer to the explicitly imported symbols, or
     *                          {@code null} to create an empty collection
     *
     * @return                   a pointer to the newly created selective import
     */
    static fun fromCertain(
        qualifiedName: pointer<QualifiedName>, importedMembers: pointer<ArrayList>
    ) -> pointer<SelectiveImports> =
        new SelectiveImports(qualifiedName, CERTAIN_KIND, importedMembers)


    /**
     * Creates a selective-import declaration that imports all applicable symbols
     * from the specified qualified target.
     *
     * <p>The supplied qualified name is stored by reference and is not copied or
     * cloned.
     *
     * @param qualifiedName     a pointer to the qualified import target, or
     *                          {@code null} if no target name is available
     *
     * @return                  a pointer to the newly created all-symbol import
     */
    static fun fromAll(qualifiedName: pointer<QualifiedName>) -> pointer<SelectiveImports> =
        new SelectiveImports(qualifiedName, ALL_KIND, null)


    /**
     * The kind of this selective import declaration.
     *
     * <p>The value is typically either {@link #CERTAIN_KIND}, indicating that
     * only explicitly specified symbols are imported, or {@link #ALL_KIND},
     * indicating that all applicable symbols are imported.
     */
    private var type: int

    /**
     * The qualified name identifying the namespace or declaration from which
     * members are selectively imported.
     *
     * <p>The object is stored by reference and is not copied or cloned by the
     * constructor.
     */
    private var qualifiedName: pointer<QualifiedName>

    /**
     * The ordered collection of functions and variables selected for import.
     *
     * <p>The collection is normalized to an empty list when no imported-member
     * collection is supplied to the constructor.
     */
    private var importedMembers: pointer<ArrayList>

    /**
     * Indicates whether this import declaration has been resolved.
     *
     * Copies of the same ImportDeclaration share this resolution
     * state through their common host, ensuring that resolution
     * updates are visible to all associated copies.
     */
    private var resolved: bool


    /**
     * Creates a selective-import declaration with the specified qualified name,
     * import kind, and imported-symbol collection.
     *
     * <p>The supplied qualified name is stored by reference and is not copied or
     * cloned.
     *
     * <p>If {@code importedMembers} is {@code null}, a new empty
     * {@code ArrayList} capable of storing {@code ImportedSymbol} entries is
     * allocated. Otherwise, the supplied list is stored directly and is not
     * copied or cloned.
     *
     * @param qualifiedName     a pointer to the qualified import target, or
     *                          {@code null} if no target name is available
     * @param type              the import kind, typically
     *                          {@link #CERTAIN_KIND} or {@link #ALL_KIND}
     * @param importedMembers
     *                          a pointer to the imported-symbol collection, or
     *                          {@code null} to create an empty collection
     */
    private constructor(
        qualifiedName: pointer<QualifiedName>,
        type: int,
        importedMembers: pointer<ArrayList>
    )
    {
        this.qualifiedName = qualifiedName
        this.type = type
        this.importedMembers = if importedMembers == null:
                new ArrayList(sizeof(ImportedSymbol))
            else:
                importedMembers
        this.resolved = false
    }


    /**
     * Checks whether this imported symbol has been resolved.
     *
     * @return                  true if the symbol is marked as resolved;
     *                          false otherwise.
     */
    fun isResolved() -> bool = this.resolved


    /**
    * Marks this imported symbol as resolved.
    *
    * Sets the resolution state to true, indicating that the
    * symbol has been successfully resolved.
    *
    * @note                    This method only updates the resolution state
    *                          and does not perform symbol resolution itself.
    */
    fun markResolved()
    {
        this.resolved = true
    }


    /**
     * Returns whether this declaration imports every symbol from its target.
     *
     * @return                  true for an all-symbol selective import;
     *                          otherwise, false
     */
    fun isAll() -> bool = this.type == ALL_KIND


    /**
     * Returns the qualified name associated with this selective import.
     *
     * <p>The returned pointer refers directly to the internally stored
     * {@code QualifiedName} object and is not copied or cloned.
     *
     * <p>The result may be {@code null} if the selective import was constructed
     * without a valid qualified name.
     *
     * @return                  a pointer to the internally stored qualified name,
     *                          or {@code null} if no name is available
     */
    fun getQualifiedName() -> pointer<QualifiedName> = this.qualifiedName


    /**
     * Returns only the function members selected for import, in their original order.
     *
     * A new list stores copies of the matching ImportedSymbol records. Changing
     * this list does not change the internal member collection.
     *
     * @return                  a new function-member list, or an empty list when none match
     */
    fun getImportedFunctions() -> pointer<ArrayList>
    {
        val result: pointer<ArrayList> = new ArrayList(sizeof(ImportedSymbol))

        for (var i: int = 0; i < this.importedMembers.length; i++):
        {
            val member: pointer<ImportedSymbol> = this.importedMembers.get(i) as pointer<ImportedSymbol>

            if member != null && member.isFunction():
                result.push(member)
        }

        return result
    }


    /**
     * Returns only the variable members selected for import, in their original order.
     *
     * A new list stores copies of the matching ImportedSymbol records. Changing
     * this list does not change the internal member collection.
     *
     * @return                  a new variable-member list, or an empty list when none match
     */
    fun getImportedVariable() -> pointer<ArrayList>
    {
        val result: pointer<ArrayList> = new ArrayList(sizeof(ImportedSymbol))

        for (var i: int = 0; i < this.importedMembers.length; i++):
        {
            val member: pointer<ImportedSymbol> = this.importedMembers.get(i) as pointer<ImportedSymbol>

            if member != null && member.isVariable():
                result.push(member)
        }

        return result
    }
}
