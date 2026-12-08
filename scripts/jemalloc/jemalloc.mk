JEMALLOC_DIR := scripts/jemalloc
JEMALLOC_SRC := vendor/jemalloc
JEMALLOC_BUILD := build/jemalloc

JEMALLOC_ARCH := $(firstword $(subst -, ,$(shell $(CC) -dumpmachine)))
JEMALLOC_ARCH_INCLUDE := $(JEMALLOC_DIR)/include_linux_$(JEMALLOC_ARCH)

ifeq ($(wildcard $(JEMALLOC_ARCH_INCLUDE)),)
$(error jemalloc: no generated headers for $(JEMALLOC_ARCH), build with USE_JEMALLOC=0)
endif

ifeq ($(wildcard $(JEMALLOC_SRC)/src/jemalloc.c),)
$(error jemalloc: $(JEMALLOC_SRC) is missing, run "make update")
endif

JEMALLOC_AR := $(shell $(CC) -print-prog-name=ar)

JEMALLOC_CFLAGS := -std=gnu11 -pipe -g3 -O3 -funroll-loops -fvisibility=hidden -fPIC -DPIC -D_GNU_SOURCE -D_REENTRANT
JEMALLOC_CPPFLAGS := -I$(JEMALLOC_ARCH_INCLUDE) -I$(JEMALLOC_DIR)/include -I$(JEMALLOC_SRC)/include

JEMALLOC_SRCS := $(filter-out %/zone.c,$(wildcard $(JEMALLOC_SRC)/src/*.c))
JEMALLOC_OBJS := $(patsubst $(JEMALLOC_SRC)/src/%.c,$(JEMALLOC_BUILD)/obj/%.o,$(JEMALLOC_SRCS))

$(JEMALLOC_BUILD)/libjemalloc.a: $(JEMALLOC_OBJS)
	rm -f $@
	$(JEMALLOC_AR) crs $@ $^

$(JEMALLOC_BUILD)/obj/%.o: $(JEMALLOC_SRC)/src/%.c $(JEMALLOC_DIR)/jemalloc.mk
	@mkdir -p $(@D)
	$(CC) $(JEMALLOC_CFLAGS) $(JEMALLOC_CPPFLAGS) -MMD -MP -c -o $@ $<

-include $(JEMALLOC_OBJS:.o=.d)
