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

package xlang

import xlang.lexer.Token
import xlang.lexer.TokenPosition
import xlang.util.ArrayList
import xlang.util.string.String


/**
 * Identifies a source range inside one file.
 *
 * The location stores the file path together with the absolute offset,
 * line number, column number and character length of the range.
 *
 * The offset is normally zero-based, while line and column numbers normally
 * start at 1. The constructor stores numeric values directly without
 * validation.
 */
struct SourceLocation
{
   /**
    * Creates a source location from the specified token.
    *
    * The token's position information, including its offset, line,
    * column, and length, is used to construct a new SourceLocation.
    *
    * @param filePath          the path of the source file containing the token.
    * @param token             the token from which position information is obtained.
    *
    * @return                  a newly allocated SourceLocation containing
    *                          the file path and token position information.
    *
    * @warning                 The token and its position must be valid.
    */
    static fun fromToken(filePath: pointer<char>, token: pointer<Token>) -> pointer<SourceLocation>
    {
        val pos: pointer<TokenPosition> = token.pos
        return new SourceLocation(filePath, pos.offset, pos.line, pos.column, pos.length)
    }


    /**
     * Creates a collection of source locations from the specified tokens.
     *
     * Each token is converted into a SourceLocation using fromToken,
     * preserving the original order of the token collection.
     *
     * All generated source locations are associated with the
     * specified source file path.
     *
     * @param filePath          the path of the source file containing the tokens.
     * @param tokens            the collection of tokens to convert.
     *
     * @return                  a newly allocated ArrayList containing the
     *                          source location of each token.
    *
    * @note                    An empty token collection produces an empty
    *                          source location collection.
    *
    * @warning                 The token collection and its elements must
    *                          be valid.
    */
    static fun fromTokens(filePath: pointer<char>, tokens: pointer<ArrayList>) -> pointer<ArrayList>
    {
        val res: pointer<ArrayList> = new ArrayList(sizeof(SourceLocation))

        for (var i = 0; i < tokens.length; i++):
        {
            val token: pointer<Token> = tokens.get(i) as pointer<Token>
            val location: pointer<SourceLocation> = fromToken(filePath, token)
            res.push(location)
        }

        return res
    }


    /**
     * Points to the file path that owns this source range.
     *
     * The constructor duplicates the supplied path, so this field is owned
     * independently from the caller's input string.
     */
    var filePath: pointer<char>

    /**
     * Stores the absolute character offset in the source file.
     */
    var offset: int

    /**
     * Stores the line number at which the range begins.
     */
    var line: int

    /**
     * Stores the column number at which the range begins.
     */
    var column: int

    /**
     * Stores the length of the source range in characters.
     */
    var length: int


    /**
     * Initializes a source location.
     *
     * The file path is duplicated. A null file path remains null.
     *
     * @param filePath          the source file path
     * @param offset            the absolute character offset
     * @param line              the starting line number
     * @param column            the starting column number
     * @param length            the range length in characters
     */
    constructor(filePath: pointer<char>, offset: int, line: int, column: int, length: int)
    {
        this.filePath = String.strdup(filePath)
        this.offset = offset
        this.line = line
        this.column = column
        this.length = length
    }
}


/**
 * Represents one compiler diagnostic.
 *
 * A diagnostic can be an error or warning and carries a machine-readable code,
 * a human-readable message and an optional source location.
 *
 * The message string is duplicated by the constructor. The location pointer is
 * stored directly because locations are already explicit value objects.
 */
struct Diagnostic
{
    // Diagnostic severity for normal messages.
    static val NORMAL_LEVEL: int = 0

    // Diagnostic severity for errors.
    static val ERROR_LEVEL: int = 1

    // Diagnostic severity for warnings.
    static val WARNING_LEVEL: int = 2

    // Diagnostic severity for compiler internal errors.
    static val INTERNAL_ERROR_LEVEL: int = 3


   // Diagnostic code for an invalid token.
    static val INVALID_CHARACTER: int = 1

    // Diagnostic code for an unterminated block comment.
    static val UNTERMINATED_BLOCK_COMMENT: int = 2

    // Diagnostic code for an unterminated character literal.
    static val UNTERMINATED_CHAR: int = 3

    // Diagnostic code for an unterminated string literal.
    static val UNTERMINATED_STRING: int = 4

    // Diagnostic code for a character literal containing multiple characters.
    static val MULTIPLE_CHARACTERS_IN_CHAR_LITERAL: int = 5

