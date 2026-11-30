#file.outerClass("BoundTargetUtil")
package xlang.compiler.semantic.util

import xlang.compiler.ImportAPI
import xlang.compiler.parser.program.ImportDeclaration
import xlang.compiler.parser.program.Struct
import xlang.compiler.semantic.NormalizedProgram
import xlang.compiler.semantic.structure.PackageNode
import xlang.util.ArrayList
import xlang.util.HashSet


fun getNode(boundTarget: pointer<*>, type: int) -> pointer<PackageNode>
{
    if boundTarget == null:
        return null

    if type == ImportDeclaration.NORMALIZED_PROGRAM_TARGET:
    {
        val program: pointer<NormalizedProgram> = boundTarget as pointer<NormalizedProgram>
        return program.getNode()
    }

    if type == ImportDeclaration.IMPORT_API_TARGET:
    {
        val importAPI: pointer<ImportAPI> = boundTarget as pointer<ImportAPI>
        return importAPI.getNode()
    }

    return null
}


fun getModifiers(node: pointer<PackageNode>) -> pointer<HashSet>
{
    if node == null || (!node.isProgram() && !node.isSubProgram()):
        return null

    val program: pointer<NormalizedProgram> = node.getProgram()
    val body: pointer<Struct> = program.getHost() as pointer<Struct>

    return if body == null: null else: body.getModifiers()
}


fun getQualifiedTypeName(node: pointer<PackageNode>) -> pointer<ArrayList>
{
    if node == null:
        return null

    if node.isProgram() || node.isSubProgram():
    {
        val program: pointer<NormalizedProgram> = node.getProgram()
        return program.getQualifiedTypeName()
    }

    if node.isImportedProgram() || node.isSubImportedProgram():
    {
        val importAPI: pointer<ImportAPI> = node.getImportAPI()
        return importAPI.getQualifiedTypeName()
    }

    return null
}
