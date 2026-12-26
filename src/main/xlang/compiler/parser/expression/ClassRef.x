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
import xlang.lexer.TokenPosition
import xlang.parser.ParserUtil
import xlang.util.ArrayList
import xlang.util.string.String
import xlang.util.string.StringBuilder


/**
 * Represents a reference to a class through its package path
 * and class path.
 *
 * The package path identifies the package containing the referenced
 * class, while the class path identifies the class itself, including
 * any enclosing classes.
 *
 * <p>This structure also maintains the source tokens associated with
 * the class reference for source-location tracking and diagnostics.
 *
 * <p>A ClassRef can be constructed incrementally through its chainable
 * push methods. It represents a class name and does not perform
 * class resolution itself.
 */
struct ClassRef
{
    /**
     * Stores the ordered components of the package path.
     *
     * Each entry is a pointer to a character string representing
     * an individual package name component.
     */
    private val packagePath: pointer<ArrayList>

    /**
     * Stores the ordered components of the class path.
     *
     * The components include the enclosing class names, if any,
     * followed by the name of the referenced class.
     */
    private val classPath: pointer<ArrayList>

    /**
     * Stores the source tokens associated with this class reference.
     *
     * The tokens are not necessarily stored in source-position order.
     */
    private val tokens: pointer<ArrayList>


    /**
     * Creates an empty class reference.
     *
     * Initializes empty collections for the package path,
     * class path, and associated source tokens.
     */
    constructor()
    {
        this.packagePath = new ArrayList(sizeof(pointer<char>))
        this.classPath = new ArrayList(sizeof(pointer<char>))
        this.tokens = new ArrayList(sizeof(Token))
    }


    /**
     * Creates a class reference from the specified package and class paths.
     *
     * The supplied path collections are cloned before being stored.
     * If either collection is null, a new empty collection is allocated
     * for the corresponding path.
     *
     * <p>The associated source-token collection is initialized as empty.
     *
     * @param packagePath       a pointer to the package-path collection,
     *                          or null to initialize an empty package path.
     * @param classPath         a pointer to the class-path collection,
     *                          or null to initialize an empty class path.
     */
    constructor(packagePath: pointer<ArrayList>, classPath: pointer<ArrayList>)
    {
        this.packagePath = if packagePath == null:
                new ArrayList(sizeof(pointer<char>))
            else:
                packagePath.clone()
        this.classPath = if classPath == null:
                new ArrayList(sizeof(pointer<char>))
            else:
                classPath.clone()
        this.tokens = new ArrayList(sizeof(Token))
    }


    /**
     * Retrieves a clone of the package-path collection.
     *
     * @return                  a pointer to the cloned package path.
     *
     * @note                    The internal collection is not exposed directly.
     */
    fun getPackagePath() -> pointer<ArrayList> = this.packagePath.clone()


    /**
     * Retrieves a clone of the class-path collection.
     *
     * @return                  a pointer to the cloned class path.
     *
     * @note                    The internal collection is not exposed directly.
     */
    fun getClassPath() -> pointer<ArrayList> = this.classPath.clone()


    /**
     * Appends a name component to the end of the package path.
     *
     * The supplied string is duplicated before being appended.
     * If the duplication returns null, the package path remains
     * unchanged.
     *
     * @param part              a pointer to the package name component.
     * @return                  a pointer to this ClassRef instance
     *                          for method chaining.
     */
    fun pushPackagePart(part: pointer<char>) -> pointer<ClassRef>
    {
        val name: pointer<char> = String.strdup(part)
        if name != null:
            this.packagePath.push(name.ref)

        return this
    }


    /**
     * Appends a name component to the end of the class path.
     *
     * The supplied string is duplicated before being appended.
     * If the duplication returns null, the class path remains
     * unchanged.
     *
     * @param part              a pointer to the class name component.
     * @return                  a pointer to this ClassRef instance
     *                          for method chaining.
     */
    fun pushClassPart(part: pointer<char>) -> pointer<ClassRef>
    {
        val name: pointer<char> = String.strdup(part)
        if name != null:
            this.classPath.push(name.ref)

        return this
    }


    /**
     * Appends a source token to this class reference.
     *
     * If the supplied token is null, no modification is performed.
     *
     * @param token             a pointer to the source token to append.
     * @return                  a pointer to this ClassRef instance
     *                          for method chaining.
     */
    fun pushToken(token: pointer<Token>) -> pointer<ClassRef>
    {
        if token != null:
            this.tokens.push(token)

        return this
    }


    /**
     * Appends all tokens from the specified collection to this
     * class reference.
     *
     * If the supplied collection is null, no modification is performed.
     *
     * @param tokens            a pointer to the token collection to append.
     * @return                  a pointer to this ClassRef instance
     *                          for method chaining.
     */
    fun pushTokens(tokens: pointer<ArrayList>) -> pointer<ClassRef>
    {
        if tokens != null:
            this.tokens.pushAll(tokens)

        return this
    }


    /**
     * Retrieves all source tokens associated with this class reference
     * in their original source-position order.
     *
     * The internal token collection is cloned and sorted using
     * TokenPosition.compareToken before being returned.
     *
     * @return                  a pointer to the sorted token collection.
     *
     * @note                    The internal token collection and its
     *                          ordering remain unchanged.
     */
    fun getAllTokens() -> pointer<ArrayList>
    {
        val result: pointer<ArrayList> = this.tokens.clone()
        result.setComparator(TokenPosition.compareToken)
        result.sort()
        return result
    }


    /**
     * Constructs the qualified name represented by this class reference.
     *
     * The package-path components are combined with the class-path
     * components, preserving their respective ordering. The resulting
     * qualified name is converted into a string representation using
     * ParserUtil.qnameToString.
     *
     * @return                  a pointer to the StringBuilder containing
     *                          the qualified name.
     *
     * @note                    Neither the internal package path nor
     *                          the internal class path is modified.
     */
    fun toString() -> pointer<StringBuilder>
    {
        val path: pointer<ArrayList> = this.packagePath.clone()
        path.pushAll(this.classPath)
        return ParserUtil.qnameToString(path)
    }
}