    // Diagnostic code for an invalid identifier name.
    static val INVALID_IDENTITY_NAME: int = 6

    // Diagnostic code for an invalid bracket pair table.
    static val INVALID_BRACKET_PAIR_TABLE: int = 7

    // Diagnostic code for a closing bracket without a matching opener.
    static val UNEXPECTED_CLOSE_BRACKET: int = 8

    // Diagnostic code for a closing bracket that does not match the current opener.
    static val MISMATCHED_CLOSE_BRACKET: int = 9

    // Diagnostic code for an opening bracket that is never closed.
    static val UNCLOSED_OPEN_BRACKET: int = 10

    // Diagnostic code for a token that does not match the expected parser rule.
    static val UNEXPECTED_TOKEN: int = 11

    // Diagnostic code for a null parser input.
    static val NULL_INPUT: int = 12

    // Diagnostic code for an empty parser input.
    static val EMPTY_INPUT: int = 13

    // Diagnostic code for a parser result-construction failure.
    static val CANNOT_CONSTRUCT_AST: int = 14

    // Diagnostic code for an invalid parser pattern atom.
    static val INVALID_PATTERN_ATOM: int = 15

    // Diagnostic code for multiple parser rules matching at the highest priority.
    static val AMBIGUOUS_PARSER_RULE: int = 16

    // Diagnostic code for a parser rule that cannot be parsed.
    static val CANNOT_PARSE: int = 17

    // Diagnostic code for a token sequence that cannot start a type.
    static val CANNOT_PARSE_TYPE: int = 18

    // Diagnostic code for a source file that cannot be read.
    static val CANNOT_READ_FILE: int = 19

    // Diagnostic code for declarations that expand to the same type path.
    static val DUPLICATE_EXPANDED_TYPE_PATH: int = 20

    // Diagnostic code for an unresolved symbol.
    static val CANNOT_FIND_SYMBOL: int = 21

    // Diagnostic code for an undefined package.
    static val PACKAGE_NOT_DEFINED: int = 22

    // Diagnostic code for a package whose qualified name conflicts with a type.
    static val PACKAGE_NAME_CONFLICTS_WITH_TYPE: int = 23

    // Diagnostic code for a type that cannot be resolved.
    static val CANNOT_RESOLVE_TYPE: int = 24

    // Diagnostic code for a class that is not visible from the current scope.
    static val CLASS_IS_NOT_VISIBLE: int = 25

    // Diagnostic code for a module that cannot be found.
    static val MODULE_NOT_FOUND: int = 26

    // Diagnostic code for a function that is not visible from the current scope.
    static val FUNCTION_IS_NOT_VISIBLE: int = 27

    // Diagnostic code for a field that is not visible from the current scope.
    static val FIELD_IS_NOT_VISIBLE: int = 28

    // Diagnostic code for a function used where a static function is required.
    static val FUNCTION_IS_NOT_STATIC: int = 29

    // Diagnostic code for a field used where a static field is required.
    static val FIELD_IS_NOT_STATIC: int = 30

    // Diagnostic code for a variable declared more than once in the same class.
    static val VARIABLE_ALREADY_DEFINED: int = 31

    // Diagnostic code for a field whose size is not a compile-time constant.
    static val FIELD_SIZE_NOT_CONSTANT: int = 32

    // Diagnostic code for a method signature declared more than once in the same class.
    static val METHOD_ALREADY_DEFINED: int = 33

    // Diagnostic code for incompatible modifiers on the same declaration.
    static val ILLEGAL_COMBINATION_OF_MODIFIERS: int = 34

    // Warning for an implicit conversion that may lose information.
    static val IMPLICIT_CAST: int = 35

    // Error for a conversion that is not allowed between the given types.
    static val CANNOT_CAST: int = 36


    // Message for an invalid token.
    static val INVALID_CHARACTER_MSG: pointer<char> = "invalid token: "

    // Message for an unterminated block comment.
    static val UNTERMINATED_BLOCK_COMMENT_MSG: pointer<char> = "unterminated block comment"

    // Message for an unterminated character literal.
    static val UNTERMINATED_CHAR_MSG: pointer<char> = "unterminated char literal"

    // Message for an unterminated string literal.
    static val UNTERMINATED_STRING_MSG: pointer<char> = "unterminated string literal"

    // Message for a character literal containing multiple characters.
    static val MULTIPLE_CHARACTERS_IN_CHAR_LITERAL_MSG: pointer<char> =
        "character literal contains multiple characters"

