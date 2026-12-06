`timescale 1ns / 1ps
module frame_rx_tb();

reg clk;
reg rst;
reg rx;
wire [7:0] payload_byte;
wire payload_valid;
wire frame_ok;
wire frame_err;
wire framing_err;

localparam CLKS_PER_BIT = 16;
localparam FULL = CLKS_PER_BIT; 
localparam HALF = CLKS_PER_BIT / 2; 


 

frame_rx_top #(.CLKS_PER_BIT(CLKS_PER_BIT)) f_rx_t(
.clk(clk),
.rst(rst),
.rx(rx),
.payload_byte(payload_byte),
.payload_valid(payload_valid),
.frame_ok(frame_ok),
.frame_err(frame_err),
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

task send_frame(input [7:0] sync, input [7:0] len, input [63:0] payload, input [7:0] checksum );
integer i;
begin
send_byte(sync);
send_byte(len);

for(i = 0; i < len; i=i+1)
 begin
send_byte(payload[i*8 +: 8]);
end

send_byte(checksum);
end
endtask

integer ok_count;
integer err_count;
integer p_idx;
integer fails;
reg [7:0] p_byte [0:15];

always @(posedge clk) begin
    if (frame_ok)  ok_count <= ok_count + 1;
    if (frame_err) err_count <= err_count + 1;
    if (payload_valid) begin
        p_byte[p_idx] <= payload_byte;
        p_idx <= p_idx + 1;
    end
end

always #5 clk = ~clk;


task check(input integer n, input integer exp_len, input [63:0] exp_payload,
           input integer exp_ok, input integer exp_err);
    integer i;
    reg bad;
    begin
        bad = 0;

        if (ok_count  !== exp_ok)  bad = 1;
        if (err_count !== exp_err) bad = 1;
        if (p_idx     !== exp_len) bad = 1;

        for (i = 0; i < exp_len; i = i + 1)
            if (p_byte[i] !== exp_payload[i*8 +: 8]) bad = 1;

        if (bad) begin
            $display("FAIL test %0d: ok=%0d (exp %0d) err=%0d (exp %0d) len=%0d (exp %0d)",
                      n, ok_count, exp_ok, err_count, exp_err, p_idx, exp_len);
            fails = fails + 1;
        end
        else
            $display("PASS test %0d", n);
    end
endtask


initial begin
    clk = 0;
    fails = 0; ok_count = 0; err_count = 0; p_idx = 0;
    rst = 1; rx = 1;
    repeat (5) @(posedge clk);
    rst = 0;
    repeat (5) @(posedge clk);

    // 1: good frame AA 03 11 22 33 03
    p_idx = 0;
    send_frame(8'hAA, 8'd3, {8'h33,8'h22,8'h11}, 8'h03);
    repeat (20) @(posedge clk);
    check(1, 3, {8'h33,8'h22,8'h11}, 1, 0);

    // 2: bad checksum (payload still streams out, so len 3)
    p_idx = 0;
    send_frame(8'hAA, 8'd3, {8'h33,8'h22,8'h11}, 8'h04);
    repeat (20) @(posedge clk);
    check(2, 3, {8'h33,8'h22,8'h11}, 1, 1);

    // 3: garbage (55 FF 00) before a good frame
    p_idx = 0;
    send_byte(8'h55); send_byte(8'hFF); send_byte(8'h00);
    send_frame(8'hAA, 8'd3, {8'h33,8'h22,8'h11}, 8'h03);
    repeat (20) @(posedge clk);
    check(3, 3, {8'h33,8'h22,8'h11}, 2, 1);

    // 4: two back-to-back frames (3-byte, then 1-byte 5A, chk = 01^5A = 5B)
    p_idx = 0;
    send_frame(8'hAA, 8'd3, {8'h33,8'h22,8'h11}, 8'h03);
    send_frame(8'hAA, 8'd1, 8'h5A, 8'h5B);
    repeat (20) @(posedge clk);
    check(4, 4, {8'h5A,8'h33,8'h22,8'h11}, 4, 1);

    // 5: invalid length 0
    p_idx = 0;
    send_byte(8'hAA); send_byte(8'h00);
    repeat (20) @(posedge clk);
    check(5, 0, 64'h0, 4, 2);

    // 6: invalid length 9
    p_idx = 0;
    send_byte(8'hAA); send_byte(8'h09);
    repeat (20) @(posedge clk);
    check(6, 0, 64'h0, 4, 3);

    // 7: UART framing error at idle (byte dropped), then a good frame proves recovery
    p_idx = 0;
    send_error_byte(8'hAA);
    send_frame(8'hAA, 8'd3, {8'h33,8'h22,8'h11}, 8'h03);
    repeat (20) @(posedge clk);
    check(7, 3, {8'h33,8'h22,8'h11}, 5, 3);

    // 8: 8-byte payload 01..08 (xor of len and payload = 08^08 = 00)
    p_idx = 0;
    send_frame(8'hAA, 8'd8, 64'h0807060504030201, 8'h00);
    repeat (20) @(posedge clk);
    check(8, 8, 64'h0807060504030201, 6, 3);

    // 9: AA inside payload (AA 55), chk = 02^AA^55 = FD
    p_idx = 0;
    send_frame(8'hAA, 8'd2, {8'h55,8'hAA}, 8'hFD);
    repeat (20) @(posedge clk);
    check(9, 2, {8'h55,8'hAA}, 7, 3);

    if (fails == 0) $display("ALL TESTS PASSED");
    else            $display("%0d TEST(S) FAILED", fails);
    $finish;
end




endmodule
