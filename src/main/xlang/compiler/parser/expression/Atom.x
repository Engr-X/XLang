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

package xlang.compiler.parser.expression

import xlang.lexer.Token
import xlang.util.ArrayList
import xlang.util.Memory
import xlang.util.TypeConvert
import xlang.util.string.String
import xlang.util.string.StringBuilder


/**
 * Represents an atomic expression.
 *
 * <p>An {@code Atom} is one of the smallest expression units recognized by the
 * expression parser. It may represent a literal value, an identifier, or another
 * atomic construct such as a statement expression.
 *
 * <p>The atom stores the tokens that produced it together with a kind identifier
 * describing how those tokens should be interpreted.
 *
 * <p>For simple literal atoms, {@code simpleInfer()} can determine the
 * corresponding built-in type without requiring further semantic analysis.
 */
struct Atom
{
    // Identifies the {@code null} literal.
    private static val NULL_IMM_KIND: int = 0

    // Identifies a boolean literal.
    private static val BOOL_IMM_KIND: int = 1

    // Identifies a character literal.
    private static val CHAR_IMM_KIND: int = 2

    // Identifies an integer literal.
    private static val INTEGER_IMM_KIND: int = 3

    // Identifies a long integer literal.
    private static val LONG_IMM_KIND: int = 4

    // Identifies a single-precision floating-point literal.
    private static val FLOAT_IMM_KIND: int = 5

    // Identifies a double-precision floating-point literal.
    private static val DOUBLE_IMM_KIND: int = 6

    // Identifies a string literal.
    private static val STRING_IMM_KIND: int = 7

    // Identifies an identifier atom.
    private static val IDENTIFIER_KIND: int = 8

    /**
     * Identifies an atom representing a resolved class reference.
     *
     * The atom's content stores a pointer to a ClassRef instance
     * encoded as a long value.
     */
    private static val CLASS_REF_KIND: int = 9


    /**
     * Creates an atom representing a null literal.
     *
     * @param tokens            a pointer to the associated token collection.
     * @return                  a newly allocated null immediate atom.
     */
    static fun fromNull(tokens: pointer<ArrayList>) -> pointer<Atom> =
        new Atom(NULL_IMM_KIND, null as long, tokens)


    /**
     * Creates an atom representing the boolean literal true.
     *
     * @param tokens            a pointer to the associated token collection.
     * @return                  a newly allocated boolean immediate atom.
     */
    static fun fromTrue(tokens: pointer<ArrayList>) -> pointer<Atom> =
        new Atom(BOOL_IMM_KIND, true as long, tokens)


    /**
     * Creates an atom representing the boolean literal false.
     *
     * @param tokens            a pointer to the associated token collection.
     * @return                  a newly allocated boolean immediate atom.
     */
    static fun fromFalse(tokens: pointer<ArrayList>) -> pointer<Atom> =
        new Atom(BOOL_IMM_KIND, false as long, tokens)


    /**
     * Creates an atom representing a character literal.
     *
     * The character value is extracted from the first token, whose
     * text has already been decoded by the tokenizer.
     *
     * @param tokens            a pointer to the character-literal token collection.
     * @return                  a newly allocated character immediate atom,
     *                          or null if the token text is unavailable.
     */
    static fun fromChar(tokens: pointer<ArrayList>) -> pointer<Atom>
    {
        if tokens == null || tokens.length == 0:
            return null

        // The tokenizer stores the decoded character in a single TK_CHAR token.
        val slot: pointer<pointer<Token>> = tokens.get(0) as pointer<pointer<Token>>
        if slot == null || slot.deref == null:
            return null

        val token: pointer<Token> = slot.deref
        if token.text == null:
            return null

        return new Atom(CHAR_IMM_KIND, token.text[0] as long, tokens)
    }


    /**
     * Retrieves the text of the first token in the specified collection.
     *
     * @param tokens            a pointer to the token collection.
     * @return                  a pointer to the first token's text,
     *                          or null if the text is unavailable.
     *
     * @note                    The text is returned directly without
     *                          being copied or cloned.
     */
    private static fun literalText(tokens: pointer<ArrayList>) -> pointer<char>
    {
        if tokens == null || tokens.length == 0:
            return null

        val slot: pointer<pointer<Token>> = tokens.get(0) as pointer<pointer<Token>>
        if slot == null || slot.deref == null:
            return null

        val token: pointer<Token> = slot.deref
        return token.text
    }