    // Message for an invalid identifier name.
    static val INVALID_IDENTITY_NAME_ERROR_MSG: pointer<char> = "invalid identifier name: "

    // Message for an invalid bracket pair table.
    static val INVALID_BRACKET_PAIR_TABLE_MSG: pointer<char> = "invalid bracket pair table"

    // Message for a closing bracket without a matching opener.
    static val UNEXPECTED_CLOSE_BRACKET_MSG: pointer<char> = "unexpected closing bracket"

    // Message for a closing bracket that does not match the current opener.
    static val MISMATCHED_CLOSE_BRACKET_MSG: pointer<char> = "mismatched closing bracket"

    // Message for an opening bracket that is never closed.
    static val UNCLOSED_OPEN_BRACKET_MSG: pointer<char> = "unclosed opening bracket"

    // Message for a token that does not match the expected parser rule.
    static val UNEXPECTED_TOKEN_MSG: pointer<char> = "unexpected token: "

    // Message for a null parser input.
    static val NULL_INPUT_MSG: pointer<char> = "internal error: null input"

    // Message for an empty parser input.
    static val EMPTY_INPUT_MSG: pointer<char> = "internal error: empty input"

    // Message for a parser result-construction failure.
    static val CANNOT_CONSTRUCT_AST_MSG: pointer<char> = "internal error: cannot construct AST"

    // Message for an invalid parser pattern atom.
    static val INVALID_PATTERN_ATOM_MSG: pointer<char> = "internal error: invalid pattern atom"

    // Message for multiple parser rules matching at the highest priority.
    static val AMBIGUOUS_PARSER_RULE_MSG: pointer<char> = "internal error: ambiguous parser rule"

    // Message for a parser rule that cannot be parsed.
    static val CANNOT_PARSE_MSG: pointer<char> = "internal error: cannot parse"

    // Message for a token sequence that cannot be parsed as a type.
    static val CANNOT_PARSE_TYPE_MSG: pointer<char> = "cannot parse type"

    // Message prefix for declarations that expand to the same type path.
    static val DUPLICATE_EXPANDED_TYPE_PATH_MSG: pointer<char> =
        "duplicate expanded type path: "

    // Message for a source file that cannot be read.
    static val CANNOT_READ_FILE_MSG: pointer<char> = "cannot read file: "

    // Message prefix for an unresolved symbol.
    static val CANNOT_FIND_SYMBOL_MSG: pointer<char> = "cannot find symbol: "

    // Message prefix for an undefined package.
    static val PACKAGE_NOT_DEFINED_MSG: pointer<char> = "package is not defined: "

    // Message prefix for a package whose qualified name conflicts with a type.
    static val PACKAGE_NAME_CONFLICTS_WITH_TYPE_MSG: pointer<char> =
        "conflicts with a type of the same qualified name: "

    // Message prefix for a type that cannot be resolved.
    static val CANNOT_RESOLVE_TYPE_MSG: pointer<char> = "cannot resolve type: "

    // Message prefix for a class that is not visible from the current scope.
    static val CLASS_IS_NOT_VISIBLE_MSG: pointer<char> = "class is not visible: "

    // Message prefix for a missing module; append the requested module name.
    static val MODULE_NOT_FOUND_MSG: pointer<char> = "module not found: "

    // Message prefix for an inaccessible function; append the function name.
    static val FUNCTION_IS_NOT_VISIBLE_MSG: pointer<char> = "function is not visible: "

    // Message prefix for an inaccessible field; append the field name.
    static val FIELD_IS_NOT_VISIBLE_MSG: pointer<char> = "field is not visible: "

    // Message prefix for a non-static function; append the function name.
    static val FUNCTION_IS_NOT_STATIC_MSG: pointer<char> = "function is not static: "

    // Message prefix for a non-static field; append the field name.
    static val FIELD_IS_NOT_STATIC_MSG: pointer<char> = "field is not static: "

    // Append the variable name, VARIABLE_ALREADY_DEFINED_IN_CLASS_MSG, and the class name.
    static val VARIABLE_ALREADY_DEFINED_MSG: pointer<char> = "variable "

    // Message segment between the duplicate variable name and its owning class name.
    static val VARIABLE_ALREADY_DEFINED_IN_CLASS_MSG: pointer<char> = " is already defined in class "

