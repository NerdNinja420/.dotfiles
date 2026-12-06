SHELL        := /bin/zsh

CXX          := g++
CXXFLAGS     := -std=c++23 -Wall -Wextra -g -fdiagnostics-color=always -MMD -MP

LIB_CFLAGS   := -I/usr/include/SDL3
LIBS_LDFLAGS := -lSDL3

BUILD_DIR    := build
TARGET       := main

SOURCES      := $(wildcard src/*.cpp)
OBJECTS      := $(patsubst src/%.cpp, $(BUILD_DIR)/%.o, $(SOURCES))
DEPS         := $(OBJECTS:.o=.d)

-include $(DEPS)

ifeq ($(F),)
  TARGET  := main
  OBJECTS := $(OBJECTS)
else
  TARGET  := $(F)
  OBJECTS := $(BUILD_DIR)/$(F).o
  SRC     := $(wildcard src/$(F).cpp)
  $(BUILD_DIR)/$(F).o: $(SRC) | $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) $(LIB_CFLAGS) -I. -Iinclude -c $< -o $@
endif

all: compile
run: compile
	./$(BUILD_DIR)/$(TARGET)

compile: $(BUILD_DIR)/$(TARGET)

$(BUILD_DIR)/$(TARGET): $(OBJECTS)
	$(CXX) $(OBJECTS) -o $@ $(LIBS_LDFLAGS)

$(BUILD_DIR)/%.o: src/%.cpp | $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) $(LIB_CFLAGS) -I. -Iinclude -c $< -o $@

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

clean:
	rm -rf $(BUILD_DIR)

zip: include src
	$(eval TMP := $(shell mktemp -d))
	@cp include/*.h src/*.cpp $(TMP)/
	@zip -rj oving8.zip $(TMP)/
	@rm -rf $(TMP)

.PHONY: all compile run clean zip
