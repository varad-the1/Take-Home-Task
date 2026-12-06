1) uart_rx.v

input: clk, rx, rst
output: 8-bit data, framing_err, data_valid
parameter: CLKS_PER_BIT = 16 

The code starts with defining a state register, 2 intergediate registers for performing a 2 flip-flop synchronization, 
a bit counter to count the clocks per bit and a bit index to count around the 8 bits of data

an always block is defined to perform 2 flipflop synchronization, to avoid metastability, also keeping output high when reset

The finite state machine consists of 4 states: IDLE, START, DATA, STOP

<img width="4096" height="3072" alt="uart_rx fsm" src="https://github.com/user-attachments/assets/ab7a1632-432b-4727-8fc2-7a23a04074ad" />


Functioning: 

1) IDLE: initialize bit counter and bit index to zero; if rx_sync is low, go to START, else stay in IDLE
2) START: if the bit counter is at the mid, make it zero, if rx_sync is still 0; then go to DATA, else go back to IDLE (indicating a glitch)
3) DATA: increment the bit counter till the full bit, make it zero, add rx_sync into data bit at the bit index

if bit index is 7, go to STOP, else keep increment the bit index
and increment the bit counter
4) STOP: increment the bit counter till the full bit, make it zero, if rx_sync is 1 the data is valid and turn the data_valid flag 1, else the data is invalid
and turn the framing_err flag 1 and go to IDLE both ways

keep default state as IDLE



2) frame_checker.v

input: clk, rst, byte_in, byte_valid
output: 8 bit payload_byte, payload_valid, frame_ok, frame_err

The code starts with defining a counter, state, length, checksum register

Finite state machine consists of 4 states: WAIT_SYNC, LEN, PAYLOAD, CHK

<img width="4096" height="3072" alt="frame_checker fsm" src="https://github.com/user-attachments/assets/0c8e4ff4-a3e1-42d7-9d34-2af657bab5d0" />


Functioning: 

1) WAIT_SYNC: only if input byte is 8'AA and byte is valid then go to LEN, else remain in WAIT_SYNC
2) LEN: if byte is valid take the byte input into len register, if input byte is greater than 8 or equal to zero, go back to WAIT_SYNC and generate a frame_err flag
else go to PAYLOAD, add the byte into chk register, set counter to zero
else remain in LEN
3) PAYLOAD: if byte is valid then add the input byte to payload_byte and generate payload valid flag 1, keep XORing the inputs in chk to find the checksum, if the counter reaches len-1 then go to CHK, else keep incrementing the counter and stay in PAYLOAD
4) CHK: if byte is valid, and the calculated chk matches with the input byte, generate the frame_ok flag and go to WAIT_SYNC, else generate the frame_err flag and go to WAIT_SYNC, else stay in CHK

keep default state as WAIT_SYNC		

