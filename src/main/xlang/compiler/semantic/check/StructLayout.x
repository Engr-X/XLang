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

#file.outerClass("StructLayout")
package xlang.compiler.semantic.check


// Members must contain fields already determined to have non-constant blob sizes.
private fun fieldSizeNoneConstant(members: pointer<ArrayList>) -> pointer<Diagnostic>
{
    if members == null:
        return null

    val locations: pointer<ArrayList> = new ArrayList(sizeof(SourceLocation))
    val message: pointer<StringBuilder> = new StringBuilder(Diagnostic.FIELD_SIZE_NOT_CONSTANT_MSG)
    var count: int = 0

    for (var i: int = 0; i < members.length; i++):
    {
        val member: pointer<Member> = members.get(i) as pointer<Member>

        if member == null || !member.isField():
            continue

        val field: pointer<Field> = member.getHost() as pointer<Field>

        if field == null || field.getFieldName() == null:
            continue

        val type: pointer<Type> = field.getFieldTypeRef()

        if type == null || type.getKind() != Type.BLOB_KIND:
            continue

        val blobT: pointer<BlobType> = type.getHost() as pointer<BlobType>
        val expr: pointer<Expression> = if blobT == null: null else: blobT.getBlobSize()

        if expr == null:
            continue

        if count > 0:
            message.append(", ")

        message.append(field.getFieldName())
        locations.pushAll(SourceLocation.fromTokens(null, expr.getAllTokens()))
        count++
    }

    if count == 0:
        return null

    return Diagnostic.makeError(Diagnostic.FIELD_SIZE_NOT_CONSTANT, locations, message.getText())
}
