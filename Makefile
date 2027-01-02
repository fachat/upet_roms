BASE=$(shell git remote -v | cut -f 2- | sed -e "s%fachat/.*%fachat%g" | uniq )

# all generated temporary files go here (removed with "make clean")
BUILD=build

all: spiimg $(BUILD)/loadrom.bin $(BUILD)/loadrom 

# used by the parts that are built in a sub-repo: always ask the Makefile there,
# as only that one knows the sources. If nothing changed there, nothing is rebuilt here
FORCE:
.PHONY: FORCE

# the editor ROMs are all built in the same place, so not at the same time (make -j)
.NOTPARALLEL:

# do not keep incomplete files, e.g. when a download fails
.DELETE_ON_ERROR:

deep: usb65 cbm-x16dos
	$(MAKE) -C cbm-x16dos
	$(MAKE) -C usb65/platforms/upet
	$(MAKE) all

########################################################
# sub-repos

REPOS=cbm-edit-rom cbm-x16dos usb65 cbm-fastiec cbm-burnin-tests upet_ioext upet_supermon816

# downloads all the repos it depends on
clone: $(REPOS)

# update cloned repos
update: $(REPOS)
	git pull
	for i in $(REPOS); do (cd $$i; git pull); done

status: $(REPOS)
	for i in $(REPOS); do (cd $$i; git status); done

########################################################

ROMDIR=roms

$(BUILD):
	mkdir -p $@

EDITROMS=$(ROMDIR)/edit40_c64kb.bin \
	$(ROMDIR)/edit80_c64kb.bin \
	$(ROMDIR)/edit40_grfkb_ext.bin \
	$(ROMDIR)/edit80_grfkb_ext.bin \
	$(ROMDIR)/edit40_c64kb_ext.bin \
	$(ROMDIR)/edit80_c64kb_ext.bin \
	$(ROMDIR)/edit40_b_ext.bin \
	$(ROMDIR)/edit80_b_ext.bin \

ORIGROMS=$(ROMDIR)/edit40g $(ROMDIR)/edit40b \
	$(ROMDIR)/edit80g $(ROMDIR)/edit80b \
	$(ROMDIR)/basic1 $(ROMDIR)/edit1 $(ROMDIR)/kernal1 \
	$(ROMDIR)/basic2 $(ROMDIR)/edit2g $(ROMDIR)/kernal2 \
	$(ROMDIR)/basic4 $(ROMDIR)/kernal4 \
	$(ROMDIR)/hsg

TOOLS=$(BUILD)/romcheck

########################################################

# rebuild everything, but keep the downloaded original ROMs
spiimgc: rebuildclean
	$(MAKE) spiimg

# all parts of the image, except for the boot code that contains the version
SPIPARTS=$(BUILD)/zero $(BUILD)/chargen_pet16 $(BUILD)/chargen_pet1_16 $(BUILD)/iplldr \
	$(EDITROMS) $(ORIGROMS) $(ROMDIR)/kernal4c \
	$(ROMDIR)/edit80_grfkb_ext_chk.bin $(ROMDIR)/edit80_chk.bin \
	$(BUILD)/usbcode $(BUILD)/dos.bin $(BUILD)/fieccode cbm-burnin-tests/pet_burnin_rom \
	$(BUILD)/ioext-core.bin $(BUILD)/smon.bin $(BUILD)/rom4 $(BUILD)/autoload $(BUILD)/rom12

