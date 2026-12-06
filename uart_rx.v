module uart_rx #(parameter CLKS_PER_BIT = 16)(

input clk,
input rst,
input rx,
output reg [7:0] data,
output reg data_valid,
output reg framing_err

);
reg [1:0] state;
reg rx1, rx_sync;
reg [15:0] clk_cnt;
reg [2:0] bit_idx;

localparam FULL = CLKS_PER_BIT;
localparam HALF = CLKS_PER_BIT/2;


localparam [1:0] IDLE = 2'b00;
localparam [1:0] START = 2'b01;
localparam [1:0] DATA = 2'b10;
localparam [1:0] STOP = 2'b11;

always@(posedge clk) begin
if(rst) begin rx1 <= 1; rx_sync <= 1; end
else begin rx1 <= rx; rx_sync <= rx1; end 
end

always@(posedge clk) begin
    if(rst) begin
    clk_cnt <= 0;
    bit_idx <= 0;
    state <= IDLE;
    data_valid <= 0;
    framing_err <= 0;
    data <= 0;
    end else begin
        data_valid <= 0;
        framing_err <= 0;
        case(state) 
            IDLE: begin 
            clk_cnt <= 0;
            bit_idx <= 0;
            if(!rx_sync) state <= START;
            else state <= IDLE;
            end
            
            START: begin
            if(clk_cnt == HALF - 1) begin
            clk_cnt <= 0;
            if(!rx_sync) state <= DATA;
            else state <= IDLE;
            end
            else clk_cnt <= clk_cnt + 1;
            end
            
            DATA: begin
            if(clk_cnt == FULL - 1) begin
            clk_cnt <= 0;
            data[bit_idx] <= rx_sync;
            if(bit_idx == 7) state <= STOP; else bit_idx <= bit_idx+1;            
            end
            else clk_cnt <= clk_cnt + 1;
             end
             
             
            STOP: begin
            if(clk_cnt == FULL - 1) begin
            clk_cnt <= 0;
            if(rx_sync) data_valid <= 1'b1; else framing_err <= 1'b1;
            state <= IDLE;            
            end
            else clk_cnt <= clk_cnt + 1;
             end
             
             default: state <= IDLE;
        
        endcase
        
    
    end
    end


endmodule