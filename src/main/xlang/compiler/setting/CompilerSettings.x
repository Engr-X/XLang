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

package xlang.compiler.setting

import xlang.compiler.parser.program.PreprocessSetting
import xlang.util.StringBuilder


/**
 * Maintains compiler settings associated with a source file.
 *
 * These settings are initialized with default values and may
 * be overridden by preprocessing settings declared in the source file.
 */
struct CompilerSettings
{
    /**
     * Defines the qualified setting name used to override
     * the outer class name associated with a source file.
     */
    private static val OUTER_CLASS_KEY: pointer<char> = "file.outerClass"

    // Defines the suffix appended to the default outer class name.
    private static val OUTER_CLASS_POSTFIX: pointer<char> = "X"

    // Stores the outer class name associated with the current source file.
    private val outerClass: pointer<StringBuilder>


    /**
     * Creates a compiler settings instance with the specified
     * base outer class name.
     *
     * The default outer class name is constructed by appending
     * OUTER_CLASS_POSTFIX to the supplied name.
     *
     * @param outerClass        a pointer to the base outer class name.
     */
    constructor(outerClass: pointer<char>)
    {
        this.outerClass = new StringBuilder(outerClass)
        this.outerClass.append(OUTER_CLASS_POSTFIX)
    }
    

    /**
     * Retrieves the outer class name associated with the current source file.
     *
     * @return                  a pointer to the string containing
     *                          the outer class name.
     *
     * @note                    The underlying StringBuilder is returned
     *                          directly without being copied or cloned.
     */
    fun getOuterClassName() -> pointer<char> = this.outerClass.getText()


    /**
     * Applies a preprocessing setting to this compiler settings instance.
     *
     * <p>If {@code setting} is {@code null}, no changes are made and this
     * instance is returned unchanged.
     *
     * <p>The setting is identified by its qualified name. Recognized settings
     * are parsed and stored in the corresponding fields of this instance.
     *
     * <p>Currently, the following setting is supported:
     * <ul>
     *     <li>
     *         {@code file.outerClass} - Specifies the name of the outer class
     *         associated with the current source file. The value is obtained from
     *         the first token of the first value atom.
     *     </li>
     * </ul>
     *
     * <p>Unrecognized settings are ignored.
     *
     * @param setting           a pointer to the preprocessing setting to apply
     * @return                  this {@code CompilerSettings} instance
     */
    private fun register(setting: pointer<PreprocessSetting>) -> pointer<CompilerSettings>
    {
        if setting == null:
            return this

        val name: pointer<QualifiedName> = setting.getName()
        val nameString: pointer<StringBuilder> = name.toString()

        if nameString.equals(OUTER_CLASS_KEY):
        {
            val atom: pointer<Atom> = setting.getValue().get(0) as pointer<Atom>
            val token: pointer<Token> = atom.getAllTokens().get(0) as pointer<Token>
            this.outerClass = token.text
        }

        return this
    }


    /**
     * Applies all preprocessing settings to this compiler settings instance.
     *
     * <p>Settings are applied in list order through {@link #set}. If the same
     * option appears more than once, the later setting may replace the value
     * established by an earlier one.
     *
     * <p>If {@code settings} is {@code null}, no changes are made.
     *
     * @param settings          preprocessing settings to apply, or {@code null}
     *
     * @return                  this {@code CompilerSettings} instance
     */
    fun registerAll(settings: pointer<ArrayList>) -> pointer<CompilerSettings>
    {
        if settings == null:
            return this

        for (var i = 0; i < settings.length; i++):
            this.register(settings.get(i) as pointer<PreprocessSetting>)

        return this
    }
}
