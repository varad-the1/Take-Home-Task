module frame_checker(

input clk,
input rst,
input [7:0] byte_in,
input byte_valid,
output reg [7:0] payload_byte,
output reg  payload_valid,
output reg frame_ok,
output reg frame_err

    );

reg [7:0] counter;
reg [1:0] state;
reg [7:0] len;
reg [7:0] chk;


localparam WAIT_SYNC = 2'b00;
localparam LEN = 2'b01;
localparam PAYLOAD = 2'b10;
localparam CHK = 2'b11;



always@(posedge clk) begin
    if(rst) begin
    counter <= 0;
    state <= WAIT_SYNC;
    payload_valid <= 0;
    payload_byte <= 0;
    frame_ok <= 0;
    frame_err <= 0;
    len <= 0;
    chk <= 0;    
    end
    
    else begin
    payload_valid <= 0; frame_ok <= 0; frame_err <= 0;
    case(state)
    
    WAIT_SYNC: begin
    if(byte_in == 8'hAA && byte_valid) state <= LEN;
    else state <= WAIT_SYNC;
     end
    
    LEN: begin
    if(byte_valid) begin
    len <= byte_in;
    if(byte_in > 8 || byte_in == 0)begin state <= WAIT_SYNC; frame_err <= 1; end
    else begin state <= PAYLOAD; chk <= byte_in; counter <= 0; end
     end else state <= LEN;
     end
     
    
    PAYLOAD: begin 
    if(byte_valid) begin
       payload_byte <= byte_in;
       payload_valid <= 1'b1;
       chk <= chk ^ byte_in;
       if(counter == len - 1) state <= CHK;
       else counter <= counter + 1;
    end else state <= PAYLOAD;
    end
    
    
    CHK: begin 
    if(byte_valid) begin
     if(chk == byte_in) frame_ok <= 1; else frame_err <= 1;
     state <= WAIT_SYNC;
    end else state <= CHK;
    
    end
    default: state <= WAIT_SYNC;
    
    
    endcase
    
    end
end    

endmodule
