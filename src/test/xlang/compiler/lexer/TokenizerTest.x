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
 */

#file.outerClass("TokenizerTest")
package xlang.compiler.lexer

import xlang.Diagnostics
import xlang.compiler.lexer.Tokenizer
import xlang.compiler.parser.expression.Atom
import xlang.lexer.Token
import xlang.lexer.TokenList
import xlang.test.TestCase
import xlang.test.TestGroup
import xlang.test.TestUnion
import xlang.util.ArrayList
import xlang.util.string.String


val TEST_GROUP: pointer<TestGroup> = genTest()


fun genTest() -> pointer<TestGroup>
{
    val result: pointer<TestGroup> = new TestGroup("xlang.compiler.Tokenizer")
    val pureTokenizeTC: pointer<TestCase> = new TestCase("pureTokenize", pureTokenizeTest)
    val tokenizeTC: pointer<TestCase> = new TestCase("tokenize", tokenizeTest)
    val pureTokenizeUnion: pointer<TestUnion> = new TestUnion(TestCase.TYPE, pureTokenizeTC, null)
    val tokenizeUnion: pointer<TestUnion> = new TestUnion(TestCase.TYPE, tokenizeTC, null)

    result.addTestUnion(pureTokenizeUnion)
    result.addTestUnion(tokenizeUnion)
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("integerAtoms", integerAtomsTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("floatingPointAtoms", floatingPointAtomsTest), null))
    result.addTestUnion(new TestUnion(
        TestCase.TYPE, new TestCase("stringAndIdentifierAtoms", stringAndIdentifierAtomsTest), null))

    return result
}


private fun pureTokenizeTest() -> int
{
    var result: int = charEscapeTest()

    if result != 0:
        return 1

    result = stringEscapeTest()

    if result != 0:
        return 2

    result = forLoopTest()

    if result != 0:
        return 3

    result = numbersTest()

    if result != 0:
        return 4

    result = symbolsTest()

    if result != 0:
        return 5

    result = dotIncDecTest()

    if result != 0:
        return 6

    result = commentsTest()

    if result != 0:
        return 7

    result = invalidIdentTest()

    if result != 0:
        return 8

    result = arrayExpressionTest()

    if result != 0:
        return 9

    result = unclosedBlockCommentTest()

    if result != 0:
        return 10

    result = unclosedStringTest()

    if result != 0:
        return 11

    result = unclosedCharTest()

    if result != 0:
        return 12

    result = positionTest()

    if result != 0:
        return 13

    result = compoundSymbolsTest()

    if result != 0:
        return 14

    return 0
}


private fun tokenizeTest() -> int
{
    var result: int = tokenizeSymbolLineTerminatorTest()

    if result != 0:
        return 1

    result = tokenizeRightBraceLineTerminatorTest()

    if result != 0:
        return 2

    return 0
}


private fun checkTokenList(tokens: pointer<TokenList>, kinds: pointer<int>, texts: pointer<pointer<char>>, length: int) -> int
{
    if tokens.length() != length:
        return 1

    for (var i = 0; i < length; i++):
    {
        val token: pointer<Token> = tokens.get(i)

        if token.kind != kinds[i]:
            return 1

        if !String.streq(token.text, texts[i]):
            return 1
    }

    return 0
}


private fun checkPureTokens(input: pointer<char>, kinds: pointer<int>, texts: pointer<pointer<char>>, length: int) -> int
{
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    val tokens: pointer<TokenList> = Tokenizer.pureTokenize(input, diagnostics)

    if tokens == null || diagnostics.hasError():
        return 1

    return checkTokenList(tokens, kinds, texts, length)
}


private fun checkTokenAt(tokens: pointer<TokenList>, index: int, kind: int, text: pointer<char>) -> int
{
    if tokens == null || index < 0 || index >= tokens.length():
        return 1

    val token: pointer<Token> = tokens.get(index)

    if token == null || token.kind != kind:
        return 1

    if !String.streq(token.text, text):
        return 1

    return 0
}


private fun checkTokens(input: pointer<char>, kinds: pointer<int>, texts: pointer<pointer<char>>, length: int) -> int
{
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    val tokens: pointer<TokenList> = Tokenizer.tokenize(input, diagnostics)

    if tokens == null || diagnostics.hasError():
        return 1

    return checkTokenList(tokens, kinds, texts, length)
}