    /**
     * Retrieves the normalized text of an integer literal.
     *
     * Redundant leading zeros are skipped to prevent TypeConvert
     * from interpreting decimal literals as octal values.
     * Hexadecimal prefixes are preserved.
     *
     * @param tokens            a pointer to the integer-literal token collection.
     * @return                  a pointer to the normalized literal text,
     *                          or null if the text is unavailable.
     *
     * @note                    The returned pointer refers to the original
     *                          token text. No new string is allocated,
     *                          and the original text is not modified.
     */
    private static fun integerLiteralText(tokens: pointer<ArrayList>) -> pointer<char>
    {
        val text: pointer<char> = Atom.literalText(tokens)
        if text == null:
            return null

        // TypeConvert treats leading zeros as octal. Keep the 0x prefix intact.
        var i: int = 0
        while text[i] == '0' && '0' <= text[i + 1] && text[i + 1] <= '9':
            i++

        return text + i
    }


    /**
     * Creates an atom representing an integer literal.
     *
     * The normalized literal text is converted to an int value
     * and stored in the atom's long-sized content field.
     *
     * @param tokens            a pointer to the integer-literal token collection.
     * @return                  a newly allocated integer immediate atom,
     *                          or null if the literal text is unavailable.
     */
    static fun fromInt(tokens: pointer<ArrayList>) -> pointer<Atom>
    {
        val text: pointer<char> = Atom.integerLiteralText(tokens)

        if text == null:
            return null

        return new Atom(INTEGER_IMM_KIND, TypeConvert.stringToInt(text) as long, tokens)
    }


    /**
     * Creates an atom representing a long integer literal.
     *
     * The normalized literal text is converted to a long value
     * and stored directly in the atom's content field.
     *
     * @param tokens            a pointer to the long-literal token collection.
     * @return                  a newly allocated long immediate atom,
     *                          or null if the literal text is unavailable.
     */
    static fun fromLong(tokens: pointer<ArrayList>) -> pointer<Atom>
    {
        val text: pointer<char> = Atom.integerLiteralText(tokens)
        
        if text == null:
            return null

        return new Atom(LONG_IMM_KIND, TypeConvert.stringToLong(text), tokens)
    }


    /**
     * Creates an atom representing a single-precision floating-point literal.
     *
     * The literal text is converted to a float value, whose raw
     * 32-bit representation is reinterpreted as an int and then
     * stored in the atom's long-sized content field.
     *
     * @param tokens            a pointer to the float-literal token collection.
     * @return                  a newly allocated float immediate atom,
     *                          or null if the literal text is unavailable.
     *
     * @note                    The floating-point value is stored using its
     *                          bit representation rather than a numeric
     *                          conversion to long.
     */
    static fun fromFloat(tokens: pointer<ArrayList>) -> pointer<Atom>
    {
        val text: pointer<char> = Atom.literalText(tokens)

        if text == null:
            return null

        val value: float = TypeConvert.stringToFloat(text)
        val bits: pointer<int> = value.ref as pointer<int>
        val content: int = bits.deref
        return new Atom(FLOAT_IMM_KIND, content as long, tokens)
    }


    /**
     * Creates an atom representing a double-precision floating-point literal.
     * 
     * The literal text is converted to a double value, whose raw
     * 64-bit representation is stored in the atom's content field.
     *
     * <p>Long double literals are also accepted. If the literal
     * ends with an 'L' or 'l' suffix, a temporary copy of the text
     * is created with the suffix removed before conversion.
     * The temporary copy is released afterward.
     *
     * @param tokens            a pointer to the double-literal token collection.
     * @return                  a newly allocated double immediate atom,
     *                          or null if the literal text is unavailable.
     *
     * @note                    Long double literals are represented using
     *                          double precision. The original token text
     *                          is not modified.
     */
    static fun fromDouble(tokens: pointer<ArrayList>) -> pointer<Atom>
    {
        val text: pointer<char> = Atom.literalText(tokens)

        if text == null:
            return null

        // Long double literals share this kind, but stringToDouble rejects their suffix.
        val length: int = String.strlen(text)
        var value: double = 0.0
        if length > 0 && (text[length - 1] == 'L' || text[length - 1] == 'l'):
        {
            val trimmed: pointer<char> = String.strdup(text)
            trimmed[length - 1] = String.NULL_CHAR
            value = TypeConvert.stringToDouble(trimmed)
            Memory.freeMemory(trimmed)
        }
        else:
            value = TypeConvert.stringToDouble(text)

        val bits: pointer<long> = value.ref as pointer<long>
        return new Atom(DOUBLE_IMM_KIND, bits.deref, tokens)
    }