spiimg: $(SPIPARTS) $(BUILD)/boot
	# ROM images
	cat $(BUILD)/iplldr					> $@	# 256b   : IPL loader
	cat $(BUILD)/boot					>> $@	# 8k-256 : boot code
	# standard character ROM (converted to 16 byte/char)
	cat $(BUILD)/chargen_pet16 				>> $@	# 8-16k  : 8k 16bytes/char PET character ROM
	# BASIC 1
	cat $(ROMDIR)/basic1 $(ROMDIR)/edit1 $(BUILD)/zero $(ROMDIR)/kernal1	>> $@	# 16-32k : BASIC1/Edit/Kernel ROMs (16k $c000-$ffff)
	# BASIC 2
	cat $(ROMDIR)/basic2 $(ROMDIR)/edit2g $(BUILD)/zero $(ROMDIR)/kernal2 	>> $@	# 32-48k : BASIC2/Edit/Kernel ROMs (16k $c000-$ffff)
	# BASIC 4
	cat $(ROMDIR)/basic4 				>> $@	# 48-60k : BASIC4 ROMS (12k $b000-$dfff)
	cat $(ROMDIR)/kernal4c				>> $@	# 60-64k : BASIC4 kernel (4k)
	#### 64k-
	# editor ROMs (each line 4k)
	cat $(ROMDIR)/edit40_grfkb_ext.bin  		>> $@	# sjgray ext 40 column editor w/ wedge by for(;;)
	cat $(ROMDIR)/edit40_c64kb_ext.bin	 	>> $@	# sjgray ext 40 column editor for C64 kbd (experimental)
	cat $(ROMDIR)/edit80_grfkb_ext_chk.bin		>> $@	# sjgray ext 80 column editor w/ wedge by for(;;)
	cat $(ROMDIR)/edit80_c64kb_ext.bin	 	>> $@	# sjgray ext 80 column editor for C64 kbd (experimental)
	cat $(ROMDIR)/edit40g $(BUILD)/zero 			>> $@	# original BASIC 4 editor ROM graph keybd
	cat $(ROMDIR)/edit40_c64kb.bin 		 	>> $@	# sjgray base 40 column editor for C64 kbd (experimental)
	cat $(ROMDIR)/edit80_chk.bin $(BUILD)/zero		>> $@	# (original) BASIC 4 80 column editor ROM (graph keybd)
	cat $(ROMDIR)/edit80_c64kb.bin $(BUILD)/zero	 	>> $@	# sjgray base 80 column editor for C64 kbd (experimental)
	# alternate BASIC 1 character ROM (as 16 bytes/char)
	cat $(BUILD)/chargen_pet1_16				>> $@	# BASIC 1 character set (8k)
	# USB support
	cat $(BUILD)/usbcode					>> $@	# 8k USB code
	# SD-Card support
	cat $(BUILD)/dos.bin					>> $@	# 16k SD-Card DOS
	#### 128k-
	cat $(ROMDIR)/edit40_b_ext.bin	 		>> $@	# sjgray ext 40 column editor for biz kbd (experimental)
	cat $(ROMDIR)/edit80_b_ext.bin	 		>> $@	# sjgray ext 80 column editor for biz kbd (experimental)
	cat $(ROMDIR)/edit40b $(BUILD)/zero 			>> $@	# original BASIC 4 editor ROM graph keybd
	cat $(ROMDIR)/edit80b $(BUILD)/zero 			>> $@	# original BASIC 4 editor ROM graph keybd
	#### Fast SIEC code
	cat $(BUILD)/fieccode					>> $@	# 4k
	#### Burnin tests
	cat cbm-burnin-tests/pet_burnin_rom		>> $@	# 8k
	#### basic4 ioext
	cat $(BUILD)/ioext-core.bin				>> $@	# 4k
	#### supermon
	cat $(BUILD)/smon.bin					>> $@	# 6k
	#### BASIC4 boot overlay
	cat $(BUILD)/rom4					>> $@	# 4k
	#### High Speed Graphics card ROM for $$a000
	cat $(ROMDIR)/hsg				>> $@	# 4k
	#### autoload
	cat $(BUILD)/autoload					>> $@	# 2k
	#### BASIC1/2 boot overlay
	cat $(BUILD)/rom12					>> $@	# 2k
	# versions of everything in the image. Commit it together with the image
	cp $(BUILD)/spiimg.log spiimg.log


$(BUILD)/zero: | $(BUILD)
	dd if=/dev/zero of=$@ bs=2048 count=1

$(BUILD)/chargen_pet16: $(BUILD)/charPet2Invers $(BUILD)/char8to16 $(ROMDIR)/chargen_pet
	$(BUILD)/charPet2Invers < $(ROMDIR)/chargen_pet | $(BUILD)/char8to16 > $@

$(BUILD)/chargen_pet1_16: $(BUILD)/charPet2Invers $(BUILD)/char8to16 $(ROMDIR)/chargen_pet1
	$(BUILD)/charPet2Invers < $(ROMDIR)/chargen_pet1 | $(BUILD)/char8to16 > $@

$(BUILD)/charPet2Invers: charPet2Invers.c | $(BUILD)
	gcc -o $@ $<
	
$(BUILD)/char8to16: char8to16.c | $(BUILD)
	gcc -o $@ $<

