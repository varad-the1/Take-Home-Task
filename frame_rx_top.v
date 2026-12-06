module frame_rx_top #(parameter CLKS_PER_BIT = 16)(

input clk,
input rst,
input rx,
output [7:0] payload_byte,
output payload_valid,
output frame_ok,
output frame_err,
output framing_err

);
wire rx_valid;
wire [7:0] rx_data;

uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_rx(
    .clk(clk),
    .rst(rst),
    .rx(rx),
    .data(rx_data),
    .data_valid(rx_valid),
    .framing_err(framing_err)
);

frame_checker u_chk(
    .clk(clk),
    .rst(rst),
    .byte_in(rx_data),
    .byte_valid(rx_valid),
    .payload_byte(payload_byte),
    .payload_valid(payload_valid),
    .frame_ok(frame_ok),
    .frame_err(frame_err)    
);

endmodule