    // Message prefix for a non-constant field size; append the field name.
    static val FIELD_SIZE_NOT_CONSTANT_MSG: pointer<char> = "field size must be a compile-time constant: "

    // Append the method signature, METHOD_ALREADY_DEFINED_IN_CLASS_MSG, and the class name.
    static val METHOD_ALREADY_DEFINED_MSG: pointer<char> = "method "

    // Message segment between the duplicate method signature and its owning class name.
    static val METHOD_ALREADY_DEFINED_IN_CLASS_MSG: pointer<char> = " is already defined in class "

    // Append the conflicting modifiers.
    static val ILLEGAL_COMBINATION_OF_MODIFIERS_MSG: pointer<char> = "illegal combination of modifiers: "

    // Append the source and destination types separated by " to ".
    static val IMPLICIT_CAST_MSG: pointer<char> = "implicit cast: "

    // Append the source and destination types separated by " to ".
    static val CANNOT_CAST_MSG: pointer<char> = "cannot cast "


    /**
     * Creates a normal diagnostic result.
     *
     * The returned Diagnostic uses NORMAL_LEVEL as its severity level and does
     * not contain an error code, source location or diagnostic message.
     *
     * This function may be used when an operation completes successfully but
     * still requires a Diagnostic object as its result.
     * 
     * The returned Diagnostic is newly allocated, and the caller is responsible
     * for managing its lifetime.
     *
     * @return                  a newly allocated normal diagnostic.
     *
     * @note                    The returned diagnostic uses code 0, a null source-location list
     *                          and an empty message.
     * @note                    The returned diagnostic always has NORMAL_LEVEL severity.
     */
    static fun makeNormal() -> pointer<Diagnostic> =
        new Diagnostic(NORMAL_LEVEL, 0, new ArrayList(sizeof(SourceLocation)), "")
        

    /**
     * Creates an error diagnostic with an existing source location.
     *
     * The returned Diagnostic uses ERROR_LEVEL as its severity level.
     * The supplied diagnostic code, source location and message are passed
     * directly to the Diagnostic constructor.
     *
     * location may be null when the error cannot be associated with a specific
     * source range. This function does not clone or validate the location list.
     *
     * The caller must provide a valid null-terminated message and is responsible
     * for managing the lifetime of the returned Diagnostic.
     *
     * @param code              the machine-readable diagnostic code.
     * @param locations         the optional source location list, or null if unavailable.
     * @param message           the human-readable diagnostic message.
     *
     * @return                  a newly allocated error diagnostic.
     *
     * @note                    The returned diagnostic always has ERROR_LEVEL severity.
     *
     * @warning                 Passing an invalid message or location pointer may cause
     *                          undefined behavior, depending on the Diagnostic constructor.
     */
    static fun makeError(
        code: int,
        locations: pointer<ArrayList>,
        message: pointer<char>
    ) -> pointer<Diagnostic> =
        new Diagnostic(ERROR_LEVEL, code, locations, message)


    /**
     * Creates an error diagnostic with a single source location.
     *
     * The returned Diagnostic uses ERROR_LEVEL as its severity level.
     * The supplied diagnostic code, source location and message are passed
     * directly to the Diagnostic constructor.
     *
     * A new source location list is created to store the provided location.
     * The SourceLocation itself is not cloned or validated.
     *
     * The caller must provide a valid null-terminated message and is responsible
     * for managing the lifetime of the returned Diagnostic.
     *
     * @param code              the machine-readable diagnostic code.
     * @param location          the source location associated with the error.
     * @param message           the human-readable diagnostic message.
     *
     * @return                  a newly allocated error diagnostic.
     *
     * @note                    The returned diagnostic always has ERROR_LEVEL severity.
     *
     * @warning                 Passing an invalid message or location pointer may cause
     *                          undefined behavior, depending on the Diagnostic constructor.
     */
    static fun makeError(
        code: int,
        location: pointer<SourceLocation>,
        message: pointer<char>
    ) -> pointer<Diagnostic> =
        new Diagnostic(ERROR_LEVEL, code, location, message)

    
    /**
     * Creates a warning diagnostic with an existing source location list.
     *
     * The returned Diagnostic uses WARNING_LEVEL as its severity level.
     * The supplied diagnostic code, source locations and message are passed
     * directly to the Diagnostic constructor.
     *
     * The location list may be null when the warning cannot be associated with
     * a specific source range. This function does not clone or validate the
     * location list.
     *
     * The caller must provide a valid null-terminated message and is responsible
     * for managing the lifetime of the returned Diagnostic.
     *
     * @param code              the machine-readable diagnostic code.
     * @param locations         the optional source location list, or null if unavailable.
     * @param message           the human-readable diagnostic message.
     *
     * @return                  a newly allocated warning diagnostic.
     *
     * @note                    The returned diagnostic always has WARNING_LEVEL severity.
     *
     * @warning                 Passing an invalid message or location pointer may cause
     *                          undefined behavior, depending on the Diagnostic constructor.
     */
    static fun makeWarning(
        code: int,
        locations: pointer<ArrayList>,
        message: pointer<char>
    ) -> pointer<Diagnostic> =
        new Diagnostic(WARNING_LEVEL, code, locations, message)