private fun checkTokenizeError(input: pointer<char>) -> int
{
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    val tokens: pointer<TokenList> = Tokenizer.pureTokenize(input, diagnostics)

    if tokens != null || !diagnostics.hasError():
        return 1

    return 0
}


private fun checkTokenPosition(tokens: pointer<TokenList>, index: int, offset: int, line: int, column: int, length: int) -> int
{
    if tokens.length() <= index:
        return 1

    val token: pointer<Token> = tokens.get(index)

    if token.pos.offset != offset:
        return 1

    if token.pos.line != line:
        return 1

    if token.pos.column != column:
        return 1

    if token.pos.length != length:
        return 1

    return 0
}


private fun tokenizeSymbolLineTerminatorTest() -> int
{
    val kindsSpace: blob[sizeof(int) * 5]
    val textsSpace: blob[sizeof(pointer<char>) * 5]
    val kinds: pointer<int> = kindsSpace as pointer<int>
    val texts: pointer<pointer<char>> = textsSpace as pointer<pointer<char>>

    kinds[0] = Tokenizer.TK_IDENTIFIER
    texts[0] = "a"
    kinds[1] = Tokenizer.PLUS
    texts[1] = "+"
    kinds[2] = Tokenizer.TK_IDENTIFIER
    texts[2] = "b"
    kinds[3] = Tokenizer.TK_LINE_TERMINATOR
    texts[3] = "\n"
    kinds[4] = Token.EOF_KIND
    texts[4] = Token.EOF_STRING

    return checkTokens("a\n+\nb", kinds, texts, 5)
}


private fun tokenizeRightBraceLineTerminatorTest() -> int
{
    val kindsSpace: blob[sizeof(int) * 7]
    val textsSpace: blob[sizeof(pointer<char>) * 7]
    val kinds: pointer<int> = kindsSpace as pointer<int>
    val texts: pointer<pointer<char>> = textsSpace as pointer<pointer<char>>

    kinds[0] = Tokenizer.TK_IDENTIFIER
    texts[0] = "a"
    kinds[1] = Tokenizer.TK_LINE_TERMINATOR
    texts[1] = null
    kinds[2] = Tokenizer.RIGHT_BRACE
    texts[2] = "}"
    kinds[3] = Tokenizer.TK_LINE_TERMINATOR
    texts[3] = null
    kinds[4] = Tokenizer.TK_IDENTIFIER
    texts[4] = "b"
    kinds[5] = Tokenizer.TK_LINE_TERMINATOR
    texts[5] = "\n"
    kinds[6] = Token.EOF_KIND
    texts[6] = Token.EOF_STRING

    return checkTokens("a}b", kinds, texts, 7)
}


private fun commentsTest() -> int
{
    val kindsSpace: blob[sizeof(int) * 12]
    val textsSpace: blob[sizeof(pointer<char>) * 12]
    val kinds: pointer<int> = kindsSpace as pointer<int>
    val texts: pointer<pointer<char>> = textsSpace as pointer<pointer<char>>

    kinds[0] = Tokenizer.TK_IDENTIFIER
    texts[0] = "a"
    kinds[1] = Tokenizer.EQUAL
    texts[1] = "="
    kinds[2] = Tokenizer.TK_INTEGER
    texts[2] = "1"
    kinds[3] = Tokenizer.TK_LINE_TERMINATOR
    texts[3] = null
    kinds[4] = Tokenizer.TK_IDENTIFIER
    texts[4] = "b"
    kinds[5] = Tokenizer.EQUAL
    texts[5] = "="
    kinds[6] = Tokenizer.TK_INTEGER
    texts[6] = "2"
    kinds[7] = Tokenizer.TK_LINE_TERMINATOR
    texts[7] = null
    kinds[8] = Tokenizer.TK_IDENTIFIER
    texts[8] = "c"
    kinds[9] = Tokenizer.EQUAL
    texts[9] = "="
    kinds[10] = Tokenizer.TK_INTEGER
    texts[10] = "3"
    kinds[11] = Token.EOF_KIND
    texts[11] = Token.EOF_STRING

    return checkPureTokens("a=1/*x*/b=2//y\nc=3", kinds, texts, 12)
}


