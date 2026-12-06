`timescale 1ns / 1ps

module uart_rx_tb();

reg clk;
reg rst;
reg rx;
wire [7:0] data;
wire data_valid;
wire framing_err;

localparam CLKS_PER_BIT = 16;
localparam FULL = CLKS_PER_BIT; 
localparam HALF = CLKS_PER_BIT / 2; 

uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) dut(
.clk(clk),
.rst(rst),
.rx(rx),
.data(data),
.data_valid(data_valid),
.framing_err(framing_err)
);

task send_byte(input [7:0] b);
    integer i;
    begin
    rx <= 0; repeat (FULL) @(posedge clk);
    
    for(i = 0; i < 8; i=i+1) begin
    rx <= b[i];
    repeat (FULL) @(posedge clk);
    end
    
    rx <= 1; repeat (FULL) @(posedge clk);
    
    end
endtask

task send_error_byte(input [7:0] b);
    integer i;
    begin
    rx <= 0; repeat (FULL) @(posedge clk);
    
    for(i = 0; i < 8; i=i+1) begin
    rx <= b[i];
    repeat (FULL) @(posedge clk);
    end
    
    rx <= 0; repeat (FULL) @(posedge clk);
    rx <= 1;
    repeat (5) @(posedge clk);
    
    end
endtask


integer valid;
integer error;
reg [7:0] got_data;



always@(posedge clk) begin
if(data_valid) begin got_data <= data; valid <= valid+1; end
if(framing_err) error <= error+1;
end

always #5 clk = ~clk;


integer fails;

task check(input integer n, input [7:0] exp_data,
           input integer exp_valid, input integer exp_err);
    begin
        if (got_data === exp_data && valid == exp_valid && error == exp_err)
            $display("PASS test %0d", n);
        else begin
            $display("FAIL test %0d: data=%h (exp %h) valid=%0d (exp %0d) err=%0d (exp %0d)",
                      n, got_data, exp_data, valid, exp_valid, error, exp_err);
            fails = fails + 1;
        end
    end
endtask

initial begin
   
    fails = 0; valid = 0; error = 0; got_data = 0;
    clk = 0; rst = 1; rx = 1;
    repeat (5) @(posedge clk);
    rst = 0;
    repeat (5) @(posedge clk);

    send_byte(8'h55);  check(1, 8'h55, 1, 0);
    send_byte(8'hA5);  check(2, 8'hA5, 2, 0);

    
    send_byte(8'h3C);  check(3, 8'h3C, 3, 0);
    send_byte(8'hC3);  check(4, 8'hC3, 4, 0);

    
    send_error_byte(8'h3C);  check(5, 8'hC3, 4, 1);

   
    rx = 0; repeat (4) @(posedge clk);
    rx = 1; repeat (2*FULL) @(posedge clk);
    check(6, 8'hC3, 4, 1);

    send_byte(8'h00);  check(7, 8'h00, 5, 1);
    send_byte(8'hFF);  check(8, 8'hFF, 6, 1);

    if (fails == 0) $display("ALL TESTS PASSED");
    else            $display("%0d TEST(S) FAILED", fails);
    $finish;
end


endmodule
