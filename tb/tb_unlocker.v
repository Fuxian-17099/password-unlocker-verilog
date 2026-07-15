`timescale 1ns/1ps
module tb_unlocker;
  reg clk, reset_, mode, key_valid;
  reg [4:0] key;
  wire error, unlock;
  integer test_errors;
  localparam [4:0] ENTER=10, BACKSPACE=11, CLEAR=12;

  unlocker dut(.clk(clk), .reset_(reset_), .mode(mode),
    .key_valid(key_valid), .key(key), .error(error), .unlock(unlock));
  always #5 clk = ~clk;

  task fail;
    input [8*120-1:0] message;
    begin test_errors=test_errors+1; $display("  FAIL: %0s",message); end
  endtask

  /* A legal key_valid pulse, driven away from the DUT sampling edge. */
  task press_key;
    input [4:0] value;
    begin
      @(negedge clk); key=value; key_valid=1'b1;
      @(posedge clk); #1;
      @(negedge clk); key_valid=1'b0; key=0; #1;
    end
  endtask

  /* Digits are packed most-significant digit first, one nibble each. */
  task enter_digits;
    input [31:0] digits;
    input integer count;
    integer i; reg [31:0] shifted;
    begin
      for (i=0; i<count; i=i+1) begin
        shifted=digits >> (4*(count-1-i));
        press_key({1'b0,shifted[3:0]});
      end
    end
  endtask

  task set_mode;
    input value;
    begin
      @(negedge clk); mode=value;
      @(posedge clk); #1; @(negedge clk); #1;
    end
  endtask

  /* Call during the event cycle; verify assertion and one-cycle width. */
  task check_pulse;
    input expected_error, expected_unlock;
    begin
      if (error !== expected_error) fail("wrong error value on event cycle");
      if (unlock !== expected_unlock) fail("wrong unlock value on event cycle");
      @(posedge clk); #1;
      if (error !== 1'b0) fail("error lasted longer than one cycle");
      if (unlock !== 1'b0) fail("unlock lasted longer than one cycle");
    end
  endtask

  task no_pulse;
    begin
      if (error !== 0) fail("unexpected error pulse");
      if (unlock !== 0) fail("unexpected unlock pulse");
    end
  endtask

  task submit;
    input expected_error, expected_unlock;
    begin press_key(ENTER); check_pulse(expected_error,expected_unlock); end
  endtask

  initial begin
    $dumpfile("sim/unlocker.vcd");
    $dumpvars(0,tb_unlocker);
    clk=0; reset_=1; mode=0; key_valid=0; key=0; test_errors=0;
    #2 reset_=0; #7 reset_=1; @(posedge clk); #1; no_pulse;

    $display("SCENARIO A: reset default 000000 unlocks");
    set_mode(1); enter_digits(32'h00000000,6); submit(0,1);

    $display("SCENARIO B: wrong default 000001 produces error");
    enter_digits(32'h00000001,6); submit(1,0);

    $display("SCENARIO C: five-digit setting errors; old password remains");
    set_mode(0); enter_digits(32'h00012345,5); submit(1,0);
    set_mode(1); enter_digits(32'h00000000,6); submit(0,1);

    $display("SCENARIO D: set legal six-digit password 123456");
    set_mode(0); enter_digits(32'h00123456,6); submit(0,0);

    $display("SCENARIO E: 123456 unlocks");
    set_mode(1); enter_digits(32'h00123456,6); submit(0,1);

    $display("SCENARIO F: 123457 fails");
    enter_digits(32'h00123457,6); submit(1,0);

    $display("SCENARIO G: set legal eight-digit password 87654321");
    set_mode(0); enter_digits(32'h87654321,8); submit(0,0);

    $display("SCENARIO H: 87654321 unlocks");
    set_mode(1); enter_digits(32'h87654321,8); submit(0,1);

    $display("SCENARIO I: ninth digit errors and length stays at eight");
    enter_digits(32'h12345678,8); press_key(9); check_pulse(1,0);
    if (dut.input_len !== 4'd8)
      fail("ninth digit changed input length beyond eight");
    press_key(CLEAR); no_pulse;

    $display("SCENARIO J: backspace repairs 123457 to 123456");
    set_mode(0); enter_digits(32'h00123456,6); submit(0,0);
    set_mode(1); enter_digits(32'h00123457,6); press_key(BACKSPACE);
    no_pulse; press_key(6); no_pulse; submit(0,1);

    $display("SCENARIO K: clear discards preceding digits");
    enter_digits(32'h00000999,3); press_key(CLEAR); no_pulse;
    enter_digits(32'h00123456,6); submit(0,1);

    $display("SCENARIO L: mode change clears unfinished input");
    set_mode(0); enter_digits(32'h00000654,3); set_mode(1);
    enter_digits(32'h00123456,6); submit(0,1);

    $display("SCENARIO M: Enter clears input buffer");
    enter_digits(32'h00123457,6); submit(1,0);
    enter_digits(32'h00123456,6); submit(0,1);

    $display("SCENARIO N: error pulse is exactly one cycle");
    enter_digits(32'h00123457,6); submit(1,0);

    $display("SCENARIO O: unlock pulse is exactly one cycle");
    enter_digits(32'h00123456,6); submit(0,1);

    $display("SCENARIO P: illegal key 13 cannot unlock or change password");
    set_mode(0); press_key(13); check_pulse(1,0);
    set_mode(1); enter_digits(32'h00123456,6); submit(0,1);

    if (test_errors==0) $display("ALL TESTS PASSED");
    else $display("TESTS FAILED: %0d error(s)",test_errors);
    $finish;
  end
endmodule