private fun charEscapeTest() -> int
{
    val kindsSpace: blob[sizeof(int) * 13]
    val textsSpace: blob[sizeof(pointer<char>) * 13]
    val kinds: pointer<int> = kindsSpace as pointer<int>
    val texts: pointer<pointer<char>> = textsSpace as pointer<pointer<char>>

    kinds[0] = Tokenizer.TK_IDENTIFIER
    texts[0] = "a"
    kinds[1] = Tokenizer.EQUAL
    texts[1] = "="
    kinds[2] = Tokenizer.TK_CHAR
    texts[2] = "\n"
    kinds[3] = Tokenizer.SEMICOLON
    texts[3] = ";"
    kinds[4] = Tokenizer.TK_IDENTIFIER
    texts[4] = "b"
    kinds[5] = Tokenizer.EQUAL
    texts[5] = "="
    kinds[6] = Tokenizer.TK_CHAR
    texts[6] = "'"
    kinds[7] = Tokenizer.SEMICOLON
    texts[7] = ";"
    kinds[8] = Tokenizer.TK_IDENTIFIER
    texts[8] = "c"
    kinds[9] = Tokenizer.EQUAL
    texts[9] = "="
    kinds[10] = Tokenizer.TK_CHAR
    texts[10] = "\\"
    kinds[11] = Tokenizer.SEMICOLON
    texts[11] = ";"
    kinds[12] = Token.EOF_KIND
    texts[12] = Token.EOF_STRING

    return checkPureTokens("a='\\n'; b='\\''; c='\\\\';", kinds, texts, 13)
}


private fun stringEscapeTest() -> int
{
    val kindsSpace: blob[sizeof(int) * 22]
    val textsSpace: blob[sizeof(pointer<char>) * 22]
    val kinds: pointer<int> = kindsSpace as pointer<int>
    val texts: pointer<pointer<char>> = textsSpace as pointer<pointer<char>>

    kinds[0] = Tokenizer.TK_IDENTIFIER
    texts[0] = "str1"
    kinds[1] = Tokenizer.EQUAL
    texts[1] = "="
    kinds[2] = Tokenizer.TK_STRING
    texts[2] = "hello, this is my own program language!!!"
    kinds[3] = Tokenizer.SEMICOLON
    texts[3] = ";"
    kinds[4] = Tokenizer.TK_IDENTIFIER
    texts[4] = "str2"
    kinds[5] = Tokenizer.EQUAL
    texts[5] = "="
    kinds[6] = Tokenizer.TK_STRING
    texts[6] = "hello, world"
    kinds[7] = Tokenizer.SEMICOLON
    texts[7] = ";"
    kinds[8] = Tokenizer.TK_LINE_TERMINATOR
    texts[8] = null
    kinds[9] = Tokenizer.TK_IDENTIFIER
    texts[9] = "str3"
    kinds[10] = Tokenizer.EQUAL
    texts[10] = "="
    kinds[11] = Tokenizer.TK_STRING
    texts[11] = "\0"
    kinds[12] = Tokenizer.SEMICOLON
    texts[12] = ";"
    kinds[13] = Tokenizer.TK_LINE_TERMINATOR
    texts[13] = null
    kinds[14] = Tokenizer.TK_IDENTIFIER
    texts[14] = "str4"
    kinds[15] = Tokenizer.EQUAL
    texts[15] = "="
    kinds[16] = Tokenizer.KW_NULL
    texts[16] = "null"
    kinds[17] = Tokenizer.SEMICOLON
    texts[17] = ";"
    kinds[18] = Tokenizer.TK_IDENTIFIER
    texts[18] = "q"
    kinds[19] = Tokenizer.EQUAL
    texts[19] = "="
    kinds[20] = Tokenizer.TK_STRING
    texts[20] = "a\"b"
    kinds[21] = Token.EOF_KIND
    texts[21] = Token.EOF_STRING

    return checkPureTokens("str1=\"hello, this is my own program language!!!\"; str2=\"hello, world\"; /* this is a test */ str3=\"\\0\"; /* /* perfect */ str4=null; q=\"a\\\"b\"", kinds, texts, 22)
}


private fun atomTokens(token: pointer<Token>) -> pointer<ArrayList>
{
    // Match the pointer slots used by Parser.makeAtom.
    val tokens: pointer<ArrayList> = new ArrayList(sizeof(pointer<*>))
    tokens.push(token.ref)
    return tokens
}