    /**
     * Creates an atom representing a string literal.
     *
     * The literal text is expected to have already been stripped
     * of its enclosing quotes and decoded by the tokenizer.
     *
     * @param tokens            a pointer to the string-literal token collection.
     * @return                  a newly allocated string immediate atom,
     *                          or null if the literal text is unavailable.
     *
     * @note                    The original text pointer is stored as a long
     *                          without copying or cloning the string.
     */
    static fun fromStringImm(tokens: pointer<ArrayList>) -> pointer<Atom>
    {
        val text: pointer<char> = Atom.literalText(tokens)

        if text == null:
            return null

        // The tokenizer has already removed the quotes and decoded escapes.
        return new Atom(STRING_IMM_KIND, text as long, tokens)
    }


    /**
     * Creates an atom representing an identifier.
     *
     * The identifier name is extracted from the first token
     * and stored as a pointer encoded in the atom's content field.
     *
     * @param tokens            a pointer to the identifier token collection.
     * @return                  a newly allocated identifier atom,
     *                          or null if the identifier text is unavailable.
     *
     * @note                    The identifier text is not copied or cloned.
     *                          This method does not perform symbol resolution.
     */
    static fun fromIdentifier(tokens: pointer<ArrayList>) -> pointer<Atom>
    {
        val text: pointer<char> = Atom.literalText(tokens)

        if text == null:
            return null

        return new Atom(IDENTIFIER_KIND, text as long, tokens)
    }

    /**
    * Creates an atom representing a resolved class reference.
    *
    * The supplied ClassRef pointer is encoded as a long and stored
    * in the atom's content field. The associated token collection
    * is initialized as empty.
    *
    * @param clazz             a pointer to the resolved class reference.
    * @return                  a newly allocated atom representing
    *                          the resolved class.
    *
    * @note                    The supplied ClassRef is stored directly
    *                          without being copied or cloned.
    */
    static fun fromResolvedClass(clazz: pointer<ClassRef>) -> pointer<Atom> =
        new Atom(CLASS_REF_KIND, clazz as long, new ArrayList(sizeof(Token)))


    // The kind identifier describing this atomic expression.
    private val kind: int

    /**
     * The tokens associated with this atom.
     *
     * <p>The list stores generic pointer slots whose referenced values are
     * expected to point to {@code Token} instances.
     */
    private val tokens: pointer<ArrayList>
    
    /**
     * Stores the underlying content of this atom as a long value.
     *
     * The interpretation of this field depends on the atom's kind.
     * It may represent an immediate value, the raw bit representation
     * of a floating-point value, or a pointer encoded as a long.
     *
     * @note                    Floating-point values are stored using their
     *                          raw bit representations rather than numeric
     *                          conversions to long.
     */
    private val content: long

    /**
     * The type inferred or explicitly assigned to this atom.
     *
     * <p>This value may be {@code null} when the type has not yet been resolved
     * or when the atom kind cannot be inferred by {@code simpleInfer()}.
     */
    private val inferredType: pointer<Type>


    /**
     * Creates an atomic expression of the specified kind.
     *
     * <p>The supplied token list is stored by reference and is not copied.
     *
     * @param kind              the kind identifier of the atom
     * @param tokens            a pointer to the token collection associated with the atom
     */
    private constructor(kind: int, content: long, tokens: pointer<ArrayList>)
    {
        this.kind = kind
        this.content = content
        this.tokens = tokens
    }


    /**
     * Checks whether this atom represents a null literal.
     *
     * @return                  true if this atom is a null immediate;
     *                          false otherwise.
     */
    fun isNullImm() -> bool = this.kind == NULL_IMM_KIND


    /**
     * Checks whether this atom represents a boolean literal.
     *
     * @return                  true if this atom is a boolean immediate;
     *                          false otherwise.
     */
    fun isBoolImm() -> bool = this.kind == BOOL_IMM_KIND


    /**
     * Checks whether this atom represents a character literal.
     *
     * @return                  true if this atom is a character immediate;
     *                          false otherwise.
     */
    fun isCharImm() -> bool = this.kind == CHAR_IMM_KIND


    /**
     * Checks whether this atom represents an integer literal.
     *
     * @return                  true if this atom is an integer immediate;
     *                          false otherwise.
     */
    fun isIntImm() -> bool = this.kind == INTEGER_IMM_KIND


    /**
     * Checks whether this atom represents a long integer literal.
     *
     * @return                  true if this atom is a long immediate;
     *                          false otherwise.
     */
    fun isLongImm() -> bool = this.kind == LONG_IMM_KIND


