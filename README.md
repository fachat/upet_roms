
# 65xx ROM code for the MicroPET 3.x, Ultra-CPU 2.x, and Ulti-PET 1.x

This is part of a larger project with multiple boards, with [upet_family](https://github.com/fachat/upet_family) as parent repository.

The three boards from the title use a Spartan 6 FPGA, that provides a flexible
memory mapping. On boot, the FPGA loads a block (256 bytes) from the SPI boot flash ROM
into the top page of memory for the CPU (in bank0, and the CPU takes it from there).

All three boards use the same basic architecture based on the [Ultra-CPU](https://github.com/fachat/csa_ultracpu), which
contains the CPU, RAM, FPGA, USB, video output, etc, and uses I/O via the CS/A bus.
That is why they can use the same code base.

![Micro-PET architecture](images/upet-system-architecture.png)

This repository builds an *spiimg* for the boot flash ROM, that 
contains the initial program loader (IPL), a boot menu, and various ROM images
to run as Commodore PET machines, as described below.

Note that the *spiimg* is now the default with the current FPGA programming
based on a 54 MHz base clock.

# ROM contents

This folder contains files and code to build a ROM image that can be burned into the 512k ROM on the board, so that it actually boots.

- iplldr.a65: initial program loader, boots the machine by:
-- copying over character ROM image from start of ROM ($0f0000) to start of bank 7 (in RAM)
-- letting the user select which machine to boot (BASIC 2, BASIC 4/40 columns, BASIC 4/80 columns)
-- copying over selected PET ROM image to bank 0 ($a000-$ffff) ...
-- and executes a JMP through the RESET vector

For this work the ROM needs to contain:
- boot code
- character ROM
- system ROMs

## SPI FLash Memory Map

The IPL triggered by the CPLD loads the first 256 byte from the SPI flash. Following that is the
rest of the boot code as loaded by the initial IPL loader.
Then follow the various ROM images.

	Boot Image

        +----+ $2c800
        |    |         BASIC 1 and 2 boot code (rom12, 2k)
        +----+ $2c000
        |    |         autoload code (2k)
        +----+ $2b800
        |    |         HSG card ROM ($a000, only the first $f00 bytes are used)
        +----+ $2a800
        |    |         BASIC 4 boot code (rom4)
        +----+ $29800
        |    |         supermon816 (6k)
        +----+ $28000
        |    |         IOEXT: serial (rs232) and I2C driver
        +----+ $27000
        |    |         PET burn-in tests (8k)
        +----+ $25000
        |    |         Fast IEC code, incl dispatcher
        +----+ $24000
        |    |         4x EDITOR
         ...           ROM images for
        |    |         business keyboard (Ext./orig, 40/80 cols)
        +----+ $1ffff
        |    |         SD-Card DOS code
        |    |         (16k)
        |    |
        +----+ $1c000
        |    |         USB driver code
        |    |         (8k)
        +----+ $1a000
        |    |         BASIC 1 alternate charrom 
        |    |         (as 16 byte/char)
        +----+ $18000
        |    |         8x BASIC 4 EDITOR
         ...           ROM images ($e000-$efff)
        |    |         Extended/orig, 40/80 columns, N-type/C64 kbd
        |    |
        +----+ $10000
        |    |         BASIC 4 Kernal ROM image
        +----+ $0F000
        |    |         BASIC 4 
        |    |         ROM image ($b000-$dfff)
        |    |         
        +----+ $0c000
        |    |         BASIC 2 
        |    |         ROM image ($c000-$ffff)
        |    |  
        |    |       
        +----+ $08000
        |    |         BASIC 1 
        |    |         ROM image ($c000-$ffff)
        |    |
        |    |
        +----+ $04000
        |    |         8k PET charrom
        |    |         (16 byte per character)
        +----+ $02000
        |    |         Boot loader, first 256 byte IPL's by CPLD
        |    |
        +----+ $00000

## Build

To build the ROM, just run "make".
This build process for bootimg downloads the necessary ROM images and sub-repos from the internet, builds the boot loader, and combines everything into a single boot image.
Then burn the resulting file "spiimg" into the lowest bank of the SPI Flash ROM (Address 0)

All temporary files are generated in the "build" folder, and are removed with "make clean".
The original ROM images are downloaded into the "roms" folder if they are missing there. "make distclean" removes them as well, so that they are downloaded again.

### Version

The boot menu shows the versions of the FPGA and of the ROM image, in the two lines above the status line:

	FPGA: ULTIPET 1.3A 20270102-1150
	ROM:  0.9.0 5FFDA75+ 20270102-1718

- FPGA: the identification string from the FPGA. "N/A" on the CPLD and on older FPGA versions that do not have it.
- ROM: the git tag if there is one (the first one, max. 8 characters), the git commit, and the date and time of the build.
  A "+" after the commit means that there were changes that are not committed, in this repo or in any of the sub-repos.

This is done by *mkversion.sh* during the build. It also writes the file *spiimg.log*, with commit, tag, and the
modified files with the time of the last change, for this repo and each of the sub-repos.
Commit it together with the *spiimg*.

To get an image without "+", first commit the changes (and set the tag), then run "make", and then
commit *spiimg* and *spiimg.log*. Such a commit that only has a new image does not count as a new version.
Changes in the documentation of this repo, and files that are modified by the build itself, do not count for the "+".

## Files

The following files are test files, or to build the ROMs:

- mkversion.sh: gets the version of the ROM image from git, and writes the build log, see [above](#version)
- char8to16.c: converts a character ROM with 8 pixel rows per character to a 16 row per character image
- charPet2Invers.c: a PET charrom is only 2k and lacks inverted characters, as they are generated by hardware. This small program creates, from the 2k PET image, a full 4k image that contains the inverted characeters
- edit....asm: control files for Steve Gray's editor ROM project, to build the custom editor ROMs
-- edit40gx: 40 column for graphics keyboard with wedge and special keys
-- edit80gx: 80 column for graphics keyboard with wedge and special keys
-- edit40gxc: 40 column for C64 keyboard with wedge and special keys
-- edit80gxc: 80 column for C64 keyboard with wedge and special keys
-- edit40gc: 40 column for C64 keyboard (no further extensions) 
-- edit80gc: 80 column for C64 keyboard (no further extensions)

## ROM features

The editor ROMs are non-standard, and feature some extensions.
Note that they are only available for BASIC 4 variants. BASIC 1 and 2 are only just that.

### Extended versus Base ROMs

In the boot menu you can select the various model. By default the 
extended editor ROM is loaded where available (i.e. including wedge and special keys).
If you select the model while pressing the LEFT SHIFT, the unmodified ROM
is loaded. One exception: there is no original 80 column N-type keyboard ROM, so 
a contemporary adaption is used.

The BASIC 1 Kernal has the problem that its IEEE488 routines are broken.
Therefore, by default, a version that is patched to fix this is loaded,
so IEEE488 can be used. Selecting "1" with LEFT-SHIFT pressed installs
the original BASIC 1 ROMs.

Note that pressing the RIGHT SHIFT is not what you want. Doing this on the
N-type keyboard makes the select routing think you are using a C64 keyboard
instead, and the machine becomes unusable.

### Graphics keyboard ROMs

These are derived from the standard PET ROMs, but feature some extensions:

1. Shift + '@': switch between text and graphics display.
1. '@' + Left-Shift + Right-Shift + DEL: reset the PET

### C64 keyboard ROMs

The ...gc ROM files enable the use of a C64 keyboard instead of a PET graphics keyboard. 
The initial boot loader, where the model is selected detects the keyboard used using the numbers
pressed to select the model, and automatically loads the correct ROM.

Note that due to code size restrictions, only the normal and shifted keys are supported. CBM and Control
are currently ignored.

The follwing features are present:

1. Shift + Left-Arrow: switch between text and graphics display.
1. Ctrl + Left-Shift + Right-Shift + DEL: reset the PET

### High Speed Graphics card

For BASIC 4 (options 4, 6 and 8, normal and shifted), the settings menu has the option HSG CARD. It enables the emulation of the
"High Speed Graphics" card for the CBM 8032:

- ".": off
- "5": 512x512 pixels, EF9365 (version A of the card)
- "2": 512x256 pixels with two pages, EF9366 (version B)

The option is only shown when the FPGA has the drawing engine. The boot code then loads the ROM of the card to $a000-$aeff, maps its registers
to $af00-$afff, and uses the video RAM at $090000-$097fff for the graphics. The graphics have the colour of the SCREEN COL option.

Start the BASIC extension with SYS 40960. See the manual (`docs/hsg-manual-english.pdf` in the FPGA repository) for the commands.
Use a 50 Hz video mode. At 60 Hz the first and last lines are not visible.

### HAL PCG-6500

The option HAL PCG in the settings menu enables the emulation of the HAL PCG-6500 programmable character generator, which programs
use through the user port. It is available for all boot options, when the FPGA has the emulation. It changes the copy
of the character ROM at $082000 in the video RAM, that is made by the boot code.

### Autoload

Pressing `L` in the boot menu, or `A` in the settings menu (where `L` loads the settings), sets up one of the boot options, but then loads and starts a program from disk instead of starting BASIC.
It is configured on the second page of the settings menu (move the cursor down behind the last option). Space or cursor right
selects the next value, cursor left the previous one. As the other settings, they are stored with `S`.

- AUTO CONFIG: the boot option to set up: 1, 2, 4, 6, or 8, or the same with SHIFT. Default is 8.
- AUTO UNIT: unit number to load from, 8-30. Default is 8. Which drive this is depends on the settings SD-CARD, SD UNIT, SER IEC and UNIT +16 of the selected boot option, exactly as for LOAD in BASIC. BASIC 1 and 2 only have the IEEE488 bus.
- AUTO DRIVE: drive number 0-9, or NONE to not send a drive number. Default is NONE.
- AUTO CD:/: send the command `CD:/` to the drive first, to leave the subdirectory of e.g. the last game. With AUTO DRIVE set it is sent as e.g. `CD4:/`. Errors are ignored, so it can also be used with drives that do not have directories. Default is off.
- AUTO FILE: file name to load, `AUTOLOAD`, `*` or `LOADER`. Default is `AUTOLOAD`.

The program is loaded to the address in its first two bytes.

A program with the load address $0401 is a BASIC program. The normal cold start of BASIC is done, and then the program is started as with RUN. The DOS wedge and the banner of the extended editor
are not active, as they use the keyboard buffer. Use SYS 59648 to enable them.
The unit number and the file name (with the drive number, if there is one) are set in the variables of the ROM as after LOAD, so that the program can load
more files from the same place. With BASIC 2 and 4 these are $d4 (unit), $d1 (length of the name) and $da/$db (its address), with BASIC 1 $f1, $ee and $f9/$fa.

All other programs are machine code, and started with a jump to the load address, which must be $0200 or above.
The ROMs are loaded, and speed, video mode, memory map, HSG card and HAL PCG-6500 are set up, but the init code of the ROMs is not called:

- the CPU is in 6502 emulation mode, interrupts are disabled, and the stack is empty
- the I/O chips are initialized, but their interrupts are disabled
- the zeropage and the interrupt vectors in $90-$95 are not set. Set them before enabling interrupts

If the program cannot be loaded, AUTOLOAD ERROR is shown for about two seconds, and then BASIC is started.

Note: with the shifted option 6 without the new editor (8296 with original editor ROM), $9000-$9fff only writes to the video RAM. So programs cannot be loaded there.

### Machine language monitor

The extended @ASS monitor has been replaced by Supermon816, a 65816 machine language monitor.
It is loaded into its own RAM bank at boot (see the memory map below), and is patched into the 
BASIC 4 ROMs in place of the original BASIC 4 machine language monitor.
It can be enabled or disabled per boot option in the settings menu (MONITOR).
See the [upet_supermon816](upet_supermon816/) subdirectory.

## Runtime Memory Map

When the different ROM versions are used, the memory map is installed as follows:

### BASIC 1 & 2

	Video RAM 
        
        +----+ $0fffff
        |    |
         ...           free
        |    |
        +----+ $089000
        |    |         Video data (mapped to bank 0)
        +----+ $088000
        |    |
         ...           free
        |    |
        +----+ $084000
        |    |         copy of the character ROM, modified by
        |    |         the HAL PCG-6500 emulation
        +----+ $082000
        |    |         character ROM
        |    |         (two sets, 8k total, as 16 byte/char)
        +----+ $080000

	Fast RAM

        +----+ $07ffff
        |    |  
         ...           free
        |    |
        +----+ $010000
        |    |         BASIC 1/2 Kernal ROM image
        |    |
        +----+ $00F000
        |    |         BASIC 1/2 Editor 
        |    |         with I/O window at $E8xx
        +----+ $00E000
        |    |         BASIC 1/2 
        |    |         ROM image ($c000-$ffff)
         ...          
        |    |
        +----+ $00C000
        |    |
         ...           free
        |    |
        +----+ $009000
        |    |         Video window (mapped from Video RAM)
        +----+ $008000
        |    |         31k BASIC RAM
         ...          
        |    |        
        +----+ $000400
        |    |         system variables
        +----+ $000200
        |    |         CPU stack
        +----+ $000100
        |    |         zeropage variables
        +----+ $000000

### BASIC 4

With BASIC 4 there are multiple options that need to be considered:

1. CBM 8x96 memory map emulation
2. USB and SD-Card support

	Video RAM 
        
        +----+ $0fffff
        |    |
         ...           free
        |    |
        +----+ $098000
        |    |         HSG card graphics (only when enabled)
        +----+ $090000
        |    |
         ...           free
        |    |
        +----+ $089000
        |    |         Video data (mapped to bank 0)
        +----+ $088000
        |    |
         ...           free
        |    |
        +----+ $084000
        |    |         copy of the character ROM, modified by
        |    |         the HAL PCG-6500 emulation
        +----+ $082000
        |    |         character ROM
        |    |         (two sets, 8k total, as 16 byte/char)
        +----+ $080000

	Fast RAM

        +----+ $07ffff 
        |    |         USB support bank, mapped 
        |    |          $7000-$8000     serial (rs232) and I2C driver (IOEXT)
        |    |          $5000-$6800     supermon816 code and direct page
        |    |  	$1000-$3000	8k USB code
        |    |  
        |    |  	$0020-$002f 	USB code zeropage
        +----+ $078000 (^ bank 15)
        |    |         IEC/SD-Card support bank, mapped 
        |    |  	$4000-$8000 	16k SD-Card code
        |    |  	$3000-$4000 	4k SD-Card buffers
        |    |          $2000-$3000     Fast SIEC code and IEC dispatch
        |    |  	$0030-$0037 	SIEC zeropage
        |    |  	$0010-$001B 	SD-Card zeropage
        +----+ $070000 (^ bank 14)
        |    |  
         ...           free
        |    |
        +----+ $020000
        |    |         8x96 extension memory, can be mapped in two chunks
        |    |         with 16k each into upper half of bank 0 using $fff0
        +----+ $010000                                   +----+   +----+  $00FFFF
        |    |         BASIC 4 Kernal ROM image          |    |   |    |
        |    |                                           |    |   |    |  Two sets of 16k pages
        +----+ $00F000                                   |    |   |    |  mapped from bank 1
        |    |         BASIC 4 Editor - multiple options |    |   |    |
        |    |         with I/O window at $E8xx          |    |   |    |
        +----+ $00E000                                   |    |   |    |
        |    |         BASIC 4                           |====|   |====|  optional peek-through to I/O
        |    |         ROM image ($b000-$ffff)           |    |   |    |
         ...                                             +----+   +----+  $00C000
        |    |                                           |    |   |    |
        +----+ $00B000                                   |    |   |    |  Two sets of 16k pages
        |    |         free, or HSG card ($a000-$afff)   |    |   |    |  mapped from bank 1
        |    |         free                              |    |   |    |
        |    |                                           |    |   |    |
        |    |                                           |    |   |    |
        |    |                                           |    |   |    |
        +----+ $009000                                   |----|   |----|
        |    |         Video window (mapped from VRAM)   |    |   |    |  optional peek-through to video
        +----+ $008000                                   +----+   +----+  $008000
        |    |         32k BASIC RAM                     |    |
         ...                                             |    |
        |    |                                           |    |
        +----+ $000400                                   |    |  Any of the 16 32k pages
        |    |         system variables                   ...    in bank 0, mapped
        +----+ $000200                                   |    |  using Memory bank register $e802
        |    |         CPU stack                         |    |
        +----+ $000100                                   |    |
        |    |         zeropage variables                |    |
        +----+ $000000                                   +----+   $000000

### USB/SD-Card map

The USB driver and the SD-Card DOS code are run mapping their 32k area into the
lower half of bank 0. There they can use their own zeropage or even stack if needed.

The boot code copies the files from the SPI image there and, if needed, patches
the BASIC4/KERNAL4 in place to link the USB/SD-Card support in.

The currently used memory is as follows:

#### USB driver

Zeropage reserved: $02-$10
Code/Data reserved: $1000-$3000

These values come from the reloc65 (-v) output in the usb65/platform/upet build code when creating the 
ROM image.

text segment @ $1000 - $24a3,  5283 ($14a3) bytes
data segment @ $24a3 - $28b2,  1039 ($040f) bytes
bss  segment @ $28b2 - $2a93,   481 ($01e1) bytes
zero segment @ $0002 - $0011,    15 ($000f) bytes

#### SD-Card / DOS

Zeropage reserved: $10-$20
Code/Data reserved: $3000-$8000

These values are configured in the ca65/ld65 linker configuration:

ZPDOS:    start = $0010, size = $000B;
DOS:      start = $4000, size = $4000, fill=yes, fillval=$AA;
DOSDAT:   start = $3000, size = $1000; 