private fun floatingPointAtomsTest() -> int
{
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    val tokens: pointer<TokenList> = Tokenizer.pureTokenize("1.25f + 16777216.5", diagnostics)
    if tokens == null || diagnostics.hasError() || tokens.length() != 4:
        return 1

    val single: pointer<Atom> = Atom.fromFloat(atomTokens(tokens.get(0)))
    if single == null || !single.isFloatImm() || single.getFloatImm() != 1.25f:
        return 2

    // This value is exact in double but loses its fractional part in float.
    val wide: pointer<Atom> = Atom.fromDouble(atomTokens(tokens.get(2)))
    if wide == null || !wide.isDoubleImm() || wide.getDoubleImm() != 16777216.5:
        return 3

    return 0
}


private fun stringAndIdentifierAtomsTest() -> int
{
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    val tokens: pointer<TokenList> = Tokenizer.pureTokenize("s = \"Hello, World\"", diagnostics)
    if tokens == null || diagnostics.hasError() || tokens.length() != 4:
        return 1

    val literal: pointer<Token> = tokens.get(2)
    val str: pointer<Atom> = Atom.fromStringImm(atomTokens(literal))
    if str == null || !str.isStringImm() || str.getStringImm() != literal.text:
        return 2
    if !String.streq(str.getStringImm(), "Hello, World"):
        return 3

    val name: pointer<Token> = tokens.get(0)
    val ident: pointer<Atom> = Atom.fromIdentifier(atomTokens(name))
    if ident == null || !ident.isIdentifier() || ident.getIdentifier() != name.text:
        return 4
    if !String.streq(ident.getIdentifier(), "s"):
        return 5

    return 0
}


private fun checkIntegerAtom(token: pointer<Token>, kind: int, expected: long) -> bool
{
    if token == null || token.kind != kind:
        return false

    if kind == Tokenizer.TK_INTEGER:
    {
        val integer: pointer<Atom> = Atom.fromInt(atomTokens(token))
        return integer != null && (integer.getIntImm() as long) == expected
    }

    val wide: pointer<Atom> = Atom.fromLong(atomTokens(token))
    return wide != null && wide.getLongImm() == expected
}


private fun checkIntegerPair(source: pointer<char>, kind: int, left: long, right: long) -> bool
{
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    val tokens: pointer<TokenList> = Tokenizer.pureTokenize(source, diagnostics)
    if tokens == null || diagnostics.hasError():
        return false

    // Unary minus is a separate token. The atom holds the positive magnitude.
    val index: int = if right < 0L: 3 else: 2
    if tokens.length() != index + 2 || checkTokenAt(tokens, 1, Tokenizer.PLUS, "+") != 0:
        return false
    if right < 0L && checkTokenAt(tokens, 2, Tokenizer.MINUS, "-") != 0:
        return false

    val magnitude: long = if right < 0L: -right else: right
    return checkIntegerAtom(tokens.get(0), kind, left) &&
        checkIntegerAtom(tokens.get(index), kind, magnitude)
}


private fun integerAtomsTest() -> int
{
    if !checkIntegerPair("1 + 1", Tokenizer.TK_INTEGER, 1L, 1L):
        return 1
    if !checkIntegerPair("1 + -2", Tokenizer.TK_INTEGER, 1L, -2L):
        return 2
    if !checkIntegerPair("010 + 0009", Tokenizer.TK_INTEGER, 10L, 9L):
        return 3
    if !checkIntegerPair("0 + 0x2A", Tokenizer.TK_INTEGER, 0L, 42L):
        return 4
    if !checkIntegerPair("1L + -2L", Tokenizer.TK_LONG, 1L, -2L):
        return 5
    if !checkIntegerPair("000L + 010l", Tokenizer.TK_LONG, 0L, 10L):
        return 6
    if !checkIntegerPair("4294967296L + 0X1Fl", Tokenizer.TK_LONG, 4294967296L, 31L):
        return 7
    return 0
}


private fun numbersTest() -> int
{
    val kindsSpace: blob[sizeof(int) * 10]
    val textsSpace: blob[sizeof(pointer<char>) * 10]
    val kinds: pointer<int> = kindsSpace as pointer<int>
    val texts: pointer<pointer<char>> = textsSpace as pointer<pointer<char>>

    kinds[0] = Tokenizer.TK_INTEGER
    texts[0] = "0x1f"
    kinds[1] = Tokenizer.PLUS
    texts[1] = "+"
    kinds[2] = Tokenizer.MINUS
    texts[2] = "-"
    kinds[3] = Tokenizer.TK_LONG
    texts[3] = "42L"
    kinds[4] = Tokenizer.STAR
    texts[4] = "*"
    kinds[5] = Tokenizer.TK_FLOAT
    texts[5] = "3.14e-2f"
    kinds[6] = Tokenizer.TK_DOUBLE
    texts[6] = "1e10"
    kinds[7] = Tokenizer.TK_DOUBLE
    texts[7] = "1."
    kinds[8] = Tokenizer.TK_DOUBLE
    texts[8] = "0x1.8p10"
    kinds[9] = Token.EOF_KIND
    texts[9] = Token.EOF_STRING

    return checkPureTokens("0x1f + -42L * 3.14e-2f 1e10 1. 0x1.8p10", kinds, texts, 10)
}


