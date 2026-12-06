JUNIT_JAR = lib/junit-platform-console-standalone-1.10.2.jar

SRC_DIR = src
TEST_DIR = test
BUILD_DIR = build

ARGS = --details=tree --disable-banner
EXTRAS ?=
CLASSES ?= all

ifeq ($(CLASSES),all)
SRC_FILES = $(SRC_DIR)/*.java
TEST_FILES = $(TEST_DIR)/*.java
JUNIT_SELECT = --scan-class-path
MAIN_CLASS =
else
EXTRASS = $(foreach c,$(EXTRAS),$(SRC_DIR)/$(c).java)
SRC_FILES = $(foreach c,$(CLASSES),$(SRC_DIR)/$(c).java) $(EXTRASS)
TEST_FILES = $(foreach c,$(CLASSES),$(TEST_DIR)/$(c)Test.java)
JUNIT_SELECT = $(foreach c,$(CLASSES),--select-class $(c)Test)
MAIN_CLASS = $(firstword $(CLASSES))
endif

compile:
	mkdir -p $(BUILD_DIR)
	javac -d $(BUILD_DIR) -cp $(JUNIT_JAR) \
		$(SRC_FILES) \
		$(TEST_FILES)

test: compile
	java -jar $(JUNIT_JAR) execute \
		--class-path $(BUILD_DIR) \
		$(JUNIT_SELECT) \
		$(ARGS)

run: compile
ifndef MAIN_CLASS
	@echo "Specify CLASSES=<MainClass> to run"
	@exit 1
else
	java -cp $(BUILD_DIR) $(MAIN_CLASS)
endif

clean:
	rm -rf $(BUILD_DIR)