    /**
     * Creates a warning diagnostic with a single source location.
     *
     * The returned Diagnostic uses WARNING_LEVEL as its severity level.
     * The supplied diagnostic code, source location and message are passed
     * directly to the Diagnostic constructor.
     *
     * A new source location list is created to store the provided location.
     * The SourceLocation itself is not cloned or validated.
     *
     * The caller must provide a valid null-terminated message and is responsible
     * for managing the lifetime of the returned Diagnostic.
     *
     * @param code              the machine-readable diagnostic code.
     * @param location          the source location associated with the warning.
     * @param message           the human-readable diagnostic message.
     *
     * @return                  a newly allocated warning diagnostic.
     *
     * @note                    The returned diagnostic always has WARNING_LEVEL severity.
     *
     * @warning                 Passing an invalid message or location pointer may cause
     *                          undefined behavior, depending on the Diagnostic constructor.
     */
    static fun makeWarning(
        code: int,
        location: pointer<SourceLocation>,
        message: pointer<char>
    ) -> pointer<Diagnostic> =
        new Diagnostic(WARNING_LEVEL, code, location, message)



    /**
     * Creates an internal-error diagnostic with an existing source location.
     *
     * The returned Diagnostic uses INTERNAL_ERROR_LEVEL as its severity level.
     * Internal errors normally represent compiler failures, invalid internal
     * states or conditions that should not be caused by ordinary source code.
     *
     * The supplied diagnostic code, source location and message are passed
     * directly to the Diagnostic constructor.
     *
     * location may be null when the internal error cannot be associated with a
     * specific source range. This function does not clone or validate the
     * location list.
     *
     * The caller must provide a valid null-terminated message and is responsible
     * for managing the lifetime of the returned Diagnostic.
     *
     * @param code              the machine-readable diagnostic code.
     * @param location          the optional source location list, or null if unavailable.
     * @param message           the human-readable internal-error message.
     *
     * @return                  a newly allocated internal-error diagnostic.
     *
     * @note                    The returned diagnostic always has INTERNAL_ERROR_LEVEL severity.
     *
     * @warning                 Internal errors should not be used for invalid user input that
     *                          can be reported as a normal error diagnostic.
     * @warning                 Passing an invalid message or location pointer may cause
     *                          undefined behavior, depending on the Diagnostic constructor.
     */
    static fun makeInternalError(code: int, location: pointer<ArrayList>, message: pointer<char>) -> pointer<Diagnostic> =
        new Diagnostic(INTERNAL_ERROR_LEVEL, code, location, message)
        

    /**
     * Stores the diagnostic severity.
     */
    var level: int

    /**
     * Stores the machine-readable diagnostic code.
     */
    var code: int

    /**
     * Points to the source locations associated with this diagnostic.
     *
     * The ArrayList stores SourceLocation values. An empty list means the
     * diagnostic is not tied to a specific file range.
     */
    var locations: pointer<ArrayList>

    /**
     * Points to the human-readable diagnostic message.
     *
     * The constructor duplicates the supplied message, so this field is owned
     * independently from the caller's input string.
     */
    var message: pointer<char>


    /**
     * Initializes a diagnostic with an existing source location list.
     *
     * The severity level and diagnostic code are stored directly without
     * validation. The location list pointer is also stored directly and is not
     * copied.
     *
     * The message is duplicated with String.strdup, so later modifications to
     * the original message do not affect this Diagnostic.
     *
     * location may be null when the diagnostic cannot be associated with a
     * specific source range.
     *
     * The caller must provide a valid null-terminated message and keep a non-null
     * SourceLocation list valid for as long as this Diagnostic uses it.
     *
     * @param level             the diagnostic severity level.
     * @param code              the machine-readable diagnostic code.
     * @param locations         the optional source location list, or null if unavailable.
     * @param message           the human-readable diagnostic message.
     *
     * @note                    This constructor does not verify that level is one of the defined
     *                          diagnostic-level constants.
     *
     * @warning                 Passing a null or invalid message pointer may cause undefined
     *                          behavior in String.strdup.
     */
    constructor(level: int, code: int, locations: pointer<ArrayList>, message: pointer<char>)
    {
        this.level = level
        this.code = code
        this.locations = locations
        this.message = String.strdup(message)
    }