    /**
     * Checks whether this atom represents a single-precision
     * floating-point literal.
     *
     * @return                  true if this atom is a float immediate;
     *                          false otherwise.
     */
    fun isFloatImm() -> bool = this.kind == FLOAT_IMM_KIND


    /**
     * Checks whether this atom represents a double-precision
     * floating-point literal.
     *
     * @return                  true if this atom is a double immediate;
     *                          false otherwise.
     */
    fun isDoubleImm() -> bool = this.kind == DOUBLE_IMM_KIND


    /**
     * Checks whether this atom represents a string literal.
     *
     * @return                  true if this atom is a string immediate;
     *                          false otherwise.
     */
    fun isStringImm() -> bool = this.kind == STRING_IMM_KIND


    /**
     * Checks whether this atom represents an identifier.
     *
     * @return                  true if this atom is an identifier;
     *                          false otherwise.
     */
    fun isIdentifier() -> bool = this.kind == IDENTIFIER_KIND


    /**
     * Checks whether this atom represents a resolved class reference.
     *
     * @return                  true if this atom is of CLASS_REF_KIND;
     *                          false otherwise.
     */
    fun isResolvedClass() -> bool = this.kind == CLASS_REF_KIND


    /**
     * Retrieves the value represented by a null immediate atom.
     *
     * @return                  always null.
     *
     * @note                    This method does not validate the atom's kind.
     */
    fun getNullImm() -> pointer<*> = null


    /**
     * Retrieves the stored content as a boolean value.
     *
     * @return                  false if the stored content is zero;
     *                          true otherwise.
     *
     * @note                    The caller is responsible for ensuring that
     *                          this atom is a boolean immediate.
     */
    fun getBoolImm() -> bool = this.content != 0L


    /**
    * Retrieves the stored content as a character value.
    *
    * @return                  the content converted to char.
    *
    * @note                    The caller is responsible for ensuring that
    *                          this atom is a character immediate.
    */
    fun getCharImm() -> char = this.content as char


    /**
     * Retrieves the stored content as an integer value.
     *
     * @return                  the content converted to int.
     *
     * @note                    The caller is responsible for ensuring that
     *                          this atom is an integer immediate.
     */
    fun getIntImm() -> int = this.content as int


    /**
     * Retrieves the stored content as a long integer value.
     *
     * @return                  the underlying long content.
     *
     * @note                    The caller is responsible for ensuring that
     *                          this atom is a long immediate.
     */
    fun getLongImm() -> long = this.content


    /**
     * Retrieves the stored single-precision floating-point value.
     *
     * The lower 32 bits of the content are reinterpreted as a float
     * to reconstruct the original floating-point value.
     *
     * @return                  the reconstructed float value.
     *
     * @note                    This method performs bit reinterpretation
     *                          rather than numeric conversion.
     *                          The caller is responsible for ensuring that
     *                          this atom is a float immediate.
     */
    fun getFloatImm() -> float
    {
        val bits: int = this.content as int
        val value: pointer<float> = bits.ref as pointer<float>
        return value.deref
    }


    /**
     * Retrieves the stored double-precision floating-point value.
     *
     * The underlying 64-bit content is reinterpreted as a double
     * to reconstruct the original floating-point value.
     *
     * @return                  the reconstructed double value.
     *
     * @note                    This method performs bit reinterpretation
     *                          rather than numeric conversion.
     *                          The caller is responsible for ensuring that
     *                          this atom is a double immediate.
     */
    fun getDoubleImm() -> double
    {
        val bits: long = this.content
        val value: pointer<double> = bits.ref as pointer<double>
        return value.deref
    }


    /**
     * Retrieves the stored string literal.
     *
     * The underlying content is interpreted as a character pointer.
     *
     * @return                  a pointer to the stored string literal.
     *
     * @note                    The string is returned directly without
     *                          being copied or cloned.
     *                          The caller is responsible for ensuring that
     *                          this atom is a string immediate.
     */
    fun getStringImm() -> pointer<char> = this.content as pointer<char>


    /**
     * Retrieves the stored identifier name.
     *
     * The underlying content is interpreted as a character pointer.
     *
     * @return                  a pointer to the stored identifier name.
     *
     * @note                    The identifier name is returned directly
     *                          without being copied or cloned.
     *                          The caller is responsible for ensuring that
     *                          this atom represents an identifier.
     */
    fun getIdentifier() -> pointer<char> = this.content as pointer<char>