private fun forLoopTest() -> int
{
    val kindsSpace: blob[sizeof(int) * 24]
    val textsSpace: blob[sizeof(pointer<char>) * 24]
    val kinds: pointer<int> = kindsSpace as pointer<int>
    val texts: pointer<pointer<char>> = textsSpace as pointer<pointer<char>>

    kinds[0] = Tokenizer.KW_FOR
    texts[0] = "for"
    kinds[1] = Tokenizer.LEFT_PAREN
    texts[1] = "("
    kinds[2] = Tokenizer.TK_IDENTIFIER
    texts[2] = "x"
    kinds[3] = Tokenizer.EQUAL
    texts[3] = "="
    kinds[4] = Tokenizer.TK_IDENTIFIER
    texts[4] = "a_address"
    kinds[5] = Tokenizer.DOT
    texts[5] = "."
    kinds[6] = Tokenizer.TK_IDENTIFIER
    texts[6] = "getSize"
    kinds[7] = Tokenizer.LEFT_PAREN
    texts[7] = "("
    kinds[8] = Tokenizer.RIGHT_PAREN
    texts[8] = ")"
    kinds[9] = Tokenizer.SEMICOLON
    texts[9] = ";"
    kinds[10] = Tokenizer.TK_IDENTIFIER
    texts[10] = "x"
    kinds[11] = Tokenizer.LESS_EQUAL
    texts[11] = "<="
    kinds[12] = Tokenizer.TK_INTEGER
    texts[12] = "10"
    kinds[13] = Tokenizer.SEMICOLON
    texts[13] = ";"
    kinds[14] = Tokenizer.TK_IDENTIFIER
    texts[14] = "x"
    kinds[15] = Tokenizer.STAR_EQUAL
    texts[15] = "*="
    kinds[16] = Tokenizer.TK_INTEGER
    texts[16] = "2"
    kinds[17] = Tokenizer.RIGHT_PAREN
    texts[17] = ")"
    kinds[18] = Tokenizer.TK_LINE_TERMINATOR
    texts[18] = null
    kinds[19] = Tokenizer.TK_IDENTIFIER
    texts[19] = "print"
    kinds[20] = Tokenizer.LEFT_PAREN
    texts[20] = "("
    kinds[21] = Tokenizer.TK_IDENTIFIER
    texts[21] = "x"
    kinds[22] = Tokenizer.RIGHT_PAREN
    texts[22] = ")"
    kinds[23] = Token.EOF_KIND
    texts[23] = Token.EOF_STRING

    return checkPureTokens("for (x = a_address.getSize(); x <= 10; x *= 2) /* iterate the list */ print(x) // this is a comment too", kinds, texts, 24)
}


