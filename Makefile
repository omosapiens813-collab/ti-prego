#---------------------------------------------------------------------------------
# NDS Texture Editor - Makefile per devkitARM
# Compatibile con: Docker devkitpro/devkitarm, GitHub Actions, MSYS2
#---------------------------------------------------------------------------------

ifeq ($(strip $(DEVKITPRO)),)
    $(error "Imposta: export DEVKITPRO=/opt/devkitpro")
endif

ifeq ($(strip $(DEVKITARM)),)
    export DEVKITARM := $(DEVKITPRO)/devkitARM
endif

# Compilatore ARM cross-compiler esplicito
PREFIX      := $(DEVKITARM)/bin/arm-none-eabi-
export CC   := $(PREFIX)gcc
export CXX  := $(PREFIX)g++
export AR   := $(PREFIX)ar
export OBJCOPY := $(PREFIX)objcopy

# ndstool per creare il .nds finale
NDSTOOL     := $(DEVKITPRO)/tools/bin/ndstool

#---------------------------------------------------------------------------------
TARGET      := nds_texture_editor
BUILD       := build
SOURCES     := source
INCLUDES    := include
DATA        := data

#---------------------------------------------------------------------------------
# Flag ARM9 corretti per NDS + libnds nuova (calico)
#---------------------------------------------------------------------------------
ARCH        := -mcpu=arm946e-s+nofp -mthumb -mthumb-interwork

# Cerca specs in piu' posizioni possibili
DS_SPECS    := $(DEVKITARM)/arm-none-eabi/lib/ds_arm9.specs

CFLAGS      := -g -Wall -O2 \
               $(ARCH) \
               -fomit-frame-pointer \
               -ffast-math \
               -ffunction-sections \
               -fdata-sections \
               -DARM9 \
               -DNDS \
               -I$(DEVKITPRO)/libnds/include \
               -I$(DEVKITPRO)/portlibs/nds/include \
               $(foreach dir,$(INCLUDES),-iquote $(CURDIR)/$(dir))

LDFLAGS     := -specs=$(DS_SPECS) \
               -g $(ARCH) \
               -Wl,--gc-sections \
               -L$(DEVKITPRO)/libnds/lib \
               -L$(DEVKITPRO)/portlibs/nds/lib

LIBS        := -lfat -lnds9

#---------------------------------------------------------------------------------
ifneq ($(BUILD),$(notdir $(CURDIR)))

export OUTPUT   := $(CURDIR)/$(TARGET)
export TOPDIR   := $(CURDIR)
export VPATH    := $(foreach dir,$(SOURCES),$(CURDIR)/$(dir))
export DEPSDIR  := $(CURDIR)/$(BUILD)
export NDSTOOL

CFILES      := $(foreach dir,$(SOURCES),$(notdir $(wildcard $(CURDIR)/$(dir)/*.c)))

export LD       := $(CC)
export OFILES   := $(CFILES:.c=.o)

.PHONY: $(BUILD) clean all

all: $(BUILD)

$(BUILD):
	@[ -d $@ ] || mkdir -p $@
	@$(MAKE) --no-print-directory -C $(BUILD) -f $(CURDIR)/Makefile
	@echo ""
	@echo "============================================"
	@echo "  BUILD COMPLETATA: $(TARGET).nds"
	@echo "  Copia sulla microSD della tua R4!"
	@echo "============================================"

clean:
	@echo "Pulizia..."
	@rm -rf $(BUILD) $(TARGET).nds $(TARGET).elf *.map
	@echo "Fatto."

#---------------------------------------------------------------------------------
else
#---------------------------------------------------------------------------------

DEPENDS := $(OFILES:.o=.d)

# .elf -> .nds
$(OUTPUT).nds: $(OUTPUT).elf
	@echo "Creo $(notdir $@)..."
	@$(NDSTOOL) -c $@ -9 $<
	@echo "  -> $(notdir $@) creato!"

# Linka .elf
$(OUTPUT).elf: $(OFILES)
	@echo "Link $(notdir $@)..."
	@$(LD) $(LDFLAGS) $(OFILES) $(LIBS) -o $@

# Compila .c -> .o
%.o: %.c
	@echo "CC  $(notdir $<)"
	@$(CC) -MMD -MP -MF $(DEPSDIR)/$*.d $(CFLAGS) -c $< -o $@

-include $(DEPENDS)

endif
#---------------------------------------------------------------------------------