    /**
     * Retrieves the resolved class reference stored in this atom.
     *
     * The underlying content is interpreted as a pointer to ClassRef.
     *
     * @return                  a pointer to the stored class reference.
     *
     * @note                    The class reference is returned directly
     *                          without being copied or cloned.
     *                          The caller is responsible for ensuring that
     *                          this atom represents a resolved class.
     */
    fun getClassRef() -> pointer<ClassRef> = this.content as pointer<ClassRef>


    /**
     * Assigns an inferred type to this atom.
     *
     * <p>The supplied type is stored by reference and is not copied.
     *
     * @param inferredType      a pointer to the type to associate with this atom
     *
     * @return                  this {@code Atom} instance
     */
    fun setType(inferredType: pointer<Type>) -> pointer<Atom>
    {
        this.inferredType = inferredType
        return this
    }


    /**
     * Performs simple type inference based solely on the kind of this atom.
     *
     * <p>This method handles literal atoms whose types can be determined
     * directly without symbol lookup or additional semantic information.
     *
     * <p>The following mappings are currently supported:
     * <ul>
     *     <li>{@code NULL_IMM_KIND} - {@code void}</li>
     *     <li>{@code BOOL_IMM_KIND} - {@code bool}</li>
     *     <li>{@code CHAR_IMM_KIND} - {@code char}</li>
     *     <li>{@code INTEGER_IMM_KIND} - {@code int}</li>
     *     <li>{@code LONG_IMM_KIND} - {@code long}</li>
     *     <li>{@code FLOAT_IMM_KIND} - {@code float}</li>
     *     <li>{@code DOUBLE_IMM_KIND} - the configured floating-point type</li>
     *     <li>{@code STRING_IMM_KIND} - the early string type</li>
     * </ul>
     *
     * <p>If the atom kind cannot be inferred directly, {@code null} is assigned
     * to {@code inferredType}.
     *
     * @return                  a pointer to the inferred type, or {@code null} if no simple type
     *                          can be determined
     */
    fun simpleInfer() -> pointer<Type> =
        this.inferredType = if this.kind == NULL_IMM_KIND:
                Type.voidType()
            elif this.kind == BOOL_IMM_KIND:
                Type.boolType()
            elif this.kind == CHAR_IMM_KIND:
                Type.charType()
            elif this.kind == INTEGER_IMM_KIND:
                Type.intType()
            elif this.kind == LONG_IMM_KIND:
                Type.longType()
            elif this.kind == FLOAT_IMM_KIND:
                Type.floatType()
            elif this.kind == DOUBLE_IMM_KIND:
                Type.floatType()
            elif this.kind == STRING_IMM_KIND:
                Type.earlyStringType()
            else: null


    /**
     * Returns all tokens associated with this atom.
     *
     * <p>Each entry in the internal token list is interpreted as a pointer slot
     * containing a {@code Token} pointer. Null slots and null token references
     * are ignored.
     *
     * <p>The returned list contains the token references themselves; the tokens
     * are not cloned.
     *
     * @return                  a newly allocated list containing all valid tokens associated with
     *                          this atom
     */
    fun getAllTokens() -> pointer<ArrayList>
    {
        val result: pointer<ArrayList> = new ArrayList(sizeof(Token))

        for (var i = 0; i < this.tokens.length; i++):
        {
            val slot: pointer<pointer<*>> = this.tokens.get(i) as pointer<pointer<*>>

            if slot == null || slot.deref == null:
                continue

            val token: pointer<Token> = slot.deref as pointer<Token>

            if token != null:
                result.push(token)
        }

        result.setComparator(TokenPosition.compareToken)
        result.sort()
        return result
    }


    /**
     * Returns the textual representation of this atom.
     *
     * <p>The text of each valid token is appended in the order in which the
     * tokens appear in the internal token list.
     *
     * <p>Null token slots, null token references, and tokens without textual
     * content are ignored.
     *
     * @return                  a pointer to a newly created {@code StringBuilder} containing the
     *                          textual representation of this atom
     */
    fun toString() -> pointer<StringBuilder>
    {
        val sb: pointer<StringBuilder> = new StringBuilder()

        for (var i = 0; i < this.tokens.length; i++):
        {
            val slot: pointer<pointer<*>> = this.tokens.get(i) as pointer<pointer<*>>

            if slot == null:
                continue

            val token: pointer<Token> = slot.deref as pointer<Token>

            if token == null || token.text == null:
                continue

            sb.append(token.text)
        }

        return sb
    }
}