private fun symbolsTest() -> int
{
    val kindsSpace: blob[sizeof(int) * 28]
    val textsSpace: blob[sizeof(pointer<char>) * 28]
    val kinds: pointer<int> = kindsSpace as pointer<int>
    val texts: pointer<pointer<char>> = textsSpace as pointer<pointer<char>>

    kinds[0] = Tokenizer.TK_IDENTIFIER
    texts[0] = "a"
    kinds[1] = Tokenizer.DOUBLE_LESS_EQUAL
    texts[1] = "<<="
    kinds[2] = Tokenizer.TK_INTEGER
    texts[2] = "1"
    kinds[3] = Tokenizer.SEMICOLON
    texts[3] = ";"
    kinds[4] = Tokenizer.TK_IDENTIFIER
    texts[4] = "b"
    kinds[5] = Tokenizer.DOUBLE_GREATER_EQUAL
    texts[5] = ">>="
    kinds[6] = Tokenizer.TK_INTEGER
    texts[6] = "2"
    kinds[7] = Tokenizer.SEMICOLON
    texts[7] = ";"
    kinds[8] = Tokenizer.TK_IDENTIFIER
    texts[8] = "c"
    kinds[9] = Tokenizer.BANG_CARET_EQUAL
    texts[9] = "!^="
    kinds[10] = Tokenizer.TK_INTEGER
    texts[10] = "3"
    kinds[11] = Tokenizer.SEMICOLON
    texts[11] = ";"
    kinds[12] = Tokenizer.TK_IDENTIFIER
    texts[12] = "d"
    kinds[13] = Tokenizer.DOUBLE_STAR_EQUAL
    texts[13] = "**="
    kinds[14] = Tokenizer.TK_INTEGER
    texts[14] = "4"
    kinds[15] = Tokenizer.SEMICOLON
    texts[15] = ";"
    kinds[16] = Tokenizer.TK_IDENTIFIER
    texts[16] = "e"
    kinds[17] = Tokenizer.ARROW
    texts[17] = "->"
    kinds[18] = Tokenizer.TK_IDENTIFIER
    texts[18] = "f"
    kinds[19] = Tokenizer.SEMICOLON
    texts[19] = ";"
    kinds[20] = Tokenizer.TK_IDENTIFIER
    texts[20] = "g"
    kinds[21] = Tokenizer.TRIPLE_EQUAL
    texts[21] = "==="
    kinds[22] = Tokenizer.TK_IDENTIFIER
    texts[22] = "h"
    kinds[23] = Tokenizer.SEMICOLON
    texts[23] = ";"
    kinds[24] = Tokenizer.TK_IDENTIFIER
    texts[24] = "i"
    kinds[25] = Tokenizer.BANG_DOUBLE_EQUAL
    texts[25] = "!=="
    kinds[26] = Tokenizer.TK_IDENTIFIER
    texts[26] = "j"
    kinds[27] = Token.EOF_KIND
    texts[27] = Token.EOF_STRING

    return checkPureTokens("a<<=1; b>>=2; c!^=3; d**=4; e->f; g===h; i!==j", kinds, texts, 28)
}


private fun compoundSymbolsTest() -> int
{
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    val tokens: pointer<TokenList> = Tokenizer.pureTokenize(
        "inv !x; a xor b; a xnor b; a implies b; a nimplies b; a !&& b; a !|| b; a !^ b; a -> b; a !-> b; a <-> b; a !<-> b; a ~= b",
        diagnostics)

    if tokens == null || diagnostics.hasError() || tokens.length() != 52:
        return 1

    if checkTokenAt(tokens, 0, Tokenizer.KW_INV, "inv") != 0:
        return 2

    if checkTokenAt(tokens, 1, Tokenizer.BANG, "!") != 0:
        return 3

    if checkTokenAt(tokens, 5, Tokenizer.KW_XOR, "xor") != 0:
        return 4

    if checkTokenAt(tokens, 9, Tokenizer.KW_XNOR, "xnor") != 0:
        return 5

    if checkTokenAt(tokens, 13, Tokenizer.KW_IMPLIES, "implies") != 0:
        return 6

    if checkTokenAt(tokens, 17, Tokenizer.KW_NIMPLIES, "nimplies") != 0:
        return 7

    if checkTokenAt(tokens, 21, Tokenizer.BANG_DOUBLE_AMPERSAND, "!&&") != 0:
        return 8

    if checkTokenAt(tokens, 25, Tokenizer.BANG_DOUBLE_PIPE, "!||") != 0:
        return 9

    if checkTokenAt(tokens, 29, Tokenizer.BANG_CARET, "!^") != 0:
        return 10

    if checkTokenAt(tokens, 33, Tokenizer.ARROW, "->") != 0:
        return 11

    if checkTokenAt(tokens, 37, Tokenizer.NOT_ARROW, "!->") != 0:
        return 12

    if checkTokenAt(tokens, 41, Tokenizer.DOUBLE_ARROW, "<->") != 0:
        return 13

    if checkTokenAt(tokens, 45, Tokenizer.BANG_DOUBLE_ARROW, "!<->") != 0:
        return 14

    if checkTokenAt(tokens, 49, Tokenizer.TILDE_EQUAL, "~=") != 0:
        return 15

    return 0
}


private fun invalidIdentTest() -> int
{
    return checkTokenizeError("123abc")
}


