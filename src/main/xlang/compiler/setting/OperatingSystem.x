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

import xlang.compiler.parser.expression.Atom
import xlang.compiler.parser.program.PreprocessSetting
import xlang.util.ArrayList
import xlang.util.IO
import xlang.util.Memory
import xlang.util.string.StringBuilder


/**
 * Defines constants representing system bit widths
 * and the number of bits contained in a byte.
 *
 * These constants can be used to describe either the current
 * execution environment or a compilation target.
 */
struct SystemBits
{
    // Number of bits contained in a single byte.
    static val BITS_PER_BYTE: int = 8

    // Represents a 64-bit system.
    static val BITS_64: int = 64

    // Represents a 32-bit system.
    static val BITS_32: int = 32

    // Represents a 16-bit system.
    static val BITS_16: int = 16
}


/**
 * Defines constants identifying operating-system platforms.
 *
 * These constants can be used to describe either the current
 * execution environment or a compilation target.
 *
 * Platform identifiers are independent of the underlying
 * processor architecture and system bit width.
 */
struct Platform
{
    // Represents the Microsoft Windows platform.
    static val WINDOWS: int = 0

    // Represents the Linux platform.
    static val LINUX: int = 1

    // Represents the Apple macOS platform.
    static val MACOS: int = 2
}


/**
 * Stores global configuration for the current compiler invocation.
 *
 * OperatingSystem contains options that affect compiler-wide behavior,
 * including the number of worker threads and the selected target platform.
 * These values may be configured before parsing, semantic analysis, or code
 * generation begins and are then shared across compiler components.
 *
 * A single shared instance is created for the compiler process and can be
 * accessed through {@link #getInstance()}.
 *
 * Unless explicitly changed, the compiler uses one worker thread and targets
 * a 64-bit Windows system.
 */
struct OperatingSystem
{
    /**
     * Returns the shared compiler settings instance.
     *
     * All compiler components accessing this method receive the same settings
     * object.
     *
     * @return the global OperatingSystem instance
     */
    static fun getInstance() -> pointer<OperatingSystem> = new OperatingSystem()


    /**
     * Number of worker threads available to the compiler.
     *
     * A value of one causes compiler work to execute without additional
     * parallel worker threads.
     */
    private var thread: int

    /**
     * Bit width of the selected target system.
     *
     * The value is expected to correspond to one of the constants defined by
     * {@code SystemBits}.
     */
    private var systemBits: int

    /**
     * Operating-system family targeted by generated output.
     *
     * The value is expected to correspond to one of the constants defined by
     * {@code Platform}.
     */
    private var operatingSystem: int


    /**
     * Creates compiler settings using the default configuration.
     *
     * The default target is a 64-bit Windows system and the compiler is
     * configured to use a single worker thread.
     */
    constructor()
    {
        this.thread = 1
        this.systemBits = SystemBits.BITS_64
        this.operatingSystem = Platform.WINDOWS
    }


    /**
     * Returns the configured number of worker threads.
     *
     * @return the number of worker threads available to the compiler
     */
    fun getThread() -> int = this.thread


    /**
     * Sets the number of worker threads available to the compiler.
     *
     * The method returns this instance so multiple compiler settings may be
     * configured using chained calls.
     *
     * @param thread number of worker threads to use
     * @return this OperatingSystem instance
     */
    fun setThread(thread: int) -> pointer<OperatingSystem>
    {
        this.thread = thread
        return this
    }


    /**
     * Returns the bit width of the selected target system.
     *
     * @return the target-system bit width
     */
    fun getSystemBits() -> int = this.systemBits


    /**
     * Sets the bit width of the target system.
     *
     * The supplied value should normally be one of the constants provided by
     * {@code SystemBits}.
     *
     * @param systemBits bit width of the target system
     * @return this OperatingSystem instance
     */
    fun setSystemBits(systemBits: int) -> pointer<OperatingSystem>
    {
        this.systemBits = systemBits
        return this
    }


    /**
     * Returns the operating-system family selected as the compilation target.
     *
     * @return the target operating-system family
     */
    fun getOperatingSystem() -> int = this.operatingSystem


    /**
     * Sets the operating-system family targeted by generated output.
     *
     * The supplied value should normally be one of the constants provided by
     * {@code Platform}.
     *
     * @param operatingSystem target operating-system family
     * @return this OperatingSystem instance
     */
    fun setOperatingSystem(operatingSystem: int) -> pointer<OperatingSystem>
    {
        this.operatingSystem = operatingSystem
        return this
    }


    /**
     * Retrieves the pointer size in bytes based on the configured system bit width.
     *
     * The pointer size is calculated by dividing the system bit width
     * by SystemBits.BITS_PER_BYTE.
     *
     * @return                  the size of a pointer in bytes.
     */
    fun getPointerSize() -> int = this.systemBits / SystemBits.BITS_PER_BYTE
}
