#file.outerClass("TypeBind")
package xlang.compiler.semantic.bind

import xlang.Diagnostic
import xlang.Diagnostics
import xlang.SourceLocation
import xlang.compiler.semantic.NormalizedProgram
import xlang.compiler.semantic.structure.PackageTree
import xlang.compiler.type.NormalType
import xlang.compiler.type.Type
import xlang.lexer.Token
import xlang.util.ArrayList
import xlang.util.string.StringBuilder


private fun cannotResolveType(type: pointer<Type>) -> pointer<Diagnostic>
{
    val message: pointer<StringBuilder> =
        new StringBuilder(Diagnostic.CANNOT_RESOLVE_TYPE_MSG)
    val tokens: pointer<ArrayList> = if type == null:
            new ArrayList(sizeof(Token))
        else:
            type.getAllTokens()

    for (var i: int = 0; i < tokens.length; i++):
    {
        val token: pointer<Token> = tokens.get(i) as pointer<Token>

        if token != null && token.text != null:
            message.append(token.text)
    }

    return Diagnostic.makeError(
        Diagnostic.CANNOT_RESOLVE_TYPE,
        SourceLocation.fromTokens(null, tokens),
        message.getText())
}


private fun inScope(name: pointer<char>, currentProgram: pointer<NormalizedProgram>) -> bool
{
    return false
}


private fun normalTypeBind(
    unsolvedType: pointer<NormalType>,
    currentProgram: pointer<NormalizedProgram>,
    packageTree: pointer<PackageTree>,
    diagnostics: pointer<Diagnostics>
)
{
    if unsolvedType == null || currentProgram == null ||
        packageTree == null || diagnostics == null:
        return

    // if it is already resolved skip
    if unsolvedType.isResolved():
        return

    val currentPackage: pointer<ArrayList> = currentProgram.getPackageName()
    val currentClass: pointer<StringBuilder> = new StringBuilder(currentProgram.getOwnName())
    val currentFullClass: pointer<StringBuilder> = currentProgram.getFullPathName()

    val typeQName: pointer<ArrayList> = unsolvedType.getQName()
}
