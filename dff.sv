`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 05.09.2025 17:12:53
// Design Name: 
// Module Name: dff
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module dff(
    diff_if vif
    );
    always@(posedge vif.clk)
    begin
    if(vif.rst == 1'b1)
        vif.dout <= 1'b0;
    else
        vif.dout <= vif.din;
    end
endmodule

interface diff_if;
    logic clk;
    logic rst;
    logic din;
    logic dout;
endinterface

