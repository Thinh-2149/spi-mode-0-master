`timescale 1ns/1ps
module test;
  reg clk=0, reset=1, start=0, miso=0;
  reg [7:0] tx_data=0;
  wire cs_n,sclk,mosi,busy,done;
  wire [7:0] rx_data;
  circuit dut(.*);
  integer file, emitted=0, i;

  task tick;
    begin #5; clk=1; #5; clk=0; end
  endtask
  task sample(input integer scenario, edge_number);
    begin
      if (scenario>=0) begin
        if (emitted) $fwrite(file,",");
        $fwrite(file,"[%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d]",
          scenario,edge_number,cs_n,sclk,mosi,miso,done,rx_data);
        emitted=emitted+1;
      end
    end
  endtask
  task transfer(input [7:0] master_byte, peripheral_byte, input integer scenario);
    integer i;
    reg [7:0] observed, previous_rx;
    begin
      previous_rx=rx_data;
      if (cs_n!==1 || sclk!==0 || busy!==0 || done!==0)
        $fatal(1,"Mode 0 idle mismatch");
      sample(scenario,-1);
      tx_data=master_byte; miso=peripheral_byte[7]; start=1;
      tick(); start=0;
      if (cs_n!==0 || sclk!==0 || busy!==1 || mosi!==master_byte[7])
        $fatal(1,"CS and MOSI setup mismatch");
      sample(scenario,0);
      for (i=7;i>=0;i=i-1) begin
        miso=peripheral_byte[i];
        if (mosi!==master_byte[i]) $fatal(1,"MOSI not stable before rising edge");
        tick();
        if (sclk!==1 || cs_n!==0 || mosi!==master_byte[i] || done!==0 || rx_data!==previous_rx)
          $fatal(1,"Rising sample edge mismatch at bit %0d",i);
        observed[i]=mosi; sample(scenario,15-2*i);
        if (i>0) miso=peripheral_byte[i-1];
        tick();
        if (sclk!==0 || cs_n!==0 || done!==0 || busy!==1)
          $fatal(1,"Falling edge mismatch at bit %0d",i);
        sample(scenario,16-2*i);
      end
      tick();
      if (cs_n!==1 || sclk!==0 || done!==1 || busy!==0
          || rx_data!==peripheral_byte || observed!==master_byte)
        $fatal(1,"CS release or full-duplex data mismatch");
      sample(scenario,17);
      tick();
      if (done!==0) $fatal(1,"Done must be a one-cycle pulse");
    end
  endtask
  initial begin
    $dumpfile("trace.vcd"); $dumpvars(0,test);
    file=$fopen("vectors.json","w");
    if (!file) $fatal(1,"Cannot open vectors.json");
    $fwrite(file,"[");
    tick(); reset=0;
    for(i=0;i<256;i=i+1)
      transfer(i[7:0],i[7:0]^8'hff,i==0 ? 0 : i==165 ? 1 : i==255 ? 2 : -1);
    $fdisplay(file,"]"); $fclose(file);
    $display("PASS: 256 full-duplex transfers and 4096 SCLK edges");
    $finish;
  end
endmodule