private fun dotIncDecTest() -> int
{
    val kindsSpace: blob[sizeof(int) * 10]
    val textsSpace: blob[sizeof(pointer<char>) * 10]
    val kinds: pointer<int> = kindsSpace as pointer<int>
    val texts: pointer<pointer<char>> = textsSpace as pointer<pointer<char>>

    kinds[0] = Tokenizer.TK_IDENTIFIER
    texts[0] = "a"
    kinds[1] = Tokenizer.DOT
    texts[1] = "."
    kinds[2] = Tokenizer.TK_IDENTIFIER
    texts[2] = "b"
    kinds[3] = Tokenizer.DOT
    texts[3] = "."
    kinds[4] = Tokenizer.TK_IDENTIFIER
    texts[4] = "c"
    kinds[5] = Tokenizer.DOUBLE_PLUS
    texts[5] = "++"
    kinds[6] = Tokenizer.TK_IDENTIFIER
    texts[6] = "d"
    kinds[7] = Tokenizer.DOUBLE_MINUS
    texts[7] = "--"
    kinds[8] = Tokenizer.TK_IDENTIFIER
    texts[8] = "e"
    kinds[9] = Token.EOF_KIND
    texts[9] = Token.EOF_STRING

    return checkPureTokens("a.b . c ++d -- e", kinds, texts, 10)
}


private fun arrayExpressionTest() -> int
{
    val kindsSpace: blob[sizeof(int) * 18]
    val textsSpace: blob[sizeof(pointer<char>) * 18]
    val kinds: pointer<int> = kindsSpace as pointer<int>
    val texts: pointer<pointer<char>> = textsSpace as pointer<pointer<char>>

    kinds[0] = Tokenizer.TK_IDENTIFIER
    texts[0] = "arr"
    kinds[1] = Tokenizer.LEFT_BRACKET
    texts[1] = "["
    kinds[2] = Tokenizer.TK_IDENTIFIER
    texts[2] = "i"
    kinds[3] = Tokenizer.DOUBLE_PLUS
    texts[3] = "++"
    kinds[4] = Tokenizer.RIGHT_BRACKET
    texts[4] = "]"
    kinds[5] = Tokenizer.PLUS_EQUAL
    texts[5] = "+="
    kinds[6] = Tokenizer.LEFT_PAREN
    texts[6] = "("
    kinds[7] = Tokenizer.TK_IDENTIFIER
    texts[7] = "x"
    kinds[8] = Tokenizer.LESS
    texts[8] = "<"
    kinds[9] = Tokenizer.TK_INTEGER
    texts[9] = "2"
    kinds[10] = Tokenizer.RIGHT_PAREN
    texts[10] = ")"
    kinds[11] = Tokenizer.DOUBLE_STAR
    texts[11] = "**"
    kinds[12] = Tokenizer.TK_INTEGER
    texts[12] = "3"
    kinds[13] = Tokenizer.MINUS
    texts[13] = "-"
    kinds[14] = Tokenizer.TK_IDENTIFIER
    texts[14] = "y"
    kinds[15] = Tokenizer.DOUBLE_MINUS
    texts[15] = "--"
    kinds[16] = Tokenizer.SEMICOLON
    texts[16] = ";"
    kinds[17] = Token.EOF_KIND
    texts[17] = Token.EOF_STRING

    return checkPureTokens("arr[i++] += (x<2) ** 3 - y--;", kinds, texts, 18)
}


private fun unclosedBlockCommentTest() -> int
{
    return checkTokenizeError("a=1; /* block\nstill")
}


private fun unclosedStringTest() -> int
{
    return checkTokenizeError("a = \"this is unclosed\n")
}


private fun unclosedCharTest() -> int
{
    return checkTokenizeError("c = '\\t\n")
}


private fun positionTest() -> int
{
    val diagnostics: pointer<Diagnostics> = new Diagnostics()
    val tokens: pointer<TokenList> = Tokenizer.pureTokenize("foo = 42;", diagnostics)

    if tokens == null || diagnostics.hasError():
        return 1

    if checkTokenPosition(tokens, 0, 0, 1, 1, 3) != 0:
        return 1

    if checkTokenPosition(tokens, 1, 4, 1, 5, 1) != 0:
        return 1

    if checkTokenPosition(tokens, 2, 6, 1, 7, 2) != 0:
        return 1

    if checkTokenPosition(tokens, 3, 8, 1, 9, 1) != 0:
        return 1

    return 0
}
