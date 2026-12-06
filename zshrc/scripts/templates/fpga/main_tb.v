`timescale 1ns / 1ps

module main_tb;
    localparam integer HALF = 4;  // shortened for simulation

    reg  clk = 1'b0;
    wire led, led2, led3, led4;

    always #20 clk = ~clk;  // 25 MHz

    main #(.HALF_PERIOD(HALF)) dut (
        .i_Clk(clk), .o_LED_1(led), .o_LED_2(led2), .o_LED_3(led3), .o_LED_4(led4)
    );

    integer i;
    integer errors = 0;

    initial begin
        $dumpvars(0, main_tb);
        for (i = 1; i <= 4; i = i + 1) begin
            repeat (HALF) @(posedge clk);
            #1;
            if (led !== i[0]) begin
                $display("FAIL t=%0t: LED1=%b after %0d half periods", $time, led, i);
                errors = errors + 1;
            end
        end

        if (errors == 0) $display("PASS");
        else $fatal(1, "%0d check(s) failed", errors);
        $finish;
    end
endmodule