$(BUILD)/iplldr: iplldr.a65 | $(BUILD)
	xa -w -XMASM -P $@.lst -o $@ $<

USBROM=usb65/platforms/upet

# only to clone the repos if they are not there yet
$(USBROM)/usbrom.i65 $(USBROM)/petrom4_install.a65 $(USBROM)/petrom4_comp.a65: | usb65
upet_supermon816/tsrinst4.a65 upet_supermon816/tsrcomp4.a65: | upet_supermon816

BOOTSRC=boot.a65 $(wildcard boot_*.a65 *.i65) $(USBROM)/usbrom.i65

# commits, tags, and if there are changes, for this repo and the sub-repos.
# Always checked, but the file is only written if something is different
$(BUILD)/version.state: FORCE | $(REPOS) $(BUILD)
	./mkversion.sh state $@ $(REPOS)

# the version string with the build date, and the build log.
# Depends on everything that is in the image, so there is a new build date
# when the image changes, but nothing is rebuilt otherwise
$(BUILD)/version.i65: $(SPIPARTS) $(BOOTSRC) $(BUILD)/version.state mkversion.sh
	./mkversion.sh build $@ $(BUILD)/spiimg.log $(REPOS)

$(BUILD)/boot: $(BOOTSRC) $(BUILD)/version.i65 | $(BUILD)
	xa -w -XCA65 -XMASM -I$(BUILD) -Iupet_ioext -Iusb65/platforms/upet -k -P $@.lst -o $@ $<

