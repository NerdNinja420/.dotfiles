`timescale 1ns / 1ps

// Blinks LED1 at 1 Hz from the 25 MHz clock.
module main #(
    parameter integer HALF_PERIOD = 12_500_000  // clocks per LED toggle
) (
    input  wire i_Clk,
    output reg  o_LED_1 = 1'b0,
    output wire o_LED_2,
    output wire o_LED_3,
    output wire o_LED_4
);
    localparam integer W    = $clog2(HALF_PERIOD);
    localparam integer LAST = HALF_PERIOD - 1;

    reg [W-1:0] count = {W{1'b0}};

    always @(posedge i_Clk) begin
        if (count == LAST[W-1:0]) begin
            count   <= {W{1'b0}};
            o_LED_1 <= ~o_LED_1;
        end else
            count <= count + 1'b1;
    end

    // Undriven pins have a weak pull-up that makes the LEDs glow dimly.
    assign o_LED_2 = 1'b0;
    assign o_LED_3 = 1'b0;
    assign o_LED_4 = 1'b0;
endmodule