    /**
     * Initializes a diagnostic with a single source location.
     *
     * The severity level and diagnostic code are stored directly without
     * validation. A new source location list is created, and the provided
     * location pointer is added to it without copying the SourceLocation.
     *
     * The message is duplicated with String.strdup, so later modifications to
     * the original message do not affect this Diagnostic.
     *
     * The caller must provide a valid null-terminated message and keep the
     * SourceLocation valid for as long as this Diagnostic uses it.
     *
     * @param level             the diagnostic severity level.
     * @param code              the machine-readable diagnostic code.
     * @param location          the source location associated with this diagnostic.
     * @param message           the human-readable diagnostic message.
     *
     * @note                    This constructor does not verify that level is one of the defined
     *                          diagnostic-level constants.
     *
     * @warning                 Passing a null or invalid message pointer may cause undefined
     *                          behavior in String.strdup.
     *
     * @warning                 The source location is not copied. The caller must ensure that
     *                          the original SourceLocation remains valid.
     */
    constructor(level: int, code: int, location: pointer<SourceLocation>, message: pointer<char>)
    {
        this.level = level
        this.code = code
        this.locations = new ArrayList(sizeof(SourceLocation))
        this.locations.push(location)
        this.message = String.strdup(message)
    }


    /**
     * Sets the source file path for all locations associated with this diagnostic.
     *
     * <p>Each {@code SourceLocation} in the location list is updated to reference
     * the specified file path.
     *
     * <p>The supplied path is assigned by reference and is not duplicated.
     *
     * @param path              a pointer to the null-terminated source file path
    */
    fun setFilePath(path: pointer<char>)
    {
        for (var i = 0; i < this.locations.length; i++):
        {
            val location: pointer<SourceLocation> =
                this.locations.get(i) as pointer<SourceLocation>
            location.filePath = path
        }
    }


    /**
     * Tests whether this diagnostic is a normal informational message.
     *
     * The diagnostic is considered normal only when its level exactly equals
     * NORMAL_LEVEL.
     *
     * @return                  true if the diagnostic level is NORMAL_LEVEL; otherwise false.
     */
    fun isNormal() -> bool = this.level == NORMAL_LEVEL


    /**
     * Tests whether this diagnostic is an error.
     *
     * The diagnostic is considered an error only when its level exactly equals
     * ERROR_LEVEL. Internal errors are not included by this check.
     *
     * @return                  true if the diagnostic level is ERROR_LEVEL; otherwise false.
     */
    fun isError() -> bool = this.level == ERROR_LEVEL


    /**
     * Tests whether this diagnostic is a warning.
     *
     * The diagnostic is considered a warning only when its level exactly equals
     * WARNING_LEVEL.
     *
     * @return                  true if the diagnostic level is WARNING_LEVEL; otherwise false.
     */
    fun isWarning() -> bool = this.level == WARNING_LEVEL


    /**
     * Tests whether this diagnostic represents an internal compiler error.
     *
     * Internal errors normally indicate an invalid compiler state, a violated
     * internal invariant or another failure that should not result from ordinary
     * user input.
     *
     * The diagnostic is considered an internal error only when its level exactly
     * equals INTERNAL_ERROR_LEVEL.
     *
     * @return                  true if the diagnostic level is INTERNAL_ERROR_LEVEL;
     *                          otherwise false.
     *
     * @note                    Internal errors are intentionally distinct from normal source-code
     *                          errors reported by isError.
     */
    fun isInternalError() -> bool = this.level == INTERNAL_ERROR_LEVEL


    /**
     * Prints this diagnostic to the output.
     *
     * <p>This method formats and writes the information associated with this
     * diagnostic, such as its source location, severity, and message.
     *
     * <p>Only the current diagnostic is printed. Related diagnostics or additional
     * diagnostics stored elsewhere are not processed by this method.
     */
    fun print()
    {

    }
}