$(BUILD)/rom4: rom4.a65 patch4.a65 boot_start.a65 boot_ser4.a65 $(wildcard *.i65) \
		$(USBROM)/usbrom.i65 $(USBROM)/petrom4_install.a65 $(USBROM)/petrom4_comp.a65 \
		upet_supermon816/tsrinst4.a65 upet_supermon816/tsrcomp4.a65 \
		$(wildcard upet_ioext/*.a65 upet_ioext/*.i65) | upet_ioext $(BUILD)
	xa -E -w -XCA65 -XMASM -Iupet_ioext -Iusb65/platforms/upet -k -P $@.lst -o $@ $<

$(BUILD)/rom12: rom12.a65 boot_rom1.a65 boot_rom2.a65 boot_start.a65 boot_opts.i65 flash.i65 | $(BUILD)
	xa -w -XCA65 -XMASM -k -P $@.lst -o $@ $<

$(BUILD)/autoload: autoload.a65 boot_start.a65 boot_opts.i65 flash.i65 | $(BUILD)
	xa -w -XCA65 -XMASM -k -P $@.lst -o $@ $<

$(BUILD)/romtest02: romtest02.a65 | $(BUILD)
	xa -w -o $@ $<

$(BUILD)/romtest01: romtest01.a65 | $(BUILD)
	xa -w -o $@ $<

$(BUILD)/romtest01a: romtest01a.a65 | $(BUILD)
	xa -w -o $@ $<

$(BUILD)/romtest02a: romtest02a.a65 | $(BUILD)
	xa -w -o $@ $<

##########################################################################	
# Original PET ROMs
#
# These have no dependencies, so they are only downloaded if they are missing.
# (Not even $(ROMDIR): its time changes with every new file in there)

ARCHIVE=http://www.zimmers.net/anonftp/pub/cbm

$(ROMDIR)/chargen_pet:
	curl -f -o $@ $(ARCHIVE)/firmware/computers/pet/characters-2.901447-10.bin

$(ROMDIR)/chargen_pet1:
	curl -f -o $@ $(ARCHIVE)/firmware/computers/pet/characters-1.901447-08.bin

$(ROMDIR)/edit1:
	curl -f -o $@ $(ARCHIVE)/firmware/computers/pet/rom-1-e000.901447-05.bin

$(ROMDIR)/kernal1: | $(BUILD)
	curl -f -o $(BUILD)/kernal1_f0 $(ARCHIVE)/firmware/computers/pet/rom-1-f000.901447-06.bin
	curl -f -o $(BUILD)/kernal1_f8 $(ARCHIVE)/firmware/computers/pet/rom-1-f800.901447-07.bin
	cat $(BUILD)/kernal1_f0 $(BUILD)/kernal1_f8 > $@
	rm $(BUILD)/kernal1_f0 $(BUILD)/kernal1_f8 

$(ROMDIR)/basic1: | $(BUILD)
	curl -f -o $(BUILD)/basic1_c0 $(ARCHIVE)/firmware/computers/pet/rom-1-c000.901447-01.bin
	curl -f -o $(BUILD)/basic1_c8 $(ARCHIVE)/firmware/computers/pet/rom-1-c800.901447-02.bin
	curl -f -o $(BUILD)/basic1_d0 $(ARCHIVE)/firmware/computers/pet/rom-1-d000.901447-03.bin
	curl -f -o $(BUILD)/basic1_d8 $(ARCHIVE)/firmware/computers/pet/rom-1-d800.901447-04.bin
	cat $(BUILD)/basic1_c0 $(BUILD)/basic1_c8 $(BUILD)/basic1_d0 $(BUILD)/basic1_d8 > $@
	rm $(BUILD)/basic1_c0 $(BUILD)/basic1_c8 $(BUILD)/basic1_d0 $(BUILD)/basic1_d8 

$(ROMDIR)/edit2g:
	curl -f -o $@ $(ARCHIVE)/firmware/computers/pet/edit-2-n.901447-24.bin

$(ROMDIR)/kernal2:
	curl -f -o $@ $(ARCHIVE)/firmware/computers/pet/kernal-2.901465-03.bin

$(ROMDIR)/basic2: | $(BUILD)
	curl -f -o $(BUILD)/basic2c $(ARCHIVE)/firmware/computers/pet/basic-2-c000.901465-01.bin
	curl -f -o $(BUILD)/basic2d $(ARCHIVE)/firmware/computers/pet/basic-2-d000.901465-02.bin
	cat $(BUILD)/basic2c $(BUILD)/basic2d > $@
	rm $(BUILD)/basic2c $(BUILD)/basic2d

$(ROMDIR)/basic4: | $(BUILD)
	curl -f -o $(BUILD)/basic4b $(ARCHIVE)/firmware/computers/pet/basic-4-b000.901465-23.bin 
	curl -f -o $(BUILD)/basic4c $(ARCHIVE)/firmware/computers/pet/basic-4-c000.901465-20.bin 
	curl -f -o $(BUILD)/basic4d $(ARCHIVE)/firmware/computers/pet/basic-4-d000.901465-21.bin 
	cat $(BUILD)/basic4b $(BUILD)/basic4c $(BUILD)/basic4d > $@
	rm $(BUILD)/basic4b $(BUILD)/basic4c $(BUILD)/basic4d

$(ROMDIR)/kernal4:
	curl -f -o $@ $(ARCHIVE)/firmware/computers/pet/kernal-4.901465-22.bin

$(ROMDIR)/kernal4c: $(ROMDIR)/kernal4 $(BUILD)/romcheck
	$(BUILD)/romcheck -s 0xf0 -i 0xdff -o $@ $<


$(ROMDIR)/edit40g:
	curl -f -o $@ $(ARCHIVE)/firmware/computers/pet/edit-4-40-n-50Hz.901498-01.bin
$(ROMDIR)/edit40b:
	curl -f -o $@ $(ARCHIVE)/firmware/computers/pet/edit-4-40-b-60Hz.ts.bin
	
$(ROMDIR)/edit80g:
	curl -f -o $@ $(ARCHIVE)/firmware/computers/pet/edit-4-80-n-50Hz.4016_to_8016.bin
$(ROMDIR)/edit80b:
	curl -f -o $@ $(ARCHIVE)/firmware/computers/pet/edit-4-80-b-60Hz.901474-03.bin

$(ROMDIR)/hsg:
	curl -f -o $@ $(ARCHIVE)/firmware/computers/pet/other/324381-01b.bin

##########################################################################	
# Steve's modified/re-created editor ROMs

cbm-edit-rom: 
	git clone -b upet2 $(BASE)/cbm-edit-rom.git
	cp cbm-edit-rom/edit.asm cbm-edit-rom/edit.asm.org

${EDITROMS}: %.bin: %.asm #cbm-edit-rom
	-test ! -e cbm-edit-rom && make cbm-edit-rom
	rm -f cbm-edit-rom/editrom.bin
	rm -f cbm-edit-rom/cpetrom.bin
	cp $< cbm-edit-rom/edit.asm
	cd cbm-edit-rom && acme -r editrom.txt editrom.asm
	-test -e cbm-edit-rom/cpetrom.bin && mv cbm-edit-rom/cpetrom.bin cbm-edit-rom/editrom.bin
	cp cbm-edit-rom/editrom.bin $@

$(ROMDIR)/edit80_grfkb_ext_chk.bin: $(ROMDIR)/edit80_grfkb_ext.bin $(BUILD)/romcheck
	$(BUILD)/romcheck -s 0xe0 -l 0x800 -i 0x7ff -o $@ $<

$(ROMDIR)/edit80_chk.bin: $(ROMDIR)/edit80g $(BUILD)/romcheck
	$(BUILD)/romcheck -s 0xe0 -l 0x800 -i 0x7ff -o $@ $<

##########################################################################	
# file handling for devices like I2C, serial

upet_supermon816: 
	git clone $(BASE)/upet_supermon816.git

$(BUILD)/smon.bin: upet_supermon816 upet_supermon816/* | $(BUILD)
	make -C upet_supermon816
	cp upet_supermon816/tsrmon $@


##########################################################################	
# file handling for devices like I2C, serial

upet_ioext: 
	git clone $(BASE)/upet_ioext.git

$(BUILD)/ioext-core.bin: ioext-core.a65 upet_ioext upet_ioext/* | $(BUILD)
	xa -XCA65 -DIOEXT_FILENAME=512 -I upet_ioext -o $@ ioext-core.a65


##########################################################################	
# SD-Card and DOS

cbm-x16dos: 
	git clone $(BASE)/cbm-x16dos.git

cbm-x16dos/build/UPET/dos.bin: FORCE | cbm-x16dos
	$(MAKE) -C cbm-x16dos

$(BUILD)/dos.bin: cbm-x16dos/build/UPET/dos.bin | $(BUILD)
	cp $< $@

##########################################################################	
# Fast IEC driver code

cbm-fastiec:
	git clone $(BASE)/cbm-fastiec.git
	(cd cbm-fastiec; git checkout)

$(BUILD)/fieccode.o65: fieccode.a65 iecdispatch.a65 $(wildcard cbm-fastiec/*.a65) | cbm-fastiec $(BUILD)
	xa -R -c -XMASM -bz 48 -bt 8192 -bd 12032 -P $@.lst -o $@ $<

$(BUILD)/fieccode: $(BUILD)/fieccode.o65
	reloc65 -X -v -o $@ $<
	
##########################################################################	
# Burnin tests

cbm-burnin-tests:
	git clone $(BASE)/cbm-burnin-tests.git
	(cd cbm-burnin-tests; git checkout)

cbm-burnin-tests/pet_burnin_rom: FORCE | cbm-burnin-tests 
	$(MAKE) -C cbm-burnin-tests pet_burnin_rom

	
##########################################################################	
# USB driver code
	
usb65:
	git clone $(BASE)/usb65.git
	(cd usb65; git checkout upet)

$(USBROM)/petrom: FORCE | usb65
	$(MAKE) -C $(USBROM) petrom

$(BUILD)/usbcode: usbcode.a65 $(USBROM)/petrom | $(BUILD)
	xa -o $@ $<

##########################################################################	
# load other PET Editor ROM and reboot

$(BUILD)/loadrom: loadrom.bas | $(BUILD)
	petcat -w40 -o $@ $<

$(BUILD)/loadrom.bin: loadrom.a65 | $(BUILD)
	xa -o $@ $<

${TOOLS}: $(BUILD)/% : %.c | $(BUILD)
	cc -Wall -pedantic -o $@ $<
 
# Clean

clean:
	rm -rf $(BUILD)
	rm -f upet.log

# also what is built in the sub-repos, but keeps the downloaded original ROMs
rebuildclean: clean
	rm -f $(EDITROMS) $(ROMDIR)/kernal4c
	rm -f $(ROMDIR)/edit80_grfkb_ext_chk.bin $(ROMDIR)/edit80_chk.bin
	rm -f cbm-burnin-tests/pet_burnin_rom
	test ! -d usb65 || $(MAKE) -C usb65 clean
	test ! -d cbm-x16dos || $(MAKE) -C cbm-x16dos clean

# also the original ROMs, i.e. they are downloaded again
distclean: rebuildclean
	rm -f $(ORIGROMS) $(ROMDIR)/chargen_pet $(ROMDIR)/chargen_pet1
