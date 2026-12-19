
PROJECT := fpga-syntesizer
DEVICE  := GW5A-LV25MG121NC1/I0
FAMILY  := GW5A-25A
BOARD   := tangprimer25k
TOP     := synth_top

SRC    := src/$(TOP).sv \
		  src/melody_player.sv \
		  src/axis_i2s2.sv \
		  src/led_n_key/tm1638.sv \
		  src/led_n_key/8_b_led_n_key.sv \
		  src/led_n_key/16_b_led_n_key.sv \
		  src/key_debouncer.sv \
		  src/note_recorder.sv
CST    := constraints/pins.cst
BUILD  := build

bitstream: 

$(BUILD):
	mkdir -p $@

$(BUILD)/$(PROJECT).json: $(SRC) | $(BUILD)
	yosys -m slang -p "read_slang --ignore-unknown-modules $(SRC); synth_gowin -json $@ -top $(TOP)"

$(BUILD)/$(PROJECT)_pnr.json: $(BUILD)/$(PROJECT).json $(CST) | $(BUILD)
	nextpnr-himbaechel \
		--json       $< \
		--write      $@ \
		--device     $(DEVICE) \
		--vopt family=$(FAMILY) \
		--vopt cst=$(CST) \
		--vopt sspi_as_gpio

$(BUILD)/$(PROJECT).fs: $(BUILD)/$(PROJECT)_pnr.json
	gowin_pack -d $(FAMILY) -o $@ --sspi_as_gpio $<

prog: bitstream
	openFPGALoader -b $(BOARD) -f $(BUILD)/$(PROJECT).fs

prog-sram: bitstream
	openFPGALoader -b $(BOARD) -m $(BUILD)/$(PROJECT).fs

bitstream: $(BUILD)/$(PROJECT).fs

.PHONY: bitstream prog prog-sram
